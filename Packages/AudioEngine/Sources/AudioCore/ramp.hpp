/// @file
/// A level that moves to its target without a jump.
#ifndef SHEDLOOP_RAMP_HPP
#define SHEDLOOP_RAMP_HPP

#include <algorithm>
#include <cstddef>

#include "realtime.hpp"

namespace shedloop {

/// Moves in a straight line, because a jump of a level is heard as a crackle.
class Ramp {
 public:
  /// Starts at rest.
  explicit Ramp(float value) : value_{value}, target_{value} {}

  /// Heads for `target` and reaches it after `frames`.
  void move(float target, std::size_t frames) SHEDLOOP_REALTIME {
    target_ = target;
    step_ = (target - value_) / static_cast<float>(std::max<std::size_t>(frames, 1));
    remaining_ = std::max<std::size_t>(frames, 1);
  }

  /// Multiplies the value and the way that is left by `factor`.
  void scale(float factor) SHEDLOOP_REALTIME {
    value_ *= factor;
    target_ *= factor;
    step_ *= factor;
  }

  /// Returns the value for a frame and moves on by one frame.
  [[nodiscard]] auto next() SHEDLOOP_REALTIME -> float {
    if (remaining_ == 0) {
      return target_;
    }
    value_ += step_;
    --remaining_;
    if (remaining_ == 0) {
      value_ = target_;
    }
    return value_;
  }

  /// Whether the value rests at 0. A level is never below 0.
  [[nodiscard]] auto is_silent() const SHEDLOOP_REALTIME -> bool {
    return remaining_ == 0 && target_ <= 0.0F;
  }

 private:
  float value_;
  float target_;
  float step_{0.0F};
  std::size_t remaining_{0};
};

}  // namespace shedloop

#endif  // SHEDLOOP_RAMP_HPP
