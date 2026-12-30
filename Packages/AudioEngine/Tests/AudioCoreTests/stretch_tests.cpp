#include <algorithm>
#include <array>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <complex>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <limits>
#include <numbers>
#include <numeric>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::difference_of;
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

/// Adds a stroke to a recording that fades within its length, usually 0.1 s.
void add_stroke(std::vector<float>& band, std::int64_t start, float level,
                std::size_t length = 4800) {
  constexpr float pitch = 0.9F;
  float place = 0.0F;
  for (float& sample : std::span{band}.subspan(static_cast<std::size_t>(start), length)) {
    const float fade = 1.0F - (place / static_cast<float>(length));
    sample += level * fade * fade * std::cos(place * pitch);
    place += 1.0F;
  }
}

/// A stroke on each beat and silence between them.
auto strokes(float level = stroke_level) -> std::vector<float> {
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t beat = 0; beat < beats; ++beat) {
    add_stroke(band, beat * quarter_frames, level);
  }
  return band;
}

/// Loads a song into an engine that plays nothing but its recordings, and starts it.
void play(const Studio& studio, const Song& song, double rate) {
  studio.set_levels(1.0, 1.0, 0.0);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = beats * quarter}}, .rate = rate});
}

/// Plays a recording that is the same on both sides.
void play(const Studio& studio, const std::vector<float>& band, double rate,
          const std::vector<std::int64_t>& notes = {}) {
  Song song;
  song.band_left = band;
  song.band_right = band;
  song.strokes = notes;
  play(studio, song, rate);
}

/// The frame in which a place in the song sounds, if the rate stays the same from `known` on.
auto frame_of(const Studio& studio, std::int64_t place, double rate,
              std::int64_t known = quarter_frames) -> std::int64_t {
  const double position = studio.position(known).seconds * studio.frames_per_second();
  return known + std::llround((static_cast<double>(place) - position) / rate);
}

/// The left side from `begin` to `end`.
auto part_of(const Studio& studio, std::int64_t begin, std::int64_t end) -> std::span<const float> {
  return std::span{studio.sound().left}.subspan(static_cast<std::size_t>(begin),
                                                static_cast<std::size_t>(end - begin));
}

/// How much one side differs from the recording, if it may start up to 1 ms early or late.
auto unlikeness_of(std::span<const float> side, std::int64_t place, std::span<const float> recorded)
    -> float {
  float least = 1.0F;
  for (std::int64_t late = -millisecond; late <= millisecond; ++late) {
    const auto heard = side.subspan(static_cast<std::size_t>(place + late), recorded.size());
    least = std::min(least, difference_of(heard, recorded));
  }
  return least;
}

/// How much the left side differs from the recording, if it may start up to 1 ms early or late.
auto unlikeness(const Studio& studio, std::int64_t place, std::span<const float> recorded)
    -> float {
  return unlikeness_of(studio.sound().left, place, recorded);
}

/// The mean level of a sound.
auto level_of(std::span<const float> samples) -> double {
  double power = 0.0;
  for (const float sample : samples) {
    power += static_cast<double>(sample) * static_cast<double>(sample);
  }
  return std::sqrt(power / static_cast<double>(samples.size()));
}

/// A note of the drum part each `ticks` ticks, from tick `ticks` on.
auto notes_each(std::int64_t ticks) -> std::vector<std::int64_t> {
  std::vector<std::int64_t> notes;
  for (std::int64_t tick = ticks; tick < beats * quarter; tick += ticks) {
    notes.push_back(tick);
  }
  return notes;
}

