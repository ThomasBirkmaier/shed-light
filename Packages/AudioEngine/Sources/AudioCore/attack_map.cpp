#include "attack_map.hpp"

#include <algorithm>
#include <compare>
#include <cstddef>
#include <span>

#include "realtime.hpp"

namespace shedlight {

namespace {

/// The first and the last attack count as if another one stood this far away.
constexpr double longest_gap_seconds = 2.0;
constexpr double lead_seconds = 0.005;
constexpr double hold_seconds = 0.04;
/// The shares of the time between two attacks, so that enough of it is left to make up for.
constexpr double lead_share = 0.12;
constexpr double hold_share = 0.43;
/// How much of the recording passes after a hold until the time that it took is made up for. A
/// shorter one shows in the end of the stroke, a longer one leaves more sounds early.
constexpr double catch_up_seconds = 0.1;
/// Attacks closer than this share the time evenly. There is not enough between them to first fall
/// back and then go on.
constexpr double shortest_catch_up_gap_seconds = 0.28;

/// A place in the recording and the frame of the output in which it sounds, both from an attack on.
struct Point {
  double position;
  double frame;
};

}  // namespace

AttackMap::AttackMap(double sample_rate)
    : longest_gap_{longest_gap_seconds * sample_rate},
      longest_lead_{lead_seconds * sample_rate},
      longest_hold_{hold_seconds * sample_rate},
      catch_up_{catch_up_seconds * sample_rate},
      shortest_catch_up_gap_{shortest_catch_up_gap_seconds * sample_rate} {}

auto AttackMap::first_from(double position) const SHEDLIGHT_REALTIME -> std::size_t {
  return static_cast<std::size_t>(std::ranges::lower_bound(attacks_, position) - attacks_.begin());
}

auto AttackMap::gap_before(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double {
  if (attack == 0 || attack >= attacks_.size()) {
    return longest_gap_;
  }
  const double gap = attacks_[attack] - attacks_[attack - 1];
  return std::min({gap, gap / rate, longest_gap_});
}

auto AttackMap::lead(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double {
  return std::min(longest_lead_, lead_share * gap_before(attack, rate));
}

auto AttackMap::hold(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double {
  return std::min(longest_hold_, hold_share * gap_before(attack + 1, rate));
}

auto AttackMap::place(double even, double rate, double anchor) const SHEDLIGHT_REALTIME -> Place {
  if (attacks_.empty()) {
    return {.position = even, .speed = rate};
  }
  const std::size_t next = first_from(even);
  const bool has_last = next > 0;
  const bool has_next = next < attacks_.size();
  const double end = has_next ? attacks_[next] : attacks_[next - 1] + longest_gap_;
  const double begin = has_last ? attacks_[next - 1] : end - longest_gap_;
  if (even < begin || even > end) {
    return {.position = even, .speed = rate};
  }
  // Both in frames of the output, in which an attack is as long as in the recording.
  const double since = (even - begin) / rate;
  const double until = (end - even) / rate;
  const double held = has_last ? hold(next - 1, rate) : 0.0;
  const double led = has_next ? lead(next, rate) : 0.0;
  if (since < held) {
    return {.position = begin + since, .speed = 1.0};
  }
  if (until < led) {
    return {.position = end - until, .speed = 1.0};
  }
  Point start{.position = held, .frame = held};
  Point target{.position = end - begin - led, .frame = since + until - led};
  if (rate < 1.0 && std::is_eq(begin <=> anchor) && end - begin >= shortest_catch_up_gap_) {
    const double back = held + catch_up_;
    (even - begin < back ? target : start) = {.position = back, .frame = back / rate};
  }
  const double speed = (target.position - start.position) / (target.frame - start.frame);
  return {.position = begin + start.position + ((since - start.frame) * speed), .speed = speed};
}

}  // namespace shedlight
