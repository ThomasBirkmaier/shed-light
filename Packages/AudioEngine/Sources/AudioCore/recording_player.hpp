/// @file
/// Plays one recording of a song.
#ifndef SHEDLIGHT_RECORDING_PLAYER_HPP
#define SHEDLIGHT_RECORDING_PLAYER_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>

#include "blend.hpp"
#include "parts.hpp"
#include "ramp.hpp"
#include "realtime.hpp"
#include "recording_voice.hpp"

namespace shedlight {

/// Plays a recording and joins two places in it with a short crossfade that keeps the level.
class RecordingPlayer {
 public:
  /// Reserves all memory.
  explicit RecordingPlayer(double sample_rate);

  /// Takes another recording or none, while nothing plays. It stands at its own offset.
  void take(const Recording* recording) SHEDLIGHT_REALTIME;

  /// Moves the recording against the song: sample `offset` then sounds at position 0. What
  /// plays stays as it is until the next start. Returns whether that is a change.
  [[nodiscard]] auto set_offset(std::int64_t offset) SHEDLIGHT_REALTIME -> bool;

  /// Moves to another place in `frames` frames: the recording then stands at `position`,
  /// at full level, so that a stroke right there keeps its attack.
  void start(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME;

  /// Fades to silence within `frames`.
  void fade_out(std::size_t frames) SHEDLIGHT_REALTIME;

  /// Goes on at the same place with another rate, if need be with a crossfade of `frames`.
  void change_rate(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME;

  /// Whether two places sound at once.
  [[nodiscard]] auto is_crossfading() const SHEDLIGHT_REALTIME -> bool {
    return crossfade_frames_ > 0;
  }

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

 private:
  static constexpr std::size_t max_block = 256;

  /// One place in the recording.
  struct Track {
    RecordingVoice voice;
    Ramp level{0.0F};
    std::array<float, max_block> left{};
    std::array<float, max_block> right{};
  };

  /// A change of the rate can still fade when the next jump begins.
  static constexpr std::size_t track_count = 3;

  /// Moves to another place. Where it is the place that sounds already, as an exact copy, the
  /// sound goes on as one for `copied` frames.
  void begin(double position, double rate, std::size_t frames, double copied) SHEDLIGHT_REALTIME;
  [[nodiscard]] auto silent_track() SHEDLIGHT_REALTIME -> std::size_t;
  /// The place in the recording that sounds at a position in the song.
  [[nodiscard]] auto place_of(double position) const SHEDLIGHT_REALTIME -> double {
    return position + static_cast<double>(shift_);
  }

  std::array<Track, track_count> tracks_;
  const Recording* recording_{nullptr};
  /// How far the recording was moved since it was loaded. It counts its places from the
  /// offset it had then.
  std::int64_t shift_{0};
  std::size_t current_{0};
  /// The place that the current one takes over from.
  std::size_t previous_{0};
  Blend blend_;
  std::size_t crossfade_frames_{0};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_RECORDING_PLAYER_HPP
