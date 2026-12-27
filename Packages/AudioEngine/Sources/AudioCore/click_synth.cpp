#include "click_synth.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <numbers>
#include <span>

#include "AudioCore.h"
#include "realtime.hpp"

namespace shedlight {

namespace {

constexpr double min_pitch = 100.0;
constexpr double max_pitch = 8000.0;
/// Tones close to half the sample rate would fold back as other tones.
constexpr double highest_share_of_sample_rate = 0.45;
/// A voice ends when its slowest part has fallen by 60 dB.
constexpr double silence = 0.001;

/// The tone of a timbre: its pitch relative to the click, its level, and the time in
/// which it falls to about a third.
struct Tone {
  double ratio;
  double level;
  double seconds;
};

/// What makes up a timbre. The levels add up to 1, so no click is louder than its level.
struct Recipe {
  std::array<Tone, 3> tones;
  double noise_level;
  double noise_seconds;
  double attack_seconds;
};

/// The tones follow what gives each object its character: a wood block rings short with
/// a second tone at about 2.6 times the first, a cowbell has two strong tones at a ratio
/// of about 1.5, and a stick is mostly noise.
constexpr std::array<Recipe, 4> recipes{{
    {.tones = {{{.ratio = 1.0, .level = 1.0, .seconds = 0.016},
                {.ratio = 2.0, .level = 0.0, .seconds = 0.001},
                {.ratio = 3.0, .level = 0.0, .seconds = 0.001}}},
     .noise_level = 0.0,
     .noise_seconds = 0.001,
     .attack_seconds = 0.0005},
    {.tones = {{{.ratio = 1.0, .level = 0.62, .seconds = 0.018},
                {.ratio = 2.57, .level = 0.23, .seconds = 0.008},
                {.ratio = 4.9, .level = 0.07, .seconds = 0.004}}},
     .noise_level = 0.08,
     .noise_seconds = 0.002,
     .attack_seconds = 0.0002},
    {.tones = {{{.ratio = 1.0, .level = 0.35, .seconds = 0.005},
                {.ratio = 1.83, .level = 0.2, .seconds = 0.004},
                {.ratio = 3.1, .level = 0.1, .seconds = 0.002}}},
     .noise_level = 0.35,
     .noise_seconds = 0.003,
     .attack_seconds = 0.0001},
    {.tones = {{{.ratio = 1.0, .level = 0.45, .seconds = 0.06},
                {.ratio = 1.504, .level = 0.4, .seconds = 0.045},
                {.ratio = 3.7, .level = 0.1, .seconds = 0.015}}},
     .noise_level = 0.05,
     .noise_seconds = 0.002,
     .attack_seconds = 0.0003},
}};

/// The factor per frame of a fall to 1/e in `seconds`.
auto decay_per_frame(double seconds, double sample_rate) SHEDLIGHT_REALTIME -> double {
  return std::exp(-1.0 / (seconds * sample_rate));
}

}  // namespace

auto ClickSynth::is_valid(sl_click_kind kind) noexcept -> bool {
  return kind >= SL_CLICK_FIRST && kind <= SL_CLICK_BETWEEN;
}

auto ClickSynth::is_valid(const sl_click_sound& sound) noexcept -> bool {
  return sound.timbre >= SL_TIMBRE_BEEP && sound.timbre <= SL_TIMBRE_BELL &&
         sound.pitch_hertz >= min_pitch && sound.pitch_hertz <= max_pitch && sound.level >= 0.0 &&
         sound.level <= 1.0;
}

void ClickSynth::set_sound(sl_click_kind kind, const sl_click_sound& sound) SHEDLIGHT_REALTIME {
  sounds_[static_cast<std::size_t>(kind)] = sound;
}

void ClickSynth::trigger(sl_click_kind kind, std::size_t delay) SHEDLIGHT_REALTIME {
  const sl_click_sound& sound = sounds_[static_cast<std::size_t>(kind)];
  if (sound.level <= 0.0) {
    return;
  }
  const Recipe& recipe = recipes[static_cast<std::size_t>(sound.timbre)];
  Voice& voice = voices_[next_voice_ % voice_count];
  ++next_voice_;
  double longest = recipe.noise_seconds;
  for (std::size_t index = 0; index < partial_count; ++index) {
    const Tone& tone = recipe.tones[index];
    const double pitch = sound.pitch_hertz * tone.ratio;
    const double angle = 2.0 * std::numbers::pi * pitch / sample_rate_;
    const bool is_audible = tone.level > 0.0 && pitch < highest_share_of_sample_rate * sample_rate_;
    voice.partials[index] = {.cosine = 1.0,
                             .sine = 0.0,
                             .turn_cosine = std::cos(angle),
                             .turn_sine = std::sin(angle),
                             .level = is_audible ? sound.level * tone.level : 0.0,
                             .decay = decay_per_frame(tone.seconds, sample_rate_)};
    longest = is_audible ? std::max(longest, tone.seconds) : longest;
  }
  voice.noise_level = sound.level * recipe.noise_level;
  voice.noise_decay = decay_per_frame(recipe.noise_seconds, sample_rate_);
  voice.attack = 0.0;
  voice.attack_step = 1.0 / std::max(1.0, recipe.attack_seconds * sample_rate_);
  voice.fade = 1.0;
  voice.fade_step = 0.0;
  voice.delay = delay;
  voice.remaining = static_cast<std::size_t>(-std::log(silence) * longest * sample_rate_);
}

void ClickSynth::fade_out(std::size_t frames) SHEDLIGHT_REALTIME {
  for (Voice& voice : voices_) {
    voice.fade_step = voice.fade / static_cast<double>(std::max<std::size_t>(frames, 1));
    voice.remaining = std::min(voice.remaining, frames);
  }
}

auto ClickSynth::next_sample(Voice& voice) SHEDLIGHT_REALTIME -> double {
  double sum = 0.0;
  for (Partial& partial : voice.partials) {
    sum += partial.sine * partial.level;
    const double cosine =
        (partial.cosine * partial.turn_cosine) - (partial.sine * partial.turn_sine);
    partial.sine = (partial.cosine * partial.turn_sine) + (partial.sine * partial.turn_cosine);
    partial.cosine = cosine;
    partial.level *= partial.decay;
  }
  if (voice.noise_level > 0.0) {
    sum += noise_.next() * voice.noise_level;
    voice.noise_level *= voice.noise_decay;
  }
  const double gain = voice.attack * voice.fade;
  voice.attack = std::min(1.0, voice.attack + voice.attack_step);
  voice.fade = std::max(0.0, voice.fade - voice.fade_step);
  return sum * gain;
}

void ClickSynth::render(std::span<float> output) SHEDLIGHT_REALTIME {
  for (Voice& voice : voices_) {
    const std::size_t begin = std::min(voice.delay, output.size());
    voice.delay -= begin;
    if (voice.remaining == 0) {
      continue;
    }
    const std::size_t count = std::min(output.size() - begin, voice.remaining);
    voice.remaining -= count;
    for (float& sample : output.subspan(begin, count)) {
      sample += static_cast<float>(next_sample(voice));
    }
  }
}

}  // namespace shedlight