/// A silent song in which one tick is one frame.
auto song_in_frames() -> Song {
  Song song;
  song.tempo_changes = {{.tick = 0, .microseconds_per_quarter = 10'000}};
  song.end_tick = frames;
  song.band_left.assign(static_cast<std::size_t>(frames), 0.0F);
  song.band_right = song.band_left;
  return song;
}

/// Adds a short stroke to the recording and to the drum part of a song in which one tick is
/// one frame.
void add_named_stroke(Song& song, std::int64_t start) {
  constexpr std::size_t length = 10 * millisecond;
  add_stroke(song.band_left, start, stroke_level, length);
  add_stroke(song.band_right, start, stroke_level, length);
  song.strokes.push_back(start);
}

/// Plays the band of a song in which one tick is one frame, from a frame on.
void play_from(const Studio& studio, const Song& song, std::int64_t start, double rate) {
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play({.ranges = {{.start = start, .end = frames}}, .rate = rate});
}

/// Adds a note of one pitch that rises within 4 ms and rings for half a second.
void add_note(std::vector<float>& band, std::int64_t start, double hertz, float level) {
  constexpr double rise = 4.0 * millisecond;
  constexpr double decay = 0.3 * studio::sample_rate;
  double place = 0.0;
  for (float& sample : std::span{band}.subspan(static_cast<std::size_t>(start), quarter_frames)) {
    const double swing = std::sin(2.0 * std::numbers::pi * hertz * place / studio::sample_rate);
    const double shape = std::min(place / rise, 1.0) * std::exp(-place / decay);
    sample += level * static_cast<float>(shape * swing);
    place += 1.0;
  }
}

/// How loud one pitch is in the 10 ms around a frame.
auto pitch_level(std::span<const float> samples, std::int64_t middle, double hertz) -> double {
  constexpr std::int64_t window = 10 * millisecond;
  std::complex<double> sum;
  double place = 0.0;
  for (const float sample :
       samples.subspan(static_cast<std::size_t>(middle - (window / 2)), window)) {
    const double weight = 1.0 - std::cos(2.0 * std::numbers::pi * place / window);
    const double angle = 2.0 * std::numbers::pi * hertz * place / studio::sample_rate;
    sum += weight * static_cast<double>(sample) * std::polar(1.0, -angle);
    place += 1.0;
  }
  return std::abs(sum) / static_cast<double>(window);
}

/// The frame in which one pitch reaches a third of the level that it has at most from `begin`
/// to `end`.
auto start_of_pitch(std::span<const float> samples, std::int64_t begin, std::int64_t end,
                    double hertz) -> std::int64_t {
  constexpr std::int64_t step = millisecond / 2;
  std::vector<double> levels;
  for (std::int64_t frame = begin; frame < end; frame += step) {
    levels.push_back(pitch_level(samples, frame, hertz));
  }
  const double third = std::ranges::max(levels) / 3.0;
  const auto start =
      std::ranges::find_if(levels, [&](double level) -> bool { return level >= third; });
  return begin + ((start - levels.begin()) * step);
}

/// The largest distance between two samples in a row.
auto largest_step(std::span<const float> samples) -> float {
  return difference_of(samples.first(samples.size() - 1), samples.subspan(1));
}

}  // namespace

TEST_CASE("[SR-e82f54/AK-qx86] A tone keeps its pitch at each tempo") {
  constexpr double right_hertz = 660.0;
  const double rate = GENERATE(0.25, 0.5, 0.75, 1.5);
  Song song;
  song.band_left = tone(tone_hertz, tone_level);
  song.band_right = tone(right_hertz, tone_level);
  Studio studio;
  play(studio, song, rate);
  studio.render(5 * quarter_frames);
  const auto check = [](std::span<const float> side, double hertz) -> void {
    const auto onsets = find_onsets(side);
    REQUIRE(onsets.size() == 1);
    CHECK(onsets.front().hertz == Catch::Approx(hertz).epsilon(0.005));
    const auto middle = side.subspan(2 * quarter_frames, quarter_frames);
    CHECK(peak_of(middle) == Catch::Approx(tone_level).epsilon(0.05));
  };
  check(studio.sound().left, tone_hertz);
  check(studio.sound().right, right_hertz);
}

TEST_CASE("[SR-e82f54/AK-n3dc] A stroke starts like the recorded one at each tempo") {
  const double rate = GENERATE(0.25, 0.5, 0.75, 1.5);
  const float level = GENERATE(stroke_level, 0.05F * stroke_level);
  Song song;
  song.band_left = strokes(level);
  // The right side is softer and swings the other way.
  constexpr float right_share = -0.6F;
  for (const float sample : song.band_left) {
    song.band_right.push_back(right_share * sample);
  }
  Studio studio;
  play(studio, song, rate);
  studio.render(std::llround(static_cast<double>(frames) / rate));
  const auto left = std::span{song.band_left}.first(static_cast<std::size_t>(10 * millisecond));
  const auto right = std::span{song.band_right}.first(left.size());
  // The start of the round fades in over the first stroke.
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = frame_of(studio, beat * quarter_frames, rate);
    CHECK(unlikeness_of(studio.sound().left, place, left) <= 0.015F * level);
    CHECK(unlikeness_of(studio.sound().right, place, right) <= 0.015F * level);
  }
}

TEST_CASE("[SR-e82f54/AK-yh39] A stroke is not heard before its beat at any tempo") {
  const double rate = GENERATE(0.25, 0.5, 0.75, 1.5);
  Studio studio;
  play(studio, strokes(), rate);
  studio.render(std::llround(static_cast<double>(frames) / rate));
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t place = frame_of(studio, beat * quarter_frames, rate);
    CHECK(peak_of(part_of(studio, place - (200 * millisecond), place - millisecond)) <=
          0.005F * stroke_level);
    CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) > 0.9F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-sf95] The drum part names the strokes that other sounds cover") {
  constexpr double rate = 0.5;
  constexpr float soft_level = 0.03F;
  constexpr double low_hertz = 100.0;
  constexpr std::int64_t late = 3 * millisecond;
  constexpr std::int64_t offset = 100 * millisecond;
  const bool has_others = GENERATE(false, true);
  const bool is_band = GENERATE(false, true);
  auto band = tone(low_hertz, tone_level);
  Song song;
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t start = (beat * quarter_frames) + late + offset;
    add_stroke(band, start, beat % 2 == 0 ? soft_level : stroke_level);
    song.strokes.push_back(beat * quarter);
    if (has_others) {
      // The drum part does not know these.
      add_stroke(band, start + (quarter_frames / 3), stroke_level);
    }
  }
  (is_band ? song.band_left : song.drums_left) = band;
  (is_band ? song.band_right : song.drums_right) = band;
  song.band_offset_seconds = static_cast<double>(offset) / studio::sample_rate;
  Studio studio;
  play(studio, song, rate);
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

