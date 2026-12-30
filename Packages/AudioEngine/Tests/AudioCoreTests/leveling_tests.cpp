#include <algorithm>
#include <catch_amalgamated.hpp>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <numbers>
#include <vector>

#include "AudioCore.h"
#include "studio.hpp"

using studio::peak_of;
using studio::quarter;
using studio::quarter_frames;
using studio::Song;
using studio::Studio;
using studio::unique_band;

namespace {

constexpr std::int64_t bar = std::int64_t{4} * quarter;
constexpr std::int64_t bar_frames = 4 * quarter_frames;

/// The factor of a level in decibels.
auto factor_of(double decibels) -> float {
  return static_cast<float>(std::pow(10.0, decibels / 20.0));
}

/// A steady tone whose peaks lie at a level in decibels of full scale.
auto tone(double hertz, double decibels, double seconds, double sample_rate = studio::sample_rate)
    -> std::vector<float> {
  std::vector<float> samples(static_cast<std::size_t>(std::llround(seconds * sample_rate)));
  const double turn = 2.0 * std::numbers::pi * hertz / sample_rate;
  for (std::size_t frame = 0; frame < samples.size(); ++frame) {
    samples[frame] =
        factor_of(decibels) * static_cast<float>(std::sin(turn * static_cast<double>(frame)));
  }
  return samples;
}

/// The same samples on both sides.
auto both_sides(const std::vector<float>& samples) -> sl_recording {
  return {.left = samples.data(), .right = samples.data(), .frame_count = samples.size()};
}

/// The suggestion for a song.
auto gain_for(const std::vector<float>& band, const std::vector<float>& drums = {},
              double sample_rate = studio::sample_rate) -> double {
  const sl_recording band_view = both_sides(band);
  const sl_recording drums_view = both_sides(drums);
  double gain = std::numeric_limits<double>::quiet_NaN();
  REQUIRE(sl_suggest_song_gain(&band_view, &drums_view, sample_rate, &gain) == SL_STATUS_OK);
  return gain;
}

}  // namespace

TEST_CASE("[SR-bf0bb6/AK-kcrp] A tone of known loudness gets the right gain") {
  const double sample_rate = GENERATE(44'100.0, 48'000.0);
  CHECK(gain_for(tone(1000.0, -23.0, 10.0, sample_rate), {}, sample_rate) ==
        Catch::Approx(7.0).margin(0.1));
}

TEST_CASE("[SR-bf0bb6/AK-sswv] The suggestion has a limit") {
  CHECK(gain_for(tone(1000.0, -60.0, 10.0)) == Catch::Approx(24.0));
}

