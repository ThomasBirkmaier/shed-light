#include "attack_finder.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstddef>
#include <cstdint>
#include <numbers>
#include <numeric>
#include <optional>
#include <span>
#include <vector>

#include "signalsmith.hpp"

namespace shedloop {

namespace {

/// How loud the recording is, in steps of a quarter of a millisecond. High frequencies
/// count more, because an attack has more of them than what sounds on.
class Loudness {
 public:
  Loudness(std::span<const float> left, std::span<const float> right, double sample_rate)
      : frames_per_step_{static_cast<std::size_t>(std::lround(step_seconds * sample_rate))} {
    constexpr double low_share = 0.95;
    double sum = 0.0;
    double last_left = 0.0;
    double last_right = 0.0;
    sums_.reserve((left.size() / frames_per_step_) + 1);
    for (std::size_t frame = 0; frame < left.size(); ++frame) {
      if (frame % frames_per_step_ == 0) {
        sums_.push_back(sum);
      }
      const auto now_left = static_cast<double>(left[frame]);
      const auto now_right = static_cast<double>(right[frame]);
      const double rise_left = now_left - (low_share * last_left);
      const double rise_right = now_right - (low_share * last_right);
      sum += (rise_left * rise_left) + (rise_right * rise_right);
      last_left = now_left;
      last_right = now_right;
    }
    sums_.push_back(sum);
  }

  /// The length of a step in frames.
  [[nodiscard]] auto frames_per_step() const -> double {
    return static_cast<double>(frames_per_step_);
  }

  /// The mean power of the steps from `begin` to `end`; outside of the recording there is
  /// none.
  [[nodiscard]] auto power(std::int64_t begin, std::int64_t end) const -> double {
    const auto length = static_cast<std::int64_t>(sums_.size()) - 1;
    const auto first = static_cast<std::size_t>(std::clamp<std::int64_t>(begin, 0, length));
    const auto last = static_cast<std::size_t>(std::clamp<std::int64_t>(end, 0, length));
    return first == last ? 0.0 : (sums_[last] - sums_[first]) / static_cast<double>(last - first);
  }

 private:
  static constexpr double step_seconds = 0.00025;

  std::size_t frames_per_step_;
  /// The sum of all power before each step, so that every mean takes two reads.
  std::vector<double> sums_;
};

/// Finds the attack near a likely place: the steepest rise within 15 ms. Returns nothing if
/// the recording hardly gets louder there.
auto find_near(const Loudness& loudness, double likely) -> std::optional<double> {
  // In steps.
  constexpr std::int64_t reach = 60;
  constexpr std::int64_t after = 8;
  constexpr std::int64_t before = 24;
  constexpr double least_decibels = 3.0;
  constexpr double least_share = 0.1;
  /// A place far from the likely one has to be so much clearer.
  constexpr double decibels_per_step = 0.025;
  /// Keeps the logarithm away from 0.
  constexpr double silence = 1.0e-9;

  const std::int64_t middle = std::llround(likely / loudness.frames_per_step());
  double loudest = 0.0;
  for (std::int64_t step = middle - reach; step <= middle + reach; ++step) {
    loudest = std::max(loudest, loudness.power(step, step + after));
  }
  double best_score = least_decibels;
  std::optional<double> best;
  for (std::int64_t step = std::max<std::int64_t>(middle - reach, 0); step <= middle + reach;
       ++step) {
    const double now = loudness.power(step, step + after);
    if (now < least_share * loudest) {
      continue;
    }
    const double rise =
        10.0 * std::log10((now + silence) / (loudness.power(step - before, step) + silence));
    const double score = rise - (decibels_per_step * static_cast<double>(std::abs(step - middle)));
    if (score > best_score) {
      best_score = score;
      best = static_cast<double>(step) * loudness.frames_per_step();
    }
  }
  return best;
}

/// How much new sound each moment brings, over all pitches (after Böck and Widmer, "Maximum
/// filter vibrato suppression for onset detection", 2013).
class Novelty {
 public:
  Novelty(std::span<const float> left, std::span<const float> right, double sample_rate)
      : sample_rate_{sample_rate}, fourier_{window_length}, spectrum_(window_length / 2) {
    find_bands();
    for (std::size_t index = 0; index < window_length; ++index) {
      const double turn = 2.0 * std::numbers::pi * (static_cast<double>(index) + 0.5) /
                          static_cast<double>(window_length);
      window_.push_back(static_cast<float>(0.5 - (0.5 * std::cos(turn))));
    }
    const double scale = level_scale(left, right);
    std::array<std::vector<float>, lag + 1> levels;
    std::ranges::fill(levels, std::vector<float>(bands_.size() - 1));
    const std::size_t steps = (left.size() / hop) + 1;
    values_.reserve(steps);
    for (std::size_t step = 0; step < steps; ++step) {
      std::vector<float>& now = levels[step % levels.size()];
      measure(left, right, step, scale, now);
      values_.push_back(step < lag ? 0.0F : rise(levels[(step + 1) % levels.size()], now));
    }
  }

