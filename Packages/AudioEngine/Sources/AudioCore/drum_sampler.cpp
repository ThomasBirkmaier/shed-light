#include "drum_sampler.hpp"

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <span>

#include "AudioCore.h"
#include "drum_kit.hpp"
#include "realtime.hpp"

namespace shedloop {

namespace {

/// How long the cymbals of a hi-hat take to close.
constexpr double choke_seconds = 0.012;

}  // namespace

DrumSampler::DrumSampler(const DrumKit& kit, double sample_rate)
    : kit_{&kit}, choke_frames_{static_cast<std::size_t>(choke_seconds * sample_rate)} {}

auto DrumSampler::free_voice() SHEDLOOP_REALTIME -> Voice& {
  Voice* best = &voices_.front();
  for (Voice& voice : voices_) {
    if (voice.sound.samples.size() < best->sound.samples.size()) {
      best = &voice;
    }
  }
  return *best;
}

void DrumSampler::trigger(sl_drum drum, std::uint8_t velocity,
                          std::size_t delay) SHEDLOOP_REALTIME {
  const bool is_hat =
      drum == SL_DRUM_HAT_CLOSED || drum == SL_DRUM_HAT_PEDAL || drum == SL_DRUM_HAT_OPEN;
  if (is_hat) {
    for (Voice& voice : voices_) {
      if (voice.drum == SL_DRUM_HAT_OPEN && voice.fade_step <= 0.0F) {
        voice.fade_delay = delay;
        voice.fade_step = 1.0F / static_cast<float>(choke_frames_);
      }
    }
  }
  std::size_t& count = stroke_counts_[static_cast<std::size_t>(drum)];
  free_voice() = {.sound = kit_->sound(drum, velocity, count),
                  .drum = drum,
                  .delay = delay,
                  .fade_delay = 0,
                  .fade = 1.0F,
                  .fade_step = 0.0F};
  ++count;
}

void DrumSampler::fade_out(std::size_t frames) SHEDLOOP_REALTIME {
  for (Voice& voice : voices_) {
    voice.fade_delay = 0;
    voice.fade_step = voice.fade / static_cast<float>(std::max<std::size_t>(frames, 1));
  }
}

void DrumSampler::render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  for (Voice& voice : voices_) {
    if (!voice.sound.samples.empty()) {
      render_voice(voice, left, right);
    }
  }
}

void DrumSampler::render_voice(Voice& voice, std::span<float> left,
                               std::span<float> right) SHEDLOOP_REALTIME {
  const std::size_t begin = std::min(voice.delay, left.size());
  voice.delay -= begin;
  const std::size_t count = std::min(left.size() - begin, voice.sound.samples.size());
  // The fade counts from the start of the block, the samples from the start of the voice.
  voice.fade_delay -= std::min(voice.fade_delay, begin);
  for (std::size_t index = 0; index < count; ++index) {
    if (voice.fade_step > 0.0F) {
      if (voice.fade_delay > 0) {
        --voice.fade_delay;
      } else {
        voice.fade = std::max(0.0F, voice.fade - voice.fade_step);
      }
    }
    const float sample = voice.sound.samples[index] * voice.fade;
    left[begin + index] += sample * voice.sound.left;
    right[begin + index] += sample * voice.sound.right;
  }
  voice.sound.samples =
      voice.fade > 0.0F ? voice.sound.samples.subspan(count) : std::span<const float>{};
}

}  // namespace shedloop
