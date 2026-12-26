/// @file
/// What control functions ask of the audio callback.
#ifndef SHEDLOOP_COMMAND_HPP
#define SHEDLOOP_COMMAND_HPP

#include <cstdint>
#include <variant>

#include "AudioCore.h"
#include "parts.hpp"

namespace shedloop {

/// Stop and take another song. The pointers of this and the following commands hand
/// their objects over to the audio callback, which gives them back when it is done.
struct LoadSong {
  /// The recording.
  const Band* band;
  /// The strokes.
  const DrumPart* drums;
  /// The clicks.
  const ClickPart* clicks;
};
/// Take another drum part.
struct SetDrums {
  /// The strokes.
  const DrumPart* drums;
};
/// Take another click.
struct SetClicks {
  /// The clicks.
  const ClickPart* clicks;
};
/// Move the recording against the song.
struct SetBandOffset {
  /// The sample that sounds at position 0 of the song.
  std::int64_t frames;
};
/// Start a round now.
struct Play {
  /// The round.
  const RoundPlan* round;
};
/// Set the round that follows, or none.
struct SetNextRound {
  /// The round, or a null pointer.
  const RoundPlan* round;
};
/// Fade out and stop.
struct Stop {};
/// Change the rate of the round that plays.
struct SetRate {
  /// The new rate.
  double rate;
};
/// Turn the drum part of the round that plays on or off.
struct SetPlaysDrums {
  /// Whether it sounds.
  bool plays_drums;
};
/// Set the levels of the parts.
struct SetLevels {
  /// The new levels.
  sl_levels levels;
};
/// Set how a kind of click sounds.
struct SetClickSound {
  /// The kind.
  sl_click_kind kind;
  /// How it sounds.
  sl_click_sound sound;
};
/// Play one click now.
struct TryClick {
  /// The kind.
  sl_click_kind kind;
};

/// An object that the audio callback no longer uses. It goes back to the control functions,
/// because releasing memory can wait for a lock of the allocator.
using Returned = std::variant<const Band*, const DrumPart*, const ClickPart*, const RoundPlan*>;

/// Any command.
using Command = std::variant<Stop, LoadSong, SetDrums, SetClicks, SetBandOffset, Play, SetNextRound,
                             SetRate, SetPlaysDrums, SetLevels, SetClickSound, TryClick>;

}  // namespace shedloop

#endif  // SHEDLOOP_COMMAND_HPP
