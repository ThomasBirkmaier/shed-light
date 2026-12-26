/// @file
/// The sounds of the drums.
#ifndef SHEDLOOP_DRUM_KIT_HPP
#define SHEDLOOP_DRUM_KIT_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "realtime.hpp"

namespace shedloop {

/// How a stroke comes out of the kit.
struct DrumSound {
  /// The samples of the stroke.
  std::span<const float> samples;
  /// The level on the left.
  float left;
  /// The level on the right.
  float right;
};

/// A drum kit made by calculation, so that it needs no recordings of others. Every drum
/// has soft, middle and hard strokes, and two versions of each, because the same sound
/// twice in a row is heard as a machine.
class DrumKit {
 public:
  /// Calculates all sounds for a sample rate.
  explicit DrumKit(double sample_rate);

  /// The sound of a stroke. `count` numbers the strokes, so that the versions take turns.
  [[nodiscard]] auto sound(sl_drum drum, std::uint8_t velocity,
                           std::size_t count) const SHEDLOOP_REALTIME -> DrumSound;

  /// The number of drums.
  static constexpr std::size_t drum_count = 18;

 private:
  static constexpr std::size_t layer_count = 3;
  static constexpr std::size_t version_count = 2;

  std::array<std::vector<float>, drum_count * layer_count * version_count> samples_;
};

}  // namespace shedloop

#endif  // SHEDLOOP_DRUM_KIT_HPP
