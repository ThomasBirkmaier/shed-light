/// @file
/// Finds the moments at which new sound begins.
#ifndef SHEDLIGHT_NOVELTY_HPP
#define SHEDLIGHT_NOVELTY_HPP

#include <cstddef>
#include <span>
#include <vector>

namespace shedlight {

/// How much new sound each moment of the recording brings, over all pitches (after Böck and
/// Widmer, "Maximum filter vibrato suppression for onset detection", 2013).
class Novelty {
 public:
  /// Measures the whole recording, on all processor cores at once.
  Novelty(std::span<const float> left, std::span<const float> right, double sample_rate);

  /// Whether new sound begins within 15 ms of a frame.
  [[nodiscard]] auto is_new(double place) const -> bool;

  /// The frames in which clearly more sound begins than around them.
  [[nodiscard]] auto peaks() const -> std::vector<double>;

 private:
  [[nodiscard]] auto steps_in(double seconds) const -> std::size_t;

  double sample_rate_;
  /// The frames from one step to the next.
  std::size_t hop_;
  /// How much louder all pitches together get, for each step.
  std::vector<float> means_;
  /// How much louder the pitch gets that grows most, for each step.
  std::vector<float> largest_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_NOVELTY_HPP
