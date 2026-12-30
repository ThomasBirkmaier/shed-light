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

using studio::difference_of;
using studio::find_onsets;
using studio::Onset;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;
using studio::unique_band;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;
constexpr double second = studio::sample_rate;
constexpr double millisecond = 48.0;

/// A recording with a stroke on each beat that fades within 0.05 s.
auto strokes_on(std::int64_t beats) -> std::vector<float> {
  constexpr std::int64_t stroke_frames = 2'400;
  std::vector<float> band;
  for (std::int64_t frame = 0; frame < beats * quarter_frames; ++frame) {
    const std::int64_t place = frame % quarter_frames;
    const float fade = 1.0F - (static_cast<float>(place) / static_cast<float>(stroke_frames));
    band.push_back(0.5F * std::max(fade, 0.0F) * std::cos(static_cast<float>(place) * 0.1F));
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

TEST_CASE("[SR-0cbd9c/AK-czc2] A recording can lie many bars away from the song") {
  // As long as the offset.
  constexpr std::int64_t bars = 6;
  const auto band = unique_band((bars + 2) * bar_frames, 0.4F);
  const double offset = GENERATE(-12.0, 12.0);
  const double rate = GENERATE(0.5, 1.0);
  Song song = song_with(band, offset);
  song.strokes = {0, 10 * bar};
  const std::int64_t start = offset < 0.0 ? bars * bar : 0;
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play({.ranges = {{.start = start, .end = start + bar}}, .rate = rate});
  studio.render(bar_frames);
  if (rate < 1.0) {
    CHECK(peak_of(studio.sound().left) > 0.2F);
  } else {
    CHECK(std::abs(lag_of(studio, band, 5'000, offset)) <= studio::tolerance);
  }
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
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(strokes_on(beats)));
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

TEST_CASE("[SR-47a6f4/AK-qm45] The recording moves while the round plays, the click stays") {
  constexpr std::int64_t beats = 8;
  constexpr double move = 0.02;
  const double rate = GENERATE(0.5, 1.0);
  const double from = GENERATE(0.0, 2.0 * move);
  const Song song = song_with(strokes_on(beats), from);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(quarter_frames);
  studio.set_band_offset(move);
  studio.render(static_cast<std::int64_t>(static_cast<double>(beats * quarter_frames) / rate));
  const auto beat_frames = std::llround(static_cast<double>(quarter_frames) / rate);
  for (std::int64_t beat = 2; beat < beats; ++beat) {
    const std::int64_t stroke =
        studio::find_louder(studio.sound().left, (beat * beat_frames) - (beat_frames / 2), 0.1F);
    CHECK(std::abs(((studio.position(stroke).seconds + move) * second) -
                   static_cast<double>(beat * quarter_frames)) <= millisecond);
  }

  Studio click;
  click.set_levels(0.0, 0.0, 1.0);
  click.load(song);
  // The band is silent as soon as its level has moved.
  click.render(studio::reaction);
  click.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  click.render(quarter_frames);
  click.set_band_offset(move);
  click.render(static_cast<std::int64_t>(static_cast<double>(beats * quarter_frames) / rate));
  const auto onsets = find_onsets(click.sound().left);
  CHECK(onsets.size() == static_cast<std::size_t>(beats));
  CHECK(studio::is_grid(onsets, static_cast<double>(quarter_frames) / rate));
  double beat_tick = 0.0;
  for (const Onset& onset : onsets) {
    // At the original tempo, 0.1 ticks last 0.1 ms.
    CHECK(click.position(onset.frame).tick == Catch::Approx(beat_tick).margin(0.1));
    beat_tick += quarter;
  }
}

TEST_CASE("[SR-47a6f4/AK-jgyq] A moved recording keeps its place in the next pass") {
  const auto band = unique_band(4 * bar_frames, 0.4F);
  const std::int64_t start = GENERATE(0, bar);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = start, .end = start + bar}}, .repeats = true});
  studio.render(quarter_frames);
  studio.set_band_offset(0.05);
  studio.render(2 * bar_frames);
  CHECK(std::abs(lag_of(studio, band, 2 * quarter_frames, 0.05)) <= studio::tolerance);
  CHECK(std::abs(lag_of(studio, band, bar_frames + quarter_frames, 0.05)) <= studio::tolerance);
}

TEST_CASE(
    "[SR-47a6f4/AK-qzfv] A recording that moves while nothing plays starts at its new place") {
  const auto band = unique_band(2 * bar_frames, 0.4F);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band, 0.1));
  studio.set_band_offset(0.3);
  studio.render(quarter_frames);
  CHECK(peak_of(studio.sound().left) <= 0.0F);
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  CHECK(std::abs(lag_of(studio, band, quarter_frames + 5'000, 0.3)) <= studio::tolerance);
}

TEST_CASE("[SR-47a6f4/AK-t241] A recording that moves again and again makes no click") {
  constexpr double hertz = 440.0;
  constexpr float level = 0.5F;
  constexpr int moves = 40;
  const double rate = GENERATE(0.5, 1.0);
  std::vector<float> band;
  for (std::int64_t frame = 0; frame < 4 * bar_frames; ++frame) {
    const double turns = hertz * static_cast<double>(frame) / second;
    band.push_back(level * static_cast<float>(std::sin(2.0 * std::numbers::pi * turns)));
  }
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = 0, .end = 4 * bar}}, .rate = rate});
  studio.render(quarter_frames);
  for (int count = 1; count <= moves; ++count) {
    studio.set_band_offset(0.0013 * count);
    studio.render(quarter_frames / 10);
  }
  float largest_step = 0.0F;
  const auto& sound = studio.sound().left;
  for (std::size_t index = 1; index < sound.size(); ++index) {
    largest_step = std::max(largest_step, std::abs(sound[index] - sound[index - 1]));
  }
  const auto tone_step = static_cast<float>(2.0 * std::numbers::pi * hertz / second) * level;
  CHECK(peak_of(sound) > 0.9F * level);
  CHECK(largest_step <= 2.0F * tone_step);
}

