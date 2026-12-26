/// @file
/// Plays the recording of the band.
#ifndef SHEDLOOP_BAND_PLAYER_HPP
#define SHEDLOOP_BAND_PLAYER_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>

#include "band_voice.hpp"
#include "parts.hpp"
#include "ramp.hpp"
#include "realtime.hpp"

namespace shedloop {

/// Plays the recording and joins two places in it with a short crossfade.
class BandPlayer {
 public:
  /// Reserves all memory.
  explicit BandPlayer(double sample_rate);

  /// Takes another recording or none, while the band is silent. It stands at its own offset.
  void take_band(const Band* band) SHEDLOOP_REALTIME;

  /// Moves the recording against the song: sample `offset` then sounds at position 0. What
  /// plays stays as it is until the next start. Returns whether that is a change.
  [[nodiscard]] auto set_offset(std::int64_t offset) SHEDLOOP_REALTIME -> bool;

  /// Moves to another place in `frames` frames: the recording then stands at `position`,
  /// at full level, so that a stroke right there keeps its attack.
  void start(double position, double rate, std::size_t frames) SHEDLOOP_REALTIME;

  /// Fades to silence within `frames`.
  void fade_out(std::size_t frames) SHEDLOOP_REALTIME;

  /// Goes on at the same place with another rate, if need be with a crossfade of `frames`.
  void change_rate(double position, double rate, std::size_t frames) SHEDLOOP_REALTIME;

  /// Whether two places sound at once.
  [[nodiscard]] auto is_crossfading() const SHEDLOOP_REALTIME -> bool {
    return crossfade_frames_ > 0;
  }

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;

 private:
  /// One place in the recording.
  struct Track {
    BandVoice voice;
    Ramp level{0.0F};
  };

  /// A change of the rate can still fade when the next jump begins.
  static constexpr std::size_t track_count = 3;
  static constexpr std::size_t max_block = 256;

  [[nodiscard]] auto silent_track() SHEDLOOP_REALTIME -> std::size_t;
  /// The place in the recording that sounds at a position in the song.
  [[nodiscard]] auto place_of(double position) const SHEDLOOP_REALTIME -> double {
    return position + static_cast<double>(shift_);
  }

  std::array<Track, track_count> tracks_;
  const Band* band_{nullptr};
  /// How far the recording was moved since it was loaded. It counts its places from the
  /// offset it had then.
  std::int64_t shift_{0};
  std::size_t current_{0};
  std::size_t crossfade_frames_{0};
  std::array<float, max_block> scratch_left_{};
  std::array<float, max_block> scratch_right_{};
};

}  // namespace shedloop

#endif  // SHEDLOOP_BAND_PLAYER_HPP
