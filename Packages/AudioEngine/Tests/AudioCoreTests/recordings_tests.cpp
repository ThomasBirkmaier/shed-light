#include <algorithm>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <numbers>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::difference_of;
using studio::find_louder;
using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;
using studio::unique_band;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;
constexpr std::int64_t beats = 8;
constexpr std::int64_t frames = beats * quarter_frames;
constexpr std::int64_t millisecond = 48;
constexpr float stroke_level = 0.4F;
constexpr double tone_hertz = 440.0;
constexpr float tone_level = 0.4F;

/// Silence with strokes, each `distance` frames, from the start on.
auto strokes_each(std::int64_t distance) -> std::vector<float> {
  constexpr std::size_t length = 2400;
  constexpr float pitch = 0.9F;
  std::vector<float> samples(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t start = 0; start < frames; start += distance) {
    float place = 0.0F;
    for (float& sample : std::span{samples}.subspan(static_cast<std::size_t>(start), length)) {
      const float fade = 1.0F - (place / static_cast<float>(length));
      sample = stroke_level * fade * fade * std::cos(place * pitch);
      place += 1.0F;
    }
  }
  return samples;
}

/// A tone over the whole song.
auto tone(double hertz = tone_hertz) -> std::vector<float> {
  std::vector<float> samples;
  for (std::int64_t frame = 0; frame < frames; ++frame) {
    const double turns = hertz * static_cast<double>(frame) / studio::sample_rate;
    samples.push_back(tone_level * static_cast<float>(std::sin(2.0 * std::numbers::pi * turns)));
  }
  return samples;
}

/// A song whose band sounds on the left side alone and whose drums sound on the right side
/// alone, so that the output tells them apart.
auto song_apart(const std::vector<float>& band, const std::vector<float>& drums) -> Song {
  Song song;
  song.band_left = band;
  song.band_right.assign(band.size(), 0.0F);
  song.drums_left.assign(drums.size(), 0.0F);
  song.drums_right = drums;
  song.end_tick = beats * quarter;
  return song;
}

/// An engine without a click that plays both recordings at level 1.
auto studio_with(const Song& song) -> Studio {
  Studio studio;
  studio.set_levels(1.0, 1.0, 0.0);
  studio.load(song);
  return studio;
}

/// A part of one side.
auto part_of(std::span<const float> side, std::int64_t begin, std::int64_t end)
    -> std::span<const float> {
  return side.subspan(static_cast<std::size_t>(begin), static_cast<std::size_t>(end - begin));
}

/// The mean power of a sound.
auto power_of(std::span<const float> samples) -> double {
  double power = 0.0;
  for (const float sample : samples) {
    power += static_cast<double>(sample) * static_cast<double>(sample);
  }
  return power / static_cast<double>(samples.size());
}

/// Checks that on both sides a stroke starts within 1 ms of a frame, at no less than 90 % of
/// its level.
void check_strokes(const Studio& studio, std::int64_t place) {
  const studio::Sound& sound = studio.sound();
  for (const std::span<const float> side : {std::span{sound.left}, std::span{sound.right}}) {
    const std::int64_t begin = std::max<std::int64_t>(place - (50 * millisecond), 0);
    const std::int64_t start = find_louder(side, begin, 0.2F * stroke_level);
    CHECK(std::abs(start - place) <= millisecond);
    CHECK(peak_of(part_of(side, start, start + millisecond)) >= 0.9F * stroke_level);
  }
}

}  // namespace

TEST_CASE("[SR-c4635a/AK-jdb3] Both recordings stay together at each tempo and in each pass") {
  const double rate = GENERATE(0.5, 0.75, 1.0, 1.25);
  // The band has few strokes and the drums have many, so different places are stretched.
  Studio studio = studio_with(song_apart(strokes_each(quarter_frames), strokes_each(6000)));
  studio.play(
      {.ranges = {{.start = quarter, .end = quarter + bar}}, .rate = rate, .repeats = true});
  const double beat_frames = static_cast<double>(quarter_frames) / rate;
  constexpr std::int64_t passes = 3;
  studio.render(std::llround(4.0 * passes * beat_frames) + quarter_frames);
  const std::int64_t start = find_louder(studio.sound().right, 0, 0.2F * stroke_level);
  for (std::int64_t beat = 0; beat < 4 * passes; ++beat) {
    check_strokes(studio, start + std::llround(static_cast<double>(beat) * beat_frames));
  }
}

