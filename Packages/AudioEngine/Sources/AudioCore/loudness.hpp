/// @file
/// Finds the exact place at which the recording gets louder.
#ifndef SHEDLIGHT_LOUDNESS_HPP
#define SHEDLIGHT_LOUDNESS_HPP

#include <cstddef>
#include <cstdint>
#include <optional>
#include <span>
#include <vector>

namespace shedlight {

/// A place where the recording gets louder.
struct Rise {
  /// The frame in which it starts.
  double place;
  /// How much louder the recording gets.
  double decibels;
};

/// How loud the recording is, in steps of a quarter of a millisecond. High frequencies count
/// more, because an attack has more of them than what sounds on.
class Loudness {
 public:
  /// How far from its likely place a rise is usually looked for.
  static constexpr double usual_reach_seconds = 0.015;

  /// Measures the whole recording, which has to stay where it is.
  Loudness(std::span<const float> left, std::span<const float> right, double sample_rate);

  /// The steepest rise near a likely frame, usually within 15 ms; one that only shows at the
  /// edge of the reach may start up to 2 ms behind it. Returns nothing if the recording hardly gets
  /// louder there or only repeats itself, as a low note does with each period.
  [[nodiscard]] auto rise_near(double likely, double reach_seconds = usual_reach_seconds) const
      -> std::optional<Rise>;

 private:
  /// The mean power of the steps from `begin` to `end`; outside of the recording there is
  /// none.
  [[nodiscard]] auto power(std::int64_t begin, std::int64_t end) const -> double;
  /// The power of the loudest 2 ms that start from step `first` to step `last`.
  [[nodiscard]] auto loudest(std::int64_t first, std::int64_t last) const -> double;
  /// Whether the 8 ms from a frame on sound like a moment shortly before.
  [[nodiscard]] auto repeats(double place) const -> bool;

  std::span<const float> left_;
  std::span<const float> right_;
  double sample_rate_;
  std::size_t frames_per_step_;
  /// The sum of all power before each step, so that every mean takes two reads.
  std::vector<double> sums_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_LOUDNESS_HPP
