#include "drum_kit.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <iterator>
#include <numbers>
#include <span>
#include <vector>

#include "AudioCore.h"
#include "noise.hpp"
#include "realtime.hpp"

namespace shedloop {

namespace {

constexpr double full_circle = 2.0 * std::numbers::pi;

/// A drum head: a tone that falls in pitch while it fades.
struct Head {
  double start_hertz;
  double end_hertz;
  double glide_seconds;
  double level;
  double fade_seconds;
};

/// Snare wires, a stick or the hiss of a cymbal: noise between two frequencies.
struct Hiss {
  double low_hertz;
  double high_hertz;
  double level;
  double rise_seconds;
  double fade_seconds;
};

/// A cymbal: many tones without a common root.
struct Metal {
  std::size_t tone_count;
  double low_hertz;
  double high_hertz;
  double level;
  double fade_seconds;
};

/// Everything that makes up a drum.
struct Recipe {
  std::array<Head, 3> heads;
  std::array<Hiss, 2> hisses;
  Metal metal;
  double seconds;
  double level;
  /// From -1, the left, to 1, the right, as the drummer sits.
  double side;
};

constexpr Head no_head{.start_hertz = 100.0,
                       .end_hertz = 100.0,
                       .glide_seconds = 1.0,
                       .level = 0.0,
                       .fade_seconds = 1.0};
constexpr Hiss no_hiss{.low_hertz = 100.0,
                       .high_hertz = 1000.0,
                       .level = 0.0,
                       .rise_seconds = 0.001,
                       .fade_seconds = 1.0};
constexpr Metal no_metal{
    .tone_count = 0, .low_hertz = 100.0, .high_hertz = 1000.0, .level = 0.0, .fade_seconds = 1.0};

// NOLINTBEGIN(*-magic-numbers): the field before each number names it.

constexpr auto tom(double hertz, double fade_seconds, double side) -> Recipe {
  return {.heads = {{{.start_hertz = hertz * 1.6,
                      .end_hertz = hertz,
                      .glide_seconds = 0.035,
                      .level = 0.8,
                      .fade_seconds = fade_seconds},
                     {.start_hertz = hertz * 2.4,
                      .end_hertz = hertz * 1.59,
                      .glide_seconds = 0.03,
                      .level = 0.3,
                      .fade_seconds = fade_seconds * 0.4},
                     {.start_hertz = 2600.0,
                      .end_hertz = 900.0,
                      .glide_seconds = 0.004,
                      .level = 0.25,
                      .fade_seconds = 0.006}}},
          .hisses = {{{.low_hertz = 900.0,
                       .high_hertz = 5500.0,
                       .level = 0.3,
                       .rise_seconds = 0.0003,
                       .fade_seconds = 0.012},
                      no_hiss}},
          .metal = no_metal,
          .seconds = fade_seconds * 5.0,
          .level = 0.8,
          .side = side};
}

constexpr auto hat(double fade_seconds, double rise_seconds, double level) -> Recipe {
  return {.heads = {{no_head, no_head, no_head}},
          .hisses = {{{.low_hertz = 6500.0,
                       .high_hertz = 16000.0,
                       .level = 0.7,
                       .rise_seconds = rise_seconds,
                       .fade_seconds = fade_seconds},
                      {.low_hertz = 3000.0,
                       .high_hertz = 8000.0,
                       .level = 0.3,
                       .rise_seconds = rise_seconds,
                       .fade_seconds = fade_seconds * 0.5}}},
          .metal = {.tone_count = 24,
                    .low_hertz = 3200.0,
                    .high_hertz = 12000.0,
                    .level = 0.5,
                    .fade_seconds = fade_seconds * 0.9},
          .seconds = fade_seconds * 6.0,
          .level = level,
          .side = -0.45};
}

constexpr auto cymbal(double low_hertz, double fade_seconds, double hiss_level, double side)
    -> Recipe {
  return {.heads = {{no_head, no_head, no_head}},
          .hisses = {{{.low_hertz = low_hertz * 8.0,
                       .high_hertz = 15000.0,
                       .level = hiss_level,
                       .rise_seconds = 0.004,
                       .fade_seconds = fade_seconds * 0.7},
                      {.low_hertz = 2500.0,
                       .high_hertz = 9000.0,
                       .level = hiss_level,
                       .rise_seconds = 0.0005,
                       .fade_seconds = fade_seconds * 0.12}}},
          .metal = {.tone_count = 60,
                    .low_hertz = low_hertz,
                    .high_hertz = 11000.0,
                    .level = 0.7,
                    .fade_seconds = fade_seconds},
          .seconds = fade_seconds * 3.5,
          .level = 0.55,
          .side = side};
}

/// The recipes in the order of sl_drum.
constexpr std::array<Recipe, DrumKit::drum_count> recipes{{
    // Kick: a deep head and the beater that keeps fast double strokes apart.
    {.heads = {{{.start_hertz = 170.0,
                 .end_hertz = 52.0,
                 .glide_seconds = 0.022,
                 .level = 0.9,
                 .fade_seconds = 0.11},
                {.start_hertz = 4200.0,
                 .end_hertz = 1500.0,
                 .glide_seconds = 0.003,
                 .level = 0.4,
                 .fade_seconds = 0.005},
                no_head}},
     .hisses = {{{.low_hertz = 1500.0,
                  .high_hertz = 7000.0,
                  .level = 0.35,
                  .rise_seconds = 0.0002,
                  .fade_seconds = 0.007},
                 no_hiss}},
     .metal = no_metal,
     .seconds = 0.5,
     .level = 0.95,
     .side = 0.0},
    // Snare: two heads and the wires.
    {.heads = {{{.start_hertz = 310.0,
                 .end_hertz = 188.0,
                 .glide_seconds = 0.012,
                 .level = 0.6,
                 .fade_seconds = 0.07},
                {.start_hertz = 480.0,
                 .end_hertz = 325.0,
                 .glide_seconds = 0.01,
                 .level = 0.3,
                 .fade_seconds = 0.045},
                no_head}},
     .hisses = {{{.low_hertz = 1200.0,
                  .high_hertz = 9000.0,
                  .level = 0.75,
                  .rise_seconds = 0.0003,
                  .fade_seconds = 0.085},
                 {.low_hertz = 5000.0,
                  .high_hertz = 14000.0,
                  .level = 0.4,
                  .rise_seconds = 0.0002,
                  .fade_seconds = 0.03}}},
     .metal = no_metal,
     .seconds = 0.45,
     .level = 0.8,
     .side = -0.08},
    // Side stick: wood on the rim.
    {.heads = {{{.start_hertz = 1750.0,
                 .end_hertz = 1680.0,
                 .glide_seconds = 0.01,
                 .level = 0.6,
                 .fade_seconds = 0.016},
                {.start_hertz = 520.0,
                 .end_hertz = 470.0,
                 .glide_seconds = 0.01,
                 .level = 0.4,
                 .fade_seconds = 0.022},
                no_head}},
     .hisses = {{{.low_hertz = 2000.0,
                  .high_hertz = 8000.0,
                  .level = 0.3,
                  .rise_seconds = 0.0001,
                  .fade_seconds = 0.003},
                 no_hiss}},
     .metal = no_metal,
     .seconds = 0.15,
     .level = 0.6,
     .side = -0.08},
    // Clap: a band of noise whose slow rise stands for many hands.
    {.heads = {{no_head, no_head, no_head}},
     .hisses = {{{.low_hertz = 900.0,
                  .high_hertz = 3200.0,
                  .level = 0.8,
                  .rise_seconds = 0.004,
                  .fade_seconds = 0.06},
                 {.low_hertz = 1500.0,
                  .high_hertz = 7000.0,
                  .level = 0.4,
                  .rise_seconds = 0.0004,
                  .fade_seconds = 0.012}}},
     .metal = no_metal,
     .seconds = 0.4,
     .level = 0.6,
     .side = 0.1},
    tom(172.0, 0.2, -0.3),
    tom(140.0, 0.23, -0.05),
    tom(112.0, 0.27, 0.25),
    tom(82.0, 0.34, 0.45),
    hat(0.03, 0.0002, 0.42),
    hat(0.045, 0.003, 0.3),
    hat(0.3, 0.0003, 0.42),
    // Ride: a clear stick over a quiet wash.
    {.heads = {{{.start_hertz = 3150.0,
                 .end_hertz = 3150.0,
                 .glide_seconds = 1.0,
                 .level = 0.3,
                 .fade_seconds = 0.09},
                {.start_hertz = 4730.0,
                 .end_hertz = 4730.0,
                 .glide_seconds = 1.0,
                 .level = 0.2,
                 .fade_seconds = 0.06},
                no_head}},
     .hisses = {{{.low_hertz = 5000.0,
                  .high_hertz = 14000.0,
                  .level = 0.3,
                  .rise_seconds = 0.0003,
                  .fade_seconds = 0.2},
                 no_hiss}},
     .metal = {.tone_count = 40,
               .low_hertz = 480.0,
               .high_hertz = 9000.0,
               .level = 0.35,
               .fade_seconds = 0.7},
     .seconds = 2.2,
     .level = 0.4,
     .side = 0.5},
    // Ride bell: three strong tones.
    {.heads = {{{.start_hertz = 830.0,
                 .end_hertz = 830.0,
                 .glide_seconds = 1.0,
                 .level = 0.45,
                 .fade_seconds = 0.45},
                {.start_hertz = 1370.0,
                 .end_hertz = 1370.0,
                 .glide_seconds = 1.0,
                 .level = 0.35,
                 .fade_seconds = 0.35},
                {.start_hertz = 2290.0,
                 .end_hertz = 2290.0,
                 .glide_seconds = 1.0,
                 .level = 0.25,
                 .fade_seconds = 0.25}}},
     .hisses = {{{.low_hertz = 4000.0,
                  .high_hertz = 12000.0,
                  .level = 0.25,
                  .rise_seconds = 0.0002,
                  .fade_seconds = 0.02},
                 no_hiss}},
     .metal = {.tone_count = 30,
               .low_hertz = 700.0,
               .high_hertz = 9000.0,
               .level = 0.15,
               .fade_seconds = 0.6},
     .seconds = 2.0,
     .level = 0.45,
     .side = 0.5},
    cymbal(430.0, 0.85, 0.5, -0.55),
    cymbal(365.0, 0.95, 0.5, 0.6),
    cymbal(720.0, 0.3, 0.5, -0.25),
    cymbal(290.0, 0.5, 0.75, 0.7),
    // Other: a wood block.
    {.heads = {{{.start_hertz = 960.0,
                 .end_hertz = 940.0,
                 .glide_seconds = 0.01,
                 .level = 0.6,
                 .fade_seconds = 0.03},
                {.start_hertz = 2420.0,
                 .end_hertz = 2400.0,
                 .glide_seconds = 0.01,
                 .level = 0.25,
                 .fade_seconds = 0.012},
                no_head}},
     .hisses = {{{.low_hertz = 2000.0,
                  .high_hertz = 8000.0,
                  .level = 0.1,
                  .rise_seconds = 0.0001,
                  .fade_seconds = 0.003},
                 no_hiss}},
     .metal = no_metal,
     .seconds = 0.2,
     .level = 0.5,
     .side = 0.2},
}};
// NOLINTEND(*-magic-numbers)

/// A filter of second order after Robert Bristow-Johnson's cookbook.
class Filter {
 public:
  enum class Kind : std::uint8_t { low_pass, high_pass };

