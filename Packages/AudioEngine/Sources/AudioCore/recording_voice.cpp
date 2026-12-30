#include "recording_voice.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <compare>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <numbers>
#include <optional>
#include <span>

#include "parts.hpp"
#include "realtime.hpp"
#include "recording_layer.hpp"

namespace shedlight {

namespace {

/// A layer needs this time before an attack to take over unheard.
constexpr double shortest_lead_seconds = 0.0005;
/// The fresh layer sounds alone from this time before its attack on.
constexpr double alone_seconds = 0.001;
constexpr double alone_share = 0.2;
constexpr double shortest_change = 24.0;
/// A voice that starts this shortly before an attack holds on to the attack.
constexpr double first_attack_seconds = 0.02;
/// A change of the rate may move an attack this far from its place.
constexpr double most_shift_seconds = 0.001;
/// A turn this many frames late is still in time. Rounding can make it late by a hair.
constexpr double most_late = 1.0;

}  // namespace

RecordingVoice::RecordingVoice(double sample_rate)
    : sample_rate_{sample_rate},
      map_{sample_rate},
      layers_{RecordingLayer{sample_rate}, RecordingLayer{sample_rate},
              RecordingLayer{sample_rate}} {}

void RecordingVoice::take(const Recording* recording) SHEDLIGHT_REALTIME {
  recording_ = recording;
  map_.take(recording == nullptr ? std::span<const double>{} : recording->attacks());
}

auto RecordingVoice::first_anchor(double position, double copied) const SHEDLIGHT_REALTIME
    -> RecordingLayer::Anchor {
  const std::span<const double> attacks = map_.attacks();
  const std::size_t next = map_.first_from(position);
  const auto frames_until = [&](std::size_t attack) -> double {
    return (attacks[attack] - position) / rate_;
  };
  const auto at_attack = [&](std::size_t attack) -> RecordingLayer::Anchor {
    return {.position = attacks[attack],
            .frame = frames_until(attack),
            .hold = map_.hold(attack, rate_)};
  };
  if (next < attacks.size() && frames_until(next) <= first_attack_seconds * sample_rate_) {
    return at_attack(next);
  }
  if (copied > 0.0) {
    // The layer is an exact copy until its anchor.
    return {.position = position + copied, .frame = copied, .hold = 0.0};
  }
  // Elsewhere, the layer begins one block earlier. A first block that no other one comes before
  // is louder than the sound after it.
  const double before = layers_[current_].interval();
  if (next > 0 && frames_until(next - 1) >= -before) {
    // The layer begins with this attack, so it needs no second layer.
    return at_attack(next - 1);
  }
  return {.position = position - (before * rate_), .frame = -before, .hold = 0.0};
}

void RecordingVoice::start(double position, double rate, double copied) SHEDLIGHT_REALTIME {
  rate_ = rate;
  is_exact_ = std::is_eq(rate <=> 1.0);
  if (is_exact_) {
    position_ = std::round(position);
    return;
  }
  if (recording_ == nullptr) {
    return;
  }
  change_count_ = 0;
  const RecordingLayer::Anchor anchor = first_anchor(position, copied);
  layers_[current_].begin(anchor);
  // The first block is in its middle when the voice becomes audible, or earlier. What sounds
  // before is thrown away.
  const auto unheard =
      static_cast<std::size_t>(layers_[current_].latency() - std::min(anchor.frame, 0.0));
  frame_ = -static_cast<double>(unheard);
  position_ = position + (frame_ * rate_);
  plan_turn();
  std::array<float, max_step> left{};
  std::array<float, max_step> right{};
  for (std::size_t done = 0; done < unheard;) {
    const std::size_t count = std::min(unheard - done, max_step);
    render_stretched(std::span{left}.first(count), std::span{right}.first(count));
    done += count;
  }
}

auto RecordingVoice::change_rate(double position, double rate) SHEDLIGHT_REALTIME -> bool {
  if (recording_ == nullptr) {
    // The layers can still know places in the recording before.
    return true;
  }
  if (is_exact_ != std::is_eq(rate <=> 1.0)) {
    return false;
  }
  if (!is_exact_) {
    if (!stays_in_time(position, rate)) {
      return false;
    }
    rate_ = rate;
    position_ = position;
    if (change_count_ == 0) {
      plan_turn();
    }
  }
  return true;
}

auto RecordingVoice::until_attack(double position, double rate) const SHEDLIGHT_REALTIME -> double {
  const std::span<const double> attacks = map_.attacks();
  const std::size_t next = map_.first_from(position);
  return next < attacks.size() ? (attacks[next] - position) / std::max(rate, rate_)
                               : std::numeric_limits<double>::infinity();
}

auto RecordingVoice::stays_in_time(double position, double rate) const SHEDLIGHT_REALTIME -> bool {
  const auto moves = [&](const RecordingLayer::Anchor& anchor) -> bool {
    return std::abs(anchor.frame - frame_ - ((anchor.position - position) / rate)) >
           most_shift_seconds * sample_rate_;
  };
  // Right after a start, the attack of the layer that sounds can still lie ahead.
  const RecordingLayer::Anchor& present = layers_[current_].anchor();
  if (present.frame > frame_ && moves(present)) {
    return false;
  }
  for (std::size_t index = 0; index < change_count_; ++index) {
    if (moves(layers_[changes_[index].layer].anchor())) {
      return false;
    }
  }
  const std::optional<std::size_t> last = layers_[newest()].last_attack();
  if (!last.has_value()) {
    return true;
  }
  const double busy = change_count_ == changes_.size() ? changes_.front().end - frame_ : 0.0;
  const double wait = ((map_.attacks()[*last] - position) / rate) - map_.lead(*last, rate) -
                      layers_[current_].latency();
  return wait >= busy - most_late;
}

auto RecordingVoice::next_turn(double earliest) const SHEDLIGHT_REALTIME -> std::optional<Turn> {
  const double latency = layers_[current_].latency();
  const std::span<const double> attacks = map_.attacks();
  const double anchor = layers_[newest()].anchor().position;
  for (std::size_t attack = map_.first_from(position_ + ((earliest + latency) * rate_));
       attack < attacks.size(); ++attack) {
    const double lead = map_.lead(attack, rate_);
    const double until_attack = (attacks[attack] - position_) / rate_;
    const double wait = until_attack - lead - latency;
    if (wait >= earliest && lead >= shortest_lead_seconds * sample_rate_ &&
        attacks[attack] > anchor) {
      return Turn{.attack = attack, .wait = wait, .until_attack = until_attack};
    }
  }
  return std::nullopt;
}

void RecordingVoice::plan_turn() SHEDLIGHT_REALTIME {
  const std::optional<Turn> turn = next_turn(-most_late);
  layers_[newest()].end_at(map_, turn.has_value() ? std::optional{turn->attack} : std::nullopt,
                           rate_);
}

void RecordingVoice::begin_turn(const Turn& turn) SHEDLIGHT_REALTIME {
  const double lead = map_.lead(turn.attack, rate_);
  const double begin = frame_ + layers_[current_].latency();
  const double attack_frame = frame_ + turn.until_attack;
  std::size_t layer = 0;
  while (layer == current_ || (change_count_ > 0 && layer == changes_.front().layer)) {
    ++layer;
  }
  changes_[change_count_] = {
      .layer = layer,
      .begin = begin,
      .end = std::max(begin + shortest_change,
                      attack_frame - std::min(alone_seconds * sample_rate_, alone_share * lead))};
  ++change_count_;
  RecordingLayer& fresh = layers_[layer];
  fresh.begin({.position = map_.attacks()[turn.attack],
               .frame = attack_frame,
               .hold = map_.hold(turn.attack, rate_)});
  // The layer after this one can begin as soon as one is free.
  const double until_free = change_count_ < changes_.size() ? 0.0 : changes_.front().end - frame_;
  const std::optional<Turn> after = next_turn(until_free);
  fresh.end_at(map_, after.has_value() ? std::optional{after->attack} : std::nullopt, rate_);
}

void RecordingVoice::render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  if (recording_ == nullptr) {
    std::ranges::fill(left, 0.0F);
    std::ranges::fill(right, 0.0F);
  } else if (is_exact_) {
    recording_->read(static_cast<std::int64_t>(position_), left, right);
    position_ += static_cast<double>(left.size());
  } else {
    render_stretched(left, right);
  }
}

