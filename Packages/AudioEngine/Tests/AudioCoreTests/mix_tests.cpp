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
using studio::Onset;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;
constexpr double second = studio::sample_rate;

/// A recording in which no two places are alike and that stays below a level.
auto unique_band(std::int64_t frames, float level) -> std::vector<float> {
  std::vector<float> band;
  std::uint32_t state = 1;
  for (std::int64_t frame = 0; frame < frames; ++frame) {
    state = (state * 48271U) % 2147483647U;
    band.push_back(level * ((2.0F * static_cast<float>(state) / 2147483647.0F) - 1.0F));
  }
  return band;
}

/// A song with a recording on both sides.
auto song_with(const std::vector<float>& band, double offset_seconds = 0.0) -> Song {
  Song song;
  song.band_left = band;
  song.band_right = band;
  song.band_offset_seconds = offset_seconds;
  return song;
}

/// How far the recording sounds behind its place in the song, in frames, found by comparing
/// a stretch of the output with the recording around that place.
auto lag_of(const Studio& studio, std::span<const float> band, std::int64_t frame,
            double offset_seconds) -> std::int64_t {
  constexpr std::int64_t reach = 200;
  constexpr std::size_t length = 1000;
  const double seconds = studio.position(frame).seconds + offset_seconds;
  const std::int64_t place = std::llround(seconds * second);
  const auto output =
      std::span{studio.sound().left}.subspan(static_cast<std::size_t>(frame), length);
  std::int64_t best = reach;
  float best_error = 1.0e9F;
  for (std::int64_t lag = -reach; lag <= reach; ++lag) {
    const auto source = band.subspan(static_cast<std::size_t>(place - lag), length);
    float error = 0.0F;
    for (std::size_t index = 0; index < length; ++index) {
      error = std::max(error, std::abs(source[index] - output[index]));
    }
    if (error < best_error) {
      best_error = error;
      best = lag;
    }
  }
  CHECK(best_error < 1.0e-3F);
  return best;
}

}  // namespace

TEST_CASE("[SR-0cbd9c/AK-hjx5] The recording plays in time with the song") {
  const auto band = unique_band(4 * bar_frames, 0.4F);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = bar, .end = 3 * bar}}});
  studio.render(bar_frames);
  CHECK(std::abs(lag_of(studio, band, 30'000, 0.0)) <= studio::tolerance);
}

TEST_CASE("[SR-0cbd9c/AK-xnq5] A recording can start before the song") {
  const auto band = unique_band(2 * bar_frames, 0.4F);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band, 0.1));
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  CHECK(std::abs(lag_of(studio, band, 5'000, 0.1)) <= studio::tolerance);
}

TEST_CASE("[SR-0cbd9c/AK-trvf] A recording can start after the song") {
  const auto band = unique_band(2 * bar_frames, 0.4F);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band, -0.1));
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  const auto onsets = find_onsets(studio.sound().left);
  REQUIRE(onsets.size() == 1);
  CHECK(studio.position(onsets.front().frame).seconds == Catch::Approx(0.1).margin(0.0001));
  CHECK(std::abs(lag_of(studio, band, 12'000, -0.1)) <= studio::tolerance);
}

TEST_CASE("[SR-0cbd9c/AK-h7nj] The song plays on after the end of the recording") {
  Studio studio;
  studio.set_levels(1.0, 0.0, 1.0);
  studio.load(song_with(unique_band(quarter_frames, 0.4F)));
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(2 * bar_frames);
  CHECK(studio::kinds_of(find_onsets(studio.sound().left, 2 * quarter_frames)) == "xx1xxx");
}

TEST_CASE("[SR-0cbd9c/AK-m3k6] The recording keeps time at half the tempo") {
  constexpr std::int64_t beats = 8;
  constexpr std::int64_t stroke_frames = 2'400;
  constexpr double millisecond = 48.0;
  std::vector<float> band(static_cast<std::size_t>(beats * quarter_frames), 0.0F);
  for (std::int64_t frame = 0; frame < beats * quarter_frames; ++frame) {
    const std::int64_t place = frame % quarter_frames;
    const float fade = 1.0F - (static_cast<float>(place) / static_cast<float>(stroke_frames));
    band[static_cast<std::size_t>(frame)] =
        0.5F * std::max(fade, 0.0F) * std::cos(static_cast<float>(place) * 0.1F);
  }
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = 0.5});
  studio.render(2 * beats * quarter_frames);
  // The start of the round fades in over the first stroke.
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = 2 * beat * quarter_frames;
    const std::int64_t stroke =
        studio::find_louder(studio.sound().left, place - (quarter_frames / 2), 0.1F);
    CHECK(std::abs((studio.position(stroke).seconds * second) -
                   static_cast<double>(beat * quarter_frames)) <= millisecond);
  }
}

TEST_CASE("[SR-80884b/AK-p5s9] An attack on the first tick keeps its level in each pass") {
  std::vector<float> band(static_cast<std::size_t>(4 * bar_frames), 0.0F);
  float level = 0.8F;
  for (float& sample : std::span{band}.subspan(bar_frames, 2000)) {
    sample = level;
    level *= -0.99F;
  }
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = bar, .end = 2 * bar}}, .repeats = true});
  studio.render(3 * bar_frames);
  const auto attacks = find_onsets(studio.sound().left);
  CHECK(attacks.size() == 3);
  for (const auto& attack : attacks) {
    CHECK(attack.peak >= 0.9F * 0.8F);
  }
}