TEST_CASE("[SR-c4635a/AK-yyk2] Both recordings stay together when the tempo changes") {
  Studio studio = studio_with(song_apart(strokes_each(quarter_frames), strokes_each(6000)));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .repeats = true});
  for (const double rate : {0.5, 0.55, 0.6, 0.9, 1.0, 0.7}) {
    studio.set_rate(rate);
    studio.render((quarter_frames * 4) + 1234);
    const double position = studio.position(studio.frame() - quarter_frames).tick / quarter;
    const std::int64_t place =
        studio.frame() - quarter_frames +
        std::llround((std::ceil(position) - position) * static_cast<double>(quarter_frames) / rate);
    studio.render(quarter_frames);
    check_strokes(studio, place);
  }
}

TEST_CASE("[SR-c4635a/AK-tfxq] Two parts of a recording sound like the whole") {
  const auto whole = unique_band(frames, 0.4F);
  std::vector<float> band = whole;
  std::vector<float> drums(whole.size(), 0.0F);
  for (std::size_t frame = 0; frame < whole.size(); frame += 2) {
    std::swap(band[frame], drums[frame]);
  }
  const auto sound_of = [](const Song& song) -> std::vector<float> {
    Studio studio = studio_with(song);
    studio.play({.ranges = {{.start = quarter, .end = quarter + bar}}});
    studio.render(bar_frames);
    return studio.sound().left;
  };
  Song parts;
  parts.band_left = band;
  parts.band_right = band;
  parts.drums_left = drums;
  parts.drums_right = drums;
  Song one;
  one.band_left = whole;
  one.band_right = whole;
  const auto sum = sound_of(parts);
  CHECK(peak_of(sum) > 0.3F);
  CHECK(difference_of(sum, sound_of(one)) <= 1.0e-6F);
}

TEST_CASE("[SR-c4635a/AK-jq3z] A song can have only one of the two recordings") {
  const double rate = GENERATE(0.5, 1.0);
  const bool has_band = GENERATE(false, true);
  const auto recording = strokes_each(quarter_frames);
  Studio studio = studio_with(has_band ? song_apart(recording, {}) : song_apart({}, recording));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(frames);
  const auto& [left, right] = studio.sound();
  CHECK(peak_of(has_band ? left : right) >= 0.9F * stroke_level);
  CHECK(peak_of(has_band ? right : left) <= 0.0F);
}

TEST_CASE("[SR-c4635a/AK-zhfc] A song with fewer recordings can follow one with both") {
  const bool has_band = GENERATE(false, true);
  const bool has_drums = GENERATE(false, true);
  const auto recording = strokes_each(6000);
  Studio studio = studio_with(song_apart(recording, recording));
  // Each pass uses another one of the voices, so all of them have played something slowed.
  studio.play({.ranges = {{.start = 0, .end = quarter}}, .rate = 0.5, .repeats = true});
  studio.render(8 * quarter_frames);
  studio.load(song_apart(has_band ? recording : std::vector<float>{},
                         has_drums ? recording : std::vector<float>{}));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = 0.5});
  studio.render(quarter_frames);
  for (const double rate : {0.6, 0.4, 1.0, 0.7}) {
    studio.set_rate(rate);
    studio.render(quarter_frames);
  }
  const auto& [left, right] = studio.sound();
  const auto end = static_cast<std::int64_t>(left.size());
  const std::int64_t begin = end - (4 * quarter_frames);
  CHECK((peak_of(part_of(left, begin, end)) >= 0.9F * stroke_level) == has_band);
  CHECK((peak_of(part_of(right, begin, end)) >= 0.9F * stroke_level) == has_drums);
}

TEST_CASE("[SR-c4635a/AK-q0n8] A recording plays on after the end of the other one") {
  const double rate = GENERATE(0.5, 1.0);
  const bool is_band_short = GENERATE(false, true);
  const auto all = strokes_each(quarter_frames);
  const std::vector<float> some(all.begin(), all.begin() + (2 * quarter_frames));
  Studio studio = studio_with(is_band_short ? song_apart(some, all) : song_apart(all, some));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(std::llround(static_cast<double>(frames) / rate));
  const auto& [left, right] = studio.sound();
  const auto begin = std::llround(3.0 * static_cast<double>(quarter_frames) / rate);
  const auto end = static_cast<std::int64_t>(left.size());
  CHECK(peak_of(part_of(is_band_short ? right : left, begin, end)) >= 0.9F * stroke_level);
  CHECK(peak_of(part_of(is_band_short ? left : right, begin, end)) <= 0.0F);
}

