#include <algorithm>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <numbers>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::find_onsets;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;

namespace {

constexpr std::int64_t beats = 8;
constexpr std::int64_t frames = beats * quarter_frames;
constexpr std::int64_t millisecond = 48;
constexpr float stroke_level = 0.5F;
constexpr double tone_hertz = 440.0;
constexpr float tone_level = 0.5F;

/// A tone over the whole song.
auto tone(double hertz, float level) -> std::vector<float> {
  std::vector<float> band;
  for (std::int64_t frame = 0; frame < frames; ++frame) {
    const double turns = hertz * static_cast<double>(frame) / studio::sample_rate;
    band.push_back(level * static_cast<float>(std::sin(2.0 * std::numbers::pi * turns)));
  }
  return band;
}

/// Adds a stroke that fades within 0.1 s to a recording.
void add_stroke(std::vector<float>& band, std::int64_t start, float level) {
  constexpr std::size_t length = 4800;
  constexpr float pitch = 0.9F;
  float place = 0.0F;
  for (float& sample : std::span{band}.subspan(static_cast<std::size_t>(start), length)) {
    const float fade = 1.0F - (place / static_cast<float>(length));
    sample += level * fade * fade * std::cos(place * pitch);
    place += 1.0F;
  }
}

/// A stroke on each beat and silence between them.
auto strokes() -> std::vector<float> {
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t beat = 0; beat < beats; ++beat) {
    add_stroke(band, beat * quarter_frames, stroke_level);
  }
  return band;
}

/// Loads a recording into an engine that plays nothing else, and starts it.
void play(const Studio& studio, const std::vector<float>& band, double rate,
          const std::vector<sl_drum_hit>& hits = {}) {
  Song song;
  song.band_left = band;
  song.band_right = band;
  song.hits = hits;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
}

/// The frame in which a place in the song sounds.
auto frame_of(const Studio& studio, std::int64_t place, double rate) -> std::int64_t {
  const double known = studio.position(quarter_frames).seconds * studio::sample_rate;
  return quarter_frames + std::llround((static_cast<double>(place) - known) / rate);
}

/// The left side from `begin` to `end`.
auto part_of(const Studio& studio, std::int64_t begin, std::int64_t end) -> std::span<const float> {
  return std::span{studio.sound().left}.subspan(static_cast<std::size_t>(begin),
                                                static_cast<std::size_t>(end - begin));
}

/// The largest difference between two sounds of the same length.
auto difference_of(std::span<const float> left, std::span<const float> right) -> float {
  float difference = 0.0F;
  for (std::size_t index = 0; index < left.size(); ++index) {
    difference = std::max(difference, std::abs(left[index] - right[index]));
  }
  return difference;
}

/// The largest distance between two samples in a row.
auto largest_step(std::span<const float> samples) -> float {
  return difference_of(samples.first(samples.size() - 1), samples.subspan(1));
}

}  // namespace

TEST_CASE("[SR-e82f54/AK-qx86] A tone keeps its pitch at each tempo") {
  const double rate = GENERATE(0.25, 0.5, 0.75, 1.5);
  Studio studio;
  play(studio, tone(tone_hertz, tone_level), rate);
  studio.render(5 * quarter_frames);
  const auto onsets = find_onsets(studio.sound().left);
  REQUIRE(onsets.size() == 1);
  CHECK(onsets.front().hertz == Catch::Approx(tone_hertz).epsilon(0.005));
}

TEST_CASE("[SR-e82f54/AK-n3dc] A slow stroke starts like the recorded one") {
  constexpr double rate = 0.5;
  const auto band = strokes();
  Studio studio;
  play(studio, band, rate);
  studio.render(2 * frames);
  const auto recorded = std::span{band}.first(static_cast<std::size_t>(10 * millisecond));
  // The start of the round fades in over the first stroke.
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = frame_of(studio, beat * quarter_frames, rate);
    float least = 1.0F;
    for (std::int64_t late = -millisecond; late <= millisecond; ++late) {
      const auto heard = part_of(studio, place + late, place + late + (10 * millisecond));
      least = std::min(least, difference_of(heard, recorded));
    }
    CHECK(least <= 0.01F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-yh39] A slow stroke is not heard before its beat") {
  constexpr double rate = 0.5;
  Studio studio;
  play(studio, strokes(), rate);
  studio.render(2 * frames);
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = frame_of(studio, beat * quarter_frames, rate);
    CHECK(peak_of(part_of(studio, place - (200 * millisecond), place - millisecond)) <=
          0.005F * stroke_level);
    CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) > 0.9F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-sf95] The drum part names the strokes that the band covers") {
  constexpr double rate = 0.5;
  constexpr float soft_level = 0.03F;
  constexpr double low_hertz = 100.0;
  constexpr std::int64_t late = 3 * millisecond;
  auto band = tone(low_hertz, tone_level);
  std::vector<sl_drum_hit> hits;
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    add_stroke(band, (beat * quarter_frames) + late, beat % 2 == 0 ? soft_level : stroke_level);
    hits.push_back({.tick = beat * quarter, .drum = SL_DRUM_SNARE, .velocity = 100});
  }
  Studio studio;
  play(studio, band, rate, hits);
  studio.render(2 * frames);
  // The difference of each sample to the mean of its neighbors holds next to nothing of the
  // low tone.
  const auto low = std::span{studio.sound().left};
  std::vector<float> high(low.size(), 0.0F);
  for (std::size_t index = 1; index + 1 < low.size(); ++index) {
    high[index] = low[index] - (0.5F * (low[index - 1] + low[index + 1]));
  }
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = frame_of(studio, (beat * quarter_frames) + late, rate);
    const std::int64_t stroke =
        studio::find_louder(high, place - (50 * millisecond), 0.2F * soft_level);
    CHECK(std::abs(stroke - place) <= millisecond);
  }
}

TEST_CASE("[SR-0cbd9c/AK-f7jp] Damaged samples do not silence the rest of the recording") {
  constexpr double rate = 0.5;
  auto band = tone(tone_hertz, tone_level);
  const auto damage = std::span{band}.subspan(quarter_frames, 3);
  damage[0] = std::numeric_limits<float>::quiet_NaN();
  damage[1] = std::numeric_limits<float>::infinity();
  damage[2] = -std::numeric_limits<float>::infinity();
  Studio studio;
  play(studio, band, rate);
  studio.render(4 * quarter_frames);
  const std::int64_t place = frame_of(studio, quarter_frames, rate);
  CHECK(std::ranges::all_of(studio.sound().left,
                            [](float sample) -> bool { return std::isfinite(sample); }));
  for (const std::int64_t begin : {place - (100 * millisecond), place + (100 * millisecond)}) {
    CHECK(peak_of(part_of(studio, begin, begin + (10 * millisecond))) > 0.9F * tone_level);
  }
}

TEST_CASE("[SR-e82f54/AK-wr91] The band goes on without a click when the rate changes") {
  const auto band = tone(tone_hertz, tone_level);
  Studio studio;
  play(studio, band, 0.5);
  studio.render(quarter_frames);
  for (const double rate : {0.55, 0.6, 1.0, 0.75, 1.5, 0.25}) {
    studio.set_rate(rate);
    studio.render(quarter_frames / 2);
  }
  CHECK(peak_of(studio.sound().left) > 0.9F * tone_level);
  CHECK(largest_step(studio.sound().left) <= 2.0F * largest_step(band));
}
