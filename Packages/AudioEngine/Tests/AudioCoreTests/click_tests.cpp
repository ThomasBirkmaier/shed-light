#include <algorithm>
#include <array>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>
#include <string>
#include <utility>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::is_grid;
using studio::is_near;
using studio::kinds_of;
using studio::Onset;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

/// The clicks of a song from its start.
auto clicks_of(const Song& song, std::int64_t ticks, std::int64_t frames, double rate = 1.0)
    -> std::vector<Onset> {
  Studio studio;
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = ticks}}, .rate = rate});
  studio.render(frames);
  return find_onsets(studio.sound().left);
}

/// One click for another beat.
auto one_click(const sl_click_sound& sound) -> std::vector<float> {
  Studio studio;
  studio.set_click(SL_CLICK_OTHER, sound);
  CHECK(sl_engine_try_click(studio.engine(), SL_CLICK_OTHER) == SL_STATUS_OK);
  studio.render(quarter_frames);
  return studio.sound().left;
}

}  // namespace

TEST_CASE("[SR-3b9e0f/AK-y57x] A click sounds on every beat") {
  const auto clicks = clicks_of({}, 2 * bar, (2 * bar_frames) + 4000);
  CHECK(clicks.size() == 8);
  CHECK(is_grid(clicks, quarter_frames));
}