TEST_CASE("[SR-c4635a/AK-n8s6] Both recordings move together against the song") {
  constexpr double move = 0.02;
  const double rate = GENERATE(0.5, 1.0);
  Studio studio = studio_with(song_apart(strokes_each(quarter_frames), strokes_each(6000)));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(quarter_frames);
  studio.set_band_offset(move);
  studio.render(std::llround(5.0 * static_cast<double>(quarter_frames) / rate));
  for (std::int64_t beat = 3; beat < 5; ++beat) {
    const double seconds = (0.5 * static_cast<double>(beat)) - move;
    const std::int64_t known = quarter_frames;
    const double position = studio.position(known).seconds;
    check_strokes(studio, known + std::llround((seconds - position) * studio::sample_rate / rate));
  }
}

TEST_CASE("[SR-47a6f4/AK-wnf4] A recording that moves goes on without a gap") {
  constexpr std::int64_t window = 4 * millisecond;
  const double rate = GENERATE(0.5, 1.0);
  const auto noise = unique_band(frames, 0.4F);
  Studio studio = studio_with(song_apart(noise, noise));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(2 * quarter_frames);
  studio.set_band_offset(0.02);
  studio.render(quarter_frames);
  const std::span<const float> sound{studio.sound().left};
  const std::int64_t moved = 2 * quarter_frames;
  const double before = power_of(part_of(sound, quarter_frames, moved));
  double least = before;
  for (std::int64_t end = moved; end < 3 * quarter_frames; end += window / 4) {
    least = std::min(least, power_of(part_of(sound, end - window, end)));
  }
  CHECK(10.0 * std::log10(least / before) >= -3.0);
}

TEST_CASE("[SR-02d27c/AK-fqr7] A part at level 0 is silent and the other goes on unchanged") {
  const double rate = GENERATE(0.5, 1.0);
  const bool mutes_band = GENERATE(false, true);
  const bool moves_band = GENERATE(false, true);
  const Song song = song_apart(strokes_each(6000), strokes_each(6000));
  const auto sound_of = [&](bool mutes) -> studio::Sound {
    Studio studio = studio_with(song);
    studio.play({.ranges = {{.start = 0, .end = bar}}, .rate = rate, .repeats = true});
    studio.render(bar_frames / 2);
    if (moves_band) {
      studio.set_band_offset(0.01);
    }
    if (mutes) {
      studio.set_levels(mutes_band ? 0.0 : 1.0, mutes_band ? 1.0 : 0.0, 0.0);
    }
    studio.render(2 * bar_frames);
    return studio.sound();
  };
  const studio::Sound muted = sound_of(true);
  const studio::Sound all = sound_of(false);
  const auto end = static_cast<std::int64_t>(all.left.size());
  const std::int64_t silent = (bar_frames / 2) + studio::completion;
  CHECK(peak_of(part_of(mutes_band ? muted.left : muted.right, silent, end)) <= 0.0F);
  CHECK((mutes_band ? muted.right : muted.left) == (mutes_band ? all.right : all.left));
}

TEST_CASE("[SR-02d27c/AK-q7m5] A part that gets loud again sounds at its place") {
  const double rate = GENERATE(0.5, 1.0);
  Studio studio = studio_with(song_apart(strokes_each(quarter_frames), strokes_each(6000)));
  studio.set_levels(0.0, 0.0, 0.0);
  studio.render(studio::reaction);
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  studio.render(5 * quarter_frames / 2);
  CHECK(peak_of(studio.sound().left) <= 0.0F);
  CHECK(peak_of(studio.sound().right) <= 0.0F);
  studio.set_levels(1.0, 1.0, 0.0);
  studio.render(2 * quarter_frames);
  const double position = studio.position(quarter_frames).seconds;
  const double beat = rate < 1.0 ? 2.0 : 4.0;
  check_strokes(studio, quarter_frames +
                            std::llround(((0.5 * beat) - position) * studio::sample_rate / rate));
}

TEST_CASE("[SR-02d27c/AK-gry3] A level that moves again and again makes no crackle") {
  constexpr int moves = 40;
  const double rate = GENERATE(0.5, 1.0);
  Studio studio = studio_with(song_apart(tone(), tone()));
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
  for (int count = 0; count < moves; ++count) {
    const double level = 0.5 + (0.5 * std::cos(count));
    studio.set_levels(level, 1.0 - level, 0.0);
    studio.render(quarter_frames / 10);
  }
  const auto tone_step =
      static_cast<float>(2.0 * std::numbers::pi * tone_hertz / studio::sample_rate) * tone_level;
  for (const std::vector<float>& side : {studio.sound().left, studio.sound().right}) {
    const std::span<const float> samples{side};
    CHECK(peak_of(samples) > 0.8F * tone_level);
    CHECK(difference_of(samples.first(samples.size() - 1), samples.subspan(1)) <= 1.5F * tone_step);
  }
}