  Filter(Kind kind, double hertz, double sample_rate) {
    constexpr double highest_share = 0.45;
    const double angle = full_circle * std::min(hertz, highest_share * sample_rate) / sample_rate;
    const double cosine = std::cos(angle);
    const double alpha = std::sin(angle) / std::numbers::sqrt2;
    const double scale = 1.0 / (1.0 + alpha);
    const double edge = kind == Kind::low_pass ? 1.0 - cosine : 1.0 + cosine;
    outer_ = 0.5 * edge * scale;
    middle_ = (kind == Kind::low_pass ? edge : -edge) * scale;
    feedback_1_ = -2.0 * cosine * scale;
    feedback_2_ = (1.0 - alpha) * scale;
  }

  auto process(double input) -> double {
    const double output = (outer_ * input) + state_1_;
    state_1_ = (middle_ * input) - (feedback_1_ * output) + state_2_;
    state_2_ = (outer_ * input) - (feedback_2_ * output);
    return output;
  }

 private:
  double outer_{0.0};
  double middle_{0.0};
  double feedback_1_{0.0};
  double feedback_2_{0.0};
  double state_1_{0.0};
  double state_2_{0.0};
};

auto fade_per_frame(double seconds, double sample_rate) -> double {
  return std::exp(-1.0 / (seconds * sample_rate));
}

void add_head(const Head& head, double tuning, double sample_rate, std::span<double> target) {
  const double fade = fade_per_frame(head.fade_seconds, sample_rate);
  const double glide = fade_per_frame(head.glide_seconds, sample_rate);
  double level = head.level;
  double above = (head.start_hertz - head.end_hertz) * tuning;
  double phase = 0.0;
  for (double& sample : target) {
    sample += level * std::sin(phase);
    phase += full_circle * ((head.end_hertz * tuning) + above) / sample_rate;
    above *= glide;
    level *= fade;
  }
}

void add_hiss(const Hiss& hiss, Noise& noise, double sample_rate, std::span<double> target) {
  Filter high_pass{Filter::Kind::high_pass, hiss.low_hertz, sample_rate};
  Filter low_pass{Filter::Kind::low_pass, hiss.high_hertz, sample_rate};
  const double fade = fade_per_frame(hiss.fade_seconds, sample_rate);
  const double rise = fade_per_frame(hiss.rise_seconds, sample_rate);
  double level = hiss.level;
  double missing = 1.0;
  for (double& sample : target) {
    missing *= rise;
    sample += level * (1.0 - missing) * low_pass.process(high_pass.process(noise.next()));
    level *= fade;
  }
}

/// Tones that are calculated side by side, which the compiler turns into vector code. A
/// tone turns from sample to sample like the hand of a clock while it fades.
struct Tones {
  static constexpr std::size_t count = 8;
  std::array<float, count> cosine{};
  std::array<float, count> sine{};
  std::array<float, count> turn_cosine{};
  std::array<float, count> turn_sine{};

