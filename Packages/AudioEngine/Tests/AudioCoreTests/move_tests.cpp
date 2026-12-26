#include <algorithm>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <numbers>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::is_grid;
using studio::is_near;
using studio::kinds_of;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::reaction;
using studio::Round;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;
constexpr std::int64_t millisecond = 48;
/// The song and the round each start with a fade of 8 ms.
constexpr std::int64_t start = std::int64_t{16} * millisecond;

/// A song of 16 bars that sounds everywhere and has no two places alike.
auto full_song() -> Song {
  Song song;
  song.band_left = studio::unique_band(16 * bar_frames, 0.4F);
  song.band_right = song.band_left;
  return song;
}

/// The largest difference between two sounds of the same length.
auto difference_of(std::span<const float> left, std::span<const float> right) -> float {
  float difference = 0.0F;
  for (std::size_t index = 0; index < left.size(); ++index) {
    difference = std::max(difference, std::abs(left[index] - right[index]));
  }
  return difference;
}

}  // namespace

TEST_CASE("[SR-e8c502/AK-n6p0] A loop with another end sounds as if it had always been so") {
  // At two of the rates, the places from here on have no exact number.
  const double rate = GENERATE(0.6, 0.8, 1.0);
  constexpr std::int64_t moment = 44'444;
  const Round shorter{
      .ranges = {{.start = bar, .end = 2 * bar}}, .rate = rate, .repeats = true, .identifier = 1};
  const Round longer{
      .ranges = {{.start = bar, .end = 3 * bar}}, .rate = rate, .repeats = true, .identifier = 2};
  const bool grows = GENERATE(true, false);
  const Round& before = grows ? shorter : longer;
  const Round& after = grows ? longer : shorter;
  const Song song = full_song();
  Studio moved;
  Studio expected;
  for (Studio* const studio : {&moved, &expected}) {
    studio->set_levels(1.0, 1.0, 1.0);
    studio->load(song);
  }
  moved.play(before);
  expected.play(after);
  moved.render(moment);
  moved.move(after);
  expected.render(moment);
  for (Studio* const studio : {&moved, &expected}) {
    studio->render(5 * bar_frames);
  }
  CHECK(difference_of(moved.sound().left, expected.sound().left) <= 1.0e-6F);
  const std::int64_t soon = moment + reaction;
  CHECK(moved.position(soon).round_identifier == 2 - (grows ? 0U : 1U));
  CHECK(moved.position(soon).round_count == 1);
  CHECK(moved.position(moved.frame()).round_count ==
        expected.position(expected.frame()).round_count);
}

TEST_CASE("[SR-e8c502/AK-gqt0] A loop somewhere else starts at once") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true, .identifier = 1});
  studio.render(start + (quarter_frames / 2));
  const std::int64_t moment = studio.frame();
  studio.move({.ranges = {{.start = 8 * bar, .end = 9 * bar}},
               .count_in_beats = 4,
               .repeats = true,
               .identifier = 2});
  studio.render(3 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left, moment);
  REQUIRE(clicks.size() == 3);
  CHECK(clicks[0].frame <= moment + reaction);
  CHECK(kinds_of(clicks) == "1xx");
  CHECK(is_grid(clicks, quarter_frames));
  const sl_position position = studio.position(clicks[0].frame);
  CHECK(position.state == SL_STATE_PLAYING);
  CHECK(position.tick == Catch::Approx(8 * bar).margin(0.1));
  CHECK(position.round_identifier == 2);
  CHECK(position.round_count == 2);
}

TEST_CASE("[SR-e8c502/AK-h5rj] The next pass follows the changed round") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}, .repeats = true});
  studio.render(start + quarter_frames + (quarter_frames / 2));
  studio.move({.ranges = {{.start = quarter, .end = bar}}, .count_in_beats = 2, .repeats = true});
  studio.render(8 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(kinds_of(clicks) == "1xxx1xxxx1");
  CHECK(is_grid(clicks, quarter_frames));
  REQUIRE(clicks.size() == 10);
  CHECK(studio.position(clicks[5].frame).state == SL_STATE_COUNT_IN);
  CHECK(studio.position(clicks[6].frame).tick == Catch::Approx(quarter).margin(0.1));
  CHECK(studio.position(clicks[6].frame).round_count == 2);
}

