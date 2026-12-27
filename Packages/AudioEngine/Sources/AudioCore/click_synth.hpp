/// @file
/// Makes the sound of the click.
#ifndef SHEDLIGHT_CLICK_SYNTH_HPP
#define SHEDLIGHT_CLICK_SYNTH_HPP

#include <array>
#include <cstddef>
#include <span>

#include "AudioCore.h"
#include "noise.hpp"
#include "realtime.hpp"

namespace shedlight {

/// Plays clicks. Each click is computed while it sounds, so a changed sound counts
/// from the next click on and needs no memory.
class ClickSynth {
 public:
  /// Builds a synth without any sounding click.
  explicit ClickSynth(double sample_rate) : sample_rate_{sample_rate} {}

  /// Sets how a kind of click sounds.
  void set_sound(sl_click_kind kind, const sl_click_sound& sound) SHEDLIGHT_REALTIME;

  /// Starts a click `delay` frames after the start of the next block.
  void trigger(sl_click_kind kind, std::size_t delay) SHEDLIGHT_REALTIME;

  /// Ends every click within `frames`.
  void fade_out(std::size_t frames) SHEDLIGHT_REALTIME;

  /// Adds the clicks to a block.
  void render(std::span<float> output) SHEDLIGHT_REALTIME;

  /// Whether a kind of click exists.
  [[nodiscard]] static auto is_valid(sl_click_kind kind) noexcept -> bool;

  /// Whether the synth can make a sound.
  [[nodiscard]] static auto is_valid(const sl_click_sound& sound) noexcept -> bool;

 private:
  /// A tone that fades, turned from sample to sample like the hand of a clock.
  struct Partial {
    double cosine{0.0};
    double sine{0.0};
    double turn_cosine{1.0};
    double turn_sine{0.0};
    double level{0.0};
    double decay{0.0};
  };

  static constexpr std::size_t partial_count = 3;
  static constexpr std::size_t kind_count = 3;
  /// Clicks follow each other faster than they fade only at extreme tempos.
  static constexpr std::size_t voice_count = 8;

  struct Voice {
    std::array<Partial, partial_count> partials;
    double noise_level{0.0};
    double noise_decay{0.0};
    double attack{0.0};
    double attack_step{0.0};
    double fade{1.0};
    double fade_step{0.0};
    std::size_t delay{0};
    std::size_t remaining{0};
  };

  [[nodiscard]] auto next_sample(Voice& voice) SHEDLIGHT_REALTIME -> double;

  double sample_rate_;
  // NOLINTBEGIN(*-magic-numbers): the field before each number names it.
  std::array<sl_click_sound, kind_count> sounds_{{
      {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1760.0, .level = 0.8},
      {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 880.0, .level = 0.6},
      {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 880.0, .level = 0.25},
  }};
  // NOLINTEND(*-magic-numbers)
  std::array<Voice, voice_count> voices_{};
  std::size_t next_voice_{0};
  Noise noise_{1};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_CLICK_SYNTH_HPP