TEST_CASE("[SR-e82f54/AK-qswp] A stroke away from its note keeps its start") {
  constexpr double rate = 0.5;
  constexpr std::int64_t half_beat = quarter_frames / 2;
  constexpr std::int64_t early_stroke = 5;
  constexpr std::int64_t early = 8 * millisecond;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t stroke = 1; stroke < 2 * beats; ++stroke) {
    add_stroke(band, (stroke * half_beat) - (stroke == early_stroke ? early : 0), stroke_level);
  }
  Studio studio;
  play(studio, band, rate, notes_each(quarter / 2));
  studio.render(2 * frames);
  constexpr std::int64_t start = (early_stroke * half_beat) - early;
  const auto recorded = std::span{band}.subspan(start, 10 * millisecond);
  CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.01F * stroke_level);
}

TEST_CASE(
    "[SR-e82f54/AK-w8sn] Strokes that are played freely around their notes keep their start") {
  constexpr double rate = 0.5;
  constexpr std::int64_t half_beat = quarter_frames / 2;
  // How late each stroke is, in milliseconds.
  constexpr std::array<std::int64_t, 14> late{9, -7, 2, -12, 11, -3, 6, -9, 12, -5, 8, -11, 4, -8};
  // The other instruments, 15 dB below the strokes.
  auto band = studio::unique_band(frames, 0.2F * stroke_level);
  std::int64_t note = 0;
  for (const std::int64_t shift : late) {
    note += half_beat;
    add_stroke(band, note + (shift * millisecond), stroke_level);
  }
  Studio studio;
  play(studio, band, rate, notes_each(quarter / 2));
  studio.render(2 * frames);
  note = 0;
  for (const std::int64_t shift : late) {
    note += half_beat;
    const std::int64_t start = note + (shift * millisecond);
    const auto recorded = std::span{band}.subspan(static_cast<std::size_t>(start), 5 * millisecond);
    CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.15F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-rrrq] A stroke far from its note is in time") {
  constexpr double rate = 0.3;
  constexpr std::int64_t before = 20 * millisecond;
  // In frames, 15.5 and 16.5 ms late and 16 ms early.
  const std::int64_t late = GENERATE(744, 792, -768);
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    add_stroke(band, (beat * quarter_frames) + late, stroke_level);
  }
  Studio studio;
  play(studio, band, rate, notes_each(quarter));
  studio.render(std::llround(static_cast<double>(frames - quarter_frames) / rate));
  for (std::int64_t beat = 1; beat < beats - 1; ++beat) {
    const std::int64_t place = frame_of(studio, (beat * quarter_frames) + late, rate);
    const std::int64_t start =
        studio::find_louder(studio.sound().left, place - before, 0.2F * stroke_level);
    CHECK(std::abs(start - place) <= millisecond);
  }
}

TEST_CASE("[SR-e82f54/AK-css8] A loud note right before a soft stroke keeps its start") {
  constexpr double rate = 0.5;
  constexpr float soft_level = 0.02F;
  constexpr std::int64_t half_beat = quarter_frames / 2;
  constexpr std::int64_t start = (5 * half_beat) - (18 * millisecond);
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t stroke = 1; stroke < 2 * beats; ++stroke) {
    add_stroke(band, stroke * half_beat, soft_level);
  }
  add_stroke(band, start, stroke_level);
  Studio studio;
  play(studio, band, rate, notes_each(quarter / 2));
  studio.render(2 * frames);
  const auto recorded = std::span{band}.subspan(start, 10 * millisecond);
  CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.01F * stroke_level);
}

TEST_CASE("[SR-e82f54/AK-nyvz] A soft note after a chord is in time") {
  const double rate = GENERATE(0.5, 0.6);
  const std::int64_t after = GENERATE(125, 180, 250) * millisecond;
  constexpr double note_hertz = 1245.0;
  constexpr std::int64_t chord_distance = 2 * quarter_frames;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t chord = chord_distance; chord < frames; chord += chord_distance) {
    for (const double hertz : {110.0, 165.0, 220.0, 277.0, 330.0, 550.0, 660.0, 880.0}) {
      add_note(band, chord, hertz, 0.08F);
    }
    add_note(band, chord + after, note_hertz, 0.02F);
  }
  Studio studio;
  play(studio, band, rate);
  studio.render(std::llround(static_cast<double>(frames) / rate));
  constexpr std::int64_t reach = 60 * millisecond;
  for (std::int64_t chord = chord_distance; chord < frames; chord += chord_distance) {
    const std::int64_t note = chord + after;
    const std::int64_t recorded = start_of_pitch(band, note - reach, note + reach, note_hertz);
    const std::int64_t place = frame_of(studio, recorded, rate);
    const std::int64_t heard =
        start_of_pitch(studio.sound().left, place - (2 * reach), place + reach, note_hertz);
    CHECK(std::abs(heard - place) <= 10 * millisecond);
  }
}

