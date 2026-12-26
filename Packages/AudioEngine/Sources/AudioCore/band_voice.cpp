#include "band_voice.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <compare>
#include <cstddef>
#include <cstdint>
#include <numbers>
#include <optional>
#include <span>

#include "band_layer.hpp"
#include "parts.hpp"
#include "realtime.hpp"

namespace shedloop {

namespace {

/// A layer needs this time before an attack to take over unheard.
constexpr double shortest_lead_seconds = 0.0005;
/// The fresh layer sounds alone from this time before its attack on.
constexpr double alone_seconds = 0.001;
constexpr double alone_share = 0.2;
constexpr double shortest_change = 24.0;
/// A voice that starts this shortly before an attack holds on to the attack.
constexpr double first_attack_seconds = 0.02;
/// Without an attack, the voice repeats the recording for a moment, so that it can take
/// over from an exact copy.
constexpr double first_hold_seconds = 0.015;

}  // namespace

BandVoice::BandVoice(double sample_rate)
    : sample_rate_{sample_rate},
      map_{sample_rate},
      layers_{BandLayer{sample_rate}, BandLayer{sample_rate}} {}

void BandVoice::take_band(const Band* band) SHEDLOOP_REALTIME {
  band_ = band;
  map_.take(band == nullptr ? std::span<const double>{} : band->attacks());
}

auto BandVoice::first_anchor(double position) const SHEDLOOP_REALTIME -> BandLayer::Anchor {
  const std::size_t attack = map_.first_from(position);
  if (attack < map_.attacks().size()) {
    const double frames = (map_.attacks()[attack] - position) / rate_;
    if (frames <= first_attack_seconds * sample_rate_) {
      return {
          .position = map_.attacks()[attack], .frame = frames, .hold = map_.hold(attack, rate_)};
    }
  }
  return {.position = position, .frame = 0.0, .hold = first_hold_seconds * sample_rate_};
}

void BandVoice::start(double position, double rate) SHEDLOOP_REALTIME {
  rate_ = rate;
  is_exact_ = std::is_eq(rate <=> 1.0);
  if (is_exact_) {
    position_ = std::round(position);
    return;
  }
  if (band_ == nullptr) {
    return;
  }
  change_.reset();
  layers_[current_].begin(first_anchor(position));
  // The first block is in its middle when the voice becomes audible. What sounds before is
  // thrown away.
  const auto latency = static_cast<std::size_t>(layers_[current_].latency());
  frame_ = -static_cast<double>(latency);
  position_ = position + (frame_ * rate_);
  plan_turn();
  std::array<float, max_step> left{};
  std::array<float, max_step> right{};
  for (std::size_t done = 0; done < latency;) {
    const std::size_t count = std::min(latency - done, max_step);
    render_stretched(std::span{left}.first(count), std::span{right}.first(count));
    done += count;
  }
}

auto BandVoice::change_rate(double position, double rate) SHEDLOOP_REALTIME -> bool {
  if (is_exact_ != std::is_eq(rate <=> 1.0)) {
    return false;
  }
  if (!is_exact_) {
    rate_ = rate;
    position_ = position;
    if (!change_.has_value()) {
      plan_turn();
    }
  }
  return true;
}

auto BandVoice::next_turn(double earliest) const SHEDLOOP_REALTIME -> std::optional<Turn> {
  const double latency = layers_[current_].latency();
  const std::span<const double> attacks = map_.attacks();
  const double anchor = layers_[current_].anchor().position;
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

void BandVoice::plan_turn() SHEDLOOP_REALTIME {
  const std::optional<Turn> turn = next_turn(0.0);
  layers_[current_].end_at(map_, turn.has_value() ? std::optional{turn->attack} : std::nullopt,
                           rate_);
}

void BandVoice::begin_turn(const Turn& turn) SHEDLOOP_REALTIME {
  const double lead = map_.lead(turn.attack, rate_);
  const double begin = frame_ + layers_[current_].latency();
  const double attack_frame = frame_ + turn.until_attack;
  BandLayer& fresh = layers_[1 - current_];
  fresh.begin({.position = map_.attacks()[turn.attack],
               .frame = attack_frame,
               .hold = map_.hold(turn.attack, rate_)});
  const std::optional<Turn> after = next_turn(turn.until_attack);
  fresh.end_at(map_, after.has_value() ? std::optional{after->attack} : std::nullopt, rate_);
  change_ = {
      .begin = begin,
      .end = std::max(begin + shortest_change,
                      attack_frame - std::min(alone_seconds * sample_rate_, alone_share * lead))};
}

void BandVoice::render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  if (band_ == nullptr) {
    std::ranges::fill(left, 0.0F);
    std::ranges::fill(right, 0.0F);
  } else if (is_exact_) {
    band_->read(static_cast<std::int64_t>(position_), left, right);
    position_ += static_cast<double>(left.size());
  } else {
    render_stretched(left, right);
  }
}

void BandVoice::render_stretched(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  std::size_t done = 0;
  while (done < left.size()) {
    std::size_t count = std::min(left.size() - done, max_step);
    if (!change_.has_value()) {
      if (const std::optional<Turn> turn = next_turn(0.0)) {
        if (turn->wait < 1.0) {
          begin_turn(*turn);
        } else if (turn->wait < static_cast<double>(count)) {
          count = static_cast<std::size_t>(turn->wait);
        }
      }
    }
    render_step(left.subspan(done, count), right.subspan(done, count));
    done += count;
    frame_ += static_cast<double>(count);
    position_ += static_cast<double>(count) * rate_;
    if (change_.has_value() && frame_ >= change_->end) {
      change_.reset();
      current_ = 1 - current_;
      plan_turn();
    }
  }
}

void BandVoice::render_step(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  layers_[current_].render(*band_, map_, clock(), left, right);
  if (!change_.has_value()) {
    return;
  }
  const std::span<float> fresh_left = std::span{scratch_left_}.first(left.size());
  const std::span<float> fresh_right = std::span{scratch_right_}.first(left.size());
  layers_[1 - current_].render(*band_, map_, clock(), fresh_left, fresh_right);
  for (std::size_t index = 0; index < left.size(); ++index) {
    const double passed = frame_ + static_cast<double>(index) - change_->begin;
    const double share = std::clamp(passed / (change_->end - change_->begin), 0.0, 1.0);
    // The two sounds are unlike, so their powers have to add up, not their levels.
    const double angle = share * std::numbers::pi / 2.0;
    const auto falling = static_cast<float>(std::cos(angle));
    const auto rising = static_cast<float>(std::sin(angle));
    left[index] = (left[index] * falling) + (fresh_left[index] * rising);
    right[index] = (right[index] * falling) + (fresh_right[index] * rising);
  }
}

}  // namespace shedloop
