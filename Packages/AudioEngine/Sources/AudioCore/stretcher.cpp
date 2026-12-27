#include "stretcher.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstddef>
#include <memory>
#include <span>

#include "realtime.hpp"
#include "signalsmith.hpp"

namespace shedlight {

namespace {

/// The library adds random phases to blocks that it stretches a lot. A fixed seed makes
/// each run sound the same.
constexpr int seed = 1;
constexpr int sides = 2;

/// Long blocks keep low and dense sounds steady.
constexpr double block_seconds = 0.12;
constexpr double interval_seconds = 0.03;
/// Below half the speed, the library makes the phases more and more random, and a held tone
/// breaks up. Told a higher speed, it keeps the tone and still puts each block in its place.
constexpr double slowest = 0.4;

}  // namespace

/// Hides the library from all other code.
struct Stretcher::Library {
  /// Reserves all memory.
  explicit Library(double sample_rate) : stretch{seed} {
    stretch.configure(sides, static_cast<int>(std::lround(block_seconds * sample_rate)),
                      static_cast<int>(std::lround(interval_seconds * sample_rate)));
  }

  /// The library.
  SignalsmithStretch stretch;
};

Stretcher::Stretcher(double sample_rate)
    : library_{std::make_unique<Library>(sample_rate)},
      interval_{static_cast<std::size_t>(library_->stretch.intervalSamples())},
      length_{static_cast<std::size_t>(library_->stretch.seekLength())},
      look_ahead_{static_cast<std::size_t>(library_->stretch.inputLatency())},
      latency_{static_cast<std::size_t>(library_->stretch.outputLatency())} {}

Stretcher::Stretcher(Stretcher&& other) noexcept = default;
auto Stretcher::operator=(Stretcher&& other) noexcept -> Stretcher& = default;
Stretcher::~Stretcher() = default;

// The library does not say which of its functions can wait or throw. These three only
// calculate in memory that the constructor has reserved: their lists never get longer than
// it made them, and only a longer one could throw. The realtime run of the tests watches it.
#ifdef __clang__
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wfunction-effects"
#endif

// NOLINTNEXTLINE(bugprone-exception-escape): no list gets longer, see above.
void Stretcher::reset() SHEDLIGHT_REALTIME { library_->stretch.reset(); }

// NOLINTNEXTLINE(bugprone-exception-escape): no list gets longer, see above.
void Stretcher::place(std::span<const float> left, std::span<const float> right,
                      double speed) SHEDLIGHT_REALTIME {
  library_->stretch.seek(std::array{left.data(), right.data()}, static_cast<int>(left.size()),
                         std::max(speed, slowest));
}

// NOLINTNEXTLINE(bugprone-exception-escape): no list gets longer, see above.
void Stretcher::render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  // Every block gets its input from place(), so none is given here.
  const std::array outputs{left.data(), right.data()};
  library_->stretch.process(outputs, 0, outputs, static_cast<int>(left.size()));
}

#ifdef __clang__
#pragma clang diagnostic pop
#endif

}  // namespace shedlight
