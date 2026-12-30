#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::is_grid;
using studio::kinds_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

}  // namespace

TEST_CASE("[SR-80884b/AK-bw2p] A hundred passes stay on the grid") {
  constexpr std::int32_t beat_microseconds = 451'128;
  constexpr double beat_frames = beat_microseconds * studio::sample_rate / 1'000'000.0;
  Studio studio;
  studio.load({.tempo_changes = {{.tick = 0, .microseconds_per_quarter = beat_microseconds}}});
  studio.play({.ranges = {{.start = bar, .end = 3 * bar}}, .repeats = true});
  studio.render(static_cast<std::int64_t>(800.0 * beat_frames));
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(clicks.size() == 800);
  CHECK(is_grid(clicks, beat_frames));
}

TEST_CASE("[SR-e4e622/AK-jby9] The next round follows at once") {
  // The round starts after a fade of 384 frames. The app names the next one 0.02 s before its end,
  // or at once.
  const std::int64_t place = GENERATE(0, 384 + bar_frames - studio::reaction);
  Studio studio;
  studio.load({});
  studio.render(studio::reaction);
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true, .identifier = 1});
  studio.render(place);
  studio.set_next(
      {.ranges = {{.start = 8 * bar, .end = 9 * bar}}, .repeats = true, .identifier = 2});
  studio.render((2 * bar_frames) - place);
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(kinds_of(clicks) == "1xxx1xxx");
  CHECK(is_grid(clicks, quarter_frames));
  CHECK(studio.position(clicks.at(3).frame).round_identifier == 1);
  CHECK(studio.position(clicks.at(4).frame).round_identifier == 2);
  CHECK(studio.position(clicks.at(4).frame).tick == Catch::Approx(8 * bar).margin(0.1));
}

TEST_CASE("[SR-e4e622/AK-cx4q] The next round has its own rate") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.set_next({.ranges = {{.start = 0, .end = bar}}, .rate = 0.5});
  studio.render(3 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 8);
  CHECK(is_grid(std::span{clicks}.first(5), quarter_frames));
  CHECK(is_grid(std::span{clicks}.subspan(4), 2.0 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-e4e622/AK-f898] A next round that comes too late waits for a pass") {
  Studio studio;
  studio.load({});
  studio.render(studio::reaction);
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true, .identifier = 1});
  // The round starts after a fade of 384 frames.
  studio.render(384 + bar_frames - 48);
  studio.set_next({.ranges = {{.start = bar, .end = 2 * bar}}, .identifier = 2});
  studio.render(2 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 12);
  CHECK(is_grid(clicks, quarter_frames));
  CHECK(studio.position(clicks[4].frame).round_identifier == 1);
  CHECK(studio.position(clicks[8].frame).round_identifier == 2);
}

TEST_CASE("[SR-e4e622/AK-xw02] A withdrawn next round leaves the round repeating") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true, .identifier = 1});
  studio.set_next({.ranges = {{.start = bar, .end = 2 * bar}}, .identifier = 2});
  studio.render(bar_frames / 2);
  CHECK(sl_engine_set_next_round(studio.engine(), nullptr) == SL_STATUS_OK);
  studio.render(bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 6);
  CHECK(studio.position(clicks[4].frame).round_identifier == 1);
  CHECK(studio.position(clicks[4].frame).tick == Catch::Approx(0.0).margin(0.1));
}

TEST_CASE("[SR-e4e622/AK-cmb9] A round without a next one ends") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(3 * bar_frames);
  CHECK(kinds_of(find_onsets(studio.sound().left)) == "1xxx");
  const sl_position position = studio.position(studio.frame());
  CHECK(position.state == SL_STATE_ENDED);
  CHECK(position.tick == Catch::Approx(bar));
}

TEST_CASE("[SR-6d83a3/AK-v5sn] Passages play in the order of the round") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 8 * bar, .end = 9 * bar}, {.start = bar, .end = 2 * bar}}});
  studio.render(2 * bar_frames);
  std::vector<std::int64_t> ticks;
  std::vector<std::uint32_t> ranges;
  for (const auto& click : find_onsets(studio.sound().left)) {
    const sl_position position = studio.position(click.frame);
    ticks.push_back(std::llround(position.tick));
    ranges.push_back(position.range_index);
  }
  CHECK(ticks == std::vector<std::int64_t>{15360, 15840, 16320, 16800, 1920, 2400, 2880, 3360});
  CHECK(ranges == std::vector<std::uint32_t>{0, 0, 0, 0, 1, 1, 1, 1});
}

TEST_CASE("[SR-6d83a3/AK-sp1g] A passage follows the one before at once") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 8 * bar, .end = 9 * bar}, {.start = bar, .end = 2 * bar}}});
  studio.render(2 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(kinds_of(clicks) == "1xxx1xxx");
  CHECK(is_grid(clicks, quarter_frames));
}

