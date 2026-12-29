#include "loudness.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <numeric>
#include <optional>
#include <span>
#include <vector>

namespace shedlight {

namespace {

constexpr double step_seconds = 0.00025;
/// In steps: how long the start of an attack is.
constexpr std::int64_t after = 8;

/// The sample at a frame without most of its low frequencies.
auto high(std::span<const float> side, std::size_t frame) -> double {
  constexpr double low_share = 0.95;
  const double last = frame == 0 ? 0.0 : static_cast<double>(side[frame - 1]);
  return static_cast<double>(side[frame]) - (low_share * last);
}

auto product(std::span<const double> left, std::span<const double> right) -> double {
  return std::inner_product(left.begin(), left.end(), right.begin(), 0.0);
}

}  // namespace

Loudness::Loudness(std::span<const float> left, std::span<const float> right, double sample_rate)
    : left_{left},
      right_{right},
      sample_rate_{sample_rate},
      frames_per_step_{static_cast<std::size_t>(std::lround(step_seconds * sample_rate))} {
  double sum = 0.0;
  sums_.reserve((left.size() / frames_per_step_) + 2);
  for (std::size_t frame = 0; frame < left.size(); ++frame) {
    if (frame % frames_per_step_ == 0) {
      sums_.push_back(sum);
    }
    const double now_left = high(left, frame);
    const double now_right = high(right, frame);
    sum += (now_left * now_left) + (now_right * now_right);
  }
  sums_.push_back(sum);
}

auto Loudness::power(std::int64_t begin, std::int64_t end) const -> double {
  const auto length = static_cast<std::int64_t>(sums_.size()) - 1;
  const auto first = static_cast<std::size_t>(std::clamp<std::int64_t>(begin, 0, length));
  const auto last = static_cast<std::size_t>(std::clamp<std::int64_t>(end, 0, length));
  return first == last ? 0.0 : (sums_[last] - sums_[first]) / static_cast<double>(last - first);
}

auto Loudness::loudest(std::int64_t first, std::int64_t last) const -> double {
  double most = 0.0;
  for (std::int64_t step = first; step <= last; ++step) {
    most = std::max(most, power(step, step + after));
  }
  return most;
}

auto Loudness::repeats(double place) const -> bool {
  constexpr double length_seconds = 0.008;
  /// One period of the lowest note of a bass with four strings.
  constexpr double longest_seconds = 0.026;
  constexpr double least_likeness = 0.9;
  /// So few samples per second are enough.
  constexpr double coarse_rate = 24'000.0;

  const auto stride =
      static_cast<std::size_t>(std::max(1.0, std::round(sample_rate_ / coarse_rate)));
  const auto count = [&](double seconds) -> std::size_t {
    return static_cast<std::size_t>(seconds * sample_rate_) / stride;
  };
  const std::size_t length = count(length_seconds);
  const std::size_t longest = count(longest_seconds);
  const auto start = static_cast<std::size_t>(place);
  if (start < longest * stride || start + (length * stride) > left_.size()) {
    return false;
  }
  std::vector<double> sound(longest + length);
  std::size_t frame = start - (longest * stride);
  for (double& sample : sound) {
    sample = high(left_, frame) + high(right_, frame);
    frame += stride;
  }
  const std::span<const double> now = std::span{sound}.subspan(longest);
  const double power_now = product(now, now);
  for (std::size_t first = 0; first + length <= longest; ++first) {
    const std::span<const double> before = std::span{sound}.subspan(first, length);
    if (product(before, now) > least_likeness * std::sqrt(power_now * product(before, before))) {
      return true;
    }
  }
  return false;
}

auto Loudness::rise_near(double likely, double reach_seconds) const -> std::optional<Rise> {
  // In steps.
  const std::int64_t reach = std::llround(reach_seconds / step_seconds);
  constexpr std::int64_t around = 60;
  constexpr std::int64_t before = 24;
  constexpr std::int64_t period = 104;
  constexpr double least_decibels = 3.0;
  constexpr double least_share = 0.1;
  /// What gets this much louder than all of the period before is no repetition.
  constexpr double least_growth = 1.26;
  /// A place far from the likely one has to be so much clearer.
  constexpr double decibels_per_step = 0.025;
  /// Keeps the logarithm away from 0.
  constexpr double silence = 1.0e-9;

  const std::int64_t middle = std::llround(likely / static_cast<double>(frames_per_step_));
  const double least_power = least_share * loudest(middle - around, middle + around);
  double best_score = least_decibels;
  std::int64_t best_step = 0;
  std::optional<Rise> best;
  const auto look = [&](std::int64_t first, std::int64_t last) -> void {
    for (std::int64_t step = std::max<std::int64_t>(first, 0); step <= last; ++step) {
      const double now = power(step, step + after);
      if (now < least_power) {
        continue;
      }
      const double rise =
          10.0 * std::log10((now + silence) / (power(step - before, step) + silence));
      const double score =
          rise - (decibels_per_step * static_cast<double>(std::abs(step - middle)));
      if (score > best_score) {
        best_score = score;
        best_step = step;
        best = {.place = static_cast<double>(step) * static_cast<double>(frames_per_step_),
                .decibels = rise};
      }
    }
  };
  look(middle - reach, middle + reach);
  // What gets louder right outside of the reach already shows at its edge, but in a wrong place.
  if (best.has_value() && best_step > middle + reach - after) {
    look(middle + reach + 1, middle + reach + after);
  } else if (best.has_value() && best_step < middle - reach + after) {
    look(middle - reach - after, middle - reach - 1);
  }
  if (!best.has_value()) {
    return std::nullopt;
  }
  const bool has_grown = power(best_step, best_step + after) >=
                         least_growth * loudest(best_step - period, best_step - after);
  return has_grown || !repeats(best->place) ? best : std::nullopt;
}

}  // namespace shedlight
