/// @file
/// Finds the gain that makes a song as loud as every other one.
#ifndef SHEDLIGHT_LEVELING_HPP
#define SHEDLIGHT_LEVELING_HPP

#include "parts.hpp"

namespace shedlight {

/// The most that the recordings of a song can get louder or quieter, in decibels.
constexpr double max_gain = 24.0;

/// Suggests the gain in decibels that brings a song to the common loudness. The song is the sum
/// of both recordings, which start together. The peaks of the sum limit how much louder it gets.
[[nodiscard]] auto suggest_gain(const Sides& band, const Sides& drums, double sample_rate)
    -> double;

}  // namespace shedlight

#endif  // SHEDLIGHT_LEVELING_HPP
