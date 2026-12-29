/// @file
/// Keeps the output below full scale.
#ifndef SHEDLIGHT_LIMITER_HPP
#define SHEDLIGHT_LIMITER_HPP

#include <array>
#include <cstddef>
#include <span>
#include <vector>

#include "realtime.hpp"

namespace shedlight {

/// A limiter that turns the level down shortly before a peak and slowly up again. It
/// delays the output by `latency` frames to see each peak early enough. Below the
/// limit it passes every sample unchanged.
class Limiter {
 public:
  /// Builds a limiter for a sample rate.
  explicit Limiter(double sample_rate);

  /// The delay of the output in frames.
  [[nodiscard]] auto latency() const SHEDLIGHT_REALTIME -> std::size_t { return window_ - 1; }

  /// Limits both sides in place.
  void process(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

  /// The largest sample that comes out.
  static constexpr float ceiling = 0.98F;

 private:
  struct Candidate {
    std::size_t frame{0};
    float gain{1.0F};
  };

  /// The smallest gain that a sample within the window needs.
  [[nodiscard]] auto smallest_in_window(float gain) SHEDLIGHT_REALTIME -> float;
  /// The gain for the oldest sample of the window.
  [[nodiscard]] auto smooth(float gain) SHEDLIGHT_REALTIME -> float;

  std::size_t window_;
  double release_;
  std::size_t frame_{0};
  std::vector<float> left_;
  std::vector<float> right_;
  /// Gains that can still become the smallest of the window, the smallest first.
  std::vector<Candidate> candidates_;
  std::size_t candidates_begin_{0};
  std::size_t candidates_end_{0};
  /// In steps of a float, it would stop shortly before 1.
  double held_gain_{1.0};
  /// The held gains of the window; their mean falls in a straight line to a peak.
  std::vector<double> held_gains_;
  double held_sum_;
  /// For how many frames the held gain has been 1.
  std::size_t frames_at_unity_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_LIMITER_HPP
