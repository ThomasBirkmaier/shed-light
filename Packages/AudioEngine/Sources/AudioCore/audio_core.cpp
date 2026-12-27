/// @file
/// The C interface: checks pointers and turns exceptions into a status.

#include <cstddef>
#include <cstdint>
#include <memory>
#include <new>

#include "AudioCore.h"
#include "engine.hpp"
#include "leveling.hpp"
#include "parts.hpp"
#include "span_of.hpp"

/// The engine behind the opaque type of the C interface.
struct sl_engine {
  /// Builds the engine.
  explicit sl_engine(double sample_rate) : engine{sample_rate} {}

  /// The engine.
  shedlight::Engine engine;
};

namespace {

constexpr double min_sample_rate = 8000.0;
constexpr double max_sample_rate = 192'000.0;

/// Runs a control function. Memory is all that can run out in it.
template <typename Function>
auto guard(Function function) noexcept -> sl_status {
  try {
    return function();
  } catch (const std::bad_alloc&) {
    return SL_STATUS_OUT_OF_MEMORY;
  }
}

/// Whether the engine can play at a sample rate; not a number is none.
auto is_playable_sample_rate(double sample_rate) -> bool {
  return sample_rate >= min_sample_rate && sample_rate <= max_sample_rate;
}

/// Whether a list has a pointer or is empty.
template <typename Value>
auto is_list(const Value* values, std::size_t count) -> bool {
  return values != nullptr || count == 0;
}

auto is_complete(const sl_click_track& click) -> bool {
  return is_list(click.meters, click.meter_count) && is_list(click.cues, click.cue_count);
}

auto is_complete(const sl_recording& recording) -> bool {
  return is_list(recording.left, recording.frame_count) &&
         is_list(recording.right, recording.frame_count);
}

auto has_complete_notes(const sl_song& song) -> bool {
  return is_list(song.tempo_changes, song.tempo_change_count) && is_complete(song.click);
}

auto is_complete(const sl_song& song) -> bool {
  return has_complete_notes(song) && is_list(song.stroke_ticks, song.stroke_tick_count) &&
         is_complete(song.band) && is_complete(song.drums);
}

}  // namespace

auto sl_engine_create(double sample_rate, sl_engine** engine) noexcept -> sl_status {
  if (engine == nullptr || !is_playable_sample_rate(sample_rate)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status {
    *engine = std::make_unique<sl_engine>(sample_rate).release();
    return SL_STATUS_OK;
  });
}

void sl_engine_destroy(sl_engine* engine) noexcept {
  const std::unique_ptr<sl_engine> owner{engine};
}

auto sl_suggest_song_gain(const sl_recording* band, const sl_recording* drums, double sample_rate,
                          double* decibels) noexcept -> sl_status {
  if (band == nullptr || drums == nullptr || decibels == nullptr || !is_complete(*band) ||
      !is_complete(*drums) || !is_playable_sample_rate(sample_rate)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status {
    *decibels = shedlight::suggest_gain(shedlight::sides_of(*band), shedlight::sides_of(*drums),
                                        sample_rate);
    return SL_STATUS_OK;
  });
}

auto sl_engine_load_song(sl_engine* engine, const sl_song* song) noexcept -> sl_status {
  if (engine == nullptr || song == nullptr || !is_complete(*song)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.load_song(*song); });
}

auto sl_engine_replace_song(sl_engine* engine, const sl_song* song) noexcept -> sl_status {
  if (engine == nullptr || song == nullptr || !has_complete_notes(*song)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.replace_song(*song); });
}

auto sl_engine_set_band_offset(sl_engine* engine, double seconds) noexcept -> sl_status {
  return engine == nullptr
             ? SL_STATUS_INVALID_ARGUMENT
             : guard([&]() -> sl_status { return engine->engine.set_band_offset(seconds); });
}

auto sl_engine_set_click_track(sl_engine* engine, const sl_click_track* click) noexcept
    -> sl_status {
  if (engine == nullptr || click == nullptr || !is_complete(*click)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.set_click_track(*click); });
}

auto sl_engine_play(sl_engine* engine, const sl_round* round, std::int64_t start_tick) noexcept
    -> sl_status {
  if (engine == nullptr || round == nullptr || !is_list(round->ranges, round->range_count)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.play(*round, start_tick); });
}

auto sl_engine_move(sl_engine* engine, const sl_round* round) noexcept -> sl_status {
  if (engine == nullptr || round == nullptr || !is_list(round->ranges, round->range_count)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.move(*round); });
}

auto sl_engine_set_next_round(sl_engine* engine, const sl_round* round) noexcept -> sl_status {
  if (engine == nullptr || (round != nullptr && !is_list(round->ranges, round->range_count))) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  return guard([&]() -> sl_status { return engine->engine.set_next_round(round); });
}

auto sl_engine_stop(sl_engine* engine) noexcept -> sl_status {
  return engine == nullptr ? SL_STATUS_INVALID_ARGUMENT
                           : guard([&]() -> sl_status { return engine->engine.stop(); });
}

auto sl_engine_set_rate(sl_engine* engine, double rate) noexcept -> sl_status {
  return engine == nullptr ? SL_STATUS_INVALID_ARGUMENT
                           : guard([&]() -> sl_status { return engine->engine.set_rate(rate); });
}

auto sl_engine_set_levels(sl_engine* engine, sl_levels levels) noexcept -> sl_status {
  return engine == nullptr
             ? SL_STATUS_INVALID_ARGUMENT
             : guard([&]() -> sl_status { return engine->engine.set_levels(levels); });
}

auto sl_engine_set_click_sound(sl_engine* engine, sl_click_kind kind, sl_click_sound sound) noexcept
    -> sl_status {
  return engine == nullptr
             ? SL_STATUS_INVALID_ARGUMENT
             : guard([&]() -> sl_status { return engine->engine.set_click_sound(kind, sound); });
}

auto sl_engine_try_click(sl_engine* engine, sl_click_kind kind) noexcept -> sl_status {
  return engine == nullptr ? SL_STATUS_INVALID_ARGUMENT
                           : guard([&]() -> sl_status { return engine->engine.try_click(kind); });
}

void sl_engine_render(sl_engine* engine, float* left, float* right, std::uint32_t frame_count,
                      std::uint64_t host_time) SL_NONBLOCKING {
  if (engine != nullptr && left != nullptr && right != nullptr) {
    engine->engine.render(shedlight::span_of(left, frame_count),
                          shedlight::span_of(right, frame_count), host_time);
  }
}

auto sl_engine_clock(const sl_engine* engine) noexcept -> sl_clock {
  return engine == nullptr ? sl_clock{.frame = 0, .host_time = 0} : engine->engine.clock();
}

auto sl_engine_position(const sl_engine* engine, double frame) noexcept -> sl_position {
  return engine == nullptr ? sl_position{} : engine->engine.position(frame);
}
