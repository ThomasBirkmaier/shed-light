#include "attack_finder.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <optional>
#include <span>
#include <vector>

#include "loudness.hpp"
#include "novelty.hpp"

namespace shedlight {

namespace {

/// An attack this clear is placed better by its own rise than by anything else.
constexpr double clear_decibels = 20.0;
/// Two attacks closer than this are heard as one.
constexpr double shortest_gap_seconds = 0.01;

/// An attack that a hint stands for.
struct HintedAttack {
  /// The frame in which it starts.
  double place;
  /// Whether the recording gets louder there. If not, only the hint tells of it.
  bool is_heard;
};

auto is_clear(const Rise& rise) -> bool { return rise.decibels >= clear_decibels; }

/// The middle one of some values.
auto median(std::vector<double> values) -> double {
  const auto middle = values.begin() + static_cast<std::ptrdiff_t>(values.size() / 2);
  std::ranges::nth_element(values, middle);
  return *middle;
}

/// The time by which the recording is late, if it was made from the same notes as the hints.
/// Then it is the same time for most of them.
auto common_move(std::span<const double> hints, std::span<const std::optional<Rise>> rises,
                 double sample_rate) -> std::optional<double> {
  constexpr double most_spread_seconds = 0.003;
  std::vector<double> moves;
  for (std::size_t index = 0; index < hints.size(); ++index) {
    if (const std::optional<Rise>& rise = rises[index]) {
      moves.push_back(rise->place - hints[index]);
    }
  }
  // Rises that are there by chance also lie close together once in a while.
  if (moves.empty() || moves.size() < hints.size() / 4) {
    return std::nullopt;
  }
  const double move = median(moves);
  for (double& distance : moves) {
    distance = std::abs(distance - move);
  }
  return median(moves) <= most_spread_seconds * sample_rate ? std::optional{move} : std::nullopt;
}

/// Whether another note stands so close to a flam that the voice cannot prepare all three strokes.
/// Were both strokes of the flam known, the last of the three would come at a wrong time.
auto is_crowded(std::span<const double> hints, double first, double second, double sample_rate)
    -> bool {
  /// What the voice needs for the third stroke at the fastest tempo.
  const double least = 0.08 * sample_rate;
  const double gap = shortest_gap_seconds * sample_rate;
  return std::ranges::any_of(hints, [&](double hint) -> bool {
    return (hint >= second + gap && hint < first + least) ||
           (hint <= first - gap && hint > second - least);
  });
}

/// The two notes of a flam can find the same stroke. Then the other stroke stands before or behind
/// it, as far away as its note.
void part_flams(std::span<const double> hints, std::span<std::optional<Rise>> rises,
                const Loudness& loudness, double sample_rate) {
  constexpr double same_seconds = 0.003;
  /// Other sounds and the ringing of a stroke alone hardly get so much louder.
  constexpr double least_decibels = 8.0;
  for (std::size_t index = 1; index < hints.size(); ++index) {
    std::optional<Rise>& first = rises[index - 1];
    std::optional<Rise>& second = rises[index];
    const double distance = hints[index] - hints[index - 1];
    if (!first.has_value() || !second.has_value() ||
        distance < shortest_gap_seconds * sample_rate ||
        std::abs(second->place - first->place) > same_seconds * sample_rate ||
        is_crowded(hints, hints[index - 1], hints[index], sample_rate)) {
      continue;
    }
    const std::optional<Rise> later = loudness.rise_near(first->place + distance, same_seconds);
    const std::optional<Rise> earlier = loudness.rise_near(second->place - distance, same_seconds);
    if (later.has_value() && later->decibels >= least_decibels) {
      second = later;
    } else if (earlier.has_value() && earlier->decibels >= least_decibels) {
      first = earlier;
    }
  }
}

/// Moves the hints onto the attacks that they stand for, in their order.
///
/// A hint without new sound in the recording is dropped: a fresh start in the middle of a
/// held note would only shake it. A clear rise is new, however soft it is. A clear rise places its
/// attack. The common move places those that other sounds blur; without one, their own rise has to
/// do.
auto place_hints(std::span<const double> hints, const Loudness& loudness, const Novelty& novelty,
                 double sample_rate) -> std::vector<HintedAttack> {
  constexpr double same_seconds = 0.003;
  std::vector<std::optional<Rise>> rises;
  for (const double hint : hints) {
    const std::optional<Rise> rise = loudness.rise_near(hint);
    const bool is_new = rise.has_value() && (is_clear(*rise) || novelty.is_new(rise->place));
    rises.push_back(is_new ? rise : std::nullopt);
  }
  // From the rises as they were found, so that a flam does not move any other stroke.
  const std::optional<double> move = common_move(hints, rises, sample_rate);
  part_flams(hints, rises, loudness, sample_rate);
  std::vector<HintedAttack> attacks;
  for (std::size_t index = 0; index < hints.size(); ++index) {
    const std::optional<Rise>& rise = rises[index];
    if (rise.has_value() && (is_clear(*rise) || !move.has_value())) {
      attacks.push_back({.place = rise->place, .is_heard = true});
    } else if (move.has_value()) {
      const double usual = hints[index] + *move;
      const bool is_heard =
          rise.has_value() && std::abs(rise->place - usual) <= same_seconds * sample_rate;
      if (rise.has_value() || novelty.is_new(usual)) {
        attacks.push_back({.place = usual, .is_heard = is_heard});
      }
    }
  }
  std::ranges::sort(attacks, {}, &HintedAttack::place);
  return attacks;
}

/// Whether one of some places lies within a distance of another one. They have to be in
/// order.
auto is_near(std::span<const double> places, double place, double distance) -> bool {
  const auto next = std::ranges::lower_bound(places, place - distance);
  return next != places.end() && *next <= place + distance;
}

}  // namespace

auto find_attacks(std::span<const float> left, std::span<const float> right, double sample_rate,
                  std::span<const double> hints) -> std::vector<double> {
  // An attack this close to a hinted one is the same.
  constexpr double same_seconds = 0.004;
  // This close to a hinted attack, only a clear one is likely to be another one.
  constexpr double unlikely_seconds = 0.02;
  // This close to a clear attack, one that is not heard would only blur it.
  constexpr double covered_seconds = 0.04;

  const Loudness loudness{left, right, sample_rate};
  const Novelty novelty{left, right, sample_rate};
  const std::vector<HintedAttack> hinted = place_hints(hints, loudness, novelty, sample_rate);
  std::vector<double> hinted_places;
  hinted_places.reserve(hinted.size());
  for (const HintedAttack& attack : hinted) {
    hinted_places.push_back(attack.place);
  }
  std::vector<double> attacks;
  std::vector<double> clear;
  for (const double likely : novelty.peaks()) {
    const std::optional<Rise> rise = loudness.rise_near(likely);
    if (!rise.has_value() ||
        is_near(hinted_places, rise->place,
                (is_clear(*rise) ? same_seconds : unlikely_seconds) * sample_rate)) {
      continue;
    }
    attacks.push_back(rise->place);
    if (is_clear(*rise)) {
      clear.push_back(rise->place);
    }
  }
  std::ranges::sort(clear);
  for (const HintedAttack& attack : hinted) {
    if (attack.is_heard || !is_near(clear, attack.place, covered_seconds * sample_rate)) {
      attacks.push_back(attack.place);
    }
  }
  std::ranges::sort(attacks);
  std::vector<double> kept;
  for (const double attack : attacks) {
    if (kept.empty() || attack - kept.back() >= shortest_gap_seconds * sample_rate) {
      kept.push_back(attack);
    }
  }
  return kept;
}

}  // namespace shedlight