TEST_CASE("[SR-e8c502/AK-j8pm] A changed round brings its rate") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(start + quarter_frames);
  studio.move({.ranges = {{.start = 0, .end = bar}}, .rate = 0.5});
  studio.render(8 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 4);
  CHECK(is_near(clicks[1].frame - clicks[0].frame, quarter_frames));
  CHECK(is_grid(std::span{clicks}.subspan(1), 2.0 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-e8c502/AK-yqzf] A changed round no longer gives way to the next one") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true, .identifier = 1});
  studio.set_next({.ranges = {{.start = 8 * bar, .end = 9 * bar}}, .identifier = 2});
  studio.render(quarter_frames);
  studio.move({.ranges = {{.start = 0, .end = bar / 2}}, .repeats = true, .identifier = 3});
  studio.render(4 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 5);
  CHECK(kinds_of(clicks) == "1x1x1");
  CHECK(is_grid(clicks, quarter_frames));
  CHECK(studio.position(clicks.back().frame).round_identifier == 3);
}

TEST_CASE("[SR-e8c502/AK-rjxv] A loop whose end has just come starts again") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(start + (quarter_frames / 2));
  const std::int64_t moment = studio.frame();
  // A tick lasts 50 frames, so the end is 4 ms away.
  studio.move({.ranges = {{.start = 0, .end = (quarter / 2) + 4}}, .repeats = true});
  studio.render(quarter_frames / 4);
  const auto clicks = find_onsets(studio.sound().left, moment);
  REQUIRE(clicks.size() == 1);
  CHECK(clicks[0].frame <= moment + reaction);
  CHECK(studio.position(clicks[0].frame).round_count == 2);
  CHECK(studio.position(clicks[0].frame).tick == Catch::Approx(0.0).margin(0.1));
}

TEST_CASE("[SR-e8c502/AK-jtpf] A count-in goes on if its place stays in the round") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .count_in_beats = 4, .repeats = true});
  studio.render(start + quarter_frames + (quarter_frames / 2));
  const std::int64_t moment = studio.frame();
  SECTION("inside") {
    studio.move({.ranges = {{.start = bar - quarter, .end = 2 * bar}}, .repeats = true});
    studio.render(8 * quarter_frames);
    const auto clicks = find_onsets(studio.sound().left);
    CHECK(kinds_of(clicks) == "1xxx1xxxx1");
    CHECK(is_grid(clicks, quarter_frames));
    REQUIRE(clicks.size() == 10);
    CHECK(studio.position(clicks[3].frame).count_in_beat == 4);
    CHECK(studio.position(clicks[4].frame).tick == Catch::Approx(bar).margin(0.1));
    CHECK(studio.position(clicks[8].frame).tick == Catch::Approx(bar - quarter).margin(0.1));
  }
  SECTION("outside") {
    studio.move({.ranges = {{.start = 4 * bar, .end = 5 * bar}}, .count_in_beats = 4});
    studio.render(3 * quarter_frames);
    const auto clicks = find_onsets(studio.sound().left, moment);
    REQUIRE(clicks.size() == 3);
    CHECK(clicks[0].frame <= moment + reaction);
    CHECK(studio.position(clicks[0].frame).state == SL_STATE_PLAYING);
    CHECK(studio.position(clicks[0].frame).tick == Catch::Approx(4 * bar).margin(0.1));
  }
}

