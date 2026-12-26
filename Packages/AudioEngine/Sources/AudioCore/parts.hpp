/// @file
/// The parts of a song and its rounds, ready for the audio callback.
///
/// Positions in the song are frames at rate 1, counted from tick 0. They are
/// fractions, because hardly any beat falls on a whole frame.
#ifndef SHEDLOOP_PARTS_HPP
#define SHEDLOOP_PARTS_HPP

#include <cstddef>
#include <cstdint>
#include <memory>
#include <optional>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"
#include "realtime.hpp"
#include "time_map.hpp"

namespace shedloop {

/// The longest song: a day. The recording may lie that far away from its notes.
constexpr double max_song_seconds = 86'400.0;

/// What the conversion from ticks to positions needs.
struct Timeline {
  /// The tempo of the song.
  const TimeMap* map;
  /// Where the song ends.
  std::int64_t end_tick;
  /// Frames per second.
  double sample_rate;

  /// The position of a tick.
  [[nodiscard]] auto position(std::int64_t tick) const noexcept -> double {
    return map->seconds(tick) * sample_rate;
  }
};

/// The strokes of the drum part.
class DrumPart {
 public:
  /// One stroke.
  struct Stroke {
    /// Where in the song.
    double position;
    /// What is hit.
    sl_drum drum;
    /// How hard, 1 to 127.
    std::uint8_t velocity;
  };

  /// Takes the strokes in the order of their positions.
  explicit DrumPart(std::vector<Stroke> strokes) : strokes_{std::move(strokes)} {}

  /// The strokes in the order of their positions.
  [[nodiscard]] auto strokes() const noexcept -> std::span<const Stroke> { return strokes_; }

 private:
  std::vector<Stroke> strokes_;
};

/// The clicks of the song.
class ClickPart {
 public:
  /// One click.
  struct Click {
    /// Where in the song.
    double position;
    /// Which kind of click.
    sl_click_kind kind;
    /// For a click between two beats, the frames from the beat before it.
    double distance;
  };

  /// Takes the clicks in the order of their positions.
  ClickPart(std::vector<Click> clicks, sl_between between)
      : clicks_{std::move(clicks)}, between_{between} {}

  /// The clicks in the order of their positions.
  [[nodiscard]] auto clicks() const noexcept -> std::span<const Click> { return clicks_; }

  /// When a click between two beats sounds.
  [[nodiscard]] auto between() const noexcept -> sl_between { return between_; }

 private:
  std::vector<Click> clicks_;
  sl_between between_;
};

/// The recording of the band.
class Band {
 public:
  /// Takes both sides; position 0 of the song sounds with sample `offset`. The attacks
  /// are places in the song, in their order.
  Band(std::vector<float> left, std::vector<float> right, std::int64_t offset,
       std::vector<double> attacks)
      : left_{std::move(left)},
        right_{std::move(right)},
        offset_{offset},
        attacks_{std::move(attacks)} {}

  /// Copies samples from a whole position on; silence stands before and after
  /// the recording. Both sides have the same length.
  void read(std::int64_t position, std::span<float> left,
            std::span<float> right) const SHEDLOOP_REALTIME;

  /// Where in the song something is hit or plucked.
  [[nodiscard]] auto attacks() const SHEDLOOP_REALTIME -> std::span<const double> {
    return attacks_;
  }

  /// The sample that sounds at position 0 of the song.
  [[nodiscard]] auto offset() const SHEDLOOP_REALTIME -> std::int64_t { return offset_; }

  /// Whether there is any recording.
  [[nodiscard]] auto empty() const noexcept -> bool { return left_.empty(); }

 private:
  std::vector<float> left_;
  std::vector<float> right_;
  std::int64_t offset_;
  std::vector<double> attacks_;
};

/// A round with positions instead of ticks.
class RoundPlan {
 public:
  /// A stretch of the song that plays in one go.
  struct Range {
    /// The first position.
    double start;
    /// The first position after the range.
    double end;
  };

  /// Where a pass through the round starts.
  struct Entry {
    /// The range.
    std::size_t range{0};
    /// The position in that range.
    double position{0.0};
    /// The length of a beat of the count-in, in frames at rate 1.
    double beat_length{0.0};
  };

  /// Everything a plan holds.
  struct Content {
    /// The identifier the caller chose.
    std::uint64_t identifier{0};
    /// The ranges in the order in which they play.
    std::vector<Range> ranges;
    /// How fast the song moves.
    double rate{1.0};
    /// The number of beats counted in.
    std::uint32_t count_in_beats{0};
    /// Whether the drum part sounds.
    bool plays_drums{true};
    /// Whether the round starts again when no other follows.
    bool repeats{false};
    /// Where the first pass starts.
    Entry first_entry;
    /// Where every repeat starts.
    Entry entry;
  };

  /// Takes the content.
  explicit RoundPlan(Content content) : content_{std::move(content)} {}

  /// Everything the plan holds.
  [[nodiscard]] auto content() const noexcept -> const Content& { return content_; }

 private:
  Content content_;
};

/// Builds the drum part, or nothing if a stroke is out of its range or order.
[[nodiscard]] auto make_drum_part(const Timeline& timeline, std::span<const sl_drum_hit> hits)
    -> std::unique_ptr<DrumPart>;

/// Builds the clicks, or nothing if a meter or a cue is out of its range or order.
[[nodiscard]] auto make_click_part(const Timeline& timeline, std::span<const sl_meter> meters,
                                   std::span<const sl_tick_range> cues, sl_between between)
    -> std::unique_ptr<ClickPart>;

/// The sample that sounds at position 0 of the song, or nothing if the offset is out of its
/// range.
[[nodiscard]] auto offset_frames(double offset_seconds, double sample_rate)
    -> std::optional<std::int64_t>;

/// Copies the recording and finds its attacks, or returns nothing if the offset is out of
/// its range. The drum part tells where attacks are likely. For a song of some minutes, this
/// takes about a second.
[[nodiscard]] auto make_band(std::span<const float> left, std::span<const float> right,
                             double offset_seconds, double sample_rate, const DrumPart& drums)
    -> std::unique_ptr<Band>;

/// Builds the plan of a round, or nothing if a value is out of its range. The first
/// pass starts at `start_tick`. `meters` are the valid meters of the song.
[[nodiscard]] auto make_round_plan(const Timeline& timeline, std::span<const sl_meter> meters,
                                   const sl_round& round, std::span<const sl_tick_range> ranges,
                                   std::int64_t start_tick) -> std::unique_ptr<RoundPlan>;

/// Whether a rate is one the engine plays.
[[nodiscard]] auto is_playable_rate(double rate) noexcept -> bool;

}  // namespace shedloop

#endif  // SHEDLOOP_PARTS_HPP
