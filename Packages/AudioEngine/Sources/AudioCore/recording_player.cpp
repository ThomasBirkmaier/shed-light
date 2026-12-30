#include "recording_player.hpp"

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <span>
#include <utility>

#include "parts.hpp"
#include "realtime.hpp"

namespace shedlight {

RecordingPlayer::RecordingPlayer(double sample_rate)
    : tracks_{Track{.voice = RecordingVoice{sample_rate}},
              Track{.voice = RecordingVoice{sample_rate}},
              Track{.voice = RecordingVoice{sample_rate}}} {}

void RecordingPlayer::take(const Recording* recording) SHEDLIGHT_REALTIME {
  recording_ = recording;
  shift_ = 0;
  for (Track& track : tracks_) {
    track.voice.take(recording);
  }
}

auto RecordingPlayer::set_offset(std::int64_t offset) SHEDLIGHT_REALTIME -> bool {
  if (recording_ == nullptr) {
    return false;
  }
  const std::int64_t shift = offset - recording_->offset();
  return std::exchange(shift_, shift) != shift;
}

auto RecordingPlayer::silent_track() SHEDLIGHT_REALTIME -> std::size_t {
  std::size_t index = (current_ + 1) % track_count;
  while (index != current_ && !tracks_[index].level.is_silent()) {
    index = (index + 1) % track_count;
  }
  return index;
}

void RecordingPlayer::start(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME {
  begin(position, rate, frames, 0.0);
}

void RecordingPlayer::begin(double position, double rate, std::size_t frames,
                            double copied) SHEDLIGHT_REALTIME {
  const std::size_t next = silent_track();
  // The blend begins anew, so what sounds keeps the factor that it has reached. A jump of the
  // factor would be heard as a crackle.
  for (Track& track : tracks_) {
    track.level.scale(blend_.factor());
  }
  if (tracks_[current_].level.is_silent()) {
    blend_.stop();
  } else {
    blend_.start(frames);
  }
  tracks_[current_].level.move(0.0F, frames);
  previous_ = current_;
  current_ = next;
  tracks_[current_].voice.start(place_of(position) - (static_cast<double>(frames) * rate), rate,
                                copied);
  tracks_[current_].level.move(1.0F, frames);
  crossfade_frames_ = frames;
}

void RecordingPlayer::fade_out(std::size_t frames) SHEDLIGHT_REALTIME {
  tracks_[current_].level.move(0.0F, frames);
}

void RecordingPlayer::change_rate(double position, double rate,
                                  std::size_t frames) SHEDLIGHT_REALTIME {
  const RecordingVoice& voice = tracks_[current_].voice;
  if (tracks_[current_].voice.change_rate(place_of(position), rate)) {
    return;
  }
  // Within the crossfade, a stroke would sound softly in two places.
  const std::size_t shortest = frames / 8;
  const double free = voice.until_attack(place_of(position), rate) - static_cast<double>(shortest);
  const auto fade = static_cast<std::size_t>(
      std::clamp(free, static_cast<double>(shortest), static_cast<double>(frames)));
  begin(position + (static_cast<double>(fade) * rate), rate, fade,
        voice.is_exact() ? static_cast<double>(fade) : 0.0);
}

void RecordingPlayer::render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  std::ranges::fill(left, 0.0F);
  std::ranges::fill(right, 0.0F);
  for (Track& track : tracks_) {
    const std::span<float> track_left = std::span{track.left}.first(left.size());
    const std::span<float> track_right = std::span{track.right}.first(left.size());
    if (track.level.is_silent()) {
      std::ranges::fill(track_left, 0.0F);
      std::ranges::fill(track_right, 0.0F);
      continue;
    }
    track.voice.render(track_left, track_right);
    for (std::size_t index = 0; index < left.size(); ++index) {
      const float gain = track.level.next();
      left[index] += track_left[index] * gain;
      right[index] += track_right[index] * gain;
    }
  }
  const Track& before = tracks_[previous_];
  const Track& after = tracks_[current_];
  for (std::size_t index = 0; index < std::min(left.size(), crossfade_frames_); ++index) {
    const float factor = blend_.next({before.left[index], before.right[index]},
                                     {after.left[index], after.right[index]});
    left[index] *= factor;
    right[index] *= factor;
  }
  crossfade_frames_ -= std::min(crossfade_frames_, left.size());
}

}  // namespace shedlight
