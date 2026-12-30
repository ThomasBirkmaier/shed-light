#include <atomic>
#include <catch_amalgamated.hpp>
#include <chrono>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>
#include <thread>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::is_grid;
using studio::is_near;
using studio::kinds_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

}  // namespace

TEST_CASE("[SR-cb4f4b/AK-jyyq] A change of the rate keeps the place") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(60'000);
  studio.set_rate(0.5);
  studio.render(60'000);
  double last = studio.position(50'000).tick;
  bool has_jumped = false;
  for (std::int64_t frame = 50'100; frame <= 70'000; frame += 100) {
    const double tick = studio.position(frame).tick;
    // 100 frames are 2 ticks at the original tempo.
    has_jumped = has_jumped || tick < last || tick > last + 2.001;
    last = tick;
  }
  CHECK_FALSE(has_jumped);
  CHECK(studio.position(50'000).rate == Catch::Approx(1.0));
  CHECK(studio.position(70'000).rate == Catch::Approx(0.5));
  CHECK(studio.position(80'000).tick - studio.position(70'000).tick == Catch::Approx(100.0));
}

TEST_CASE("[SR-cb4f4b/AK-ptyc] The clicks follow a change of the rate") {
  // The song and the round each start with a fade of 384 frames.
  constexpr std::int64_t start = std::int64_t{2} * 384;
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(start + quarter_frames);
  studio.set_rate(0.5);
  studio.render(4 * quarter_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 3);
  CHECK(is_near(clicks[1].frame - clicks[0].frame, quarter_frames));
  CHECK(is_near(clicks[2].frame - clicks[1].frame, 2 * quarter_frames));
}

TEST_CASE("[SR-cb4f4b/AK-yhyq] A changed rate holds for the next pass") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(quarter_frames / 2);
  studio.set_rate(0.5);
  studio.render(4 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() >= 8);
  CHECK(is_grid(std::span{clicks}.subspan(1), 2.0 * static_cast<double>(quarter_frames)));
}

TEST_CASE("[SR-ed505a/AK-pn9s] A stop is silent after a moment") {
  // A change of the place or of the tempo just before the stop.
  const auto [offset, rate] =
      GENERATE(table<double, double>({{0.0, 1.0}, {0.01, 1.0}, {0.0, 0.9}}));
  Studio studio;
  studio.set_levels(1.0, 1.0, 1.0);
  const std::vector<float> band(static_cast<std::size_t>(2 * bar_frames), 0.25F);
  studio.load({.band_left = band, .band_right = band, .drums_left = band, .drums_right = band});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(quarter_frames + 1500);
  if (offset > 0.0) {
    studio.set_band_offset(offset);
  }
  if (rate < 1.0) {
    studio.set_rate(rate);
  }
  studio.stop();
  const std::int64_t stopped = studio.frame();
  studio.render(bar_frames);
  const std::span<const float> left{studio.sound().left};
  const std::span<const float> right{studio.sound().right};
  const auto end = static_cast<std::size_t>(stopped + studio::completion);
  CHECK(studio::peak_of(left.first(static_cast<std::size_t>(stopped)).last(100)) > 0.1F);
  CHECK(studio::peak_of(left.subspan(end)) <= 0.0F);
  CHECK(studio::peak_of(right.subspan(end)) <= 0.0F);
}

TEST_CASE("[SR-ed505a/AK-yv12] A stop keeps the place") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(60'000);
  studio.stop();
  const double playing = studio.position(studio.frame()).tick;
  studio.render(bar_frames);
  const sl_position position = studio.position(studio.frame());
  CHECK(position.state == SL_STATE_STOPPED);
  CHECK(position.rate == Catch::Approx(0.0));
  // The song goes on while it fades out, at 0.02 ticks per frame.
  CHECK(position.tick >= playing);
  CHECK(position.tick < playing + (0.02 * studio::reaction));
}

TEST_CASE("[SR-ed505a/AK-dp31] A stopped round goes on from its place") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(60'000);
  studio.stop();
  studio.render(quarter_frames);
  const auto place = std::llround(studio.position(studio.frame()).tick);
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}}, place);
  studio.render(bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() > 4);
  // Three beats before the stop, then the fourth.
  CHECK(studio.position(clicks[3].frame).tick == Catch::Approx(3 * quarter).margin(0.1));
}

TEST_CASE("[SR-eda422/AK-mnhy] The reported place is the one that sounds") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .rate = 0.75});
  studio.render(2 * bar_frames);
  std::int64_t expected = 0;
  const auto clicks = find_onsets(studio.sound().left);
  CHECK(clicks.size() == 4);
  for (const auto& click : clicks) {
    // 4 frames are 0.06 ticks at this rate.
    CHECK(studio.position(click.frame).tick ==
          Catch::Approx(static_cast<double>(expected)).margin(0.06));
    expected += quarter;
  }
}

