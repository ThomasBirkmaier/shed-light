/// @file
/// Plays the engine through its C interface, as the app does, and looks at the sound.
#ifndef SHEDLIGHT_STUDIO_HPP
#define SHEDLIGHT_STUDIO_HPP

#include <cstddef>
#include <cstdint>
#include <memory>
#include <span>
#include <string>
#include <vector>

#include "AudioCore.h"

namespace studio {

/// Frames per second in all tests that name no other rate.
constexpr double sample_rate = 48'000.0;
/// Ticks of a quarter note in all tests.
constexpr std::int32_t quarter = 480;
/// Frames of a quarter note at 120 beats per minute.
constexpr std::int64_t quarter_frames = 24'000;

/// 0.1 ms: how far a sound may start from its place.
constexpr std::int64_t tolerance = 4;
/// The time that a request may take to become audible: 0.02 s.
constexpr std::int64_t reaction = 960;
/// The time after which a stop or another level is complete: 0.025 s.
constexpr std::int64_t completion = 1200;
/// The pitches of the clicks in all tests, far enough apart to tell them from each other.
constexpr double first_hertz = 2000.0;
/// The pitch of other beats.
constexpr double other_hertz = 1000.0;
/// The pitch of clicks between beats.
constexpr double between_hertz = 500.0;

/// The lists of a song, which sl_song only points to.
struct Song {
  /// 120 beats per minute.
  std::vector<sl_tempo_change> tempo_changes{{.tick = 0, .microseconds_per_quarter = 500'000}};
  /// Four quarters.
  std::vector<sl_meter> meters{{.tick = 0, .numerator = 4, .denominator = 4}};
  /// No cues.
  std::vector<sl_tick_range> cues{};
  /// No click between the beats.
  sl_between between{SL_BETWEEN_OFF};
  /// No strokes.
  std::vector<std::int64_t> strokes{};
  /// No band.
  std::vector<float> band_left{};
  /// No band.
  std::vector<float> band_right{};
  /// No drums.
  std::vector<float> drums_left{};
  /// No drums.
  std::vector<float> drums_right{};
  /// The recordings start at tick 0.
  double band_offset_seconds{0.0};
  /// Sixteen bars.
  std::int64_t end_tick{std::int64_t{64} * quarter};

  /// The song for the C interface; it holds as long as this object does not change.
  [[nodiscard]] auto view() const -> sl_song;
  /// The click for the C interface.
  [[nodiscard]] auto click() const -> sl_click_track;
};

/// The ranges of a round, which sl_round only points to.
struct Round {
  /// The ranges.
  std::vector<sl_tick_range> ranges;
  /// The original tempo.
  double rate{1.0};
  /// No count-in.
  std::uint32_t count_in_beats{0};
  /// Once.
  bool repeats{false};
  /// A number to know the round by.
  std::uint64_t identifier{1};

  /// The round for the C interface; it holds as long as this object does not change.
  [[nodiscard]] auto view() const -> sl_round;
};

/// What came out of the engine.
struct Sound {
  /// The left side.
  std::vector<float> left;
  /// The right side.
  std::vector<float> right;
};

/// An engine and everything it has played.
class Studio {
 public:
  /// Builds an engine whose click alone is audible, with the pitches above.
  explicit Studio(double frames_per_second = sample_rate);

  /// The engine for calls of the C interface.
  [[nodiscard]] auto engine() const -> sl_engine* { return engine_.get(); }

  /// Loads a song.
  void load(const Song& song) const;
  /// Takes other notes for the recordings of the loaded song.
  void replace(const Song& song) const;
  /// Starts a round at the start of its first range.
  void play(const Round& round) const;
  /// Starts a round at a tick.
  void play(const Round& round, std::int64_t start_tick) const;
  /// Sets how a kind of click sounds.
  void set_click(sl_click_kind kind, const sl_click_sound& sound) const;
  /// Sets the levels and how many decibels louder the recordings play.
  void set_levels(double band, double drums, double click, double song_gain = 0.0) const;
  /// Puts a round in the place of the one that plays.
  void move(const Round& round) const;
  /// Follows with a round.
  void set_next(const Round& round) const;
  /// Changes the rate.
  void set_rate(double rate) const;
  /// Moves the recordings against the song.
  void set_band_offset(double seconds) const;
  /// Stops.
  void stop() const;
  /// Plays on for some frames, in blocks of the size set last.
  void render(std::int64_t frames);

  /// Everything played so far.
  [[nodiscard]] auto sound() const -> const Sound& { return sound_; }
  /// The frames played so far.
  [[nodiscard]] auto frame() const -> std::int64_t {
    return static_cast<std::int64_t>(sound_.left.size());
  }
  /// The sample rate of this engine.
  [[nodiscard]] auto frames_per_second() const -> double { return frames_per_second_; }
  /// What sounds at a frame.
  [[nodiscard]] auto position(std::int64_t frame) const -> sl_position;

  /// Sets the number of frames per block.
  void set_block_size(std::size_t block_size) { block_size_ = block_size; }
  /// The number of frames per block.
  [[nodiscard]] auto block_size() const -> std::int64_t {
    return static_cast<std::int64_t>(block_size_);
  }

 private:
  struct Release {
    void operator()(sl_engine* engine) const { sl_engine_destroy(engine); }
  };

  double frames_per_second_;
  std::unique_ptr<sl_engine, Release> engine_;
  Sound sound_;
  /// Odd, so that no event falls on the edge of a block by chance.
  std::size_t block_size_{241};
};

/// A sound that starts after silence.
struct Onset {
  /// The frame at which it starts.
  std::int64_t frame;
  /// Its largest sample before the next silence.
  float peak;
  /// Its pitch, from the crossings of zero.
  double hertz;
};

/// Finds every sound between silences on the left side, from `first` on. A silence is at
/// least 64 frames of exact zeros.
[[nodiscard]] auto find_onsets(std::span<const float> samples, std::int64_t first = 0)
    -> std::vector<Onset>;

/// The first frame from `first` on in which a sample is louder than a level, or the end.
[[nodiscard]] auto find_louder(std::span<const float> samples, std::int64_t first, float level)
    -> std::int64_t;

/// Names the kind of each click by its pitch: 1 for a first beat, x for another beat, - for a
/// click between beats, ? for anything else.
[[nodiscard]] auto kinds_of(std::span<const Onset> onsets) -> std::string;

/// Whether the onsets follow each other at one distance, each within the tolerance of its
/// place on the grid of the first.
[[nodiscard]] auto is_grid(std::span<const Onset> onsets, double distance) -> bool;

/// Whether two frames are the same within the tolerance.
[[nodiscard]] auto is_near(std::int64_t left, std::int64_t right) -> bool;

/// A recording in which no two places are alike and that stays below a level.
[[nodiscard]] auto unique_band(std::int64_t frames, float level) -> std::vector<float>;

/// The largest sample, without its sign.
[[nodiscard]] auto peak_of(std::span<const float> samples) -> float;

/// The largest difference between two sounds of the same length.
[[nodiscard]] auto difference_of(std::span<const float> left, std::span<const float> right)
    -> float;

}  // namespace studio

#endif  // SHEDLIGHT_STUDIO_HPP
