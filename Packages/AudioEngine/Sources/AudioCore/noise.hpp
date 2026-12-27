/// @file
/// Random numbers for sounds.
#ifndef SHEDLIGHT_NOISE_HPP
#define SHEDLIGHT_NOISE_HPP

#include <cstdint>
#include <limits>

#include "realtime.hpp"

namespace shedlight {

/// White noise from Marsaglia's xorshift. The same seed gives the same sound, so a test
/// can compare whole renders.
class Noise {
 public:
  /// Starts from a seed other than 0, because 0 stays 0 for ever.
  explicit constexpr Noise(std::uint32_t seed) : state_{seed == 0 ? 1U : seed} {}

  /// The next value from -1 to 1.
  [[nodiscard]] constexpr auto next() SHEDLIGHT_REALTIME -> double {
    // NOLINTBEGIN(*-magic-numbers): the generator is these three shifts.
    state_ ^= state_ << 13U;
    state_ ^= state_ >> 17U;
    state_ ^= state_ << 5U;
    // NOLINTEND(*-magic-numbers)
    constexpr double range = std::numeric_limits<std::uint32_t>::max();
    return (2.0 * static_cast<double>(state_) / range) - 1.0;
  }

 private:
  std::uint32_t state_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_NOISE_HPP