TEST_CASE("[SR-02d27c/AK-v8zw] The click can be silent for a while") {
  Studio studio;
  studio.load({});
  studio.play({.ranges = {{.start = 0, .end = bar}}, .repeats = true});
  studio.render(3 * quarter_frames / 2);
  studio.set_levels(0.0, 0.0, 0.0);
  studio.render(2 * quarter_frames);
  studio.set_levels(0.0, 0.0, 1.0);
  studio.render(3 * quarter_frames);
  const auto clicks = studio::find_onsets(studio.sound().left);
  // Of the first six beats, the third and the fourth are missing.
  REQUIRE(clicks.size() >= 4);
  CHECK(studio::kinds_of(std::span{clicks}.first(4)) == "1x1x");
  CHECK(studio::is_near(clicks[1].frame - clicks[0].frame, quarter_frames));
  CHECK(studio::is_near(clicks[2].frame - clicks[0].frame, 4 * quarter_frames));
}

TEST_CASE("[SR-80884b/AK-xn5w] A stroke on the first tick starts each pass on time") {
  const double rate = GENERATE(0.3, 0.4, 0.5, 0.6, 0.85, 1.0, 1.25);
  const std::int64_t first = GENERATE(0, quarter);
  constexpr std::uint32_t passes = 4;
  const auto recording = strokes_each(quarter_frames);
  Studio studio = studio_with(song_apart(recording, recording));
  studio.play(
      {.ranges = {{.start = first, .end = first + quarter}}, .rate = rate, .repeats = true});
  const double length = static_cast<double>(quarter_frames) / rate;
  studio.render(std::llround(passes * length));
  const std::span<const float> left{studio.sound().left};
  const std::int64_t begin = find_louder(left, 0, 0.2F * stroke_level);
  for (std::uint32_t pass = 1; pass < passes; ++pass) {
    const std::int64_t place = begin + std::llround(pass * length);
    CHECK(studio.position(place + studio::tolerance).round_count == pass + 1);
    CHECK(studio.position(place - studio::tolerance).round_count == pass);
    for (const std::span<const float> side : {left, std::span<const float>{studio.sound().right}}) {
      const std::int64_t start = find_louder(side, place - (50 * millisecond), 0.2F * stroke_level);
      CHECK(studio::is_near(start, place));
      CHECK(peak_of(part_of(side, start, start + millisecond)) >= 0.9F * stroke_level);
    }
  }
}

TEST_CASE("[SR-80884b/AK-t27y] The sound keeps its level where a round starts again") {
  // Noise, so the end of the passage and the sound before its start are unlike.
  const double rate = GENERATE(0.6, 1.0);
  constexpr int passages = 24;
  constexpr std::int64_t window = 4 * millisecond;
  const auto noise = unique_band(frames, 0.4F);
  double seam = 0.0;
  double usual = 0.0;
  for (int passage = 0; passage < passages; ++passage) {
    Song song;
    song.band_left = noise;
    song.band_right = noise;
    Studio studio = studio_with(song);
    const std::int64_t start = 240 + (std::int64_t{60} * passage);
    studio.play(
        {.ranges = {{.start = start, .end = start + quarter}}, .rate = rate, .repeats = true});
    studio.render(std::llround(2.5 * static_cast<double>(quarter_frames) / rate));
    std::int64_t second = std::llround(1.05 * static_cast<double>(quarter_frames) / rate);
    while (studio.position(second - 1).round_count == 2) {
      --second;
    }
    // The crossfade lasts 8 ms and ends where the pass starts.
    const std::int64_t middle = second - (4 * millisecond);
    const std::span<const float> sound{studio.sound().left};
    seam += power_of(part_of(sound, middle - (window / 2), middle + (window / 2)));
    usual += power_of(part_of(sound, second - (24 * millisecond), second - (12 * millisecond)));
  }
  CHECK(std::abs(10.0 * std::log10(seam / usual)) <= 0.5);
}

TEST_CASE("[SR-80884b/AK-vfkn] A tone that goes on evenly has no bump where a round starts again") {
  Song song;
  song.band_left = tone();
  song.band_right = song.band_left;
  Studio studio = studio_with(song);
  // The passage holds whole periods of the tone.
  studio.play({.ranges = {{.start = bar, .end = bar + quarter}}, .repeats = true});
  studio.render(4 * quarter_frames);
  const std::span<const float> sound{studio.sound().left};
  const std::int64_t begin = quarter_frames / 2;
  const auto period = static_cast<std::int64_t>(studio::sample_rate / 40.0);
  CHECK(difference_of(part_of(sound, begin, 3 * quarter_frames),
                      part_of(sound, begin + period, (3 * quarter_frames) + period)) <=
        0.01F * tone_level);
}