TEST_CASE("[SR-0cc438/AK-g7g4] A round can start at its second bar") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}, .repeats = true}, bar);
  studio.render(3 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 12);
  CHECK(is_grid(clicks, quarter_frames));
  CHECK(studio.position(clicks[0].frame).tick == Catch::Approx(bar).margin(0.1));
  CHECK(studio.position(clicks[4].frame).tick == Catch::Approx(0.0).margin(0.1));
  CHECK(studio.position(clicks[8].frame).tick == Catch::Approx(bar).margin(0.1));
}

TEST_CASE("[SR-fed316/AK-ykb1] Four beats are counted in") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .count_in_beats = 4});
  studio.render(2 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 8);
  CHECK(is_grid(clicks, quarter_frames));
  CHECK(studio.position(clicks[3].frame).state == SL_STATE_COUNT_IN);
  CHECK(studio.position(clicks[4].frame).state == SL_STATE_PLAYING);
  CHECK(studio.position(clicks[4].frame).tick == Catch::Approx(bar).margin(0.1));
}

TEST_CASE("[SR-fed316/AK-z0d3] The count-in marks its first beat") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = quarter, .end = bar}}, .count_in_beats = 4});
  studio.render(bar_frames);
  CHECK(kinds_of(find_onsets(studio.sound().left)) == "1xxx");
}

TEST_CASE("[SR-fed316/AK-n235] Each pass is counted in") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .count_in_beats = 2, .repeats = true});
  studio.render(3 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(kinds_of(clicks) == "1x1xxx1x1xxx");
  CHECK(is_grid(clicks, quarter_frames));
}

TEST_CASE("[SR-fed316/AK-p90m] Without a count-in the passage starts at once") {
  Studio studio;
  studio.load({});
  studio.render(1000);
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}});
  studio.render(quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE_FALSE(clicks.empty());
  CHECK(clicks.front().frame < 1000 + studio::reaction);
  CHECK(studio.position(clicks.front().frame).state == SL_STATE_PLAYING);
}

TEST_CASE("[SR-fed316/AK-xk08] Only the click sounds in the count-in") {
  Studio studio;
  studio.set_levels(1.0, 1.0, 0.0);
  const std::vector<float> band(static_cast<std::size_t>(2 * bar_frames), 0.25F);
  studio.load({.band_left = band, .band_right = band, .drums_left = band, .drums_right = band});
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .count_in_beats = 4});
  studio.render(2 * bar_frames);
  const auto onsets = find_onsets(studio.sound().left);
  REQUIRE(onsets.size() == 1);
  // The recordings fade in just before the passage.
  CHECK(onsets.front().frame > bar_frames);
  CHECK(onsets.front().frame < bar_frames + studio::reaction);
}

TEST_CASE("[SR-fed316/AK-y8yb] The count-in has the beat of the place where the round starts") {
  constexpr std::int64_t eighth_frames = 9'600;
  Studio studio;
  studio.load({.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 500'000},
                                 {.tick = bar, .microseconds_per_quarter = 400'000}},
               .meters = {{.tick = 0, .numerator = 4, .denominator = 4},
                          {.tick = bar, .numerator = 6, .denominator = 8}}});
  studio.play({.ranges = {{.start = 0, .end = 3 * bar}}, .count_in_beats = 6}, bar);
  studio.render(12 * eighth_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 12);
  CHECK(kinds_of(clicks) == "1xxxxx1xxxxx");
  CHECK(is_grid(clicks, eighth_frames));
  CHECK(studio.position(clicks[5].frame).state == SL_STATE_COUNT_IN);
  CHECK(studio.position(clicks[6].frame).state == SL_STATE_PLAYING);
}

TEST_CASE(
    "[SR-e4e622/AK-cx4q] A recording follows the rate of a round that begins where the last one "
    "ends") {
  std::vector<float> band(static_cast<std::size_t>(4 * bar_frames), 0.0F);
  for (std::size_t frame = 0; frame < band.size(); ++frame) {
    const std::size_t place = frame % static_cast<std::size_t>(quarter_frames);
    band[frame] = place < 480 ? 0.5F * std::cos(0.9F * static_cast<float>(place)) : 0.0F;
  }
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load({.band_left = band, .band_right = band});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.set_next({.ranges = {{.start = bar, .end = 2 * bar}}, .rate = 0.5});
  studio.render(3 * bar_frames);
  // The strokes of the second round lie two quarters apart.
  const std::int64_t third =
      studio::find_louder(studio.sound().left, bar_frames + (3 * quarter_frames), 0.1F);
  const std::int64_t begin = studio::find_louder(studio.sound().left, 3 * quarter_frames, 0.1F);
  CHECK(std::abs(third - begin - (5 * quarter_frames)) <= 48);
}
