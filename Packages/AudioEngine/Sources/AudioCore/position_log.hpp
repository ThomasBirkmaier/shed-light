/// @file
/// What played when, for the display.
#ifndef SHEDLIGHT_POSITION_LOG_HPP
#define SHEDLIGHT_POSITION_LOG_HPP

#include <cstddef>
#include <cstdint>

#include "AudioCore.h"
#include "realtime.hpp"
#include "seqlock_ring.hpp"

namespace shedlight {

/// From an output frame on, the song moves in a straight line. The audio callback adds
/// an anchor whenever that changes, so a display can look up any frame it now hears.
struct Anchor {
  /// The output frame from which the anchor holds.
  std::uint64_t frame{0};
  /// Where the song stands at that frame, in frames at rate 1. During a count-in it runs
  /// from below 0 up to 0.
  double position{0.0};
  /// Where the stretch ends.
  double end{0.0};
  /// By how much the position grows per output frame; 0 while nothing plays.
  double rate{0.0};
  /// Where the round starts after a count-in.
  double entry{0.0};
  /// The length of a beat of the count-in, in frames at rate 1.
  double beat_length{1.0};
  /// The identifier of the round.
  std::uint64_t round_identifier{0};
  /// The number of starts of rounds so far.
  std::uint64_t round_count{0};
  /// The number of songs loaded so far.
  std::uint64_t song_count{0};
  /// The range of the round.
  std::uint32_t range_index{0};
  /// The number of beats of the count-in.
  std::uint32_t count_in_beats{0};
  /// What the engine does; a sl_state as a whole word.
  std::uint64_t state{SL_STATE_STOPPED};
};

/// The history of the anchors.
class PositionLog {
 public:
  /// Adds an anchor; for the audio callback.
  void write(const Anchor& anchor) SHEDLIGHT_REALTIME { ring_.write(anchor); }

  /// The anchor that holds at an output frame, or the oldest one kept; for any thread but
  /// the audio callback.
  [[nodiscard]] auto find(double frame) const noexcept -> Anchor;

 private:
  /// Two seconds of a tempo that changes 120 times a second, and as much again.
  static constexpr std::size_t capacity = 512;

  SeqlockRing<Anchor, capacity> ring_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_POSITION_LOG_HPP
