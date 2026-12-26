/// @file
/// Finds where something is hit or plucked in a recording.
#ifndef SHEDLOOP_ATTACK_FINDER_HPP
#define SHEDLOOP_ATTACK_FINDER_HPP

#include <span>
#include <vector>

namespace shedloop {

/// Finds the attacks in a recording, in their order. Places are frames of the recording.
///
/// `hints` are places where an attack is likely, such as the hits of the drum part. They
/// find what other sounds cover, and they do no harm where the recording has no attack.
[[nodiscard]] auto find_attacks(std::span<const float> left, std::span<const float> right,
                                double sample_rate, std::span<const double> hints)
    -> std::vector<double>;

}  // namespace shedloop

#endif  // SHEDLOOP_ATTACK_FINDER_HPP