  auto next() -> float {
    float sum = 0.0F;
    for (std::size_t tone = 0; tone < count; ++tone) {
      sum += sine[tone];
      const float next = (cosine[tone] * turn_cosine[tone]) - (sine[tone] * turn_sine[tone]);
      sine[tone] = (cosine[tone] * turn_sine[tone]) + (sine[tone] * turn_cosine[tone]);
      cosine[tone] = next;
    }
    return sum;
  }
};

void add_metal(const Metal& metal, Noise& noise, double sample_rate, std::span<double> target) {
  // How much earlier than the lowest tone the highest one fades, and by how much chance
  // moves each.
  constexpr double longest = 1.2;
  constexpr double spread = 0.3;
  const double width = std::log(metal.high_hertz / metal.low_hertz);
  const auto tone_count = static_cast<double>(metal.tone_count);
  const double mean_level = metal.level / std::sqrt(tone_count);
  for (std::size_t first = 0; first < metal.tone_count; first += Tones::count) {
    Tones tones;
    for (std::size_t lane = 0; lane < std::min(Tones::count, metal.tone_count - first); ++lane) {
      // Tones spread evenly in pitch, each moved by chance; high tones fade first.
      const double place =
          (static_cast<double>(first + lane) + (0.5 * (1.0 + noise.next()))) / tone_count;
      const double hertz = metal.low_hertz * std::exp(width * place);
      const double seconds =
          metal.fade_seconds * (longest - place) * (1.0 + (spread * noise.next()));
      const double angle = full_circle * hertz / sample_rate;
      const double fade = fade_per_frame(seconds, sample_rate);
      tones.turn_cosine[lane] = static_cast<float>(std::cos(angle) * fade);
      tones.turn_sine[lane] = static_cast<float>(std::sin(angle) * fade);
      tones.cosine[lane] = static_cast<float>(mean_level * noise.next());
    }
    for (double& sample : target) {
      sample += static_cast<double>(tones.next());
    }
  }
}

/// Fades the end out, darkens the sound for a soft stroke and brings its peak to `level`.
auto finish(std::span<const double> source, double cutoff_hertz, double level, double sample_rate)
    -> std::vector<float> {
  constexpr double tail_seconds = 0.01;
  Filter low_pass{Filter::Kind::low_pass, cutoff_hertz, sample_rate};
  std::vector<double> filtered;
  filtered.reserve(source.size());
  std::ranges::transform(source, std::back_inserter(filtered),
                         [&](double sample) -> double { return low_pass.process(sample); });
  const auto tail = std::min(static_cast<std::size_t>(tail_seconds * sample_rate), filtered.size());
  double gain = 1.0;
  for (double& sample : std::span{filtered}.last(tail)) {
    gain -= 1.0 / static_cast<double>(tail);
    sample *= gain;
  }
  const double peak = std::abs(
      std::ranges::max(filtered, {}, [](double sample) -> double { return std::abs(sample); }));
  const double scale = peak > 0.0 ? level / peak : 0.0;
  std::vector<float> result;
  result.reserve(filtered.size());
  std::ranges::transform(filtered, std::back_inserter(result), [&](double sample) -> float {
    return static_cast<float>(sample * scale);
  });
  return result;
}

/// How much of the high tones the layers keep, from soft to hard.
constexpr std::array<double, 3> layer_cutoffs{4500.0, 9000.0, 20000.0};

}  // namespace

DrumKit::DrumKit(double sample_rate) {
  for (std::size_t drum = 0; drum < drum_count; ++drum) {
    const Recipe& recipe = recipes[drum];
    for (std::size_t version = 0; version < version_count; ++version) {
      constexpr double detuning = 0.006;
      const double tuning = 1.0 + (detuning * static_cast<double>(version));
      constexpr std::uint32_t seed_step = 7919;
      Noise noise{static_cast<std::uint32_t>((drum * version_count) + version + 1) * seed_step};
      std::vector<double> sound(static_cast<std::size_t>(recipe.seconds * sample_rate), 0.0);
      for (const Head& head : recipe.heads) {
        if (head.level > 0.0) {
          add_head(head, tuning, sample_rate, sound);
        }
      }
      for (const Hiss& hiss : recipe.hisses) {
        if (hiss.level > 0.0) {
          add_hiss(hiss, noise, sample_rate, sound);
        }
      }
      add_metal(recipe.metal, noise, sample_rate, sound);
      for (std::size_t layer = 0; layer < layer_count; ++layer) {
        samples_[(((drum * layer_count) + layer) * version_count) + version] =
            finish(sound, layer_cutoffs[layer], recipe.level, sample_rate);
      }
    }
  }
}

auto DrumKit::sound(sl_drum drum, std::uint8_t velocity, std::size_t count) const SHEDLOOP_REALTIME
    -> DrumSound {
  constexpr double full_velocity = 127.0;
  // Loudness grows faster than velocity, as on the pads of an electronic kit.
  constexpr double curve = 1.7;
  constexpr double quarter_circle = std::numbers::pi / 4.0;
  const auto index = static_cast<std::size_t>(drum);
  const double strength = std::min(static_cast<double>(velocity) / full_velocity, 1.0);
  const auto layer = std::min(static_cast<std::size_t>(strength * static_cast<double>(layer_count)),
                              layer_count - 1);
  const double gain = std::pow(strength, curve);
  // Equal power, so that a drum is as loud at the side as in the middle.
  const double angle = quarter_circle * (1.0 + recipes[index].side);
  return {.samples =
              samples_[(((index * layer_count) + layer) * version_count) + (count % version_count)],
          .left = static_cast<float>(gain * std::cos(angle)),
          .right = static_cast<float>(gain * std::sin(angle))};
}

}  // namespace shedloop