TEST_CASE("[SR-e82f54/AK-w29s] A round that starts between two chords is in time") {
  const double rate = GENERATE(0.5, 0.6);
  const std::int64_t after = GENERATE(48, 576);
  constexpr double note_hertz = 1245.0;
  constexpr std::int64_t start = 200 * millisecond;
  constexpr std::int64_t reach = 60 * millisecond;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (const double hertz : {110.0, 165.0, 220.0, 277.0, 330.0, 550.0, 660.0, 880.0}) {
    std::ranges::transform(band, tone(hertz, 0.03F), band.begin(), std::plus{});
    add_note(band, quarter_frames, hertz, 0.08F);
    add_note(band, 5 * quarter_frames, hertz, 0.08F);
  }
  const std::int64_t first = quarter + after;
  const std::int64_t note = (first * quarter_frames / quarter) + start;
  add_note(band, note, note_hertz, 0.02F);
  Song song;
  song.band_left = band;
  song.band_right = band;
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play(
      {.ranges = {{.start = first, .end = first + quarter}}, .rate = rate, .repeats = true});
  const std::int64_t pass = std::llround(static_cast<double>(quarter_frames) / rate);
  studio.render(3 * pass);
  const std::int64_t recorded = start_of_pitch(band, note - reach, note + reach, note_hertz);
  for (std::int64_t known = pass / 2; known < 3 * pass; known += pass) {
    const std::int64_t place = frame_of(studio, recorded, rate, known);
    const std::int64_t heard =
        start_of_pitch(studio.sound().left, place - reach, place + reach, note_hertz);
    CHECK(std::abs(heard - place) <= 10 * millisecond);
  }
}

TEST_CASE("[SR-e82f54/AK-cc0w] A held bass note stays steady under a drum part") {
  constexpr double rate = 0.5;
  // The lowest note of a bass with four strings, and one a little higher.
  const double low_hertz = GENERATE(49.0, 41.2);
  constexpr int harmonics = 12;
  constexpr std::int64_t window = 100 * millisecond;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (int harmonic = 1; harmonic <= harmonics; ++harmonic) {
    const auto part = tone(low_hertz * harmonic, 0.2F / static_cast<float>(harmonic));
    std::ranges::transform(band, part, band.begin(), std::plus{});
  }
  Studio studio;
  play(studio, band, rate, notes_each(quarter / 4));
  studio.render(2 * frames);
  const double recorded = level_of(band);
  for (std::int64_t begin = quarter_frames; begin + window < (2 * frames) - quarter_frames;
       begin += window) {
    const double heard = level_of(part_of(studio, begin, begin + window));
    CHECK(std::abs(20.0 * std::log10(heard / recorded)) <= 1.5);
  }
}

TEST_CASE("[SR-e82f54/AK-q6tr] Fast strokes all start sharply") {
  constexpr double rate = 1.4;
  constexpr std::int64_t sixteenth = 4500;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t start = sixteenth; start < frames - quarter_frames; start += sixteenth) {
    add_stroke(band, start, stroke_level);
  }
  Studio studio;
  studio.set_block_size(512);
  play(studio, band, rate);
  studio.render(5 * quarter_frames);
  for (std::int64_t start = 4 * sixteenth; start < 6 * quarter_frames; start += sixteenth) {
    const std::int64_t place = frame_of(studio, start, rate);
    CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >=
          0.8F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-shqx] A fast even roll keeps its strokes") {
  constexpr double rate = 0.5;
  constexpr std::int64_t distance = 33 * millisecond;
  constexpr std::int64_t strokes_before = 16;
  constexpr std::int64_t last = 2 * quarter_frames;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t start = distance; start < frames - quarter_frames; start += distance) {
    add_stroke(band, start, stroke_level);
  }
  Studio studio;
  play(studio, band, rate);
  studio.render(6 * quarter_frames);
  for (std::int64_t start = strokes_before * distance; start < last; start += distance) {
    const auto recorded = std::span{band}.subspan(static_cast<std::size_t>(start), 5 * millisecond);
    CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.2F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-xg7w] Strokes keep their start at a low sample rate") {
  constexpr double rate = 0.5;
  constexpr double low_rate = 8000.0;
  constexpr std::int64_t beat_frames = 4000;
  constexpr std::int64_t start_frames = 80;
  std::vector<float> band(static_cast<std::size_t>(beats * beat_frames) + 4800, 0.0F);
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    add_stroke(band, beat * beat_frames, stroke_level);
  }
  Studio studio{low_rate};
  play(studio, band, rate);
  studio.render(2 * beats * beat_frames);
  for (std::int64_t beat = 1; beat < beats; ++beat) {
    const std::int64_t start = beat * beat_frames;
    const auto recorded = std::span{band}.subspan(static_cast<std::size_t>(start), start_frames);
    CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.02F * stroke_level);
  }
}

