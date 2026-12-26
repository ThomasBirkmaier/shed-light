#include "novelty.hpp"

#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <complex>
#include <cstddef>
#include <numbers>
#include <numeric>
#include <optional>
#include <span>
#include <vector>

#include "signalsmith.hpp"

namespace shedloop {

namespace {

/// The window is the next power of two, 1024 frames at 48 kHz.
constexpr double least_window_seconds = 0.015;
constexpr std::size_t hops_per_window = 8;
/// How many steps lie between two moments that are compared.
constexpr std::size_t lag = 4;

/// Measures how loud each pitch of the recording is.
class Spectrum {
 public:
  Spectrum(std::span<const float> left, std::span<const float> right, double sample_rate)
      : left_{left},
        right_{right},
        window_length_{std::bit_ceil(static_cast<std::size_t>(least_window_seconds * sample_rate))},
        fourier_{window_length_},
        bins_(window_length_ / 2),
        piece_(window_length_) {
    find_bands();
    for (std::size_t index = 0; index < window_length_; ++index) {
      const double turn = 2.0 * std::numbers::pi * (static_cast<double>(index) + 0.5) /
                          static_cast<double>(window_length_);
      window_.push_back(static_cast<float>(0.5 - (0.5 * std::cos(turn))));
    }
    scale_ = level_scale();
  }

  /// The frames from one step to the next.
  [[nodiscard]] auto hop() const -> std::size_t { return window_length_ / hops_per_window; }
  /// The number of bands.
  [[nodiscard]] auto band_count() const -> std::size_t { return bands_.size() - 1; }

  /// Writes the level of each band around a step.
  void measure(std::size_t step, std::vector<float>& levels) {
    std::ranges::fill(levels, 0.0F);
    for (const std::span<const float> side : {left_, right_}) {
      for (std::size_t index = 0; index < window_length_; ++index) {
        // The step is in the middle of the window.
        const std::size_t frame = (step * hop()) + index;
        const std::size_t half = window_length_ / 2;
        piece_[index] = frame >= half && frame - half < side.size()
                            ? side[frame - half] * window_[index]
                            : 0.0F;
      }
      fourier_.fft(piece_.data(), bins_.data());
      for (std::size_t band = 0; band < levels.size(); ++band) {
        for (std::size_t bin = bands_[band]; bin < bands_[band + 1]; ++bin) {
          levels[band] += std::norm(bins_[bin]);
        }
      }
    }
    for (float& level : levels) {
      level =
          static_cast<float>(std::log10(1.0 + (scale_ * std::sqrt(static_cast<double>(level)))));
    }
  }

 private:
  /// Divides the pitches into bands that get wider like the notes of a piano.
  void find_bands() {
    constexpr double ratio = 1.13;
    constexpr std::size_t lowest = 2;
    const std::size_t highest = (window_length_ / 2) - 1;
    bands_.push_back(lowest);
    while (bands_.back() < highest) {
      const auto next =
          static_cast<std::size_t>(std::llround(static_cast<double>(bands_.back()) * ratio));
      bands_.push_back(std::min(highest, std::max(bands_.back() + 1, next)));
    }
  }

  /// Makes the result the same for a quiet and a loud recording.
  [[nodiscard]] auto level_scale() const -> double {
    constexpr double range = 120.0;
    constexpr double silence = 1.0e-6;
    double power = 0.0;
    for (const std::span<const float> side : {left_, right_}) {
      for (const float sample : side) {
        power += static_cast<double>(sample) * static_cast<double>(sample);
      }
    }
    const double level =
        std::sqrt(power / static_cast<double>(std::max<std::size_t>(2 * left_.size(), 1)));
    return range / (level + silence) / static_cast<double>(window_length_);
  }

