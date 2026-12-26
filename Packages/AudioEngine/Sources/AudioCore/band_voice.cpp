#include "band_voice.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>

#include "parts.hpp"
#include "realtime.hpp"

namespace shedloop {

void BandVoice::take_band(const Band* band) SHEDLOOP_REALTIME { band_ = band; }

void BandVoice::start(double position, double rate) SHEDLOOP_REALTIME {
  position_ = std::round(position);
  rate_ = rate;
}

void BandVoice::change_rate(double rate) SHEDLOOP_REALTIME { rate_ = rate; }

void BandVoice::render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME {
  if (band_ == nullptr) {
    std::ranges::fill(left, 0.0F);
    std::ranges::fill(right, 0.0F);
    return;
  }
  // A step can begin between two frames and its last frame needs the one after it.
  const auto longest = static_cast<std::size_t>(static_cast<double>(max_source - 3) / rate_);
  std::size_t done = 0;
  while (done < left.size()) {
    const std::size_t count = std::min(left.size() - done, longest);
    const double first = std::floor(position_);
    const std::size_t needed = static_cast<std::size_t>(static_cast<double>(count) * rate_) + 3;
    band_->read(static_cast<std::int64_t>(first), std::span{source_left_}.first(needed),
                std::span{source_right_}.first(needed));
    for (std::size_t index = 0; index < count; ++index) {
      const double place = position_ + (static_cast<double>(index) * rate_) - first;
      const auto before = static_cast<std::size_t>(place);
      const auto share = static_cast<float>(place - static_cast<double>(before));
      left[done + index] = std::lerp(source_left_[before], source_left_[before + 1], share);
      right[done + index] = std::lerp(source_right_[before], source_right_[before + 1], share);
    }
    position_ += static_cast<double>(count) * rate_;
    done += count;
  }
}

}  // namespace shedloop
