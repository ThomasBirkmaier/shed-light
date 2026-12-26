#include <algorithm>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::is_near;
using studio::Onset;
using studio::quarter;
using studio::quarter_frames;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

/// The left side of a song from its start, with the drums alone.
auto drums_of(const std::vector<sl_drum_hit>& hits) -> std::vector<float> {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = hits});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  return studio.sound().left;
}

/// Checks that a hit ends an open hi-hat.
void check_choke(sl_drum drum) {
  constexpr std::int64_t open_tick = quarter;
  constexpr std::int64_t close_tick = std::int64_t{3} * quarter / 2;
  const sl_drum_hit open{.tick = open_tick, .drum = SL_DRUM_HAT_OPEN, .velocity = 100};
  const sl_drum_hit close{.tick = close_tick, .drum = drum, .velocity = 100};
  const auto both = drums_of({open, close});
  const auto alone = drums_of({close});
  const std::vector<Onset> onsets = find_onsets(alone);
  REQUIRE(onsets.size() == 1);
  const auto closed = static_cast<std::size_t>(onsets.front().frame);
  CHECK(std::abs(both[closed - 1]) > 0.0F);
  const auto end = static_cast<std::ptrdiff_t>(closed) + studio::reaction;
  CHECK(std::equal(both.begin() + end, both.end(), alone.begin() + end));
}

/// A side stick on every beat of four bars.
auto steady_hits() -> std::vector<sl_drum_hit> {
  std::vector<sl_drum_hit> hits;
  hits.reserve(16);
  for (std::int64_t tick = 0; tick < 4 * bar; tick += quarter) {
    hits.push_back({.tick = tick, .drum = SL_DRUM_OTHER, .velocity = 100});
  }
  return hits;
}

}  // namespace

TEST_CASE("[SR-ba5874/AK-pbv9] A hit sounds at its tick") {
  // Eighth, dotted eighth, triplet and a tick off the grid.
  const std::vector<std::int64_t> ticks{0, 240, 600, 1120, 1441};
  std::vector<sl_drum_hit> hits;
  hits.reserve(ticks.size());
  for (const std::int64_t tick : ticks) {
    hits.push_back({.tick = tick, .drum = SL_DRUM_OTHER, .velocity = 100});
  }
  const auto onsets = find_onsets(drums_of(hits));
  REQUIRE(onsets.size() == ticks.size());
  for (std::size_t index = 0; index < ticks.size(); ++index) {
    CHECK(is_near(onsets[index].frame - onsets.front().frame,
                  ticks[index] * quarter_frames / quarter));
  }
}

TEST_CASE("[SR-ba5874/AK-vpt6] A harder hit is louder") {
  const auto onsets =
      find_onsets(drums_of({{.tick = 0, .drum = SL_DRUM_OTHER, .velocity = 40},
                            {.tick = 960, .drum = SL_DRUM_OTHER, .velocity = 120}}));
  REQUIRE(onsets.size() == 2);
  CHECK(onsets[1].peak > 2.0F * onsets[0].peak);
}

TEST_CASE("[SR-ba5874/AK-p4vn] Two drums sound at once") {
  const sl_drum_hit kick{.tick = 0, .drum = SL_DRUM_KICK, .velocity = 60};
  const sl_drum_hit snare{.tick = 0, .drum = SL_DRUM_SNARE, .velocity = 60};
  const auto both = drums_of({kick, snare});
  const auto first = drums_of({kick});
  const auto second = drums_of({snare});
  CHECK(studio::peak_of(first) > 0.05F);
  CHECK(studio::peak_of(second) > 0.05F);
  bool is_sum = true;
  for (std::size_t index = 0; index < both.size(); ++index) {
    is_sum = is_sum && std::abs(both[index] - first[index] - second[index]) < 1.0e-6F;
  }
  CHECK(is_sum);
}

