#include "recording_layer.hpp"

#include <algorithm>
#include <cmath>
#include <compare>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <numeric>
#include <optional>
#include <span>

#include "attack_map.hpp"
#include "parts.hpp"
#include "realtime.hpp"

namespace shedlight {

namespace {

/// Beyond these, a block would sound like noise.
constexpr double slowest = 0.125;
constexpr double fastest = 8.0;
/// An attack this close to the middle of a block needs no other speed, in frames.
constexpr double close = 48.0;

}  // namespace

RecordingLayer::RecordingLayer(double sample_rate)
    : stretcher_{sample_rate}, left_(stretcher_.length()), right_(stretcher_.length()) {}

void RecordingLayer::begin(const Anchor& anchor) SHEDLIGHT_REALTIME {
  stretcher_.reset();
  anchor_ = anchor;
  last_attack_.reset();
  until_block_ = 0;
}

void RecordingLayer::end_at(const AttackMap& map, std::optional<std::size_t> attack,
                            double rate) SHEDLIGHT_REALTIME {
  last_attack_ = attack;
  if (attack.has_value()) {
    end_ = map.attacks()[*attack] - map.lead(*attack, rate);
    // Turned around at the end as well, the attack before would sound a second time if a block
    // still reached it.
    const bool is_close = *attack > 0 && end_ - map.attacks()[*attack - 1] < reach();
    turn_ = is_close ? std::midpoint(map.attacks()[*attack - 1], end_)
                     : -std::numeric_limits<double>::infinity();
  }
}

void RecordingLayer::render(const Recording& recording, const AttackMap& map, const Clock& clock,
                            std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  std::size_t done = 0;
  while (done < left.size()) {
    if (until_block_ == 0) {
      const auto passed = static_cast<double>(done);
      place_block(recording, map,
                  {.even = clock.even + (passed * clock.rate),
                   .rate = clock.rate,
                   .frame = clock.frame + passed});
      until_block_ = stretcher_.interval();
    }
    const std::size_t count = std::min(left.size() - done, until_block_);
    stretcher_.render(left.subspan(done, count), right.subspan(done, count));
    done += count;
    until_block_ -= count;
  }
}

auto RecordingLayer::speed_around(const AttackMap& map, const Clock& middle,
                                  const AttackMap::Place& place) const SHEDLIGHT_REALTIME
    -> double {
  if (middle.frame < anchor_.frame) {
    // Until its anchor, a fresh layer is an exact copy, whatever was hit shortly before.
    return 1.0;
  }
  double nearest = std::numeric_limits<double>::max();
  double speed = place.speed;
  const auto consider = [&](std::size_t attack) -> void {
    const double position = map.attacks()[attack];
    const bool is_anchor = std::is_eq(position <=> anchor_.position);
    // The frames until the attack should sound and those that the block has until then.
    const double wanted =
        is_anchor ? anchor_.frame - middle.frame : (position - middle.even) / middle.rate;
    const double given = position - place.position;
    if (last_attack_ == attack || std::abs(given) > reach() || std::abs(wanted) >= nearest) {
      return;
    }
    nearest = std::abs(wanted);
    const bool is_at_own_speed = wanted <= map.lead(attack, middle.rate) + 1.0 &&
                                 -wanted <= map.hold(attack, middle.rate) + 1.0;
    speed = is_at_own_speed || std::abs(given) < close
                ? 1.0
                : std::clamp(given / wanted, slowest, fastest);
  };
  const std::size_t next = map.first_from(middle.even);
  for (std::size_t attack = next - std::min<std::size_t>(next, 2);
       attack < std::min(next + 1, map.attacks().size()); ++attack) {
    consider(attack);
  }
  return speed;
}

void RecordingLayer::place_block(const Recording& recording, const AttackMap& map,
                                 const Clock& clock) SHEDLIGHT_REALTIME {
  const Clock middle{.even = clock.even + (latency() * clock.rate),
                     .rate = clock.rate,
                     .frame = clock.frame + latency()};
  const double since_anchor = middle.frame - anchor_.frame;
  AttackMap::Place place =
      since_anchor < anchor_.hold
          ? AttackMap::Place{.position = anchor_.position + since_anchor, .speed = 1.0}
          : map.place(middle.even, middle.rate, anchor_.position);
  place.position = std::round(place.position);
  const double first = place.position + static_cast<double>(stretcher_.look_ahead()) -
                       static_cast<double>(left_.size());
  recording.read(static_cast<std::int64_t>(first), left_, right_);
  mirror(first);
  stretcher_.place(left_, right_, speed_around(map, middle, place));
}

void RecordingLayer::mirror(double first) SHEDLIGHT_REALTIME {
  if (!last_attack_.has_value()) {
    return;
  }
  const auto length = static_cast<std::int64_t>(left_.size());
  const auto end = static_cast<std::int64_t>(std::round(end_ - first));
  // The sound goes back and forth over so many frames.
  const auto span =
      std::max<std::int64_t>(std::llround(std::min(end_ - turn_, static_cast<double>(length))), 1);
  for (std::int64_t index = std::max<std::int64_t>(end + 1, 0); index < length; ++index) {
    const std::int64_t way = (index - end) % (2 * span);
    const std::int64_t back = std::min(way, (2 * span) - way);
    const auto source = static_cast<std::size_t>(std::max<std::int64_t>(end - back, 0));
    left_[static_cast<std::size_t>(index)] = left_[source];
    right_[static_cast<std::size_t>(index)] = right_[source];
  }
}

}  // namespace shedlight
