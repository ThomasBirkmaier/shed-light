#include "studio.hpp"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdint>
#include <span>
#include <stdexcept>
#include <string>
#include <vector>

#include "AudioCore.h"

namespace studio {

namespace {

/// Ends a test whose preparation fails.
void require(sl_status status) {
  if (status != SL_STATUS_OK) {
    throw std::runtime_error{"The engine refused a call that prepares the test."};
  }
}

}  // namespace

auto Song::click() const -> sl_click_track {
  return {.meters = meters.data(),
          .meter_count = meters.size(),
          .cues = cues.data(),
          .cue_count = cues.size(),
          .between = between};
}

auto Song::view() const -> sl_song {
  return {.ticks_per_quarter = quarter,
          .end_tick = end_tick,
          .tempo_changes = tempo_changes.data(),
          .tempo_change_count = tempo_changes.size(),
          .click = click(),
          .stroke_ticks = strokes.data(),
          .stroke_tick_count = strokes.size(),
          .band = {.left = band_left.data(),
                   .right = band_right.data(),
                   .frame_count = band_left.size()},
          .drums = {.left = drums_left.data(),
                    .right = drums_right.data(),
                    .frame_count = drums_left.size()},
          .band_offset_seconds = band_offset_seconds};
}

auto Round::view() const -> sl_round {
  return {.identifier = identifier,
          .ranges = ranges.data(),
          .range_count = ranges.size(),
          .rate = rate,
          .count_in_beats = count_in_beats,
          .repeats = repeats};
}

Studio::Studio(double frames_per_second) : frames_per_second_{frames_per_second} {
  sl_engine* engine = nullptr;
  require(sl_engine_create(frames_per_second, &engine));
  engine_.reset(engine);
  set_levels(0.0, 0.0, 1.0);
  set_click(SL_CLICK_FIRST, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = first_hertz, .level = 0.5});
  set_click(SL_CLICK_OTHER, {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = other_hertz, .level = 0.5});
  set_click(SL_CLICK_BETWEEN,
            {.timbre = SL_TIMBRE_BEEP, .pitch_hertz = between_hertz, .level = 0.5});
}

void Studio::load(const Song& song) const {
  const sl_song view = song.view();
  require(sl_engine_load_song(engine(), &view));
}

void Studio::replace(const Song& song) const {
  const sl_song view = song.view();
  require(sl_engine_replace_song(engine(), &view));
}

void Studio::play(const Round& round) const { play(round, round.ranges.front().start); }

void Studio::play(const Round& round, std::int64_t start_tick) const {
  const sl_round view = round.view();
  require(sl_engine_play(engine(), &view, start_tick));
}

void Studio::set_click(sl_click_kind kind, const sl_click_sound& sound) const {
  require(sl_engine_set_click_sound(engine(), kind, sound));
}

void Studio::move(const Round& round) const {
  const sl_round view = round.view();
  require(sl_engine_move(engine(), &view));
}

void Studio::set_next(const Round& round) const {
  const sl_round view = round.view();
  require(sl_engine_set_next_round(engine(), &view));
}

void Studio::set_rate(double rate) const { require(sl_engine_set_rate(engine(), rate)); }

void Studio::set_band_offset(double seconds) const {
  require(sl_engine_set_band_offset(engine(), seconds));
}

void Studio::stop() const { require(sl_engine_stop(engine())); }

void Studio::set_levels(double band, double drums, double click, double song_gain) const {
  require(sl_engine_set_levels(
      engine(), {.band = band, .drums = drums, .click = click, .song_gain_decibels = song_gain}));
}

void Studio::render(std::int64_t frames) {
  auto left_over = static_cast<std::size_t>(frames);
  while (left_over > 0) {
    const std::size_t count = std::min(left_over, block_size_);
    const std::size_t start = sound_.left.size();
    sound_.left.resize(start + count, 1.0F);
    sound_.right.resize(start + count, 1.0F);
    const auto time = static_cast<std::uint64_t>(start) * 1000;
    sl_engine_render(engine(), std::span{sound_.left}.subspan(start).data(),
                     std::span{sound_.right}.subspan(start).data(),
                     static_cast<std::uint32_t>(count), time);
    left_over -= count;
  }
}