TEST_CASE("[SR-ba5874/AK-s6h5] The drums follow another drum part at once") {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = steady_hits()});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(5 * quarter_frames / 2);
  const std::vector<sl_drum_hit> hits{{.tick = 1150, .drum = SL_DRUM_OTHER, .velocity = 100},
                                      {.tick = 1680, .drum = SL_DRUM_OTHER, .velocity = 100}};
  CHECK(sl_engine_set_drum_hits(studio.engine(), hits.data(), hits.size()) == SL_STATUS_OK);
  studio.render(2 * quarter_frames);
  const auto onsets = find_onsets(studio.sound().left);
  // Beats 1 to 3 of the old part, then the second hit of the new part. Its first hit was over.
  REQUIRE(onsets.size() == 4);
  CHECK(is_near(onsets[3].frame - onsets[0].frame, 1680 * quarter_frames / quarter));
}

TEST_CASE("[SR-37d243/AK-yb00] A closed hi-hat ends an open one") {
  check_choke(SL_DRUM_HAT_CLOSED);
}

TEST_CASE("[SR-37d243/AK-ww3k] The pedal ends an open hi-hat") { check_choke(SL_DRUM_HAT_PEDAL); }

TEST_CASE("[SR-ffaf91/AK-zvk4] A round can leave out the drums") {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = steady_hits()});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .plays_drums = false});
  studio.render(bar_frames);
  CHECK(find_onsets(studio.sound().left).empty());
}

TEST_CASE("[SR-ffaf91/AK-wsf8] The next round can leave out the drums") {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = steady_hits()});
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.set_next({.ranges = {{.start = bar, .end = 2 * bar}}, .plays_drums = false});
  studio.render(2 * bar_frames);
  CHECK(find_onsets(studio.sound().left).size() == 4);
}

TEST_CASE("[SR-9e9aa5/AK-sn9v] Drums switched off fall silent and the click goes on") {
  const auto play = [](bool switches_off) -> std::vector<float> {
    Studio studio;
    studio.set_levels(0.0, 1.0, 1.0);
    studio.load({.hits = {{.tick = 960, .drum = SL_DRUM_CRASH_LEFT, .velocity = 100},
                          {.tick = 1200, .drum = SL_DRUM_SNARE, .velocity = 100}}});
    studio.play({.ranges = {{.start = 0, .end = bar}}, .plays_drums = switches_off});
    studio.render(9 * quarter_frames / 4);
    if (switches_off) {
      CHECK(sl_engine_set_plays_drums(studio.engine(), false) == SL_STATUS_OK);
    }
    studio.render(bar_frames);
    return studio.sound().left;
  };
  const auto switched = play(true);
  const auto without = play(false);
  constexpr std::int64_t end = (9 * quarter_frames / 4) + studio::reaction;
  CHECK_FALSE(std::equal(switched.begin(), switched.begin() + end, without.begin()));
  CHECK(std::equal(switched.begin() + end, switched.end(), without.begin() + end));
  CHECK(find_onsets(without, end).size() == 1);
}

TEST_CASE("[SR-9e9aa5/AK-x2g9] Drums switched on play from the next hit on") {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = steady_hits()});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .plays_drums = false});
  studio.render(5 * quarter_frames / 2);
  CHECK(sl_engine_set_plays_drums(studio.engine(), true) == SL_STATUS_OK);
  studio.render(bar_frames);
  const auto onsets = find_onsets(studio.sound().left);
  REQUIRE(onsets.size() == 1);
  CHECK(studio.position(onsets.front().frame).tick == Catch::Approx(3 * quarter).margin(0.1));
}

TEST_CASE("[SR-9e9aa5/AK-gpc5] Drums stay switched off in the next pass") {
  Studio studio;
  studio.set_levels(0.0, 1.0, 0.0);
  studio.load({.hits = steady_hits()});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(7 * quarter_frames / 2);
  CHECK(sl_engine_set_plays_drums(studio.engine(), false) == SL_STATUS_OK);
  studio.render(bar_frames);
  CHECK(find_onsets(studio.sound().left).size() == 4);
}
