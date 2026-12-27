/// @file
/// Finds where something is hit or plucked in a recording.
#ifndef SHEDLIGHT_ATTACK_FINDER_HPP
#define SHEDLIGHT_ATTACK_FINDER_HPP

#include <span>
#include <vector>

namespace shedlight {

/// Finds the attacks in a recording, in their order. Places are frames of the recording.
///
/// `hints` are places where an attack is likely, such as the hits of the drum part. They
/// find what other sounds cover. One without new sound in the recording is dropped.
[[nodiscard]] auto find_attacks(std::span<const float> left, std::span<const float> right,
                                double sample_rate, std::span<const double> hints)
    -> std::vector<double>;

}  // namespace shedlight

#endif  // SHEDLIGHT_ATTACK_FINDER_HPP