  /// The frames in which clearly more sound begins than around them.
  [[nodiscard]] auto peaks() const -> std::vector<double> {
    constexpr float least = 0.05F;
    constexpr float least_ratio = 1.5F;
    constexpr double near_seconds = 0.03;
    constexpr double around_seconds = 0.12;
    const std::size_t near = steps_in(near_seconds);
    const std::size_t around = steps_in(around_seconds);
    std::vector<double> found;
    std::optional<std::size_t> last;
    for (std::size_t step = 0; step < values_.size(); ++step) {
      const float value = values_[step];
      if (value < least || (last.has_value() && step - *last < near)) {
        continue;
      }
      const std::span<const float> neighbors = window_around(step, around);
      const float mean = std::accumulate(neighbors.begin(), neighbors.end(), 0.0F) /
                         static_cast<float>(neighbors.size());
      if (value < std::ranges::max(window_around(step, near)) ||
          value < (mean * least_ratio) + (least / 2.0F)) {
        continue;
      }
      last = step;
      // The rise lies between the two moments that are compared.
      found.push_back((static_cast<double>(step) - (static_cast<double>(lag) / 2.0)) *
                      static_cast<double>(hop));
    }
    return found;
  }

 private:
  static constexpr std::size_t window_length = 1024;
  static constexpr std::size_t hop = 128;
  /// How many steps lie between two moments that are compared.
  static constexpr std::size_t lag = 4;

  /// Divides the pitches into bands that get wider like the notes of a piano.
  void find_bands() {
    constexpr double ratio = 1.13;
    constexpr std::size_t lowest = 2;
    constexpr std::size_t highest = (window_length / 2) - 1;
    bands_.push_back(lowest);
    while (bands_.back() < highest) {
      const auto next =
          static_cast<std::size_t>(std::llround(static_cast<double>(bands_.back()) * ratio));
      bands_.push_back(std::min(highest, std::max(bands_.back() + 1, next)));
    }
  }

  /// Makes the result the same for a quiet and a loud recording.
  static auto level_scale(std::span<const float> left, std::span<const float> right) -> double {
    constexpr double range = 120.0;
    constexpr double silence = 1.0e-6;
    double power = 0.0;
    for (const std::span<const float> side : {left, right}) {
      for (const float sample : side) {
        power += static_cast<double>(sample) * static_cast<double>(sample);
      }
    }
    const double level =
        std::sqrt(power / static_cast<double>(std::max<std::size_t>(2 * left.size(), 1)));
    return range / (level + silence) / static_cast<double>(window_length);
  }

  /// Writes the level of each band around a step.
  void measure(std::span<const float> left, std::span<const float> right, std::size_t step,
               double scale, std::vector<float>& levels) {
    std::ranges::fill(levels, 0.0F);
    for (const std::span<const float> side : {left, right}) {
      std::array<float, window_length> piece{};
      for (std::size_t index = 0; index < window_length; ++index) {
        // The step is in the middle of the window.
        const std::size_t frame = (step * hop) + index;
        if (frame >= window_length / 2 && frame - (window_length / 2) < side.size()) {
          piece[index] = side[frame - (window_length / 2)] * window_[index];
        }
      }
      fourier_.fft(piece.data(), spectrum_.data());
      for (std::size_t band = 0; band < levels.size(); ++band) {
        for (std::size_t bin = bands_[band]; bin < bands_[band + 1]; ++bin) {
          levels[band] += std::norm(spectrum_[bin]);
        }
      }
    }
    for (float& level : levels) {
      level = static_cast<float>(std::log10(1.0 + (scale * std::sqrt(static_cast<double>(level)))));
    }
  }