TEST_CASE("[SR-c0e7e9/AK-j76k] Only damaged samples are silent") {
  constexpr float loudest = 16.0F;
  // So quiet that the loudest sample passes the limiter.
  constexpr float band_level = 1.0F / 32.0F;
  constexpr std::size_t gap = 100;
  constexpr std::size_t length = 1000;
  const float too_loud = std::nextafter(loudest, 2.0F * loudest);
  const std::array<float, 2> loud{loudest, -loudest};
  const std::array<float, 5> damaged{too_loud, -too_loud, std::numeric_limits<float>::quiet_NaN(),
                                     std::numeric_limits<float>::infinity(),
                                     -std::numeric_limits<float>::infinity()};
  auto band = studio::unique_band(frames, tone_level);
  const auto part = std::span{band}.subspan(quarter_frames, length);
  std::vector<float> expected(part.begin(), part.end());
  std::size_t place = gap;
  for (const float sample : loud) {
    part[place] = sample;
    expected.at(place) = sample;
    place += gap;
  }
  for (const float sample : damaged) {
    part[place] = sample;
    expected.at(place) = 0.0F;
    place += gap;
  }
  for (float& sample : expected) {
    sample *= band_level;
  }
  Studio studio;
  play(studio, band, 1.0);
  studio.set_levels(static_cast<double>(band_level), 0.0, 0.0);
  studio.render(2 * quarter_frames);
  const std::int64_t start = frame_of(studio, quarter_frames, 1.0);
  CHECK(unlikeness_of(studio.sound().left, start, expected) <= 0.001F * band_level);
  CHECK(unlikeness_of(studio.sound().right, start, expected) <= 0.001F * band_level);
}

TEST_CASE("[SR-c0e7e9/AK-vkp9] Damaged samples do not silence the rest of the recording") {
  constexpr double rate = 0.5;
  auto band = tone(tone_hertz, tone_level);
  const auto damage = std::span{band}.subspan(quarter_frames, 5);
  damage[0] = std::numeric_limits<float>::quiet_NaN();
  damage[1] = std::numeric_limits<float>::infinity();
  damage[2] = -std::numeric_limits<float>::infinity();
  damage[3] = 1.0e20F;
  damage[4] = -100.0F;
  Studio studio;
  play(studio, band, rate);
  studio.render(4 * quarter_frames);
  const std::int64_t place = frame_of(studio, quarter_frames, rate);
  for (const std::span<const float> side :
       {std::span{studio.sound().left}, std::span{studio.sound().right}}) {
    CHECK(std::ranges::all_of(side, [](float sample) -> bool { return std::isfinite(sample); }));
    for (const std::int64_t begin : {place - (100 * millisecond), place + (100 * millisecond)}) {
      CHECK(peak_of(side.subspan(static_cast<std::size_t>(begin), 10 * millisecond)) >
            0.9F * tone_level);
    }
  }
}