TEST_CASE("[SR-80884b/AK-h93s] A round near the start of the recording makes no crackle") {
  constexpr double rate = 0.9;
  // A quarter of a period more than whole ones, so the tone is loud when the next pass comes in.
  constexpr double low_hertz = 80.25;
  const double lead_seconds = GENERATE(0.003, 0.004, 0.005, 0.006);
  Song song;
  song.band_left = tone(low_hertz);
  song.band_right = song.band_left;
  song.band_offset_seconds = lead_seconds;
  Studio studio = studio_with(song);
  studio.play(
      {.ranges = {{.start = 0, .end = std::int64_t{2} * quarter}}, .rate = rate, .repeats = true});
  studio.render(std::llround(3.0 * static_cast<double>(quarter_frames) / rate));
  const std::span<const float> sound = std::span{studio.sound().left}.subspan(quarter_frames);
  CHECK(peak_of(sound) > 0.9F * tone_level);
  const auto tone_step =
      static_cast<float>(2.0 * std::numbers::pi * low_hertz / studio::sample_rate) * tone_level;
  CHECK(difference_of(sound.first(sound.size() - 1), sound.subspan(1)) <= 3.0F * tone_step);
}

TEST_CASE("[SR-80884b/AK-dzv2] A change shortly before a new pass makes no crackle") {
  constexpr std::int64_t apart = 37;
  const bool changes_tempo = GENERATE(false, true);
  Song song;
  song.band_left = tone();
  song.band_right = song.band_left;
  const std::int64_t pass = changes_tempo ? 2 * quarter_frames : quarter_frames;
  float largest_step = 0.0F;
  for (std::int64_t left = 0; left < 25 * millisecond; left += apart) {
    Studio studio = studio_with(song);
    studio.play({.ranges = {{.start = bar, .end = bar + quarter}},
                 .rate = changes_tempo ? 0.5 : 1.0,
                 .repeats = true});
    // The second pass begins one pass after the first one, wherever that starts.
    studio.render(quarter_frames / 4);
    const auto progress = static_cast<double>(pass) *
                          (studio.position(quarter_frames / 4).tick - static_cast<double>(bar)) /
                          static_cast<double>(quarter);
    studio.render(pass - std::llround(progress) - left);
    if (changes_tempo) {
      studio.set_rate(1.0);
    } else {
      // A quarter of a period away from the place before, where the tones are unlike.
      studio.set_band_offset(0.1 + (0.25 / tone_hertz));
    }
    studio.render(quarter_frames / 4);
    const std::span<const float> sound{studio.sound().left};
    CHECK(peak_of(sound) > 0.9F * tone_level);
    largest_step =
        std::max(largest_step, difference_of(sound.first(sound.size() - 1), sound.subspan(1)));
  }
  const auto tone_step =
      static_cast<float>(2.0 * std::numbers::pi * tone_hertz / studio::sample_rate) * tone_level;
  CHECK(largest_step <= 2.0F * tone_step);
}

TEST_CASE("[SR-c4635a/AK-v127] The two sides of a song are played alike") {
  // Loud and unlike, so that every crossfade and the limiter have to treat each side for itself.
  Song song;
  song.band_left = unique_band(frames, 0.9F);
  song.band_right = strokes_each(quarter_frames);
  song.drums_left = strokes_each(quarter_frames / 4);
  song.drums_right = tone();
  song.strokes = {0, quarter, std::int64_t{2} * quarter, std::int64_t{3} * quarter};
  Song mirrored = song;
  std::swap(mirrored.band_left, mirrored.band_right);
  std::swap(mirrored.drums_left, mirrored.drums_right);
  const double rate = GENERATE(0.6, 1.0);
  const auto play = [&](const Song& played) -> studio::Sound {
    Studio studio;
    studio.set_levels(1.5, 1.5, 1.0);
    studio.load(played);
    studio.play({.ranges = {{.start = 0, .end = bar}}, .rate = rate, .repeats = true});
    studio.render(bar_frames);
    studio.set_rate(rate * 0.8);
    studio.render(bar_frames);
    studio.move({.ranges = {{.start = bar, .end = 2 * bar}}, .rate = rate, .repeats = true});
    studio.render(quarter_frames);
    return studio.sound();
  };
  const studio::Sound sound = play(song);
  const studio::Sound other = play(mirrored);
  CHECK(peak_of(sound.left) > 0.9F);
  CHECK(difference_of(sound.left, other.right) <= 0.000001F);
  CHECK(difference_of(sound.right, other.left) <= 0.000001F);
}
