/// @file
/// The part of the engine that runs in the audio callback.
#ifndef SHEDLIGHT_PLAYER_HPP
#define SHEDLIGHT_PLAYER_HPP

#include <array>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <span>

#include "AudioCore.h"
#include "click_synth.hpp"
#include "command.hpp"
#include "limiter.hpp"
#include "parts.hpp"
#include "position_log.hpp"
#include "ramp.hpp"
#include "realtime.hpp"
#include "recording_player.hpp"
#include "recordings.hpp"
#include "spsc_queue.hpp"

namespace shedlight {

/// Everything that the control functions and the audio callback share.
struct Shared {
  /// Commands that can wait for the audio callback.
  static constexpr std::size_t command_capacity = 256;
  /// Each command hands over at most three objects, and the player holds some more.
  static constexpr std::size_t returned_capacity = (3 * command_capacity) + 64;

  /// A reader that is slower than this many blocks tries again.
  static constexpr std::size_t clock_capacity = 8;

  /// From the control functions to the audio callback.
  SpscQueue<Command, command_capacity> commands;
  /// Objects that the audio callback no longer uses, for a control function to release.
  SpscQueue<Returned, returned_capacity> returned;
  /// What played when.
  PositionLog positions;
  /// The blocks of the audio callback.
  SeqlockRing<sl_clock, clock_capacity> clocks;
};

/// Plays rounds. It splits the output at every point where something changes, so that
/// each change falls on its exact frame.
class Player {
 public:
  /// Builds a player that is stopped and has no song. `shared` has to outlive it.
  Player(double sample_rate, Shared& shared);

  /// Writes the next frames.
  void render(std::span<float> left, std::span<float> right,
              std::uint64_t host_time) SHEDLIGHT_REALTIME;

  /// Gives back everything the player holds, once the audio callback has ended.
  void give_back_all();

 private:
  /// The most frames calculated in one go.
  static constexpr std::size_t max_chunk = 256;
  /// Leaves room for the sum of the parts.
  static constexpr float default_level = 0.7F;

  /// A straight stretch of the song.
  struct Leg {
    sl_state state{SL_STATE_STOPPED};
    /// The output frame at which the stretch starts.
    std::uint64_t first_frame{0};
    /// The position there.
    double first_position{0.0};
    /// The first position after the stretch.
    double end{0.0};
    double rate{0.0};
    /// Where the round starts after a count-in.
    RoundPlan::Entry entry;
    /// The number of beats of the count-in.
    std::uint32_t count_in_beats{0};
    /// The position from which on a click belongs to the stretch. The first frame can lie
    /// a fraction behind it.
    double start{0.0};
    std::size_t range_index{0};
  };

  /// A change to another leg, which the recordings prepare with a short crossfade.
  struct Jump {
    std::size_t frames_left{0};
    Leg leg;
    const RoundPlan* round{nullptr};
    bool starts_round{false};
    /// Whether the leg before is cut off instead of played to its end.
    bool interrupts{false};
    /// Whether the recordings play on, because the song does.
    bool is_seamless{false};
    std::optional<NewSong> song;
  };

  void take_commands() SHEDLIGHT_REALTIME;
  void carry_out(const Command& command) SHEDLIGHT_REALTIME;
  void play(const RoundPlan* round) SHEDLIGHT_REALTIME;
  void move(const RoundPlan* round) SHEDLIGHT_REALTIME;
  void stop(const std::optional<NewSong>& song) SHEDLIGHT_REALTIME;
  void set_rate(double rate) SHEDLIGHT_REALTIME;
  void set_band_offset(std::int64_t frames) SHEDLIGHT_REALTIME;
  /// Hands an object back, if there is one.
  template <typename Part>
  void give_back(const Part* part) SHEDLIGHT_REALTIME {
    if (part != nullptr) {
      // There is room for every object that can be on its way.
      static_cast<void>(shared_->returned.push(part));
    }
  }

  /// The leg with which a pass through a round starts.
  [[nodiscard]] static auto entry_leg(const RoundPlan& round, const RoundPlan::Entry& entry,
                                      double rate) SHEDLIGHT_REALTIME -> Leg;
  /// The leg of a range from a position on.
  [[nodiscard]] static auto range_leg(const RoundPlan& round, std::size_t index, double position,
                                      double rate) SHEDLIGHT_REALTIME -> Leg;
  /// The range of a round in which the song can go on from where it is.
  [[nodiscard]] auto range_to_go_on(const RoundPlan& round) const SHEDLIGHT_REALTIME
      -> std::optional<std::size_t>;
  /// Cuts off the leg that plays and starts a round.
  void begin_round(const RoundPlan* round, const Leg& leg) SHEDLIGHT_REALTIME;
  /// What follows the leg that plays.
  [[nodiscard]] auto successor() SHEDLIGHT_REALTIME -> Jump;
  void begin_jump(const Jump& jump) SHEDLIGHT_REALTIME;
  void begin_jump_when_due() SHEDLIGHT_REALTIME;
  /// Counts frames of the jump that plays and lands when none is left.
  void land_when_due(std::size_t frames) SHEDLIGHT_REALTIME;
  void land(const Jump& jump) SHEDLIGHT_REALTIME;
  void take_song(const NewSong& song) SHEDLIGHT_REALTIME;
  void write_anchor() SHEDLIGHT_REALTIME;

  /// The position at the next frame.
  [[nodiscard]] auto position() const SHEDLIGHT_REALTIME -> double;
  /// The frames until the first one that no longer belongs to the leg.
  [[nodiscard]] auto frames_to_end() const SHEDLIGHT_REALTIME -> std::size_t;
  [[nodiscard]] auto is_moving() const SHEDLIGHT_REALTIME -> bool;
  /// Whether the jump lets the leg play to its end.
  [[nodiscard]] auto is_interrupted() const SHEDLIGHT_REALTIME -> bool;

  /// Starts every sound that falls into the next `frames` frames.
  void trigger(std::size_t frames) SHEDLIGHT_REALTIME;
  void trigger_count_in(std::size_t frames) SHEDLIGHT_REALTIME;
  /// Starts clicks up to and including a position, but before the end of the leg.
  void trigger_clicks(double last_position, std::size_t frames) SHEDLIGHT_REALTIME;
  /// In how many frames the song reaches a position, at most `frames` - 1.
  [[nodiscard]] auto delay_to(double target, std::size_t frames) const SHEDLIGHT_REALTIME
      -> std::size_t;
  [[nodiscard]] auto sounds(const ClickPart::Click& click) const SHEDLIGHT_REALTIME -> bool;
  /// Finds the first click that has not sounded yet.
  void find_click() SHEDLIGHT_REALTIME;
  void render_chunk(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

  double sample_rate_;
  std::size_t fade_frames_;
  Shared* shared_;
  Recordings recordings_;
  ClickSynth click_synth_;
  Limiter limiter_;

  const Recording* band_{nullptr};
  const Recording* drums_{nullptr};
  const ClickPart* clicks_{nullptr};
  const RoundPlan* round_{nullptr};
  const RoundPlan* next_round_{nullptr};

  Leg leg_;
  std::optional<Jump> jump_;
  std::uint64_t frame_{0};
  std::uint64_t round_count_{0};
  std::uint64_t round_identifier_{0};
  std::uint64_t song_count_{0};
  std::size_t next_click_{0};
  /// All clicks before this position have had their turn.
  double clicks_due_from_{0.0};
  std::uint32_t next_count_in_beat_{0};

  Ramp click_level_{default_level};
  std::array<float, max_chunk> clicks_scratch_{};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_PLAYER_HPP
