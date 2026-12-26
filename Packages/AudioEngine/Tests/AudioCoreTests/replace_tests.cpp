#include <catch_amalgamated.hpp>
#include <cstddef>
#include <cstdint>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::difference_of;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::reaction;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

/// Two recordings that sound everywhere and have no two places alike.
auto full_song() -> Song {
  Song song;
  song.band_left = studio::unique_band(8 * bar_frames, 0.3F);
  song.band_right = song.band_left;
  song.drums_left.assign(song.band_left.rbegin(), song.band_left.rend());
  song.drums_right = song.drums_left;
  return song;
}

/// The same recordings after an empty bar in 3/4 at another tempo.
auto with_other_notes(Song song) -> Song {
  song.end_tick = 12 * bar;
  song.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 400'000},
                        {.tick = std::int64_t{3} * quarter, .microseconds_per_quarter = 470'000}};
  song.meters = {{.tick = 0, .numerator = 3, .denominator = 4},
                 {.tick = std::int64_t{3} * quarter, .numerator = 7, .denominator = 8}};
  song.band_offset_seconds = -1.2;
  return song;
}

/// The same notes without a recording.
auto notes_of(Song song) -> Song {
  song.band_left.clear();
  song.band_right.clear();
  song.drums_left.clear();
  song.drums_right.clear();
  return song;
}

}  // namespace

TEST_CASE("[SR-de0a3c/AK-vjhz] Other notes sound as if the recordings had come with them") {
  const double rate = GENERATE(0.6, 1.0);
  const Song song = full_song();
  const Song other = with_other_notes(song);
  Studio replaced;
  Studio loaded;
  for (Studio* const studio : {&replaced, &loaded}) {
    studio->set_levels(1.0, 1.0, 1.0);
    studio->load(song);
    studio->play({.ranges = {{.start = bar, .end = bar + quarter}}, .rate = 0.7, .repeats = true});
    studio->render(bar_frames);
  }
  replaced.replace(notes_of(other));
  loaded.load(other);
  const std::int64_t moment = replaced.frame();
  for (Studio* const studio : {&replaced, &loaded}) {
    studio->play({.ranges = {{.start = 0, .end = 2 * bar}}, .rate = rate, .repeats = true});
    studio->render(4 * bar_frames);
  }
  CHECK(difference_of(replaced.sound().left, loaded.sound().left) <= 1.0e-6F);
  const std::int64_t end = replaced.frame();
  CHECK(replaced.position(end).tick == Catch::Approx(loaded.position(end).tick));
  CHECK(replaced.position(end).round_count == loaded.position(end).round_count);
  CHECK(peak_of(std::span{replaced.sound().left}.subspan(static_cast<std::size_t>(moment))) > 0.3F);
}

TEST_CASE("[SR-de0a3c/AK-yzbm] Other notes end what plays") {
  const Song song = full_song();
  Studio studio;
  studio.set_levels(1.0, 1.0, 1.0);
  studio.load(song);
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .repeats = true});
  studio.render(bar_frames / 2);
  const std::int64_t moment = studio.frame();
  studio.replace(with_other_notes(song));
  studio.render(bar_frames);
  const std::span<const float> sound{studio.sound().left};
  CHECK(peak_of(sound.subspan(static_cast<std::size_t>(moment + reaction))) <= 0.0F);
  const sl_position position = studio.position(studio.frame());
  CHECK(position.state == SL_STATE_STOPPED);
  CHECK(position.tick == Catch::Approx(0.0).margin(0.0));
}

TEST_CASE("[SR-de0a3c/AK-q5zh] Notes that the engine cannot use change nothing") {
  const Song song = full_song();
  const sl_song view = song.view();
  Studio studio;
  CHECK(sl_engine_replace_song(studio.engine(), &view) == SL_STATUS_NO_SONG);
  CHECK(sl_engine_replace_song(studio.engine(), nullptr) == SL_STATUS_INVALID_ARGUMENT);
  CHECK(sl_engine_replace_song(nullptr, &view) == SL_STATUS_INVALID_ARGUMENT);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(quarter_frames);
  sl_song broken = song.view();
  broken.end_tick = 0;
  CHECK(sl_engine_replace_song(studio.engine(), &broken) == SL_STATUS_INVALID_ARGUMENT);
  broken = song.view();
  broken.band_offset_seconds = 90'000.0;
  CHECK(sl_engine_replace_song(studio.engine(), &broken) == SL_STATUS_INVALID_ARGUMENT);
  broken = song.view();
  broken.click.meters = nullptr;
  CHECK(sl_engine_replace_song(studio.engine(), &broken) == SL_STATUS_INVALID_ARGUMENT);
  studio.render(bar_frames);
  CHECK(studio.position(studio.frame()).state == SL_STATE_PLAYING);
}
