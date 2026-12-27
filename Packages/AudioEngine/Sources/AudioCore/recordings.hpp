/// @file
/// Plays the recordings of a song.
#ifndef SHEDLIGHT_RECORDINGS_HPP
#define SHEDLIGHT_RECORDINGS_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>

#include "parts.hpp"
#include "ramp.hpp"
#include "realtime.hpp"
#include "recording_player.hpp"

namespace shedlight {

/// Plays the recording of the band and that of the drums. Both always get the same orders in
/// the same frame, so they stay together at each rate and in each pass of a loop. Each keeps
/// its own attacks sharp.
class Recordings {
 public:
  /// Reserves all memory. Both recordings play at `level`.
  Recordings(double sample_rate, float level);

  /// Takes other recordings, while nothing plays. A null pointer stands for none.
  void take(const Recording* band, const Recording* drums) SHEDLIGHT_REALTIME;

  /// Moves both recordings against the song: their sample `offset` then sounds at position 0.
  /// What plays stays as it is until the next start. Returns whether that is a change.
  [[nodiscard]] auto set_offset(std::int64_t offset) SHEDLIGHT_REALTIME -> bool;

  /// Heads for other levels and reaches them after `frames`.
  void set_levels(float band, float drums, std::size_t frames) SHEDLIGHT_REALTIME;

  /// Moves to another place in `frames` frames: the recordings then stand at `position`, at
  /// full level, so that a stroke right there keeps its attack.
  void start(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME;

  /// Fades to silence within `frames`.
  void fade_out(std::size_t frames) SHEDLIGHT_REALTIME;

  /// Goes on at the same place with another rate, if need be with a crossfade of `frames`.
  void change_rate(double position, double rate, std::size_t frames) SHEDLIGHT_REALTIME;

  /// Whether two places sound at once.
  [[nodiscard]] auto is_crossfading() const SHEDLIGHT_REALTIME -> bool;

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

 private:
  /// One recording with its level.
  struct Track {
    RecordingPlayer player;
    Ramp level;
  };

  static constexpr std::size_t max_block = 256;

  Track band_;
  Track drums_;
  std::array<float, max_block> scratch_left_{};
  std::array<float, max_block> scratch_right_{};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_RECORDINGS_HPP
