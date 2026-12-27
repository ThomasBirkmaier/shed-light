#include "recordings.hpp"

#include <cstddef>
#include <cstdint>
#include <span>

#include "parts.hpp"
#include "ramp.hpp"
#include "realtime.hpp"
#include "recording_player.hpp"

namespace shedlight {

Recordings::Recordings(double sample_rate, float level)
    : band_{.player = RecordingPlayer{sample_rate}, .level = Ramp{level}},
      drums_{.player = RecordingPlayer{sample_rate}, .level = Ramp{level}} {}

void Recordings::take(const Recording* band, const Recording* drums) SHEDLIGHT_REALTIME {
  band_.player.take(band);
  drums_.player.take(drums);
}

auto Recordings::set_offset(std::int64_t offset) SHEDLIGHT_REALTIME -> bool {
  const bool moves_band = band_.player.set_offset(offset);
  const bool moves_drums = drums_.player.set_offset(offset);
  return moves_band || moves_drums;
}

void Recordings::set_levels(float band, float drums, std::size_t frames) SHEDLIGHT_REALTIME {
  band_.level.move(band, frames);
  drums_.level.move(drums, frames);
}

void Recordings::start(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME {
  band_.player.start(position, rate, frames);
  drums_.player.start(position, rate, frames);
}

void Recordings::fade_out(std::size_t frames) SHEDLIGHT_REALTIME {
  band_.player.fade_out(frames);
  drums_.player.fade_out(frames);
}

void Recordings::change_rate(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME {
  band_.player.change_rate(position, rate, frames);
  drums_.player.change_rate(position, rate, frames);
}

auto Recordings::is_crossfading() const SHEDLIGHT_REALTIME -> bool {
  return band_.player.is_crossfading() || drums_.player.is_crossfading();
}

void Recordings::render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  const std::span<float> drums_left = std::span{scratch_left_}.first(left.size());
  const std::span<float> drums_right = std::span{scratch_right_}.first(right.size());
  band_.player.render(left, right);
  drums_.player.render(drums_left, drums_right);
  for (std::size_t index = 0; index < left.size(); ++index) {
    const float band = band_.level.next();
    const float drums = drums_.level.next();
    left[index] = (left[index] * band) + (drums_left[index] * drums);
    right[index] = (right[index] * band) + (drums_right[index] * drums);
  }
}

}  // namespace shedlight
