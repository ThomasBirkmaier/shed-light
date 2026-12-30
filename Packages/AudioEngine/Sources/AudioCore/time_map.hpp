/// @file
/// The relation between the ticks of a song and its time.
#ifndef SHEDLIGHT_TIME_MAP_HPP
#define SHEDLIGHT_TIME_MAP_HPP

#include <cstdint>
#include <optional>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"

namespace shedlight {

/// Converts ticks to seconds at rate 1 and back.
class TimeMap {
 public:
  /// Builds the map, or nothing if a value is out of its range or order.
  [[nodiscard]] static auto make(std::int32_t ticks_per_quarter,
                                 std::span<const sl_tempo_change> changes)
      -> std::optional<TimeMap>;

  /// The time of a tick from 0 to `max_tick`.
  [[nodiscard]] auto seconds(std::int64_t tick) const noexcept -> double;

  /// The tick at a time; the inverse of `seconds`, also between two ticks.
  [[nodiscard]] auto tick(double seconds) const noexcept -> double;

  /// The length of a quarter note at a tick, in seconds.
  [[nodiscard]] auto seconds_per_quarter(std::int64_t tick) const noexcept -> double;

  /// The resolution of the ticks.
  [[nodiscard]] auto ticks_per_quarter() const noexcept -> std::int32_t {
    return ticks_per_quarter_;
  }

  /// The largest tick the map takes; far beyond any song, and small enough that no
  /// calculation overflows.
  static constexpr std::int64_t max_tick = 100'000'000'000;

 private:
  /// A stretch of constant tempo.
  struct Zone {
    std::int64_t tick;
    std::int64_t microseconds_per_quarter;
    /// The time before the zone in microseconds times ticks per quarter: a whole
    /// number, so that no rounding adds up over many zones.
    std::int64_t scaled_time;
  };

  TimeMap(std::int32_t ticks_per_quarter, std::vector<Zone> zones)
      : ticks_per_quarter_{ticks_per_quarter}, zones_{std::move(zones)} {}

  [[nodiscard]] auto zone_at(std::int64_t tick) const noexcept -> const Zone&;
  [[nodiscard]] auto scale() const noexcept -> double;

  std::int32_t ticks_per_quarter_;
  std::vector<Zone> zones_;
};

}  // namespace shedlight

#endif  // SHEDLIGHT_TIME_MAP_HPP