TEST_CASE("[SR-e8c502/AK-xpgv] A loop that is dragged never falls silent") {
  const double rate = GENERATE(0.5, 1.0);
  Studio studio;
  studio.set_levels(1.0, 1.0, 0.0);
  studio.load(full_song());
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .rate = rate, .repeats = true});
  studio.render(quarter_frames);
  const std::int64_t first = studio.frame();
  constexpr std::int64_t moves = 30;
  constexpr std::int64_t length = quarter / 2;
  std::int64_t last_start = 0;
  for (std::int64_t move = 0; move < moves; ++move) {
    last_start = bar + (((move * 7) % 12) * (quarter / 4));
    studio.move({.ranges = {{.start = last_start, .end = last_start + length}},
                 .rate = rate,
                 .repeats = true,
                 .identifier = static_cast<std::uint64_t>(move)});
    studio.render(100 * millisecond);
  }
  std::vector<float> peaks;
  for (std::int64_t frame = first; frame + millisecond <= studio.frame(); frame += millisecond) {
    peaks.push_back(peak_of(std::span<const float>{studio.sound().left}.subspan(
        static_cast<std::size_t>(frame), static_cast<std::size_t>(millisecond))));
  }
  CHECK(std::ranges::min(peaks) >= 0.1F);
  const sl_position position = studio.position(studio.frame());
  CHECK(position.round_identifier == moves - 1);
  CHECK(position.tick >= static_cast<double>(last_start));
  CHECK(position.tick <= static_cast<double>(last_start + length));
}

TEST_CASE("[SR-e8c502/AK-xpgv] A loop that is dragged makes no click in a steady tone") {
  constexpr double hertz = 440.0;
  constexpr float level = 0.4F;
  constexpr double turn = 2.0 * std::numbers::pi * hertz / studio::sample_rate;
  Song song;
  for (std::int64_t frame = 0; frame < 4 * bar_frames; ++frame) {
    song.band_left.push_back(level *
                             static_cast<float>(std::sin(turn * static_cast<double>(frame))));
  }
  song.band_right = song.band_left;
  Studio studio;
  studio.set_levels(1.0, 1.0, 0.0);
  studio.load(song);
  const Round whole{.ranges = {{.start = 0, .end = 4 * bar}}, .repeats = true};
  studio.play(whole);
  for (std::int64_t move = 0; move < 60; ++move) {
    studio.render((80 * millisecond) + move);
    // The new end comes up to 1 ms after the place that sounds, each time a frame nearer.
    const double place = studio.position(studio.frame() + millisecond).tick;
    studio.move(
        {.ranges = {{.start = 0, .end = static_cast<std::int64_t>(place) + 1}}, .repeats = true});
    studio.render(20 * millisecond);
    studio.move(whole);
  }
  float largest_step = 0.0F;
  const std::vector<float>& sound = studio.sound().left;
  for (std::size_t index = 1; index < sound.size(); ++index) {
    largest_step = std::max(largest_step, std::abs(sound[index] - sound[index - 1]));
  }
  CHECK(peak_of(sound) > 0.9F * level);
  CHECK(largest_step <= 2.0F * static_cast<float>(turn) * level);
}

TEST_CASE("[SR-e8c502/AK-d7j0] A move at the very end of a pass holds from the next one on") {
  const bool repeats = GENERATE(false, true);
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = repeats, .identifier = 1});
  studio.render(start + bar_frames - (4 * millisecond));
  studio.move({.ranges = {{.start = 0, .end = 2 * bar}}, .repeats = repeats, .identifier = 2});
  studio.render(3 * bar_frames / 2);
  const sl_position position = studio.position(studio.frame());
  CHECK(position.state == (repeats ? SL_STATE_PLAYING : SL_STATE_ENDED));
  CHECK(position.round_identifier == (repeats ? 2 : 1));
  CHECK(position.round_count == (repeats ? 2 : 1));
  CHECK(position.tick > static_cast<double>(bar) - 1.0);
}

TEST_CASE("[SR-e8c502/AK-s1pr] Nothing starts when a round is changed while nothing plays") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(start + (quarter_frames / 2));
  studio.stop();
  studio.render(quarter_frames);
  const std::int64_t moment = studio.frame();
  const sl_position before = studio.position(moment);
  studio.move({.ranges = {{.start = 0, .end = 2 * bar}}, .identifier = 2});
  studio.render(quarter_frames);
  CHECK(find_onsets(studio.sound().left, moment).empty());
  const sl_position after = studio.position(studio.frame());
  CHECK(after.state == SL_STATE_STOPPED);
  CHECK(after.tick == Catch::Approx(before.tick));
  CHECK(after.round_identifier == before.round_identifier);
  CHECK(after.round_count == before.round_count);
}