  /// How much louder the bands are than before. The loudest neighbor counts, so that a note
  /// that slides is not taken for a new one.
  static auto rise(std::span<const float> before, std::span<const float> now) -> float {
    float sum = 0.0F;
    for (std::size_t band = 0; band < now.size(); ++band) {
      const std::size_t first = band == 0 ? 0 : band - 1;
      const std::size_t count = std::min(band + 2, now.size()) - first;
      sum += std::max(0.0F, now[band] - std::ranges::max(before.subspan(first, count)));
    }
    return sum / static_cast<float>(now.size());
  }

  [[nodiscard]] auto steps_in(double seconds) const -> std::size_t {
    return static_cast<std::size_t>(seconds * sample_rate_ / static_cast<double>(hop));
  }

  [[nodiscard]] auto window_around(std::size_t step, std::size_t reach) const
      -> std::span<const float> {
    const std::size_t first = step - std::min(step, reach);
    const std::size_t end = std::min(step + reach + 1, values_.size());
    return std::span{values_}.subspan(first, end - first);
  }

  double sample_rate_;
  SignalsmithFourier fourier_;
  std::vector<std::complex<float>> spectrum_;
  std::vector<float> window_;
  /// The first bin of each band and the end of the last one.
  std::vector<std::size_t> bands_;
  std::vector<float> values_;
};

/// The value in the middle of the list once it is in order.
auto median(std::vector<double> values) -> double {
  const auto middle = values.begin() + static_cast<std::ptrdiff_t>(values.size() / 2);
  std::ranges::nth_element(values, middle);
  return *middle;
}

/// Moves the hints onto the attacks that they stand for.
///
/// A recording made from the same notes is late or early by the same time everywhere. Then
/// this time counts and not each single attack, because other sounds blur some of them. In
/// a recording with a time of its own, each hint moves to its attack.
auto place_hints(std::span<const double> hints, const Loudness& loudness, double sample_rate)
    -> std::vector<double> {
  constexpr double most_spread_seconds = 0.003;
  std::vector<double> moves;
  std::vector<double> attacks;
  for (const double hint : hints) {
    if (const std::optional<double> attack = find_near(loudness, hint)) {
      moves.push_back(*attack - hint);
      attacks.push_back(*attack);
    }
  }
  // Rises that are there by chance also lie close together once in a while.
  if (moves.empty() || moves.size() < hints.size() / 4) {
    return attacks;
  }
  const double move = median(moves);
  for (double& distance : moves) {
    distance = std::abs(distance - move);
  }
  if (median(moves) <= most_spread_seconds * sample_rate) {
    attacks.assign(hints.begin(), hints.end());
    for (double& attack : attacks) {
      attack += move;
    }
  }
  return attacks;
}

}  // namespace

auto find_attacks(std::span<const float> left, std::span<const float> right, double sample_rate,
                  std::span<const double> hints) -> std::vector<double> {
  // An attack found this close to a hint is the one that the hint stands for.
  constexpr double same_seconds = 0.02;
  // Two attacks closer than this are heard as one.
  constexpr double shortest_gap_seconds = 0.01;

  const Loudness loudness{left, right, sample_rate};
  std::vector<double> attacks = place_hints(hints, loudness, sample_rate);
  std::ranges::sort(attacks);
  const std::vector<double> hinted = attacks;
  for (const double likely : Novelty{left, right, sample_rate}.peaks()) {
    if (const std::optional<double> attack = find_near(loudness, likely)) {
      const auto near = std::ranges::lower_bound(hinted, *attack - (same_seconds * sample_rate));
      if (near == hinted.end() || *near > *attack + (same_seconds * sample_rate)) {
        attacks.push_back(*attack);
      }
    }
  }
  std::ranges::sort(attacks);
  std::vector<double> kept;
  for (const double attack : attacks) {
    if (kept.empty() || attack - kept.back() >= shortest_gap_seconds * sample_rate) {
      kept.push_back(attack);
    }
  }
  return kept;
}

}  // namespace shedloop