TEST_CASE("[SR-47a6f4/AK-m9k5] Another song brings its own place") {
  const auto band = unique_band(2 * bar_frames, 0.4F);
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.set_band_offset(0.3);
  studio.load(song_with(band, 0.1));
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(bar_frames);
  CHECK(std::abs(lag_of(studio, band, 5'000, 0.1)) <= studio::tolerance);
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
  song.drums_left.assign(static_cast<std::size_t>(2 * bar_frames), 0.125F);
  song.drums_right = song.drums_left;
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
  CHECK(drums.front().peak == Catch::Approx(0.125F));
  CHECK(studio::kinds_of(onsets_with(0.0, 0.0, 1.0)) == "1xxx");
}

TEST_CASE("[SR-4ec60d/AK-tts6] Half the level gives half the sound") {
  const bool is_band = GENERATE(true, false);
  Song song;
  (is_band ? song.band_left : song.drums_left) = unique_band(bar_frames, 0.8F);
  song.band_right = song.band_left;
  song.drums_right = song.drums_left;
  const auto sound_at = [&](double level) -> std::vector<float> {
    Studio studio;
    studio.set_levels(is_band ? level : 1.0, is_band ? 1.0 : level, 0.0);
    studio.load(song);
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
  song.drums_left = song.band_left;
  song.drums_right = song.band_left;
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

TEST_CASE("[SR-d504a6/AK-fny6] The sound is unchanged again after a peak") {
  constexpr std::int64_t peak_frame = quarter_frames;
  constexpr auto length = static_cast<std::size_t>(quarter_frames);
  constexpr auto later = static_cast<std::size_t>(5 * quarter_frames);
  const auto play = [](const std::vector<float>& band) -> std::vector<float> {
    Studio studio;
    studio.set_levels(1.0, 0.0, 0.0);
    studio.load(song_with(band));
    studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
    studio.render(6 * quarter_frames);
    return studio.sound().left;
  };
  auto band = unique_band(2 * bar_frames, 0.4F);
  const auto usual = play(band);
  band[static_cast<std::size_t>(peak_frame)] = 1.5F;
  const auto limited = play(band);
  CHECK(difference_of(std::span{limited}.first(later), std::span{usual}.first(later)) > 0.1F);
  CHECK(difference_of(std::span{limited}.subspan(later, length),
                      std::span{usual}.subspan(later, length)) <= 1.0e-6F);
}

TEST_CASE("[SR-d504a6/AK-djxm] The level comes back slowly after a peak") {
  constexpr float level = 0.5F;
  std::vector<float> band(static_cast<std::size_t>(bar_frames), level);
  band[static_cast<std::size_t>(quarter_frames)] = 3.0F * level;
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song_with(band));
  studio.play({.ranges = {{.start = 0, .end = bar}}});
  studio.render(2 * quarter_frames);
  const auto& sound = studio.sound().left;
  const std::int64_t peak = studio::find_louder(sound, quarter_frames, 0.9F);
  REQUIRE(peak + studio::reaction < studio.frame());
  CHECK(sound[static_cast<std::size_t>(peak + studio::reaction)] < 0.8F * level);
}