auto Studio::position(std::int64_t frame) const -> sl_position {
  return sl_engine_position(engine(), static_cast<double>(frame));
}

auto find_onsets(std::span<const float> samples, std::int64_t first) -> std::vector<Onset> {
  constexpr std::int64_t silence = 64;
  std::vector<Onset> onsets;
  std::int64_t last_sound = -silence;
  std::int64_t last_crossing = 0;
  std::int64_t first_crossing = 0;
  std::int64_t crossings = 0;
  float last_sample = 0.0F;
  const auto finish = [&]() -> void {
    if (!onsets.empty() && crossings > 1) {
      onsets.back().hertz = 0.5 * static_cast<double>(crossings - 1) * sample_rate /
                            static_cast<double>(last_crossing - first_crossing);
    }
  };
  std::int64_t frame = 0;
  for (const float sample : samples) {
    if (frame >= first && std::abs(sample) > 0.0F) {
      if (frame - last_sound >= silence) {
        finish();
        crossings = 0;
        onsets.push_back({.frame = frame, .peak = 0.0F, .hertz = 0.0});
      } else if (std::signbit(sample) != std::signbit(last_sample)) {
        first_crossing = crossings == 0 ? frame : first_crossing;
        last_crossing = frame;
        ++crossings;
      }
      onsets.back().peak = std::max(onsets.back().peak, std::abs(sample));
      last_sound = frame;
      last_sample = sample;
    }
    ++frame;
  }
  finish();
  return onsets;
}

auto find_louder(std::span<const float> samples, std::int64_t first, float level) -> std::int64_t {
  const auto rest = samples.subspan(static_cast<std::size_t>(first));
  const auto louder =
      std::ranges::find_if(rest, [&](float sample) -> bool { return std::abs(sample) > level; });
  return first + (louder - rest.begin());
}

auto kinds_of(std::span<const Onset> onsets) -> std::string {
  constexpr double accuracy = 0.03;
  const auto is_pitch = [](double hertz, double expected) -> bool {
    return std::abs(hertz - expected) < accuracy * expected;
  };
  std::string kinds;
  for (const Onset& onset : onsets) {
    if (is_pitch(onset.hertz, first_hertz)) {
      kinds += '1';
    } else if (is_pitch(onset.hertz, other_hertz)) {
      kinds += 'x';
    } else {
      kinds += is_pitch(onset.hertz, between_hertz) ? '-' : '?';
    }
  }
  return kinds;
}

auto is_grid(std::span<const Onset> onsets, double distance) -> bool {
  double place = onsets.empty() ? 0.0 : static_cast<double>(onsets.front().frame);
  return std::ranges::all_of(onsets, [&](const Onset& onset) -> bool {
    const bool is_on_grid =
        std::abs(static_cast<double>(onset.frame) - place) <= static_cast<double>(tolerance);
    place += distance;
    return is_on_grid;
  });
}

auto is_near(std::int64_t left, std::int64_t right) -> bool {
  return std::abs(left - right) <= tolerance;
}

auto unique_band(std::int64_t frames, float level) -> std::vector<float> {
  std::vector<float> band;
  std::uint32_t state = 1;
  for (std::int64_t frame = 0; frame < frames; ++frame) {
    state = (state * 48271U) % 2147483647U;
    band.push_back(level * ((2.0F * static_cast<float>(state) / 2147483647.0F) - 1.0F));
  }
  return band;
}

auto peak_of(std::span<const float> samples) -> float {
  float peak = 0.0F;
  for (const float sample : samples) {
    peak = std::max(peak, std::abs(sample));
  }
  return peak;
}

auto difference_of(std::span<const float> left, std::span<const float> right) -> float {
  float difference = 0.0F;
  for (std::size_t index = 0; index < left.size(); ++index) {
    difference = std::max(difference, std::abs(left[index] - right[index]));
  }
  return difference;
}

}  // namespace studio