TEST_CASE("[SR-3b9e0f/AK-txhb] The click follows a change of the meter") {
  Song song;
  song.meters.push_back({.tick = bar, .numerator = 7, .denominator = 8});
  const auto clicks = clicks_of(song, bar + (7 * quarter / 2), 8 * quarter_frames);
  REQUIRE(clicks.size() == 11);
  CHECK(is_grid(std::span{clicks}.first(5), quarter_frames));
  CHECK(is_grid(std::span{clicks}.subspan(4), 0.5 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-3b9e0f/AK-mcft] A meter that cuts a bar short starts a new bar") {
  Song song;
  song.meters.push_back({.tick = std::int64_t{2} * quarter, .numerator = 3, .denominator = 4});
  const auto clicks = clicks_of(song, std::int64_t{5} * quarter, 6 * quarter_frames);
  CHECK(kinds_of(clicks) == "1x1xx");
  CHECK(is_grid(clicks, quarter_frames));
}

TEST_CASE("[SR-3b9e0f/AK-zv6t] The click follows a change of the tempo between two beats") {
  Song song;
  song.tempo_changes.push_back(
      {.tick = std::int64_t{3} * quarter / 2, .microseconds_per_quarter = 1'000'000});
  const auto clicks = clicks_of(song, bar, 8 * quarter_frames);
  REQUIRE(clicks.size() == 4);
  CHECK(is_near(clicks[1].frame - clicks[0].frame, quarter_frames));
  // Half a beat at each tempo.
  CHECK(is_near(clicks[2].frame - clicks[1].frame, (quarter_frames / 2) + quarter_frames));
  CHECK(is_near(clicks[3].frame - clicks[2].frame, 2 * quarter_frames));
}

TEST_CASE("[SR-3b9e0f/AK-tp2t] The click follows another click track at once") {
  Studio studio;
  Song song;
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(5 * quarter_frames / 2);
  song.meters = {{.tick = 0, .numerator = 6, .denominator = 8}};
  const sl_click_track click = song.click();
  CHECK(sl_engine_set_click_track(studio.engine(), &click) == SL_STATUS_OK);
  studio.render(2 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  // Three quarters, then the eighths from the sixth one on: the first beat of the second bar
  // is the seventh.
  CHECK(kinds_of(clicks) == "1xxx1xx");
  REQUIRE(clicks.size() == 7);
  CHECK(is_grid(std::span{clicks}.subspan(2), 0.5 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-3b9e0f/AK-hhnk] The same click track again changes no sample") {
  constexpr double rate = 0.9;
  // The round starts after two fades of 8 ms.
  constexpr std::int64_t start = 768;
  // 0 stands for no other tempo.
  const double next_rate = GENERATE(0.0, 0.4, 1.5);
  // At these tempos, beats lie between two frames.
  const std::int32_t tempo = GENERATE(range(451'100, 451'108));
  const double beat = tempo * 1.0e-6 * studio::sample_rate / rate;
  // Around the second beat, and while the sound already moves back to the start.
  const auto second = std::llround(beat);
  const std::int64_t moment =
      start + GENERATE_COPY(range(second - 2, second + 3), values({(2 * second) - 192}));
  Song song;
  song.tempo_changes = {{.tick = 0, .microseconds_per_quarter = tempo}};
  Studio with;
  Studio without;
  for (Studio* const studio : {&with, &without}) {
    studio->load(song);
    studio->play({.ranges = {{.start = 0, .end = std::int64_t{2} * quarter}},
                  .rate = rate,
                  .repeats = true});
    studio->render(moment);
    if (next_rate > 0.0) {
      studio->set_rate(next_rate);
    }
  }
  const sl_click_track click = song.click();
  CHECK(sl_engine_set_click_track(with.engine(), &click) == SL_STATUS_OK);
  for (Studio* const studio : {&with, &without}) {
    studio->render(quarter_frames / 2);
  }
  CAPTURE(next_rate, tempo, moment);
  const bool is_same = with.sound().left == without.sound().left;
  CHECK(is_same);
}

TEST_CASE("[SR-836f86/AK-jw82] The first beat of a bar has its own click") {
  CHECK(kinds_of(clicks_of({}, bar, bar_frames + 4000)) == "1xxx");
}

TEST_CASE("[SR-836f86/AK-gbm0] Every beat of a bar of one beat is a first beat") {
  Song song;
  song.meters = {{.tick = 0, .numerator = 1, .denominator = 4}};
  CHECK(kinds_of(clicks_of(song, bar, bar_frames + 4000)) == "1111");
}

TEST_CASE("[SR-2bbd01/AK-s85j] A beat in a cue sounds like a first beat") {
  Song song;
  song.cues = {{.start = std::int64_t{2} * quarter, .end = bar}};
  CHECK(kinds_of(clicks_of(song, bar, bar_frames + 4000)) == "1x11");
}

TEST_CASE("[SR-e14ee0/AK-zgxc] A click sounds between two beats") {
  Song song;
  song.between = SL_BETWEEN_ALWAYS;
  const auto clicks = clicks_of(song, bar, bar_frames + 4000);
  CHECK(kinds_of(clicks) == "1-x-x-x-");
  CHECK(is_grid(clicks, 0.5 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-e14ee0/AK-ycz1] A slow tempo brings the click between two beats") {
  Song song;
  song.between = SL_BETWEEN_WHEN_SLOW;
  const auto clicks = clicks_of(song, bar, (2 * bar_frames) + 4000, 0.5);
  CHECK(kinds_of(clicks) == "1-x-x-x-");
  CHECK(is_grid(clicks, quarter_frames));
}

TEST_CASE("[SR-e14ee0/AK-s0tn] A fast tempo leaves out the click between two beats") {
  Song song;
  song.between = SL_BETWEEN_WHEN_SLOW;
  CHECK(kinds_of(clicks_of(song, bar, bar_frames + 4000)) == "1xxx");
}

TEST_CASE("[SR-e14ee0/AK-h926] Without the setting no click sounds between two beats") {
  Song song;
  song.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 1'500'000}};
  CHECK(kinds_of(clicks_of(song, bar, (3 * bar_frames) + 4000)) == "1xxx");
}

TEST_CASE("[SR-08be2b/AK-tzc6] A click has the pitch that is set") {
  Studio studio;
  studio.set_click(SL_CLICK_OTHER, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1000.0, .level = 0.5});
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 4);
  for (const Onset& click : std::span{clicks}.subspan(1)) {
    CHECK(click.hertz > 990.0);
    CHECK(click.hertz < 1010.0);
  }
}

TEST_CASE("[SR-08be2b/AK-rrbr] A click has the level that is set") {
  const auto loud = one_click({.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1000.0, .level = 0.8});
  const auto quiet = one_click({.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1000.0, .level = 0.4});
  CHECK(studio::peak_of(loud) > 0.5F);
  CHECK(studio::peak_of(quiet) / studio::peak_of(loud) == Catch::Approx(0.5).epsilon(0.01));
}

