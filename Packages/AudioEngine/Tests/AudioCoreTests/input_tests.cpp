#include <catch_amalgamated.hpp>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::quarter;
using studio::quarter_frames;
using studio::Round;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr double not_a_number = std::numeric_limits<double>::quiet_NaN();

auto load(const Studio& studio, const Song& song) -> sl_status {
  const sl_song view = song.view();
  return sl_engine_load_song(studio.engine(), &view);
}

auto play(const Studio& studio, const Round& round, std::int64_t start_tick = 0) -> sl_status {
  const sl_round view = round.view();
  return sl_engine_play(studio.engine(), &view, start_tick);
}

}  // namespace

TEST_CASE("[SR-22bfef/AK-cpjb] An unusable song is refused") {
  const Studio studio;
  const auto refuses = [&](const Song& song) -> bool {
    return load(studio, song) == SL_STATUS_INVALID_ARGUMENT;
  };
  CHECK(load(studio, {}) == SL_STATUS_OK);
  CHECK(refuses({.tempo_changes = {}}));
  CHECK(refuses({.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 0}}}));
  CHECK(refuses({.tempo_changes = {{.tick = 5, .microseconds_per_quarter = 500'000}}}));
  CHECK(refuses({.meters = {}}));
  CHECK(refuses({.meters = {{.tick = 0, .numerator = 0, .denominator = 4}}}));
  CHECK(refuses({.meters = {{.tick = 0, .numerator = 4, .denominator = 3}}}));
  CHECK(refuses({.cues = {{.start = 480, .end = 480}}}));
  CHECK(refuses({.strokes = {480, 0}}));
  CHECK(refuses({.strokes = {-1}}));
  CHECK(refuses({.strokes = {Song{}.end_tick + 1}}));
  CHECK(refuses({.band_offset_seconds = not_a_number}));
  CHECK(refuses({.end_tick = 0}));
  // A quarter note lasts 0.5 s.
  CHECK(refuses({.end_tick = (std::int64_t{2} * 86'400 * quarter) + 1}));
}

TEST_CASE("[SR-22bfef/AK-py8v] An unusable round is refused") {
  Studio studio;
  Song song;
  studio.load(song);
  const auto refuses = [&](const Round& round, std::int64_t start_tick = 0) -> bool {
    return play(studio, round, start_tick) == SL_STATUS_INVALID_ARGUMENT;
  };
  const Round usable{.ranges = {{.start = 0, .end = bar}}};
  CHECK(play(studio, usable) == SL_STATUS_OK);
  CHECK(refuses({.ranges = {}}));
  CHECK(refuses({.ranges = {{.start = 0, .end = song.end_tick + 1}}}));
  CHECK(refuses({.ranges = {{.start = bar, .end = 0}}}, bar));
  CHECK(refuses({.ranges = {{.start = 0, .end = 47}}}));
  CHECK(refuses({.ranges = {{.start = 0, .end = bar}}, .rate = 0.0}));
  CHECK(refuses({.ranges = {{.start = 0, .end = bar}}, .rate = not_a_number}));
  CHECK(refuses({.ranges = {{.start = 0, .end = bar}}, .count_in_beats = 17}));
  CHECK(refuses(usable, bar));
  const Round too_short{.ranges = {{.start = 0, .end = 47}}};
  const sl_round next = too_short.view();
  CHECK(sl_engine_set_next_round(studio.engine(), &next) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_move(studio.engine(), &next) == SL_STATUS_INVALID_ARGUMENT);
}

TEST_CASE("[SR-22bfef/AK-gs6p] An unusable setting is refused") {
  const Studio studio;
  sl_engine* const engine = studio.engine();
  const auto refuses = [](sl_status status) -> bool {
    return status == SL_STATUS_INVALID_ARGUMENT;
  };
  CHECK(sl_engine_set_levels(
            engine, {.band = 4.0, .drums = 0.0, .click = 1.0, .song_gain_decibels = 0.0}) ==
        SL_STATUS_OK);
  CHECK(refuses(sl_engine_set_levels(
      engine, {.band = -0.1, .drums = 1.0, .click = 1.0, .song_gain_decibels = 0.0})));
  CHECK(refuses(sl_engine_set_levels(
      engine, {.band = 1.0, .drums = not_a_number, .click = 1.0, .song_gain_decibels = 0.0})));
  CHECK(refuses(sl_engine_set_levels(
      engine, {.band = 1.0, .drums = 1.0, .click = 4.1, .song_gain_decibels = 0.0})));
  for (const double gain : {-24.1, 24.1, not_a_number}) {
    CHECK(refuses(sl_engine_set_levels(
        engine, {.band = 1.0, .drums = 1.0, .click = 1.0, .song_gain_decibels = gain})));
  }
  for (const double pitch : {99.0, 8001.0}) {
    CHECK(refuses(sl_engine_set_click_sound(
        engine, SL_CLICK_FIRST, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = pitch, .level = 1.0})));
  }
  CHECK(refuses(sl_engine_set_click_sound(
      engine, SL_CLICK_FIRST, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1000.0, .level = 1.1})));
  CHECK(sl_engine_set_rate(engine, 1.5) == SL_STATUS_OK);
  CHECK(refuses(sl_engine_set_rate(engine, 1.51)));
  CHECK(refuses(sl_engine_set_rate(engine, 0.24)));
  CHECK(refuses(sl_engine_set_rate(engine, not_a_number)));
  CHECK(refuses(sl_engine_set_band_offset(engine, 86'401.0)));
  CHECK(refuses(sl_engine_set_band_offset(engine, not_a_number)));
}

TEST_CASE("[SR-22bfef/AK-wxzp] What is refused leaves the round that plays") {
  const auto sound_of = [](bool is_disturbed) -> std::vector<float> {
    Studio studio;
    studio.load({});
    studio.play({.ranges = {{.start = 0, .end = bar}}});
    studio.render(quarter_frames);
    if (is_disturbed) {
      sl_engine* const engine = studio.engine();
      CHECK(load(studio, {.end_tick = 0}) == SL_STATUS_INVALID_ARGUMENT);
      CHECK(play(studio, {.ranges = {}}) == SL_STATUS_INVALID_ARGUMENT);
      CHECK(sl_engine_set_rate(engine, 0.0) == SL_STATUS_INVALID_ARGUMENT);
      CHECK(sl_engine_set_levels(
                engine, {.band = 0.0, .drums = 0.0, .click = -0.1, .song_gain_decibels = 0.0}) ==
            SL_STATUS_INVALID_ARGUMENT);
    }
    studio.render(3 * quarter_frames);
    return studio.sound().left;
  };
  const std::vector<float> sound = sound_of(true);
  CHECK(studio::kinds_of(find_onsets(sound)) == "1xxx");
  const bool is_same = sound == sound_of(false);
  CHECK(is_same);
}

TEST_CASE("[SR-22bfef/AK-q7w5] A round needs a song") {
  const Studio studio;
  CHECK(play(studio, {.ranges = {{.start = 0, .end = bar}}}) == SL_STATUS_NO_SONG);
  CHECK(sl_engine_set_band_offset(studio.engine(), 0.0) == SL_STATUS_NO_SONG);
  const Round round{.ranges = {{.start = 0, .end = bar}}};
  const sl_round view = round.view();
  CHECK(sl_engine_move(studio.engine(), &view) == SL_STATUS_NO_SONG);
}

TEST_CASE("[SR-22bfef/AK-r8cq] Too many waiting requests are refused") {
  Studio studio;
  studio.load({});
  studio.render(studio::reaction);
  int accepted = 0;
  while (accepted < 1000 && sl_engine_try_click(studio.engine(), SL_CLICK_FIRST) == SL_STATUS_OK) {
    ++accepted;
  }
  CHECK(accepted == 256);
  CHECK(sl_engine_try_click(studio.engine(), SL_CLICK_FIRST) == SL_STATUS_BUSY);
  studio.render(studio.block_size());
  CHECK(sl_engine_try_click(studio.engine(), SL_CLICK_FIRST) == SL_STATUS_OK);
}

TEST_CASE("Calls without an object are refused") {
  const Studio studio;
  sl_engine* engine = nullptr;
  CHECK(sl_engine_create(48'000.0, nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_create(7999.0, &engine) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_create(not_a_number, &engine) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(engine == nullptr);
  CHECK(sl_engine_load_song(studio.engine(), nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_play(studio.engine(), nullptr, 0) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_move(studio.engine(), nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_set_click_track(studio.engine(), nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_stop(nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_position(nullptr, 0.0).state == SL_STATE_STOPPED);
  CHECK(sl_engine_clock(nullptr).frame == 0);
}
