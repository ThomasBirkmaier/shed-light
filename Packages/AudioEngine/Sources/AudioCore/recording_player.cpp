#include "recording_player.hpp"

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <span>
#include <utility>

#include "parts.hpp"
#include "realtime.hpp"

namespace shedloop {

RecordingPlayer::RecordingPlayer(double sample_rate)
    : tracks_{Track{.voice = RecordingVoice{sample_rate}},
              Track{.voice = RecordingVoice{sample_rate}},
              Track{.voice = RecordingVoice{sample_rate}}} {}

void RecordingPlayer::take(const Recording* recording) SHEDLOOP_REALTIME {
  recording_ = recording;
  shift_ = 0;
  for (Track& track : tracks_) {
    track.voice.take(recording);
  }
}

auto RecordingPlayer::set_offset(std::int64_t offset) SHEDLOOP_REALTIME -> bool {
  if (recording_ == nullptr) {
    return false;
  }
  const std::int64_t shift = offset - recording_->offset();
  return std::exchange(shift_, shift) != shift;
}

auto RecordingPlayer::silent_track() SHEDLOOP_REALTIME -> std::size_t {
  std::size_t index = (current_ + 1) % track_count;
  while (index != current_ && !tracks_[index].level.is_silent()) {
    index = (index + 1) % track_count;
  }
  return index;
}

void RecordingPlayer::start(double position, double rate, std::size_t frames) SHEDLOOP_REALTIME {
  const std::size_t next = silent_track();
  tracks_[current_].level.move(0.0F, frames);
  current_ = next;
  tracks_[current_].voice.start(place_of(position) - (static_cast<double>(frames) * rate), rate);
  tracks_[current_].level.move(1.0F, frames);
  crossfade_frames_ = frames;
}

void RecordingPlayer::fade_out(std::size_t frames) SHEDLOOP_REALTIME {
  tracks_[current_].level.move(0.0F, frames);
}

void RecordingPlayer::change_rate(double position, double rate,
                                  std::size_t frames) SHEDLOOP_REALTIME {
  const RecordingVoice& voice = tracks_[current_].voice;
  if (tracks_[current_].voice.change_rate(place_of(position), rate)) {
    return;
  }
  // Within the crossfade, a stroke would sound softly in two places.
  const std::size_t shortest = frames / 8;
  const double free = voice.until_attack(place_of(position), rate) - static_cast<double>(shortest);
  const auto fade = static_cast<std::size_t>(
      std::clamp(free, static_cast<double>(shortest), static_cast<double>(frames)));
  start(position + (static_cast<double>(fade) * rate), rate, fade);
}

void RecordingPlayer::render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  std::ranges::fill(left, 0.0F);
  std::ranges::fill(right, 0.0F);
  const std::span<float> track_left = std::span{scratch_left_}.first(left.size());
  const std::span<float> track_right = std::span{scratch_right_}.first(left.size());
  for (Track& track : tracks_) {
    if (track.level.is_silent()) {
      continue;
    }
    track.voice.render(track_left, track_right);
    for (std::size_t index = 0; index < left.size(); ++index) {
      const float gain = track.level.next();
      left[index] += track_left[index] * gain;
      right[index] += track_right[index] * gain;
    }
  }
  crossfade_frames_ -= std::min(crossfade_frames_, left.size());
}

}  // namespace shedloop
