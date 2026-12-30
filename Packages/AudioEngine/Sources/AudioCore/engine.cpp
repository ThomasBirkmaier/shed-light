#include "engine.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <future>
#include <memory>
#include <mutex>
#include <optional>
#include <span>
#include <utility>
#include <variant>
#include <vector>

#include "AudioCore.h"
#include "click_synth.hpp"
#include "command.hpp"
#include "decibels.hpp"
#include "leveling.hpp"
#include "parts.hpp"
#include "position_log.hpp"
#include "span_of.hpp"
#include "time_map.hpp"

namespace shedlight {

namespace {

constexpr double max_level = 4.0;

auto is_level(double level) -> bool { return level >= 0.0 && level <= max_level; }

/// Whether the recordings can get that much louder; not a number is none.
auto is_gain(double decibels) -> bool { return decibels >= -max_gain && decibels <= max_gain; }

/// Releases an object that was handed over as a plain pointer.
template <typename Part>
void release(const Part* part) {
  const std::unique_ptr<const Part> owner{part};
}

/// Releases a part that came back from the audio callback.
template <typename... Parts>
void release_part(const std::variant<const Parts*...>& returned) {
  const auto release_if = [](const auto* const* part) -> void {
    if (part != nullptr) {
      release(*part);
    }
  };
  (release_if(std::get_if<const Parts*>(&returned)), ...);
}

/// Releases what a command holds that the audio callback never took.
void release_content(const Command& command) {
  if (const auto* const load = std::get_if<LoadSong>(&command)) {
    release(load->band);
    release(load->drums);
    release(load->clicks);
  } else if (const auto* const replace = std::get_if<ReplaceSong>(&command)) {
    release(replace->clicks);
  } else if (const auto* const clicks = std::get_if<SetClicks>(&command)) {
    release(clicks->clicks);
  } else if (const auto* const play = std::get_if<Play>(&command)) {
    release(play->round);
  } else if (const auto* const move = std::get_if<Move>(&command)) {
    release(move->round);
  } else if (const auto* const next = std::get_if<SetNextRound>(&command)) {
    release(next->round);
  }
}

}  // namespace

Engine::Engine(double sample_rate) : sample_rate_{sample_rate}, player_{sample_rate, shared_} {}

Engine::~Engine() {
  release_returned();
  while (const std::optional<Command> command = shared_.commands.pop()) {
    release_content(*command);
  }
  player_.give_back_all();
  release_returned();
}

void Engine::release_returned() {
  while (const std::optional<Returned> returned = shared_.returned.pop()) {
    release_part(*returned);
  }
}

auto Engine::send(const Command& command) -> bool {
  release_returned();
  return shared_.commands.push(command);
}

auto Engine::timeline(const Song& song) const -> Timeline {
  return {.map = &song.map, .end_tick = song.end_tick, .sample_rate = sample_rate_};
}

auto Engine::prepare(const sl_song& song) const -> std::optional<Notes> {
  std::optional<TimeMap> map =
      TimeMap::make(song.ticks_per_quarter, span_of(song.tempo_changes, song.tempo_change_count));
  if (!map.has_value() || song.end_tick < 1 || song.end_tick > TimeMap::max_tick ||
      map->seconds(song.end_tick) > max_song_seconds) {
    return std::nullopt;
  }
  const std::span<const sl_meter> meters = span_of(song.click.meters, song.click.meter_count);
  auto prepared = std::make_shared<const Song>(Song{
      .map = *std::move(map), .end_tick = song.end_tick, .meters = {meters.begin(), meters.end()}});
  const std::optional<std::int64_t> offset = offset_frames(song.band_offset_seconds, sample_rate_);
  std::unique_ptr<ClickPart> clicks =
      make_click_part(timeline(*prepared), meters, span_of(song.click.cues, song.click.cue_count),
                      song.click.between);
  if (!offset.has_value() || clicks == nullptr) {
    return std::nullopt;
  }
  return Notes{.song = std::move(prepared), .clicks = std::move(clicks), .offset = *offset};
}

auto Engine::load_song(const sl_song& song) -> sl_status {
  const std::uint64_t call = ++load_calls_;
  std::optional<Notes> notes = prepare(song);
  if (!notes.has_value()) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::optional<std::vector<double>> strokes =
      stroke_positions(timeline(*notes->song), span_of(song.stroke_ticks, song.stroke_tick_count));
  if (!strokes.has_value()) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const Sides drums_sides = sides_of(song.drums);
  // The search takes most of the time, so it looks at both recordings at once.
  std::future<std::unique_ptr<Recording>> searched_drums =
      std::async([&]() -> std::unique_ptr<Recording> {
        return make_recording(drums_sides, notes->offset, sample_rate_, *strokes);
      });
  // Without the drums, the recording of the band has no attack where a stroke is.
  std::unique_ptr<Recording> band =
      make_recording(sides_of(song.band), notes->offset, sample_rate_,
                     drums_sides.left.empty() ? std::span{*strokes} : std::span<const double>{});
  std::unique_ptr<Recording> drums = searched_drums.get();
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (call < loaded_call_) {
    // A later call was faster. Its song has already taken the place of this one.
    return SL_STATUS_OK;
  }
  const std::scoped_lock<std::mutex> lock{shown_song_mutex_};
  if (!send(LoadSong{.band = band.get(), .drums = drums.get(), .clicks = notes->clicks.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(band.release());
  static_cast<void>(drums.release());
  static_cast<void>(notes->clicks.release());
  song_ = notes->song;
  shown_song_ = notes->song;
  ++song_count_;
  loaded_call_ = call;
  return SL_STATUS_OK;
}

auto Engine::replace_song(const sl_song& song) -> sl_status {
  std::optional<Notes> notes = prepare(song);
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  if (!notes.has_value()) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> lock{shown_song_mutex_};
  if (!send(ReplaceSong{.offset = notes->offset, .clicks = notes->clicks.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(notes->clicks.release());
  song_ = notes->song;
  shown_song_ = notes->song;
  ++song_count_;
  return SL_STATUS_OK;
}

auto Engine::set_band_offset(double seconds) -> sl_status {
  const std::optional<std::int64_t> frames = offset_frames(seconds, sample_rate_);
  if (!frames.has_value()) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  return send(SetBandOffset{.frames = *frames}) ? SL_STATUS_OK : SL_STATUS_BUSY;
}

auto Engine::set_click_track(const sl_click_track& click) -> sl_status {
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  const std::span<const sl_meter> meters = span_of(click.meters, click.meter_count);
  std::unique_ptr<ClickPart> clicks = make_click_part(
      timeline(*song_), meters, span_of(click.cues, click.cue_count), click.between);
  if (clicks == nullptr) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  auto changed = std::make_shared<const Song>(Song{
      .map = song_->map, .end_tick = song_->end_tick, .meters = {meters.begin(), meters.end()}});
  if (!send(SetClicks{.clicks = clicks.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(clicks.release());
  song_ = std::move(changed);
  const std::scoped_lock<std::mutex> lock{shown_song_mutex_};
  shown_song_ = song_;
  return SL_STATUS_OK;
}

auto Engine::make_plan(const sl_round& round, std::optional<std::int64_t> start_tick) const
    -> std::unique_ptr<RoundPlan> {
  const std::span<const sl_tick_range> ranges = span_of(round.ranges, round.range_count);
  if (ranges.empty()) {
    return nullptr;
  }
  return make_round_plan(timeline(*song_), song_->meters, round, ranges,
                         start_tick.value_or(ranges.front().start));
}

auto Engine::play(const sl_round& round, std::int64_t start_tick) -> sl_status {
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  std::unique_ptr<RoundPlan> plan = make_plan(round, start_tick);
  if (plan == nullptr) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  if (!send(Play{.round = plan.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(plan.release());
  return SL_STATUS_OK;
}

auto Engine::move(const sl_round& round) -> sl_status {
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  std::unique_ptr<RoundPlan> plan = make_plan(round, std::nullopt);
  if (plan == nullptr) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  if (!send(Move{.round = plan.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(plan.release());
  return SL_STATUS_OK;
}

auto Engine::set_next_round(const sl_round* round) -> sl_status {
  const std::scoped_lock<std::mutex> control{control_mutex_};
  if (song_ == nullptr) {
    return SL_STATUS_NO_SONG;
  }
  if (round == nullptr) {
    return send(SetNextRound{.round = nullptr}) ? SL_STATUS_OK : SL_STATUS_BUSY;
  }
  std::unique_ptr<RoundPlan> plan = make_plan(*round, std::nullopt);
  if (plan == nullptr) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  if (!send(SetNextRound{.round = plan.get()})) {
    return SL_STATUS_BUSY;
  }
  static_cast<void>(plan.release());
  return SL_STATUS_OK;
}

auto Engine::stop() -> sl_status {
  const std::scoped_lock<std::mutex> control{control_mutex_};
  return send(Stop{}) ? SL_STATUS_OK : SL_STATUS_BUSY;
}

auto Engine::set_rate(double rate) -> sl_status {
  if (!is_playable_rate(rate)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> control{control_mutex_};
  return send(SetRate{.rate = rate}) ? SL_STATUS_OK : SL_STATUS_BUSY;
}

auto Engine::set_levels(const sl_levels& levels) -> sl_status {
  if (!is_level(levels.band) || !is_level(levels.drums) || !is_level(levels.click) ||
      !is_gain(levels.song_gain_decibels)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> control{control_mutex_};
  const double gain = level_of_decibels(levels.song_gain_decibels);
  return send(SetLevels{.band = static_cast<float>(levels.band * gain),
                        .drums = static_cast<float>(levels.drums * gain),
                        .click = static_cast<float>(levels.click)})
             ? SL_STATUS_OK
             : SL_STATUS_BUSY;
}

auto Engine::set_click_sound(sl_click_kind kind, const sl_click_sound& sound) -> sl_status {
  if (!ClickSynth::is_valid(kind) || !ClickSynth::is_valid(sound)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> control{control_mutex_};
  return send(SetClickSound{.kind = kind, .sound = sound}) ? SL_STATUS_OK : SL_STATUS_BUSY;
}

auto Engine::try_click(sl_click_kind kind) -> sl_status {
  if (!ClickSynth::is_valid(kind)) {
    return SL_STATUS_INVALID_ARGUMENT;
  }
  const std::scoped_lock<std::mutex> control{control_mutex_};
  return send(TryClick{.kind = kind}) ? SL_STATUS_OK : SL_STATUS_BUSY;
}

auto Engine::clock() const noexcept -> sl_clock {
  // The newest entry can be overwritten between the two calls; a newer one then stands.
  for (std::uint64_t count = shared_.clocks.count(); count > 0; count = shared_.clocks.count()) {
    if (const std::optional<sl_clock> clock = shared_.clocks.read(count - 1)) {
      return *clock;
    }
  }
  return {.frame = 0, .host_time = 0};
}

auto Engine::position(double frame) const -> sl_position {
  std::shared_ptr<const Song> song;
  std::uint64_t song_count = 0;
  {
    const std::scoped_lock<std::mutex> lock{shown_song_mutex_};
    song = shown_song_;
    song_count = song_count_;
  }
  const Anchor anchor = shared_.positions.find(frame);
  sl_position result{.state = SL_STATE_STOPPED,
                     .tick = 0.0,
                     .seconds = 0.0,
                     .rate = 0.0,
                     .round_identifier = anchor.round_identifier,
                     .round_count = anchor.round_count,
                     .range_index = 0,
                     .count_in_beat = 0,
                     .count_in_beats = 0};
  if (song == nullptr || anchor.song_count != song_count) {
    // The audio callback has not taken the newest song yet.
    return result;
  }
  const double elapsed = std::max(0.0, frame - static_cast<double>(anchor.frame));
  double place = std::min(anchor.end, anchor.position + (elapsed * anchor.rate));
  result.state = static_cast<sl_state>(anchor.state);
  result.range_index = anchor.range_index;
  result.rate = anchor.rate;
  if (result.state == SL_STATE_COUNT_IN) {
    const double beats = anchor.count_in_beats;
    const double beat = std::floor(beats + (place / anchor.beat_length));
    result.count_in_beat = static_cast<std::uint32_t>(std::clamp(beat, 0.0, beats - 1.0)) + 1;
    result.count_in_beats = anchor.count_in_beats;
    place = anchor.entry;
  }
  result.seconds = place / sample_rate_;
  result.tick = song->map.tick(result.seconds);
  return result;
}

}  // namespace shedlight