TEST_CASE("[SR-c0e7e9/AK-fm65] A recording above full scale is no damage") {
  constexpr float level = 1.3F;
  constexpr float band_level = 0.5F;
  const auto band = tone(tone_hertz, level);
  Studio studio;
  play(studio, band, 1.0);
  studio.set_levels(static_cast<double>(band_level), 0.0, 0.0);
  studio.render(2 * quarter_frames);
  const auto heard = part_of(studio, quarter_frames, quarter_frames + (100 * millisecond));
  CHECK(std::abs(peak_of(heard) - (band_level * level)) <= 0.001F);
  CHECK(largest_step(heard) <= 1.01F * band_level * largest_step(band));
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

TEST_CASE("[SR-e82f54/AK-rtvj] A tone stays steady while the rate moves in small steps") {
  constexpr double first_rate = 0.5;
  constexpr double rate_step = 0.01;
  constexpr int steps = 40;
  constexpr std::int64_t window = 10 * millisecond;
  const auto band = tone(tone_hertz, tone_level);
  Studio studio;
  play(studio, band, first_rate);
  studio.render(quarter_frames);
  for (int step = 1; step <= steps; ++step) {
    studio.set_rate(first_rate + (rate_step * step));
    studio.render(20 * millisecond);
  }
  studio.render(quarter_frames);
  for (std::int64_t begin = quarter_frames / 2; begin + window < studio.frame(); begin += window) {
    const double heard = level_of(part_of(studio, begin, begin + window));
    CHECK(std::abs(20.0 * std::log10(heard / level_of(band))) <= 1.0);
  }
}

TEST_CASE("[SR-e82f54/AK-t58f] A tone stays steady when the rate leaves the original tempo") {
  const double rate = GENERATE(0.97, 0.9, 0.75, 0.5, 1.2);
  const bool follows_stroke = GENERATE(false, true);
  constexpr std::int64_t distance = quarter_frames + (7 * millisecond);
  constexpr std::int64_t window = 10 * millisecond;
  constexpr float quiet_level = 0.15F;
  const auto plain = tone(tone_hertz, tone_level);
  Song song;
  song.band_left = plain;
  for (std::int64_t place = distance; place < frames; place += distance) {
    if (follows_stroke) {
      const std::int64_t stroke = place - (60 * millisecond);
      add_stroke(song.band_left, stroke, quiet_level, 5 * millisecond);
      song.strokes.push_back(stroke * quarter / quarter_frames);
    }
  }
  song.band_right = song.band_left;
  for (std::int64_t place = distance; place < 5 * distance; place += distance) {
    Studio studio;
    play(studio, song, 1.0);
    studio.render(place);
    studio.set_rate(rate);
    // The next stroke comes after that.
    studio.render(quarter_frames / 2);
    for (std::int64_t begin = place - window; begin + window < studio.frame();
         begin += window / 2) {
      const double heard = level_of(part_of(studio, begin, begin + window));
      CHECK(std::abs(20.0 * std::log10(heard / level_of(plain))) <= 1.0);
    }
  }
}

TEST_CASE("[SR-cb4f4b/AK-qsqx] A stroke right after a change of the rate is in time") {
  using Rates = std::pair<double, double>;
  constexpr std::int64_t stroke = 4 * quarter_frames;
  const auto [before, after] =
      GENERATE(Rates{0.75, 0.5}, Rates{0.5, 0.75}, Rates{1.0, 0.5}, Rates{0.5, 1.0});
  const std::int64_t early = GENERATE(3, 5, 10, 20, 40, 60, 80);
  Studio studio;
  play(studio, strokes(), before);
  studio.render(quarter_frames);
  studio.render(frame_of(studio, stroke, before) - (early * millisecond) - studio.frame());
  studio.set_rate(after);
  studio.render(quarter_frames);
  const std::int64_t place = frame_of(studio, stroke, after, studio.frame() - 1);
  const std::int64_t start =
      studio::find_louder(studio.sound().left, place - (50 * millisecond), 0.2F * stroke_level);
  CHECK(std::abs(start - place) <= millisecond);
  CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >= 0.8F * stroke_level);
}

TEST_CASE("[SR-cb4f4b/AK-qsqx] A stroke right after a start keeps up with a change of the rate") {
  using Rates = std::pair<double, double>;
  constexpr std::int64_t begin = 2 * quarter_frames;
  constexpr std::int64_t fade = 8 * millisecond;
  const auto [before, after] = GENERATE(Rates{0.75, 0.5}, Rates{0.5, 0.75});
  const std::int64_t stroke = begin + (GENERATE(6, 8) * millisecond);
  Song song = song_in_frames();
  add_named_stroke(song, stroke);
  Studio studio;
  play_from(studio, song, begin, before);
  studio.render(fade);
  studio.set_rate(after);
  studio.render(quarter_frames);
  const std::int64_t place = frame_of(studio, stroke, after);
  const std::int64_t start = studio::find_louder(studio.sound().left, 0, 0.2F * stroke_level);
  CHECK(std::abs(start - place) <= millisecond);
  CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >= 0.8F * stroke_level);
}

TEST_CASE("[SR-e82f54/AK-q6d8] The second of two close strokes keeps its place") {
  constexpr double rate = 0.5;
  constexpr std::int64_t second = 2 * quarter_frames;
  const std::int64_t gap = GENERATE(20, 30, 50) * millisecond;
  Song song = song_in_frames();
  add_named_stroke(song, second - gap);
  add_named_stroke(song, second);
  Studio studio;
  play_from(studio, song, 0, rate);
  studio.render(6 * quarter_frames);
  const auto recorded = std::span{song.band_left}.subspan(second, 10 * millisecond);
  for (const std::int64_t start : {second - gap, second}) {
    CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.06F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-cg3p] The first of two close strokes is heard only once") {
  const double rate = GENERATE(0.4, 0.5);
  constexpr std::int64_t second = 2 * quarter_frames;
  const std::int64_t gap = GENERATE(20, 25, 30, 35) * millisecond;
  Song song = song_in_frames();
  add_named_stroke(song, second - gap);
  add_named_stroke(song, second);
  Studio studio;
  play_from(studio, song, 0, rate);
  studio.render(6 * quarter_frames);
  const std::int64_t first_place = frame_of(studio, second - gap, rate);
  const std::int64_t second_place = frame_of(studio, second, rate);
  // The first stroke itself fades within the first half of the time between them.
  CHECK(peak_of(part_of(studio, std::midpoint(first_place, second_place),
                        second_place - millisecond)) <= 0.1F * stroke_level);
}

