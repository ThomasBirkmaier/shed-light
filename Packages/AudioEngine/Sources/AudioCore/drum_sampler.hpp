/// @file
/// Plays the strokes of the drum part.
#ifndef SHEDLOOP_DRUM_SAMPLER_HPP
#define SHEDLOOP_DRUM_SAMPLER_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>

#include "AudioCore.h"
#include "drum_kit.hpp"
#include "realtime.hpp"

namespace shedloop {

/// Plays the sounds of a drum kit, many at a time.
class DrumSampler {
 public:
  /// Builds a sampler; the kit has to outlive it.
  DrumSampler(const DrumKit& kit, double sample_rate);

  /// Starts a stroke `delay` frames after the start of the next block.
  void trigger(sl_drum drum, std::uint8_t velocity, std::size_t delay) SHEDLOOP_REALTIME;

  /// Ends every stroke within `frames`.
  void fade_out(std::size_t frames) SHEDLOOP_REALTIME;

  /// Adds the strokes to a block.
  void render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;

 private:
  /// Fast double bass under ringing cymbals needs about 40.
  static constexpr std::size_t voice_count = 64;

  struct Voice {
    DrumSound sound{.samples = {}, .left = 0.0F, .right = 0.0F};
    sl_drum drum{SL_DRUM_OTHER};
    std::size_t delay{0};
    /// Frames until the voice starts to fade, if it is to fade.
    std::size_t fade_delay{0};
    float fade{1.0F};
    float fade_step{0.0F};
  };

  /// The voice that sounds the least: a free one, else the one with the least left.
  [[nodiscard]] auto free_voice() SHEDLOOP_REALTIME -> Voice&;
  static void render_voice(Voice& voice, std::span<float> left,
                           std::span<float> right) SHEDLOOP_REALTIME;

  const DrumKit* kit_;
  std::size_t choke_frames_;
  std::array<Voice, voice_count> voices_{};
  std::array<std::size_t, DrumKit::drum_count> stroke_counts_{};
};

}  // namespace shedloop

#endif  // SHEDLOOP_DRUM_SAMPLER_HPP