void RecordingVoice::render_stretched(std::span<float> left,
                                      std::span<float> right) SHEDLIGHT_REALTIME {
  std::size_t done = 0;
  while (done < left.size()) {
    std::size_t count = std::min(left.size() - done, max_step);
    while (change_count_ < changes_.size()) {
      const std::optional<Turn> turn = next_turn(-most_late);
      if (!turn.has_value()) {
        break;
      }
      if (turn->wait >= 1.0) {
        if (turn->wait < static_cast<double>(count)) {
          count = static_cast<std::size_t>(turn->wait);
        }
        break;
      }
      begin_turn(*turn);
    }
    if (change_count_ > 0) {
      count = std::min(
          count, static_cast<std::size_t>(std::max(1.0, std::ceil(changes_.front().end - frame_))));
    }
    render_step(left.subspan(done, count), right.subspan(done, count));
    done += count;
    frame_ += static_cast<double>(count);
    position_ += static_cast<double>(count) * rate_;
    if (change_count_ > 0 && frame_ >= changes_.front().end) {
      current_ = changes_.front().layer;
      changes_.front() = changes_.back();
      --change_count_;
      plan_turn();
    }
  }
}

void RecordingVoice::render_step(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  layers_[current_].render(*recording_, map_, clock(), left, right);
  const std::span<float> fresh_left = std::span{scratch_left_}.first(left.size());
  const std::span<float> fresh_right = std::span{scratch_right_}.first(left.size());
  if (change_count_ > 1) {
    // This one is not heard yet.
    layers_[changes_.back().layer].render(*recording_, map_, clock(), fresh_left, fresh_right);
  }
  if (change_count_ == 0) {
    return;
  }
  const Change& change = changes_.front();
  layers_[change.layer].render(*recording_, map_, clock(), fresh_left, fresh_right);
  for (std::size_t index = 0; index < left.size(); ++index) {
    const double passed = frame_ + static_cast<double>(index) - change.begin;
    const double share = std::clamp(passed / (change.end - change.begin), 0.0, 1.0);
    // The two sounds are unlike, so their powers have to add up, not their levels.
    const double angle = share * std::numbers::pi / 2.0;
    const auto falling = static_cast<float>(std::cos(angle));
    const auto rising = static_cast<float>(std::sin(angle));
    left[index] = (left[index] * falling) + (fresh_left[index] * rising);
    right[index] = (right[index] * falling) + (fresh_right[index] * rising);
  }
}

}  // namespace shedlight