TEST_CASE("[SR-80884b/AK-ypr0] A stroke right after the start of a pass is in time") {
  /// A rate and how many milliseconds two strokes lie before and after the start of the round.
  struct Case {
    double rate;
    std::int64_t before;
    std::int64_t after;
  };
  const auto [rate, before, after] = GENERATE(Case{.rate = 0.75, .before = 18, .after = 6},
                                              Case{.rate = 0.75, .before = 21, .after = 9},
                                              Case{.rate = 1.2, .before = 32, .after = 14});
  constexpr std::int64_t begin = 2 * quarter_frames;
  constexpr std::uint32_t passes = 4;
  Song song = song_in_frames();
  add_named_stroke(song, begin - (before * millisecond));
  add_named_stroke(song, begin + (after * millisecond));
  Studio studio;
  studio.set_levels(1.0, 0.0, 0.0);
  studio.load(song);
  studio.play(
      {.ranges = {{.start = begin, .end = begin + quarter_frames}}, .rate = rate, .repeats = true});
  const double length = static_cast<double>(quarter_frames) / rate;
  studio.render(std::llround(passes * length));
  for (std::uint32_t pass = 1; pass < passes; ++pass) {
    const std::int64_t known = std::llround((pass + 0.5) * length);
    CHECK(studio.position(known).round_count == pass + 1);
    const std::int64_t place = frame_of(studio, begin + (after * millisecond), rate, known);
    CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >=
          0.8F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-f7b0] Both strokes of a tight flam are in time") {
  constexpr double rate = 0.5;
  constexpr std::int64_t second = 2 * quarter_frames;
  const std::int64_t gap = GENERATE(11, 13, 15) * millisecond;
  const float grace_level = GENERATE(0.5F, 0.8F) * stroke_level;
  Song song = song_in_frames();
  for (const auto& [start, level] :
       {std::pair{second - gap, grace_level}, std::pair{second, stroke_level}}) {
    add_stroke(song.band_left, start, level, 10 * millisecond);
    song.strokes.push_back(start);
  }
  song.band_right = song.band_left;
  Studio studio;
  play_from(studio, song, 0, rate);
  studio.render(6 * quarter_frames);
  const std::int64_t first_place = frame_of(studio, second - gap, rate);
  const std::int64_t second_place = frame_of(studio, second, rate);
  CHECK(std::abs(studio::find_louder(studio.sound().left, 0, 0.2F * stroke_level) - first_place) <=
        millisecond);
  CHECK(peak_of(part_of(studio, second_place - (5 * millisecond), second_place - millisecond)) <=
        0.5F * stroke_level);
  CHECK(peak_of(part_of(studio, second_place - millisecond, second_place + millisecond)) >=
        0.8F * stroke_level);
}

TEST_CASE("[SR-e82f54/AK-ztvv] A stroke right after a tight flam is in time") {
  const double rate = GENERATE(0.75, 0.9);
  constexpr std::int64_t second = 2 * quarter_frames;
  constexpr std::int64_t first = second - (13 * millisecond);
  const std::int64_t third = second + (GENERATE(30, 40) * millisecond);
  Song song = song_in_frames();
  add_stroke(song.band_left, first, 0.5F * stroke_level, 10 * millisecond);
  add_stroke(song.band_right, first, 0.5F * stroke_level, 10 * millisecond);
  song.strokes.push_back(first);
  add_named_stroke(song, second);
  add_named_stroke(song, third);
  Studio studio;
  play_from(studio, song, 0, rate);
  studio.render(6 * quarter_frames);
  const std::int64_t place = frame_of(studio, third, rate);
  CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >= 0.8F * stroke_level);
}

TEST_CASE("[SR-e82f54/AK-kghg] Each stroke is heard from each start") {
  constexpr double rate = 1.4;
  constexpr std::int64_t first = 6000;
  constexpr std::int64_t distance = 7001;
  const std::int64_t begin = GENERATE(4000, 4005, 4012, 4033);
  Song song = song_in_frames();
  for (std::int64_t start = first; start < frames - quarter_frames; start += distance) {
    add_named_stroke(song, start);
  }
  Studio studio;
  play_from(studio, song, begin, rate);
  studio.render(3 * quarter_frames);
  for (std::int64_t start = first; start < 4 * quarter_frames; start += distance) {
    const std::int64_t place = frame_of(studio, start, rate);
    CHECK(peak_of(part_of(studio, place - millisecond, place + millisecond)) >=
          0.8F * stroke_level);
  }
}

