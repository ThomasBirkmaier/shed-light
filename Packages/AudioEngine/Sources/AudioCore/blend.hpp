/// @file
/// Keeps the level while one sound takes over from another.
#ifndef SHEDLIGHT_BLEND_HPP
#define SHEDLIGHT_BLEND_HPP

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>

#include "realtime.hpp"

namespace shedlight {

/// Corrects the sum of two sounds whose levels move in a straight line, one down and one up.
///
/// Where the sounds are alike, the sum is right as it is. Where they are unlike, their powers add
/// up instead of their levels, and the sum is up to 3 dB too quiet in the middle. A loop has
/// both: a steady tone goes on, a band does not. So this compares the sounds while they play.
/// Sounds of different levels count as unlike by as much as the levels differ.
class Blend {
 public:
  /// The two sides of a sound at one frame.
  using Frame = std::array<float, 2>;

  /// Begins to compare; the change lasts `frames`.
  void start(std::size_t frames) SHEDLIGHT_REALTIME {
    length_ = frames;
    left_ = frames;
    power_before_ = 0.0F;
    power_after_ = 0.0F;
    product_ = 0.0F;
    factor_ = 1.0F;
  }

  /// Leaves the sum as it is from now on.
  void stop() SHEDLIGHT_REALTIME {
    left_ = 0;
    factor_ = 1.0F;
  }

  /// The factor at the latest frame.
  [[nodiscard]] auto factor() const SHEDLIGHT_REALTIME -> float { return factor_; }

  /// Returns the factor for the sum at the next frame. `before` and `after` are the two sounds
  /// at full level.
  [[nodiscard]] auto next(const Frame& before, const Frame& after) SHEDLIGHT_REALTIME -> float {
    if (left_ == 0) {
      return 1.0F;
    }
    --left_;
    power_before_ += product_of(before, before);
    power_after_ += product_of(after, after);
    product_ += product_of(before, after);
    // Next to nothing on one side is unlike the other, whatever it holds. Else the factor would
    // jump as soon as that side begins to sound.
    const float power = 0.5F * (power_before_ + power_after_);
    const float likeness = power > 0.0F ? std::clamp(product_ / power, 0.0F, 1.0F) : 0.0F;
    const float falling = static_cast<float>(left_) / static_cast<float>(length_);
    // Falling and rising add up to 1. The power of the sum lacks this part.
    const float lost = 2.0F * falling * (1.0F - falling) * (1.0F - likeness);
    factor_ = 1.0F / std::sqrt(1.0F - lost);
    return factor_;
  }

 private:
  static auto product_of(const Frame& one, const Frame& other) SHEDLIGHT_REALTIME -> float {
    return (one[0] * other[0]) + (one[1] * other[1]);
  }

  std::size_t length_{1};
  std::size_t left_{0};
  float power_before_{0.0F};
  float power_after_{0.0F};
  float product_{0.0F};
  float factor_{1.0F};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_BLEND_HPP
