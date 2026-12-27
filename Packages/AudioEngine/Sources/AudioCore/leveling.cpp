#include "leveling.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <functional>
#include <numbers>
#include <numeric>
#include <optional>
#include <span>
#include <vector>

#include "decibels.hpp"
#include "parts.hpp"

namespace shedlight {

namespace {

/// The loudness that every song gets, in LUFS.
constexpr double target_loudness = -16.0;
/// The level that a song never reaches by getting louder, in decibels of full scale.
constexpr double highest_peak = -1.0;

/// ITU-R BS.1770 measures blocks of 0.4 s that start 0.1 s apart.
constexpr double step_seconds = 0.1;
constexpr std::size_t steps_per_block = 4;
/// The loudness of a sound whose weighted power is 1, in LUFS.
constexpr double loudness_of_one = -0.691;
/// Blocks below this loudness are silence, in LUFS.
constexpr double silence_loudness = -70.0;
/// Blocks that are this much quieter than the rest are pauses: 10 dB, as a power.
constexpr double pause_share = 0.1;

/// A filter with two poles and two zeros.
class Filter {
 public:
  /// The factors of the last three inputs and the last two outputs.
  struct Factors {
    std::array<double, 3> input;
    std::array<double, 2> output;
  };

  explicit Filter(const Factors& factors) : factors_{factors} {}

  /// Returns the output for the next input.
  auto next(double input) -> double {
    const double output = (factors_.input[0] * input) + state_[0];
    state_[0] = (factors_.input[1] * input) - (factors_.output[0] * output) + state_[1];
    state_[1] = (factors_.input[2] * input) - (factors_.output[1] * output);
    return output;
  }

 private:
  Factors factors_;
  std::array<double, 2> state_{};
};

/// The first filter of ITU-R BS.1770: a head makes high tones about 4 dB louder. The standard
/// only gives the factors for 48000 Hz; these values lead to them, and to those of other rates.
auto head_filter(double sample_rate) -> Filter {
  constexpr double hertz = 1681.974450955533;
  constexpr double quality = 0.7071752369554196;
  constexpr double high_level = 1.5848647011308556;
  constexpr double middle_level = 1.2587209302325617;
  const double place = std::tan(std::numbers::pi * hertz / sample_rate);
  const double square = place * place;
  const double width = place / quality;
  const double whole = 1.0 + width + square;
  return Filter{{.input = {(high_level + (middle_level * width) + square) / whole,
                           2.0 * (square - high_level) / whole,
                           (high_level - (middle_level * width) + square) / whole},
                 .output = {2.0 * (square - 1.0) / whole, (1.0 - width + square) / whole}}};
}

/// The second filter of ITU-R BS.1770: an ear hears low tones less.
auto ear_filter(double sample_rate) -> Filter {
  constexpr double hertz = 38.13547087602444;
  constexpr double quality = 0.5003270373238773;
  const double place = std::tan(std::numbers::pi * hertz / sample_rate);
  const double square = place * place;
  const double width = place / quality;
  const double whole = 1.0 + width + square;
  return Filter{{.input = {1.0, -2.0, 1.0},
                 .output = {2.0 * (square - 1.0) / whole, (1.0 - width + square) / whole}}};
}

/// What one side of a song adds to its loudness.
struct Measurement {
  /// The weighted power of each step.
  std::vector<double> steps;
  /// The largest sample, without its sign.
  double peak{0.0};
};

/// Measures one side of the sum of both recordings.
auto measure(std::span<const float> band, std::span<const float> drums, double sample_rate)
    -> Measurement {
  const auto sample_at = [](std::span<const float> samples, std::size_t index) -> double {
    return index < samples.size() && !is_damaged(samples[index])
               ? static_cast<double>(samples[index])
               : 0.0;
  };
  const auto step_frames = static_cast<std::size_t>(std::lround(step_seconds * sample_rate));
  const std::size_t frames = std::max(band.size(), drums.size());
  Filter head = head_filter(sample_rate);
  Filter ear = ear_filter(sample_rate);
  Measurement result;
  result.steps.reserve(frames / step_frames);
  double power = 0.0;
  for (std::size_t frame = 0; frame < frames; ++frame) {
    const double sample = sample_at(band, frame) + sample_at(drums, frame);
    result.peak = std::max(result.peak, std::abs(sample));
    const double weighted = ear.next(head.next(sample));
    power += weighted * weighted;
    if ((frame + 1) % step_frames == 0) {
      result.steps.push_back(power / static_cast<double>(step_frames));
      power = 0.0;
    }
  }
  return result;
}

/// The mean of all powers above a threshold, or nothing if there is none.
auto mean_above(std::span<const double> powers, double threshold) -> std::optional<double> {
  double sum = 0.0;
  std::size_t count = 0;
  for (const double power : powers) {
    if (power > threshold) {
      sum += power;
      ++count;
    }
  }
  return count > 0 ? std::optional{sum / static_cast<double>(count)} : std::nullopt;
}

/// The loudness of a whole song in LUFS, or nothing if it is silent. Pauses do not count.
auto loudness_of(std::span<const double> steps) -> std::optional<double> {
  std::vector<double> blocks;
  for (std::size_t first = 0; first + steps_per_block <= steps.size(); ++first) {
    const std::span<const double> block = steps.subspan(first, steps_per_block);
    blocks.push_back(std::accumulate(block.begin(), block.end(), 0.0) /
                     static_cast<double>(steps_per_block));
  }
  const double silence = power_of_decibels(silence_loudness - loudness_of_one);
  const std::optional<double> all = mean_above(blocks, silence);
  if (!all.has_value()) {
    return std::nullopt;
  }
  // The loudest block is above both thresholds.
  const double music = mean_above(blocks, std::max(silence, *all * pause_share)).value_or(*all);
  return loudness_of_one + decibels_of_power(music);
}

}  // namespace

auto suggest_gain(const Sides& band, const Sides& drums, double sample_rate) -> double {
  Measurement left = measure(band.left, drums.left, sample_rate);
  const Measurement right = measure(band.right, drums.right, sample_rate);
  std::ranges::transform(left.steps, right.steps, left.steps.begin(), std::plus<>{});
  const std::optional<double> loudness = loudness_of(left.steps);
  if (!loudness.has_value()) {
    return 0.0;
  }
  const double wanted = target_loudness - *loudness;
  const double room = highest_peak - decibels_of_level(std::max(left.peak, right.peak));
  // A song whose peaks leave no room stays as it is.
  return std::clamp(std::min(wanted, std::max(room, 0.0)), -max_gain, max_gain);
}

}  // namespace shedlight
