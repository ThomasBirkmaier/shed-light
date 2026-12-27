#include "time_map.hpp"

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <iterator>
#include <optional>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"

namespace shedlight {

namespace {

constexpr std::int32_t max_ticks_per_quarter = 1'000'000;
constexpr std::int32_t max_microseconds_per_quarter = 16'777'215;
constexpr double microseconds_per_second = 1'000'000.0;

}  // namespace

auto TimeMap::make(std::int32_t ticks_per_quarter, std::span<const sl_tempo_change> changes)
    -> std::optional<TimeMap> {
  if (ticks_per_quarter < 1 || ticks_per_quarter > max_ticks_per_quarter || changes.empty() ||
      changes.front().tick != 0) {
    return std::nullopt;
  }
  std::vector<Zone> zones;
  zones.reserve(changes.size());
  for (const sl_tempo_change& change : changes) {
    if (change.microseconds_per_quarter < 1 ||
        change.microseconds_per_quarter > max_microseconds_per_quarter || change.tick > max_tick) {
      return std::nullopt;
    }
    std::int64_t scaled_time = 0;
    if (!zones.empty()) {
      const Zone& last = zones.back();
      if (change.tick <= last.tick) {
        return std::nullopt;
      }
      scaled_time = last.scaled_time + ((change.tick - last.tick) * last.microseconds_per_quarter);
    }
    zones.push_back({.tick = change.tick,
                     .microseconds_per_quarter = change.microseconds_per_quarter,
                     .scaled_time = scaled_time});
  }
  return TimeMap{ticks_per_quarter, std::move(zones)};
}

auto TimeMap::zone_at(std::int64_t tick) const noexcept -> const Zone& {
  const auto after = std::ranges::upper_bound(zones_, tick, {}, &Zone::tick);
  return after == zones_.begin() ? zones_.front() : *std::prev(after);
}

auto TimeMap::scale() const noexcept -> double {
  return static_cast<double>(ticks_per_quarter_) * microseconds_per_second;
}

auto TimeMap::seconds(std::int64_t tick) const noexcept -> double {
  const Zone& zone = zone_at(tick);
  const std::int64_t scaled =
      zone.scaled_time + ((tick - zone.tick) * zone.microseconds_per_quarter);
  return static_cast<double>(scaled) / scale();
}

auto TimeMap::tick(double seconds) const noexcept -> double {
  const double scaled = seconds * scale();
  const auto after = std::ranges::upper_bound(zones_, scaled, {}, [](const Zone& zone) -> double {
    return static_cast<double>(zone.scaled_time);
  });
  const Zone& zone = after == zones_.begin() ? zones_.front() : *std::prev(after);
  return static_cast<double>(zone.tick) + ((scaled - static_cast<double>(zone.scaled_time)) /
                                           static_cast<double>(zone.microseconds_per_quarter));
}

auto TimeMap::seconds_per_quarter(std::int64_t tick) const noexcept -> double {
  return static_cast<double>(zone_at(tick).microseconds_per_quarter) / microseconds_per_second;
}

}  // namespace shedlight
