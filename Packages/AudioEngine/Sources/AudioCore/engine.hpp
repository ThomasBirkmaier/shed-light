/// @file
/// The audio engine behind the C interface.
#ifndef SHEDLIGHT_ENGINE_HPP
#define SHEDLIGHT_ENGINE_HPP

#include <atomic>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <mutex>
#include <optional>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "command.hpp"
#include "guarded.hpp"
#include "parts.hpp"
#include "player.hpp"
#include "realtime.hpp"
#include "time_map.hpp"

namespace shedlight {

/// Checks what the app asks for, prepares it and hands it to the audio callback.
class Engine {
 public:
  /// Builds an engine for a valid sample rate.
  explicit Engine(double sample_rate);

  Engine(const Engine&) = delete;
  Engine(Engine&&) = delete;
  auto operator=(const Engine&) -> Engine& = delete;
  auto operator=(Engine&&) -> Engine& = delete;
  ~Engine();

  /// Stops and takes another song.
  [[nodiscard]] auto load_song(const sl_song& song) -> sl_status;
  /// Stops and takes other notes for the recordings that are loaded.
  [[nodiscard]] auto replace_song(const sl_song& song) -> sl_status;
  /// Moves the recordings against the song.
  [[nodiscard]] auto set_band_offset(double seconds) -> sl_status;
  /// Takes another click.
  [[nodiscard]] auto set_click_track(const sl_click_track& click) -> sl_status;
  /// Starts a round now.
  [[nodiscard]] auto play(const sl_round& round, std::int64_t start_tick) -> sl_status;
  /// Puts another round in the place of the one that plays.
  [[nodiscard]] auto move(const sl_round& round) -> sl_status;
  /// Sets the round that follows.
  [[nodiscard]] auto set_next_round(const sl_round* round) -> sl_status;
  /// Fades out and stops.
  [[nodiscard]] auto stop() -> sl_status;
  /// Changes the rate of the round that plays.
  [[nodiscard]] auto set_rate(double rate) -> sl_status;
  /// Sets the levels of the parts.
  [[nodiscard]] auto set_levels(const sl_levels& levels) -> sl_status;
  /// Sets how a kind of click sounds.
  [[nodiscard]] auto set_click_sound(sl_click_kind kind, const sl_click_sound& sound) -> sl_status;
  /// Plays one click now.
  [[nodiscard]] auto try_click(sl_click_kind kind) -> sl_status;

  /// Writes the next frames; for the audio callback.
  void render(std::span<float> left, std::span<float> right,
              std::uint64_t host_time) SHEDLIGHT_REALTIME {
    player_.render(left, right, host_time);
  }

  /// The newest block of the audio callback.
  [[nodiscard]] auto clock() const noexcept -> sl_clock;
  /// What sounds at an output frame.
  [[nodiscard]] auto position(double frame) const -> sl_position;

 private:
  /// What the control functions remember of the song.
  struct Song {
    TimeMap map;
    std::int64_t end_tick;
    std::vector<sl_meter> meters;
  };

  /// The notes of a song, checked and ready.
  struct Notes {
    std::shared_ptr<const Song> song;
    std::unique_ptr<ClickPart> clicks;
    std::int64_t offset;
  };

  /// Keeps the control functions apart; the audio callback never takes it.
  std::mutex control_mutex_;
  /// Held for a moment only, because sl_engine_position takes it, too.
  mutable std::mutex shown_song_mutex_;

  /// Prepares the notes of a song, or returns nothing if a value is out of its range or order.
  [[nodiscard]] auto prepare(const sl_song& song) const -> std::optional<Notes>;
  /// Sends a command after releasing what the audio callback has given back.
  [[nodiscard]] SHEDLIGHT_REQUIRES(control_mutex_) auto send(const Command& command) -> bool;
  SHEDLIGHT_REQUIRES(control_mutex_) void release_returned();
  [[nodiscard]] auto timeline(const Song& song) const -> Timeline;
  [[nodiscard]] SHEDLIGHT_REQUIRES(control_mutex_) auto make_plan(
      const sl_round& round, std::optional<std::int64_t> start_tick) const
      -> std::unique_ptr<RoundPlan>;

  double sample_rate_;
  /// How often load_song was called.
  std::atomic<std::uint64_t> load_calls_{0};
  /// The number of the call whose song is loaded.
  std::uint64_t loaded_call_ SHEDLIGHT_GUARDED_BY(control_mutex_){0};
  std::shared_ptr<const Song> song_ SHEDLIGHT_GUARDED_BY(control_mutex_);
  /// The same song once more, for sl_engine_position.
  std::shared_ptr<const Song> shown_song_ SHEDLIGHT_GUARDED_BY(shown_song_mutex_);
  std::uint64_t song_count_ SHEDLIGHT_GUARDED_BY(shown_song_mutex_){0};
  Shared shared_;
  Player player_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_ENGINE_HPP
