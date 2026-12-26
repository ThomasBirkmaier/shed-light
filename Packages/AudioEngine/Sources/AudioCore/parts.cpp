#include "parts.hpp"

#include <algorithm>
#include <bit>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <functional>
#include <iterator>
#include <memory>
#include <optional>
#include <span>
#include <utility>
#include <vector>

#include "AudioCore.h"
#include "attack_finder.hpp"
#include "realtime.hpp"

namespace shedloop {

namespace {

constexpr double min_rate = 0.25;
constexpr double max_rate = 1.5;
constexpr double min_range_seconds = 0.05;
constexpr std::size_t max_ranges = 4096;
constexpr std::uint32_t max_count_in_beats = 16;
constexpr std::uint8_t max_velocity = 127;
constexpr std::int32_t max_numerator = 255;
constexpr std::int32_t max_denominator = 64;
constexpr std::int64_t quarters_per_whole = 4;
/// More clicks than in a day of the fastest music; a broken file must not fill the
/// memory with them.
constexpr std::int64_t max_beats = 4'000'000;

/// The length of a beat in ticks, or nothing if the meter is no valid meter or its
/// beat is no whole number of ticks.
auto beat_ticks(const sl_meter& meter, std::int32_t ticks_per_quarter)
    -> std::optional<std::int64_t> {
  if (meter.numerator < 1 || meter.numerator > max_numerator || meter.denominator < 1 ||
      meter.denominator > max_denominator ||
      !std::has_single_bit(static_cast<std::uint32_t>(meter.denominator))) {
    return std::nullopt;
  }
  const std::int64_t whole = quarters_per_whole * ticks_per_quarter;
  if (whole % meter.denominator != 0) {
    return std::nullopt;
  }
  return whole / meter.denominator;
}

auto are_valid_meters(std::span<const sl_meter> meters, std::int32_t ticks_per_quarter) -> bool {
  const auto is_invalid = [&](const sl_meter& meter) -> bool {
    return !beat_ticks(meter, ticks_per_quarter).has_value();
  };
  return !meters.empty() && meters.front().tick == 0 && std::ranges::none_of(meters, is_invalid) &&
         std::ranges::adjacent_find(meters, std::ranges::greater_equal{}, &sl_meter::tick) ==
             meters.end();
}

auto are_valid_cues(std::span<const sl_tick_range> cues) -> bool {
  std::int64_t last_end = 0;
  for (const sl_tick_range& cue : cues) {
    if (cue.start < last_end || cue.end <= cue.start) {
      return false;
    }
    last_end = cue.end;
  }
  return true;
}

auto is_in_cue(std::span<const sl_tick_range> cues, std::int64_t tick) -> bool {
  const auto after = std::ranges::upper_bound(cues, tick, {}, &sl_tick_range::start);
  return after != cues.begin() && tick < std::prev(after)->end;
}

auto meter_at(std::span<const sl_meter> meters, std::int64_t tick) -> const sl_meter& {
  const auto after = std::ranges::upper_bound(meters, tick, {}, &sl_meter::tick);
  return after == meters.begin() ? meters.front() : *std::prev(after);
}

/// The length of a beat at a tick, in frames at rate 1.
auto beat_length(const Timeline& timeline, std::span<const sl_meter> meters, std::int64_t tick)
    -> double {
  return timeline.map->seconds_per_quarter(tick) * timeline.sample_rate *
         static_cast<double>(quarters_per_whole) /
         static_cast<double>(meter_at(meters, tick).denominator);
}

/// Appends the clicks of one meter, which holds up to `end`.
void append_clicks(const Timeline& timeline, const sl_meter& meter, std::int64_t beat,
                   std::int64_t end, std::span<const sl_tick_range> cues,
                   std::vector<ClickPart::Click>& clicks) {
  std::int64_t number = 0;
  for (std::int64_t tick = meter.tick; tick < end; tick += beat) {
    const bool is_first = number % meter.numerator == 0 || is_in_cue(cues, tick);
    const double position = timeline.position(tick);
    clicks.push_back({.position = position,
                      .kind = is_first ? SL_CLICK_FIRST : SL_CLICK_OTHER,
                      .distance = 0.0});
    const std::int64_t half = tick + (beat / 2);
    if (half > tick && half < end) {
      const double half_position = timeline.position(half);
      clicks.push_back({.position = half_position,
                        .kind = SL_CLICK_BETWEEN,
                        .distance = half_position - position});
    }
    ++number;
  }
}

/// Copies samples and puts silence where one is no number or far louder than any recording. A
/// single one of them would stay in every sound that is calculated from it.
auto without_damage(std::span<const float> samples) -> std::vector<float> {
  // 24 dB beyond full scale.
  constexpr float loudest = 16.0F;
  std::vector<float> clean(samples.begin(), samples.end());
  std::ranges::replace_if(
      clean,
      [](float sample) -> bool { return !std::isfinite(sample) || std::abs(sample) > loudest; },
      0.0F);
  return clean;
}

}  // namespace

void Band::read(std::int64_t position, std::span<float> left,
                std::span<float> right) const SHEDLOOP_REALTIME {
  const auto length = static_cast<std::int64_t>(left_.size());
  const auto count = static_cast<std::int64_t>(left.size());
  const std::int64_t first = position + offset_;
  // The part of the target that the recording covers.
  const std::int64_t begin = std::clamp<std::int64_t>(-first, 0, count);
  const std::int64_t end = std::clamp<std::int64_t>(length - first, begin, count);
  const auto fill = [&](std::span<const float> source, std::span<float> target) -> void {
    std::ranges::fill(target, 0.0F);
    if (begin < end) {
      const auto covered = static_cast<std::size_t>(end - begin);
      std::ranges::copy(source.subspan(static_cast<std::size_t>(first + begin), covered),
                        target.subspan(static_cast<std::size_t>(begin), covered).begin());
    }
  };
  fill(left_, left);
  fill(right_, right);
}

auto make_drum_part(const Timeline& timeline, std::span<const sl_drum_hit> hits)
    -> std::unique_ptr<DrumPart> {
  std::vector<DrumPart::Stroke> strokes;
  strokes.reserve(hits.size());
  std::int64_t last_tick = 0;
  std::size_t first_of_tick = 0;
  for (const sl_drum_hit& hit : hits) {
    if (hit.tick < last_tick || hit.tick > timeline.end_tick || hit.velocity < 1 ||
        hit.velocity > max_velocity || hit.drum < SL_DRUM_KICK || hit.drum > SL_DRUM_OTHER) {
      return nullptr;
    }
    if (hit.tick != last_tick) {
      first_of_tick = strokes.size();
      last_tick = hit.tick;
    }
    // Two strokes on one drum at one time would add up to a louder one.
    const auto same_tick = std::span{strokes}.subspan(first_of_tick);
    const auto twin = std::ranges::find(same_tick, hit.drum, &DrumPart::Stroke::drum);
    if (twin == same_tick.end()) {
      strokes.push_back(
          {.position = timeline.position(hit.tick), .drum = hit.drum, .velocity = hit.velocity});
    } else {
      twin->velocity = std::max(twin->velocity, hit.velocity);
    }
  }
  return std::make_unique<DrumPart>(std::move(strokes));
}

auto make_click_part(const Timeline& timeline, std::span<const sl_meter> meters,
                     std::span<const sl_tick_range> cues, sl_between between)
    -> std::unique_ptr<ClickPart> {
  if (!are_valid_meters(meters, timeline.map->ticks_per_quarter()) || !are_valid_cues(cues) ||
      between < SL_BETWEEN_OFF || between > SL_BETWEEN_ALWAYS) {
    return nullptr;
  }
  std::vector<ClickPart::Click> clicks;
  std::int64_t beats = 0;
  for (std::size_t index = 0; index < meters.size(); ++index) {
    const sl_meter& meter = meters[index];
    const std::int64_t next =
        index + 1 < meters.size() ? meters[index + 1].tick : TimeMap::max_tick;
    const std::int64_t end = std::min(next, timeline.end_tick);
    const std::int64_t beat = beat_ticks(meter, timeline.map->ticks_per_quarter()).value_or(1);
    beats += std::max<std::int64_t>(end - meter.tick, 0) / beat;
    if (beats > max_beats) {
      return nullptr;
    }
    append_clicks(timeline, meter, beat, end, cues, clicks);
  }
  return std::make_unique<ClickPart>(std::move(clicks), between);
}

auto offset_frames(double offset_seconds, double sample_rate) -> std::optional<std::int64_t> {
  // The comparison is false for a value that is no number.
  if (!(std::abs(offset_seconds) <= max_song_seconds)) {
    return std::nullopt;
  }
  return std::llround(offset_seconds * sample_rate);
}

auto make_band(std::span<const float> left, std::span<const float> right, double offset_seconds,
               double sample_rate, const DrumPart& drums) -> std::unique_ptr<Band> {
  const std::optional<std::int64_t> frames = offset_frames(offset_seconds, sample_rate);
  if (!frames.has_value()) {
    return nullptr;
  }
  const std::int64_t offset = *frames;
  std::vector<float> clean_left = without_damage(left);
  std::vector<float> clean_right = without_damage(right);
  std::vector<double> hints;
  hints.reserve(drums.strokes().size());
  for (const DrumPart::Stroke& stroke : drums.strokes()) {
    const double place = stroke.position + static_cast<double>(offset);
    if (place >= 0.0 && place < static_cast<double>(left.size())) {
      hints.push_back(place);
    }
  }
  std::vector<double> attacks = find_attacks(clean_left, clean_right, sample_rate, hints);
  for (double& attack : attacks) {
    attack -= static_cast<double>(offset);
  }
  return std::make_unique<Band>(std::move(clean_left), std::move(clean_right), offset,
                                std::move(attacks));
}

auto make_round_plan(const Timeline& timeline, std::span<const sl_meter> meters,
                     const sl_round& round, std::span<const sl_tick_range> ranges,
                     std::int64_t start_tick) -> std::unique_ptr<RoundPlan> {
  if (ranges.empty() || ranges.size() > max_ranges || !is_playable_rate(round.rate) ||
      round.count_in_beats > max_count_in_beats) {
    return nullptr;
  }
  const auto holds_start = [&](const sl_tick_range& range) -> bool {
    return range.start <= start_tick && start_tick < range.end;
  };
  const auto first = std::ranges::find_if(ranges, holds_start);
  if (first == ranges.end()) {
    return nullptr;
  }
  RoundPlan::Content content;
  content.ranges.reserve(ranges.size());
  for (const sl_tick_range& range : ranges) {
    if (range.start < 0 || range.end > timeline.end_tick || range.end <= range.start) {
      return nullptr;
    }
    const RoundPlan::Range positions{.start = timeline.position(range.start),
                                     .end = timeline.position(range.end)};
    if (positions.end - positions.start < min_range_seconds * timeline.sample_rate) {
      return nullptr;
    }
    content.ranges.push_back(positions);
  }
  content.identifier = round.identifier;
  content.rate = round.rate;
  content.count_in_beats = round.count_in_beats;
  content.plays_drums = round.plays_drums;
  content.repeats = round.repeats;
  content.first_entry = {.range = static_cast<std::size_t>(std::distance(ranges.begin(), first)),
                         .position = timeline.position(start_tick),
                         .beat_length = beat_length(timeline, meters, start_tick)};
  content.entry = {.range = 0,
                   .position = content.ranges.front().start,
                   .beat_length = beat_length(timeline, meters, ranges.front().start)};
  return std::make_unique<RoundPlan>(std::move(content));
}

auto is_playable_rate(double rate) noexcept -> bool { return rate >= min_rate && rate <= max_rate; }

}  // namespace shedloop