TEST_CASE("[SR-e82f54/AK-gn31] Notes without a stroke in the recording change nothing") {
  using Tone = std::pair<double, float>;
  constexpr double rate = 0.5;
  constexpr std::int64_t half_beat = quarter_frames / 2;
  constexpr std::int64_t last_stroke = 8;
  constexpr float chord_level = 0.1F;
  const double tuning = GENERATE(0.97, 0.99, 1.0, 1.02);
  // The first two tones swing against each other, so the chord gets louder again and again.
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (const auto& [hertz, level] :
       {Tone{220.0, chord_level}, Tone{233.1, 0.5F * chord_level}, Tone{329.6, chord_level}}) {
    std::ranges::transform(band, tone(tuning * hertz, level), band.begin(), std::plus{});
  }
  for (std::int64_t stroke = 1; stroke <= last_stroke; ++stroke) {
    add_stroke(band, stroke * half_beat, stroke_level);
  }
  const auto play_chord = [&band](const std::vector<std::int64_t>& notes) -> std::vector<float> {
    Studio studio;
    play(studio, band, rate, notes);
    studio.render(2 * frames);
    const auto chord = part_of(studio, frame_of(studio, (last_stroke + 1) * half_beat, rate),
                               (2 * frames) - quarter_frames);
    return {chord.begin(), chord.end()};
  };
  const auto with_notes = play_chord(notes_each(quarter / 2));
  const auto without_notes = play_chord({});
  CHECK(peak_of(without_notes) > chord_level);
  CHECK(difference_of(with_notes, without_notes) <= 0.01F * chord_level);
}

TEST_CASE("[SR-e82f54/AK-bnvf] A stroke at the very start of the recording keeps its start") {
  constexpr double rate = 0.5;
  const bool is_named = GENERATE(false, true);
  Song song = song_in_frames();
  add_named_stroke(song, 0);
  if (!is_named) {
    song.strokes.clear();
  }
  Studio studio;
  play_from(studio, song, 0, rate);
  studio.render(2 * quarter_frames);
  const auto recorded = std::span{song.band_left}.first(10 * millisecond);
  CHECK(unlikeness(studio, frame_of(studio, 0, rate), recorded) <= 0.06F * stroke_level);
}

TEST_CASE("[SR-e82f54/AK-f96m] A stroke in a quiet part of a loud song keeps its start") {
  constexpr double rate = 0.5;
  constexpr float soft_level = 0.003F;
  constexpr std::int64_t start = 2 * quarter_frames;
  std::vector<float> band = tone(tone_hertz, tone_level);
  std::ranges::fill(std::span{band}.first(frames / 2), 0.0F);
  add_stroke(band, start, soft_level);
  Studio studio;
  play(studio, band, rate, {std::int64_t{2} * quarter});
  studio.render(frames);
  const auto recorded = std::span{band}.subspan(start, 10 * millisecond);
  CHECK(unlikeness(studio, frame_of(studio, start, rate), recorded) <= 0.06F * soft_level);
}

TEST_CASE("[SR-e82f54/AK-xqrh] A held tone has no holes at the slowest tempos") {
  const double rate = GENERATE(0.25, 0.3, 0.4);
  constexpr std::int64_t window = 10 * millisecond;
  const auto band = tone(tone_hertz, tone_level);
  Studio studio;
  play(studio, band, rate);
  studio.render(6 * quarter_frames);
  for (std::int64_t begin = quarter_frames / 2; begin + window < studio.frame(); begin += window) {
    const double heard = level_of(part_of(studio, begin, begin + window));
    CHECK(std::abs(20.0 * std::log10(heard / level_of(band))) <= 1.0);
  }
}

TEST_CASE("[SR-cb4f4b/AK-p52y] No stroke is lost while the rate moves in small steps") {
  constexpr std::int64_t sixteenth = quarter_frames / 4;
  constexpr std::int64_t block = 16 * millisecond;
  constexpr int steps = 200;
  constexpr int steps_per_way = 20;
  constexpr double rate_step = 0.01;
  std::vector<float> band(static_cast<std::size_t>(frames), 0.0F);
  for (std::int64_t start = sixteenth; start < frames - sixteenth; start += sixteenth) {
    add_stroke(band, start, stroke_level);
  }
  double rate = 0.6;
  Studio studio;
  play(studio, band, rate);
  studio.render(quarter_frames);
  std::vector<std::int64_t> places;
  for (int step = 0; step < steps; ++step) {
    rate += (step / steps_per_way) % 2 == 0 ? rate_step : -rate_step;
    studio.set_rate(rate);
    const std::int64_t begin = studio.frame();
    studio.render(block);
    // The place changes with each step, so it has to be asked for frame by frame.
    for (std::int64_t frame = begin; frame < begin + block; ++frame) {
      const auto sixteenth_of = [&studio](std::int64_t moment) -> double {
        return std::floor(studio.position(moment).seconds * studio::sample_rate /
                          static_cast<double>(sixteenth));
      };
      if (sixteenth_of(frame) > sixteenth_of(frame - 1)) {
        places.push_back(frame);
      }
    }
  }
  studio.render(block);
  CHECK(places.size() > steps / steps_per_way);
  for (const std::int64_t place : places) {
    CHECK(peak_of(part_of(studio, place - (2 * millisecond), place + (2 * millisecond))) >=
          0.8F * stroke_level);
  }
}
