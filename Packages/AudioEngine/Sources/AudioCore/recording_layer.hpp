/// @file
/// Stretches the recording from one attack on.
#ifndef SHEDLIGHT_RECORDING_LAYER_HPP
#define SHEDLIGHT_RECORDING_LAYER_HPP

#include <cstddef>
#include <optional>
#include <span>
#include <vector>

#include "attack_map.hpp"
#include "parts.hpp"
#include "realtime.hpp"
#include "stretcher.hpp"

namespace shedlight {

/// One of the stretchers that take turns. Each begins afresh right before an attack,
/// because only a fresh stretcher repeats the recording exactly.
class RecordingLayer {
 public:
  /// What the clock says.
  struct Clock {
    /// The place in the song at the next frame.
    double even;
    /// How fast it moves.
    double rate;
    /// The number of the next frame.
    double frame;
  };

  /// The place that a fresh layer holds on to.
  struct Anchor {
    /// Where in the song.
    double position;
    /// The frame in which it sounds.
    double frame;
    /// How many frames after it the recording keeps its own speed.
    double hold;
  };

  /// Reserves all memory.
  explicit RecordingLayer(double sample_rate);

  /// The frames that pass before the first block of a fresh layer is in its middle.
  [[nodiscard]] auto latency() const SHEDLIGHT_REALTIME -> double {
    return static_cast<double>(stretcher_.latency());
  }

  /// The frames from one block to the next.
  [[nodiscard]] auto interval() const SHEDLIGHT_REALTIME -> double {
    return static_cast<double>(stretcher_.interval());
  }

  /// Forgets everything and holds on to a place.
  void begin(const Anchor& anchor) SHEDLIGHT_REALTIME;

  /// The place that the layer holds on to.
  [[nodiscard]] auto anchor() const SHEDLIGHT_REALTIME -> const Anchor& { return anchor_; }

  /// Names the attack at which the next layer takes over. This one must not let it be
  /// heard early, so it never looks at it.
  void end_at(const AttackMap& map, std::optional<std::size_t> attack,
              double rate) SHEDLIGHT_REALTIME;

  /// The attack at which the next layer takes over.
  [[nodiscard]] auto last_attack() const SHEDLIGHT_REALTIME -> std::optional<std::size_t> {
    return last_attack_;
  }

  /// Writes the next frames.
  void render(const Recording& recording, const AttackMap& map, const Clock& clock,
              std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

 private:
  void place_block(const Recording& recording, const AttackMap& map,
                   const Clock& clock) SHEDLIGHT_REALTIME;
  /// How far from its middle a block still lets a sound be heard, in frames.
  [[nodiscard]] auto reach() const SHEDLIGHT_REALTIME -> double {
    return static_cast<double>(stretcher_.length() - stretcher_.interval()) / 2.0;
  }
  /// The speed with which an attack within the block falls on its frame.
  [[nodiscard]] auto speed_around(const AttackMap& map, const Clock& middle,
                                  const AttackMap::Place& place) const SHEDLIGHT_REALTIME -> double;
  /// Turns the recording around at the end, so that something goes on there.
  void mirror(double first) SHEDLIGHT_REALTIME;

  Stretcher stretcher_;
  std::vector<float> left_;
  std::vector<float> right_;
  Anchor anchor_{.position = 0.0, .frame = 0.0, .hold = 0.0};
  std::optional<std::size_t> last_attack_;
  double end_{0.0};
  /// Where the sound that is turned around at the end turns again.
  double turn_{0.0};
  std::size_t until_block_{0};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_RECORDING_LAYER_HPP
