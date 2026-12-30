/// @file
/// Decides which place of the recording sounds at which moment.
#ifndef SHEDLIGHT_ATTACK_MAP_HPP
#define SHEDLIGHT_ATTACK_MAP_HPP

#include <cstddef>
#include <optional>
#include <span>

#include "realtime.hpp"

namespace shedlight {

/// Lets every attack of the recording sound at its own speed, because the ear knows a drum
/// by its first milliseconds. The time that this takes is made up for until the next attack,
/// so that each attack is still in time. At a slow rate it is made up for soon after the attack
/// where there is room. The next attack can be many seconds away, because in dense music few
/// sounds stand out. Until there, all that sounds would be ahead of the drums and the click.
///
/// `even` is the place in the song that the clock names, in frames at rate 1.
class AttackMap {
 public:
  /// A place in the recording.
  struct Place {
    /// Where in the song.
    double position;
    /// How fast the recording moves there; 1 is its own speed.
    double speed;
  };

  /// Builds a map without attacks.
  explicit AttackMap(double sample_rate);

  /// Takes the attacks in the order of their places in the song.
  void take(std::span<const double> attacks) SHEDLIGHT_REALTIME { attacks_ = attacks; }

  /// The attacks.
  [[nodiscard]] auto attacks() const SHEDLIGHT_REALTIME -> std::span<const double> {
    return attacks_;
  }

  /// The place that sounds when the clock says `even`.
  ///
  /// `anchor` is where the layer that asks has begun. Only after an attack that it began with is
  /// the time made up for soon. A layer that begins between two attacks has just come from an
  /// exact copy, and to fall back right then would make the start of a pass louder.
  [[nodiscard]] auto place(double even, double rate, double anchor) const SHEDLIGHT_REALTIME
      -> Place;

  /// How many frames before an attack the recording takes up its own speed.
  [[nodiscard]] auto lead(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double;

  /// How many frames after an attack the recording keeps its own speed.
  [[nodiscard]] auto hold(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double;

  /// The number of the first attack from a place in the song on.
  [[nodiscard]] auto first_from(double position) const SHEDLIGHT_REALTIME -> std::size_t;

 private:
  /// The frames that pass between an attack and the one before it.
  [[nodiscard]] auto gap_before(std::size_t attack, double rate) const SHEDLIGHT_REALTIME -> double;

  std::span<const double> attacks_;
  double longest_gap_;
  double longest_lead_;
  double longest_hold_;
  double catch_up_;
  double shortest_catch_up_gap_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_ATTACK_MAP_HPP