TEST_CASE("[SR-bf0bb6/AK-pkqh] High tones count more than low ones") {
  const double low = gain_for(tone(100.0, -23.0, 10.0));
  const double high = gain_for(tone(10'000.0, -23.0, 10.0));
  CHECK(low - high == Catch::Approx(5.2).margin(0.1));
}

TEST_CASE("[SR-bf0bb6/AK-b13y] Two recordings count as their sum") {
  const auto longer = tone(440.0, -20.0, 10.0);
  const auto shorter = unique_band(5 * std::int64_t{48'000}, 0.1F);
  auto sum = longer;
  for (std::size_t index = 0; index < shorter.size(); ++index) {
    sum[index] += shorter[index];
  }
  CHECK(gain_for(longer, shorter) == Catch::Approx(gain_for(sum)).margin(0.01));
  CHECK(gain_for(shorter, longer) == Catch::Approx(gain_for(sum)).margin(0.01));
}

TEST_CASE("[SR-bf0bb6/AK-wkpg] Pauses and quiet passages do not count") {
  auto samples = tone(1000.0, -23.0, 20.0);
  const double without_pause = gain_for(samples);
  if (GENERATE(false, true)) {
    const auto quiet = tone(1000.0, -40.0, 40.0);
    samples.insert(samples.end(), quiet.begin(), quiet.end());
  } else {
    samples.resize(3 * samples.size());
  }
  CHECK(gain_for(samples) == Catch::Approx(without_pause).margin(0.1));
}

TEST_CASE("[SR-bf0bb6/AK-g1kg] A peak limits how much louder a song gets") {
  auto samples = tone(1000.0, -40.0, 10.0);
  // Near the end, where no whole step of the measurement is left.
  samples.push_back(factor_of(-13.0));
  CHECK(gain_for(samples) == Catch::Approx(12.0).margin(0.01));
  samples.back() = factor_of(-0.5);
  CHECK(gain_for(samples) == Catch::Approx(0.0).margin(0.01));
}

TEST_CASE("[SR-bf0bb6/AK-gdsp] Silence keeps its level") {
  CHECK(gain_for({}) == Catch::Approx(0.0));
  CHECK(gain_for(std::vector<float>(96'000, 0.0F)) == Catch::Approx(0.0));
  // What a damaged file holds is silent as well.
  CHECK(gain_for(std::vector<float>(96'000, std::numeric_limits<float>::infinity())) ==
        Catch::Approx(0.0));
}

TEST_CASE("[SR-323bbd/AK-pts9] The gain of a song moves both recordings and no click") {
  Song song;
  song.band_left = unique_band(bar_frames, 0.3F);
  song.band_right = song.band_left;
  song.drums_left.assign(song.band_left.rbegin(), song.band_left.rend());
  song.drums_right = song.drums_left;
  const auto sound_at = [&](double click, double gain) -> std::vector<float> {
    Studio studio;
    studio.set_levels(1.0 - click, 1.0 - click, click, gain);
    studio.load(song);
    studio.play({.ranges = {{.start = 0, .end = bar}}});
    studio.render(bar_frames / 2);
    return studio.sound().left;
  };
  const auto usual = sound_at(0.0, 0.0);
  CHECK(peak_of(usual) > 0.4F);
  CHECK(std::ranges::equal(usual, sound_at(0.0, -6.02), [](float left, float right) -> bool {
    return std::abs((0.5F * left) - right) <= 0.01F * std::abs(right);
  }));
  CHECK(std::ranges::equal(sound_at(1.0, 0.0), sound_at(1.0, -6.02)));
}

TEST_CASE("[SR-323bbd/AK-cym6] The highest gain stays below full scale") {
  Song song;
  song.band_left = unique_band(2 * bar_frames, 1.0F);
  song.band_right = song.band_left;
  song.drums_left = song.band_left;
  song.drums_right = song.band_left;
  Studio studio;
  studio.set_levels(1.0, 1.0, 1.0, 24.0);
  studio.load(song);
  studio.play({.ranges = {{.start = 0, .end = 2 * bar}}});
  studio.render(2 * bar_frames);
  CHECK(peak_of(studio.sound().left) > 0.9F);
  CHECK(peak_of(studio.sound().left) <= 1.0F);
  CHECK(peak_of(studio.sound().right) <= 1.0F);
}

TEST_CASE("[SR-bf0bb6/AK-rpmx] Damaged samples do not count in the gain") {
  auto samples = tone(1000.0, -23.0, 10.0);
  const double undamaged = gain_for(samples);
  samples[samples.size() / 2] = GENERATE(std::numeric_limits<float>::infinity(),
                                         std::numeric_limits<float>::quiet_NaN(), 1.0e9F);
  CHECK(gain_for(samples) == Catch::Approx(undamaged).margin(0.1));
}

TEST_CASE("[SR-bf0bb6/AK-g1kg] A peak on either side limits how much louder a song gets") {
  const auto quiet = tone(1000.0, -40.0, 10.0);
  auto loud = quiet;
  loud[loud.size() / 2] = factor_of(-13.0);
  const bool is_right = GENERATE(false, true);
  const sl_recording band{.left = (is_right ? quiet : loud).data(),
                          .right = (is_right ? loud : quiet).data(),
                          .frame_count = quiet.size()};
  const sl_recording drums{};
  double gain = 0.0;
  REQUIRE(sl_suggest_song_gain(&band, &drums, studio::sample_rate, &gain) == SL_STATUS_OK);
  CHECK(gain == Catch::Approx(12.0).margin(0.01));
}
