#include "limiter.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <span>

#include "realtime.hpp"

namespace shedlight {

namespace {

constexpr double window_seconds = 0.0015;
constexpr double release_seconds = 0.08;
/// Above this gain, the rest of the way to 1 is inaudible.
constexpr float almost_unity = 0.9999F;

}  // namespace

Limiter::Limiter(double sample_rate)
    : window_{static_cast<std::size_t>(std::ceil(window_seconds * sample_rate))},
      release_{static_cast<float>(1.0 - std::exp(-1.0 / (release_seconds * sample_rate)))},
      left_(window_, 0.0F),
      right_(window_, 0.0F),
      candidates_(window_ + 1),
      held_gains_(window_, 1.0F),
      held_sum_{static_cast<double>(window_)},
      frames_at_unity_{window_} {}

auto Limiter::smallest_in_window(float gain) SHEDLIGHT_REALTIME -> float {
  const std::size_t capacity = candidates_.size();
  while (candidates_end_ > candidates_begin_ &&
         candidates_[(candidates_end_ - 1) % capacity].gain >= gain) {
    --candidates_end_;
  }
  candidates_[candidates_end_ % capacity] = {.frame = frame_, .gain = gain};
  ++candidates_end_;
  while (candidates_[candidates_begin_ % capacity].frame + window_ <= frame_) {
    ++candidates_begin_;
  }
  return candidates_[candidates_begin_ % capacity].gain;
}

auto Limiter::smooth(float gain) SHEDLIGHT_REALTIME -> float {
  const float recovered = held_gain_ + ((1.0F - held_gain_) * release_);
  held_gain_ = std::min(gain, recovered > almost_unity ? 1.0F : recovered);
  float& oldest = held_gains_[frame_ % window_];
  held_sum_ += static_cast<double>(held_gain_) - static_cast<double>(oldest);
  oldest = held_gain_;
  frames_at_unity_ = held_gain_ < 1.0F ? 0 : frames_at_unity_ + 1;
  if (frames_at_unity_ >= window_) {
    // Clears what rounding left in the sum, so that quiet samples stay unchanged.
    held_sum_ = static_cast<double>(window_);
  }
  return static_cast<float>(held_sum_ / static_cast<double>(window_));
}

void Limiter::process(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  for (std::size_t index = 0; index < left.size(); ++index) {
    const float peak = std::max(std::abs(left[index]), std::abs(right[index]));
    const float needed = peak > ceiling ? ceiling / peak : 1.0F;
    const float gain = smooth(smallest_in_window(needed));
    left_[frame_ % window_] = left[index];
    right_[frame_ % window_] = right[index];
    // The next place in the ring holds the oldest sample.
    const std::size_t oldest = (frame_ + 1) % window_;
    left[index] = left_[oldest] * gain;
    right[index] = right_[oldest] * gain;
    ++frame_;
  }
}

}  // namespace shedlight