TEST_CASE("[SR-4ec60d/AK-vht3] Each part has its own level") {
  Song song = song_with(std::vector<float>(static_cast<std::size_t>(2 * bar_frames), 0.25F));
  song.hits = {{.tick = 720, .drum = SL_DRUM_OTHER, .velocity = 100}};
  const auto onsets_with = [&](double band, double drums, double click) -> std::vector<Onset> {
    Studio studio;
    studio.set_levels(band, drums, click);
    studio.load(song);
    studio.play({.ranges = {{.start = 0, .end = bar}}});
    studio.render(bar_frames);
    return find_onsets(studio.sound().left);
  };
  const auto band = onsets_with(1.0, 0.0, 0.0);
  REQUIRE(band.size() == 1);
  CHECK(band.front().peak == Catch::Approx(0.25F));
  const auto drums = onsets_with(0.0, 1.0, 0.0);
  REQUIRE(drums.size() == 1);
  CHECK(drums.front().frame > quarter_frames);
  CHECK(studio::kinds_of(onsets_with(0.0, 0.0, 1.0)) == "1xxx");
}

TEST_CASE("[SR-4ec60d/AK-tts6] Half the level gives half the sound") {
  const auto band = unique_band(bar_frames, 0.8F);
  const auto sound_at = [&](double level) -> std::vector<float> {
    Studio studio;
    studio.set_levels(level, 0.0, 0.0);
    studio.load(song_with(band));
    studio.play({.ranges = {{.start = 0, .end = bar}}});
    studio.render(bar_frames / 2);
    return studio.sound().left;
  };
  const auto loud = sound_at(1.0);
  const auto quiet = sound_at(0.5);
  CHECK(peak_of(loud) > 0.7F);
  CHECK(std::ranges::equal(loud, quiet, [](float left, float right) -> bool {
    return std::abs((0.5F * left) - right) <= 0.01F * std::abs(right);
  }));
}

TEST_CASE("[SR-d504a6/AK-z7t0] The sum of loud parts stays below full scale") {
  Song song = song_with(unique_band(2 * bar_frames, 1.0F));
  for (std::int64_t tick = 0; tick < 2 * bar; tick += quarter) {
    for (int drum = SL_DRUM_KICK; drum <= SL_DRUM_OTHER; ++drum) {
      song.hits.push_back({.tick = tick, .drum = static_cast<sl_drum>(drum), .velocity = 127});
    }
  }
  Studio studio;
  studio.set_levels(4.0, 4.0, 4.0);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(2 * bar_frames);
  CHECK(peak_of(studio.sound().left) > 0.9F);
  CHECK(peak_of(studio.sound().left) <= 1.0F);
  CHECK(peak_of(studio.sound().right) <= 1.0F);
}

TEST_CASE("[SR-d504a6/AK-mkb9] A quiet part keeps its level") {
  const auto peak_at = [](double level) -> float {
    Studio studio;
    studio.set_levels(0.0, 0.0, level);
    studio.load({});
    studio.play({.ranges = {{.start = 0, .end = bar}}});
    studio.render(bar_frames);
    return peak_of(studio.sound().left);
  };
  const float full = peak_at(1.0);
  CHECK(full > 0.4F);
  CHECK(full < 0.5F);
  CHECK(peak_at(0.25) == Catch::Approx(0.25F * full).epsilon(0.001));
}
