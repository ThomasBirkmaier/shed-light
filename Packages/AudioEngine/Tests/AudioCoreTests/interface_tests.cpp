#include <atomic>
#include <catch_amalgamated.hpp>
#include <cstdint>
#include <thread>
#include <vector>

#include "AudioCore.h"
#include "c_interface.h"
#include "studio.hpp"

using studio::quarter;
using studio::Song;
using studio::Studio;

TEST_CASE("The interface can be used from C") { CHECK(plays_silence_from_c()); }

TEST_CASE("Control, display and audio run at the same time") {
  constexpr std::int64_t bar = std::int64_t{4} * quarter;
  Studio studio;
  studio.set_levels(1.0, 1.0, 1.0);
  Song song;
  song.band_left.assign(96'000, 0.25F);
  song.band_right = song.band_left;
  song.drums_left = song.band_left;
  song.drums_right = song.band_left;
  song.strokes = {0, 480};
  studio.load(song);
  sl_engine* const engine = studio.engine();

  std::atomic<bool> is_done{false};
  std::atomic<int> accepted{0};
  std::thread control{[&]() -> void {
    const sl_song other = song.view();
    const sl_click_track click = song.click();
    const std::vector<sl_tick_range> ranges{{.start = 0, .end = bar}};
    const sl_round round{.identifier = 1,
                         .ranges = ranges.data(),
                         .range_count = ranges.size(),
                         .rate = 1.0,
                         .count_in_beats = 1,
                         .repeats = true};
    int count = 0;
    while (!is_done) {
      ++count;
      const std::vector<sl_status> results{
          count % 20 == 1 ? sl_engine_load_song(engine, &other) : SL_STATUS_BUSY,
          count % 20 == 11 ? sl_engine_replace_song(engine, &other) : SL_STATUS_BUSY,
          sl_engine_play(engine, &round, 0),
          sl_engine_set_next_round(engine, &round),
          sl_engine_move(engine, &round),
          sl_engine_set_rate(engine, 0.75),
          sl_engine_set_band_offset(engine, 0.001 * (count % 3)),
          sl_engine_set_click_track(engine, &click),
          sl_engine_try_click(engine, SL_CLICK_OTHER),
          sl_engine_set_levels(
              engine, {.band = 0.5, .drums = 0.5, .click = 0.5, .song_gain_decibels = 0.0}),
          sl_engine_stop(engine)};
      for (const sl_status result : results) {
        accepted += result == SL_STATUS_OK ? 1 : 0;
      }
      std::this_thread::yield();
    }
  }};
  std::atomic<bool> is_plausible{true};
  std::thread display{[&]() -> void {
    while (!is_done) {
      const sl_clock clock = sl_engine_clock(engine);
      const sl_position position = sl_engine_position(engine, static_cast<double>(clock.frame));
      const bool is_in_song = position.tick >= 0.0 && position.tick <= static_cast<double>(bar);
      is_plausible = is_plausible && is_in_song && clock.host_time == clock.frame * 1000;
      std::this_thread::yield();
    }
  }};
  while (studio.frame() < 480'000 || accepted < 100) {
    studio.render(studio.block_size());
  }
  is_done = true;
  control.join();
  display.join();
  CHECK(is_plausible);
  CHECK(studio::peak_of(studio.sound().left) <= 1.0F);
}
