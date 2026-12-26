/// @file
/// Plays one place of the recording at a rate.
#ifndef SHEDLOOP_BAND_VOICE_HPP
#define SHEDLOOP_BAND_VOICE_HPP

#include <array>
#include <cstddef>
#include <span>

#include "parts.hpp"
#include "realtime.hpp"

namespace shedloop {

/// Reads the recording from a place on. At a rate of 1 it is an exact copy. At any
/// other rate it stays in time, but its pitch moves with the rate like that of a tape.
class BandVoice {
 public:
  /// Takes another recording or none.
  void take_band(const Band* band) SHEDLOOP_REALTIME;

  /// Starts at a position.
  void start(double position, double rate) SHEDLOOP_REALTIME;

  /// Goes on at another rate.
  void change_rate(double rate) SHEDLOOP_REALTIME;

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;

 private:
  /// The longest part of the recording that one step reads.
  static constexpr std::size_t max_source = 512;

  const Band* band_{nullptr};
  double position_{0.0};
  double rate_{1.0};
  std::array<float, max_source> source_left_{};
  std::array<float, max_source> source_right_{};
};

}  // namespace shedloop

#endif  // SHEDLOOP_BAND_VOICE_HPP
