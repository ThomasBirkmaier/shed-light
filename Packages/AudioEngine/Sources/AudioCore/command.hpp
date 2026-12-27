/// @file
/// What control functions ask of the audio callback.
#ifndef SHEDLIGHT_COMMAND_HPP
#define SHEDLIGHT_COMMAND_HPP

#include <cstdint>
#include <variant>

#include "AudioCore.h"
#include "parts.hpp"

namespace shedlight {

/// Stop and take another song. The pointers of this and the following commands hand
/// their objects over to the audio callback, which gives them back when it is done.
struct LoadSong {
  /// The recording of the band, or a null pointer.
  const Recording* band;
  /// The recording of the drums, or a null pointer.
  const Recording* drums;
  /// The clicks.
  const ClickPart* clicks;
};
/// Fade out, stop and take other notes for the same recordings.
struct ReplaceSong {
  /// The sample of the recordings that sounds at position 0 of the song.
  std::int64_t offset;
  /// The clicks.
  const ClickPart* clicks;
};
/// What comes with another song.
using NewSong = std::variant<LoadSong, ReplaceSong>;
/// Take another click.
struct SetClicks {
  /// The clicks.
  const ClickPart* clicks;
};
/// Move the recordings against the song.
struct SetBandOffset {
  /// Their sample that sounds at position 0 of the song.
  std::int64_t frames;
};
/// Start a round now.
struct Play {
  /// The round.
  const RoundPlan* round;
};
/// Put another round in the place of the one that plays.
struct Move {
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
/// Set the levels of the parts.
struct SetLevels {
  /// The factor for the recording of the band.
  float band;
  /// The factor for the recording of the drums.
  float drums;
  /// The factor for all clicks.
  float click;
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
using Returned = std::variant<const Recording*, const ClickPart*, const RoundPlan*>;

/// Any command.
using Command = std::variant<Stop, LoadSong, ReplaceSong, SetClicks, SetBandOffset, Play, Move,
                             SetNextRound, SetRate, SetLevels, SetClickSound, TryClick>;

}  // namespace shedlight

#endif  // SHEDLIGHT_COMMAND_HPP