TEST_CASE("[SR-eda422/AK-s056] Places of the past stay known") {
  Studio studio;
  studio.load({});
  studio.render(1000);
  studio.play({.ranges = {{.start = 0, .end = quarter}}, .identifier = 1});
  studio.set_next({.ranges = {{.start = bar, .end = 2 * bar}}, .identifier = 2});
  studio.render(quarter_frames / 2);
  studio.set_rate(0.5);
  studio.render(2 * quarter_frames);
  studio.stop();
  studio.render(quarter_frames);
  REQUIRE(studio.frame() < 2 * static_cast<std::int64_t>(studio::sample_rate));

  const sl_position fast = studio.position(1000 + 6000);
  CHECK(fast.rate == Catch::Approx(1.0));
  CHECK(fast.round_identifier == 1);
  CHECK(fast.tick == Catch::Approx(110.9).margin(1.0));

  const sl_position slow = studio.position(1000 + 24'000);
  CHECK(slow.rate == Catch::Approx(0.5));
  CHECK(slow.round_identifier == 1);
  CHECK(slow.tick == Catch::Approx(351.6).margin(1.0));

  const sl_position next = studio.position(1000 + 48'000);
  CHECK(next.rate == Catch::Approx(1.0));
  CHECK(next.round_identifier == 2);
  CHECK(next.state == SL_STATE_PLAYING);

  CHECK(studio.position(studio.frame()).state == SL_STATE_STOPPED);
}

TEST_CASE("[SR-eda422/AK-qgjc] The count-in reports its beat") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .count_in_beats = 4});
  studio.render(bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() >= 3);
  const sl_position position = studio.position(clicks[2].frame + 100);
  CHECK(position.state == SL_STATE_COUNT_IN);
  CHECK(position.count_in_beat == 3);
  CHECK(position.count_in_beats == 4);
  CHECK(position.tick == Catch::Approx(bar));
}

TEST_CASE("[SR-eda422/AK-w6hc] Each start of a round is counted") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(3 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 12);
  CHECK(studio.position(clicks[3].frame).round_count == 1);
  CHECK(studio.position(clicks[4].frame).round_count == 2);
  CHECK(studio.position(clicks[8].frame).round_count == 3);
}

TEST_CASE("[SR-eda422/AK-g6hb] The clock names the newest block") {
  Studio studio;
  CHECK(sl_engine_clock(studio.engine()).frame == 0);
  studio.set_block_size(100);
  studio.render(1000);
  const sl_clock clock = sl_engine_clock(studio.engine());
  CHECK(clock.frame == 900);
  CHECK(clock.host_time == 900'000);
}

TEST_CASE("[SR-3106f5/AK-tkxg] Rounds play from the song loaded last") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(quarter_frames / 2);
  studio.load({.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 1'000'000}}});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(3 * bar_frames);
  const auto clicks = find_onsets(studio.sound().left);
  REQUIRE(clicks.size() == 5);
  CHECK(kinds_of(clicks) == "11xxx");
  CHECK(is_grid(std::span{clicks}.subspan(1), studio::sample_rate));
}

TEST_CASE("[SR-3106f5/AK-qcx9] A song loaded last stays, even if an earlier one takes longer") {
  constexpr std::size_t long_frames = 960'000;
  constexpr std::chrono::milliseconds head_start{20};
  Studio studio;
  Song long_song;
  long_song.band_left.assign(long_frames, 0.25F);
  long_song.band_right = long_song.band_left;
  std::atomic<bool> has_begun{false};
  std::thread loading{[&]() -> void {
    has_begun = true;
    studio.load(long_song);
  }};
  while (!has_begun) {
    std::this_thread::yield();
  }
  std::this_thread::sleep_for(head_start);
  studio.load({.end_tick = bar});
  loading.join();
  const studio::Round second_bar{.ranges = {{.start = bar, .end = 2 * bar}}};
  const sl_round round = second_bar.view();
  // Only the long song has this bar.
  CHECK(sl_engine_play(studio.engine(), &round, bar) == SL_STATUS_INVALID_ARGUMENT);
}

TEST_CASE("[SR-3106f5/AK-z2q9] Another song starts from nothing") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(quarter_frames);
  studio.load({});
  CHECK(studio.position(studio.frame()).state == SL_STATE_STOPPED);
  CHECK(studio.position(studio.frame()).tick == Catch::Approx(0.0));
  studio.render(quarter_frames);
  CHECK(studio.position(studio.frame()).state == SL_STATE_STOPPED);
  CHECK(studio.position(studio.frame()).tick == Catch::Approx(0.0));
}

TEST_CASE("[SR-ed505a/AK-pn9s] A beat right after a stop does not sound") {
  const std::int64_t early = GENERATE(48, 96, 192, 336);
  Studio studio;
  studio.load({});
  studio.render(studio::reaction);
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  // The round starts after a fade of 384 frames.
  studio.render(384 + quarter_frames - early);
  studio.stop();
  studio.render(bar_frames);
  CHECK(find_onsets(studio.sound().left).size() == 1);
}

TEST_CASE("[SR-eda422/AK-kw26] The reported place never lies behind the end of the loop") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = quarter}}, .repeats = true});
  studio.render(quarter_frames / 2);
  // The app asks ahead by the latency of the output.
  CHECK(studio.position(studio.frame() + quarter_frames).tick == Catch::Approx(quarter));
}