  std::span<const float> left_;
  std::span<const float> right_;
  std::size_t window_length_;
  SignalsmithFourier fourier_;
  std::vector<std::complex<float>> bins_;
  /// The part of the recording that is measured.
  std::vector<float> piece_;
  std::vector<float> window_;
  /// The first bin of each band and the end of the last one.
  std::vector<std::size_t> bands_;
  double scale_{1.0};
};

/// How much louder the bands are than before.
struct Growth {
  /// The mean of all bands.
  float mean;
  /// The band that grows most.
  float largest;
};

/// Compares two moments. The loudest neighbor before counts, so that a note that slides is
/// not taken for a new one.
auto growth(std::span<const float> before, std::span<const float> now) -> Growth {
  float sum = 0.0F;
  float largest = 0.0F;
  for (std::size_t band = 0; band < now.size(); ++band) {
    const std::size_t first = band == 0 ? 0 : band - 1;
    const std::size_t count = std::min(band + 2, now.size()) - first;
    const float rise = std::max(0.0F, now[band] - std::ranges::max(before.subspan(first, count)));
    sum += rise;
    largest = std::max(largest, rise);
  }
  return {.mean = sum / static_cast<float>(now.size()), .largest = largest};
}

/// The values around a step.
auto window_around(std::span<const float> values, std::size_t step, std::size_t reach)
    -> std::span<const float> {
  const std::size_t first = step - std::min(step, reach);
  return values.subspan(first, std::min(step + reach + 1, values.size()) - first);
}

}  // namespace

Novelty::Novelty(std::span<const float> left, std::span<const float> right, double sample_rate)
    : sample_rate_{sample_rate} {
  Spectrum spectrum{left, right, sample_rate};
  hop_ = spectrum.hop();
  std::array<std::vector<float>, lag + 1> levels;
  std::ranges::fill(levels, std::vector<float>(spectrum.band_count()));
  const std::size_t steps = (left.size() / hop_) + 1;
  means_.reserve(steps);
  largest_.reserve(steps);
  for (std::size_t step = 0; step < steps; ++step) {
    std::vector<float>& now = levels[step % levels.size()];
    spectrum.measure(step, now);
    const Growth grown = step < lag ? Growth{.mean = 0.0F, .largest = 0.0F}
                                    : growth(levels[(step + 1) % levels.size()], now);
    means_.push_back(grown.mean);
    largest_.push_back(grown.largest);
  }
}

auto Novelty::is_new(double place) const -> bool {
  constexpr float least_mean = 0.04F;
  /// A soft sound of one pitch hardly shows in the mean.
  constexpr float least_single = 0.5F;
  constexpr double reach_seconds = 0.015;
  // The rise lies between the two moments that are compared.
  const double step = std::round((place / static_cast<double>(hop_)) + (lag / 2.0));
  const double last = static_cast<double>(means_.size()) - 1.0;
  const auto middle = static_cast<std::size_t>(std::clamp(step, 0.0, last));
  const std::size_t reach = steps_in(reach_seconds) + 1;
  return std::ranges::max(window_around(means_, middle, reach)) >= least_mean ||
         std::ranges::max(window_around(largest_, middle, reach)) >= least_single;
}

auto Novelty::peaks() const -> std::vector<double> {
  constexpr float least = 0.05F;
  constexpr float least_ratio = 1.5F;
  constexpr double near_seconds = 0.03;
  constexpr double around_seconds = 0.12;
  const std::size_t near = steps_in(near_seconds);
  const std::size_t around = steps_in(around_seconds);
  std::vector<double> found;
  std::optional<std::size_t> last;
  for (std::size_t step = 0; step < means_.size(); ++step) {
    const float value = means_[step];
    if (value < least || (last.has_value() && step - *last < near)) {
      continue;
    }
    const std::span<const float> neighbors = window_around(means_, step, around);
    const float mean = std::accumulate(neighbors.begin(), neighbors.end(), 0.0F) /
                       static_cast<float>(neighbors.size());
    if (value < std::ranges::max(window_around(means_, step, near)) ||
        value < (mean * least_ratio) + (least / 2.0F)) {
      continue;
    }
    last = step;
    // The rise lies between the two moments that are compared.
    found.push_back((static_cast<double>(step) - (static_cast<double>(lag) / 2.0)) *
                    static_cast<double>(hop_));
  }
  return found;
}

auto Novelty::steps_in(double seconds) const -> std::size_t {
  return static_cast<std::size_t>(seconds * sample_rate_ / static_cast<double>(hop_));
}

}  // namespace shedloop