TEST_CASE("[SR-08be2b/AK-xt0f] A click with level 0 is silent") {
  Studio studio;
  studio.set_click(SL_CLICK_OTHER, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = 1000.0, .level = 0.0});
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  CHECK(kinds_of(find_onsets(studio.sound().left)) == "1");
}

TEST_CASE("[SR-08be2b/AK-nc71] Each character of a click sounds different") {
  constexpr std::array timbres{SL_TIMBRE_BEEP, SL_TIMBRE_WOOD, SL_TIMBRE_STICK, SL_TIMBRE_BELL};
  std::vector<std::vector<float>> sounds;
  for (const sl_timbre timbre : timbres) {
    auto sound = one_click({.timbre = timbre, .pitch_hertz = 1000.0, .level = 0.5});
    CHECK(studio::peak_of(sound) > 0.1F);
    CHECK(std::ranges::find(sounds, sound) == sounds.end());
    sounds.push_back(std::move(sound));
  }
}

TEST_CASE("[SR-53b5d8/AK-y4sk] A click can be tried while nothing plays") {
  Studio studio;
  studio.render(1000);
  CHECK(sl_engine_try_click(studio.engine(), SL_CLICK_FIRST) == SL_STATUS_OK);
  studio.render(quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(kinds_of(clicks) == "1");
  CHECK(clicks.front().frame < 1000 + studio::reaction);
}

TEST_CASE("[SR-3b9e0f/AK-y57x] The size of the blocks moves no click") {
  const auto clicks_in = [](std::size_t block_size) -> std::vector<float> {
    Song song;
    song.between = SL_BETWEEN_ALWAYS;
    Studio studio;
    studio.set_block_size(block_size);
    studio.load(song);
    studio.play({.ranges = {{.start = 0, .end = bar}}, .count_in_beats = 2});
    studio.render(7 * quarter_frames);
    return studio.sound().left;
  };
  // With blocks of one frame, each click stands on the last frame of its block.
  const bool is_same = clicks_in(1) == clicks_in(241);
  CHECK(is_same);
}

TEST_CASE("[SR-e14ee0/AK-tqds] Clicks between the beats begin at half a beat of 0.33 s") {
  const auto kinds_at = [](std::int32_t microseconds) -> std::string {
    Song song;
    song.between = SL_BETWEEN_WHEN_SLOW;
    song.tempo_changes = {{.tick = 0, .microseconds_per_quarter = microseconds}};
    return kinds_of(clicks_of(song, bar, (2 * bar_frames) + 4000));
  };
  CHECK(kinds_at(659'000) == "1xxx");
  CHECK(kinds_at(661'000) == "1-x-x-x-");
}

TEST_CASE("[SR-3b9e0f/AK-y57x] The click sounds on both sides") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  CHECK(studio::peak_of(studio.sound().right) > 0.1F);
  const bool is_same = studio.sound().left == studio.sound().right;
  CHECK(is_same);
}

TEST_CASE("[SR-fed316/AK-jnzh] A count-in follows another click track") {
  Studio studio;
  studio.load({});
  const Song waltz{.meters = {{.tick = 0, .numerator = 6, .denominator = 8}}};
  const sl_click_track click = waltz.click();
  REQUIRE(sl_engine_set_click_track(studio.engine(), &click) == SL_STATUS_OK);
  studio.play({.ranges = {{.start = 0, .end = bar}}, .count_in_beats = 6});
  studio.render(quarter_frames * 3);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() >= 6);
  CHECK(is_grid(clicks, quarter_frames / 2.0));
}

TEST_CASE("[SR-08be2b/AK-qg43] The noise of a stick begins softly") {
  Studio studio;
  studio.set_click(SL_CLICK_FIRST,
                   {.timbre = SL_TIMBRE_STICK, .pitch_hertz = 1000.0, .level = 1.0});
  REQUIRE(sl_engine_try_click(studio.engine(), SL_CLICK_FIRST) == SL_STATUS_OK);
  studio.render(quarter_frames);
  const auto& sound = studio.sound().left;
  const auto start = static_cast<std::size_t>(studio::find_louder(sound, 0, 0.0F));
  REQUIRE(start < sound.size());
  CHECK(std::abs(sound[start]) < 0.3F * studio::peak_of(sound));
}
