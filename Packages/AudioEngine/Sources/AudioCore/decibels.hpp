/// @file
/// Converts between decibels and factors.
#ifndef SHEDLIGHT_DECIBELS_HPP
#define SHEDLIGHT_DECIBELS_HPP

#include <cmath>

namespace shedlight {

/// The step that decibels count.
constexpr double tenfold = 10.0;
/// Ten times the power is that many decibels more.
constexpr double decibels_per_tenfold_power = 10.0;
/// Ten times the level is that many decibels more, because it is a hundred times the power.
constexpr double decibels_per_tenfold_level = 20.0;

/// The factor of a power.
[[nodiscard]] inline auto power_of_decibels(double decibels) -> double {
  return std::pow(tenfold, decibels / decibels_per_tenfold_power);
}

/// The factor of a level.
[[nodiscard]] inline auto level_of_decibels(double decibels) -> double {
  return std::pow(tenfold, decibels / decibels_per_tenfold_level);
}

/// The decibels of a power above 0.
[[nodiscard]] inline auto decibels_of_power(double power) -> double {
  return decibels_per_tenfold_power * std::log10(power);
}

/// The decibels of a level above 0.
[[nodiscard]] inline auto decibels_of_level(double level) -> double {
  return decibels_per_tenfold_level * std::log10(level);
}

}  // namespace shedlight

#endif  // SHEDLIGHT_DECIBELS_HPP
