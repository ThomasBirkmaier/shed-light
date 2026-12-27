#include "player.hpp"

#include <algorithm>
#include <cmath>
#include <compare>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <optional>
#include <span>
#include <utility>
#include <variant>

#include "AudioCore.h"
#include "command.hpp"
#include "parts.hpp"
#include "ramp.hpp"
#include "realtime.hpp"

namespace shedlight {

namespace {

/// Long enough to hide a cut in a recording, short enough to sound immediate.
constexpr double fade_seconds = 0.008;
constexpr double level_seconds = 0.01;
/// A click between two beats helps when beats are further apart than this.
constexpr double slow_seconds = 0.33;

}  // namespace

Player::Player(double sample_rate, Shared& shared)
    : sample_rate_{sample_rate},
      fade_frames_{static_cast<std::size_t>(fade_seconds * sample_rate)},
      shared_{&shared},
      recordings_{sample_rate, default_level},
      click_synth_{sample_rate},
      limiter_{sample_rate} {}

void Player::render(std::span<float> left, std::span<float> right,
                    std::uint64_t host_time) SHEDLIGHT_REALTIME {
  shared_->clocks.write({.frame = frame_, .host_time = host_time});
  std::size_t done = 0;
  while (done < left.size()) {
    // A crossfade ends before the next one starts; commands wait for that.
    if (!jump_.has_value() && !recordings_.is_crossfading()) {
      take_commands();
    }
    begin_jump_when_due();
    std::size_t chunk = std::min(left.size() - done, max_chunk);
    if (jump_.has_value()) {
      chunk = std::min(chunk, jump_->frames_left);
    } else if (is_moving()) {
      chunk = std::min(chunk, frames_to_end() - fade_frames_);
    }
    trigger(chunk);
    render_chunk(left.subspan(done, chunk), right.subspan(done, chunk));
    done += chunk;
    frame_ += chunk;
    land_when_due(chunk);
  }
}

void Player::give_back_all() {
  if (const std::optional<Jump> jump = std::exchange(jump_, std::nullopt)) {
    if (jump->round != round_) {
      give_back(jump->round);
    }
    if (jump->song.has_value()) {
      if (const auto* const load = std::get_if<LoadSong>(&*jump->song)) {
        give_back(load->band);
        give_back(load->drums);
        give_back(load->clicks);
      } else if (const auto* const replace = std::get_if<ReplaceSong>(&*jump->song)) {
        give_back(replace->clicks);
      }
    }
  }
  give_back(round_);
  give_back(next_round_);
  give_back(band_);
  give_back(drums_);
  give_back(clicks_);
}

void Player::take_commands() SHEDLIGHT_REALTIME {
  while (!jump_.has_value() && !recordings_.is_crossfading()) {
    const std::optional<Command> command = shared_->commands.pop();
    if (!command.has_value()) {
      return;
    }
    carry_out(*command);
  }
}

void Player::carry_out(const Command& command) SHEDLIGHT_REALTIME {
  if (const auto* const load = std::get_if<LoadSong>(&command)) {
    stop(*load);
  } else if (const auto* const replace = std::get_if<ReplaceSong>(&command)) {
    stop(*replace);
  } else if (const auto* const clicks = std::get_if<SetClicks>(&command)) {
    give_back(clicks_);
    clicks_ = clicks->clicks;
    find_click();
  } else if (const auto* const offset = std::get_if<SetBandOffset>(&command)) {
    set_band_offset(offset->frames);
  } else if (const auto* const play_round = std::get_if<Play>(&command)) {
    play(play_round->round);
  } else if (const auto* const moved = std::get_if<Move>(&command)) {
    move(moved->round);
  } else if (const auto* const next = std::get_if<SetNextRound>(&command)) {
    give_back(next_round_);
    next_round_ = next->round;
    if (!is_moving()) {
      give_back(next_round_);
      next_round_ = nullptr;
    }
  } else if (std::holds_alternative<Stop>(command)) {
    stop(std::nullopt);
  } else if (const auto* const rate = std::get_if<SetRate>(&command)) {
    set_rate(rate->rate);
  } else if (const auto* const levels = std::get_if<SetLevels>(&command)) {
    const auto frames = static_cast<std::size_t>(level_seconds * sample_rate_);
    recordings_.set_levels(levels->band, levels->drums, frames);
    click_level_.move(levels->click, frames);
  } else if (const auto* const sound = std::get_if<SetClickSound>(&command)) {
    click_synth_.set_sound(sound->kind, sound->sound);
  } else if (const auto* const click = std::get_if<TryClick>(&command)) {
    click_synth_.trigger(click->kind, 0);
  }
}

void Player::play(const RoundPlan* round) SHEDLIGHT_REALTIME {
  begin_round(round, entry_leg(*round, round->content().first_entry, round->content().rate));
}

void Player::move(const RoundPlan* round) SHEDLIGHT_REALTIME {
  if (!is_moving()) {
    give_back(round);
    return;
  }
  const RoundPlan::Content& content = round->content();
  const std::optional<std::size_t> range = range_to_go_on(*round);
  if (!range.has_value()) {
    begin_round(round,
                range_leg(*round, content.entry.range, content.entry.position, content.rate));
    return;
  }
  give_back(next_round_);
  next_round_ = nullptr;
  give_back(round_);
  round_ = round;
  round_identifier_ = content.identifier;
  leg_.range_index = *range;
  if (leg_.state == SL_STATE_COUNT_IN) {
    leg_.entry.range = *range;
  } else {
    leg_.end = content.ranges[*range].end;
  }
  if (std::is_eq(content.rate <=> leg_.rate)) {
    // Counting on from here would round the place, and the end could come a frame later.
    write_anchor();
  } else {
    set_rate(content.rate);
  }
}

auto Player::range_to_go_on(const RoundPlan& round) const SHEDLIGHT_REALTIME
    -> std::optional<std::size_t> {
  const double place = leg_.state == SL_STATE_COUNT_IN ? leg_.entry.position : position();
  // The recordings need this long to move from the end of the range to what follows.
  const double shortest = static_cast<double>(fade_frames_) * round.content().rate;
  const std::span<const RoundPlan::Range> ranges = round.content().ranges;
  const auto range = std::ranges::find_if(ranges, [&](const RoundPlan::Range& candidate) -> bool {
    return candidate.start <= place && place + shortest <= candidate.end;
  });
  if (range == ranges.end()) {
    return std::nullopt;
  }
  return static_cast<std::size_t>(range - ranges.begin());
}

void Player::begin_round(const RoundPlan* round, const Leg& leg) SHEDLIGHT_REALTIME {
  give_back(next_round_);
  next_round_ = nullptr;
  begin_jump({.frames_left = fade_frames_,
              .leg = leg,
              .round = round,
              .starts_round = true,
              .interrupts = true,
              .is_seamless = false,
              .song = std::nullopt});
}

void Player::stop(const std::optional<NewSong>& song) SHEDLIGHT_REALTIME {
  double place = leg_.first_position;
  if (leg_.state == SL_STATE_COUNT_IN) {
    place = leg_.entry.position;
  } else if (leg_.state == SL_STATE_PLAYING) {
    place = std::min(leg_.end, position() + (static_cast<double>(fade_frames_) * leg_.rate));
  }
  if (song.has_value()) {
    place = 0.0;
  }
  Leg leg;
  leg.first_position = place;
  leg.end = place;
  leg.start = place;
  leg.range_index = leg_.range_index;
  click_synth_.fade_out(fade_frames_);
  begin_jump({.frames_left = fade_frames_,
              .leg = leg,
              .round = nullptr,
              .starts_round = false,
              .interrupts = true,
              .is_seamless = false,
              .song = song});
}

void Player::set_rate(double rate) SHEDLIGHT_REALTIME {
  if (!is_moving()) {
    return;
  }
  leg_.first_position = position();
  leg_.first_frame = frame_;
  leg_.rate = rate;
  if (leg_.state == SL_STATE_PLAYING) {
    recordings_.change_rate(leg_.first_position, rate, fade_frames_);
  }
  write_anchor();
}

void Player::set_band_offset(std::int64_t frames) SHEDLIGHT_REALTIME {
  if (recordings_.set_offset(frames) && leg_.state == SL_STATE_PLAYING) {
    recordings_.start(position() + (static_cast<double>(fade_frames_) * leg_.rate), leg_.rate,
                      fade_frames_);
  }
}

auto Player::entry_leg(const RoundPlan& round, const RoundPlan::Entry& entry,
                       double rate) SHEDLIGHT_REALTIME -> Leg {
  const double length = static_cast<double>(round.content().count_in_beats) * entry.beat_length;
  if (length > 0.0) {
    return {.state = SL_STATE_COUNT_IN,
            .first_frame = 0,
            .first_position = -length,
            .end = 0.0,
            .rate = rate,
            .entry = entry,
            .count_in_beats = round.content().count_in_beats,
            .start = -length,
            .range_index = entry.range};
  }
  return range_leg(round, entry.range, entry.position, rate);
}

auto Player::range_leg(const RoundPlan& round, std::size_t index, double position,
                       double rate) SHEDLIGHT_REALTIME -> Leg {
  return {.state = SL_STATE_PLAYING,
          .first_frame = 0,
          .first_position = position,
          .end = round.content().ranges[index].end,
          .rate = rate,
          .entry = {},
          .count_in_beats = 0,
          .start = position,
          .range_index = index};
}

auto Player::successor() SHEDLIGHT_REALTIME -> Jump {
  Jump jump;
  jump.round = round_;
  const RoundPlan::Content& content = round_->content();
  if (leg_.state == SL_STATE_COUNT_IN) {
    jump.leg = range_leg(*round_, leg_.entry.range, leg_.entry.position, leg_.rate);
  } else if (leg_.range_index + 1 < content.ranges.size()) {
    const std::size_t next = leg_.range_index + 1;
    jump.leg = range_leg(*round_, next, content.ranges[next].start, leg_.rate);
  } else if (next_round_ != nullptr) {
    jump.leg = entry_leg(*next_round_, next_round_->content().entry, next_round_->content().rate);
    jump.round = next_round_;
    jump.starts_round = true;
    next_round_ = nullptr;
  } else if (content.repeats) {
    jump.leg = entry_leg(*round_, content.entry, leg_.rate);
    jump.starts_round = true;
  } else {
    jump.leg.state = SL_STATE_ENDED;
    jump.leg.first_position = leg_.end;
    jump.leg.end = leg_.end;
    jump.leg.start = leg_.end;
    jump.leg.range_index = leg_.range_index;
    jump.round = nullptr;
  }
  jump.is_seamless = leg_.state == SL_STATE_PLAYING && jump.leg.state == SL_STATE_PLAYING &&
                     std::is_eq(leg_.end <=> jump.leg.start);
  return jump;
}

void Player::begin_jump_when_due() SHEDLIGHT_REALTIME {
  while (!jump_.has_value() && is_moving() && frames_to_end() <= fade_frames_) {
    const std::size_t frames = frames_to_end();
    // The next leg starts a fraction of a frame before its first frame. Carried over, it
    // keeps a loop in time for hours.
    const double fraction = static_cast<double>(frames) - ((leg_.end - position()) / leg_.rate);
    Jump jump = successor();
    jump.frames_left = frames;
    jump.leg.first_position += fraction * jump.leg.rate;
    begin_jump(jump);
    land_when_due(0);
  }
}

void Player::begin_jump(const Jump& jump) SHEDLIGHT_REALTIME {
  jump_ = jump;
  if (jump.is_seamless) {
    return;
  }
  if (jump.leg.state == SL_STATE_PLAYING) {
    recordings_.start(jump.leg.first_position, jump.leg.rate, jump.frames_left);
  } else {
    recordings_.fade_out(jump.frames_left);
  }
}

void Player::land_when_due(std::size_t frames) SHEDLIGHT_REALTIME {
  if (!jump_.has_value()) {
    return;
  }
  jump_->frames_left -= frames;
  if (jump_->frames_left == 0) {
    const Jump jump = *jump_;
    land(jump);
  }
}

void Player::land(const Jump& jump) SHEDLIGHT_REALTIME {
  if (leg_.state == SL_STATE_PLAYING && !jump.interrupts) {
    // Whatever stands less than a frame before the end.
    trigger_clicks(std::numeric_limits<double>::max(), 1);
  }
  jump_.reset();
  if (jump.round != round_) {
    give_back(round_);
    round_ = jump.round;
  }
  if (jump.starts_round) {
    ++round_count_;
    round_identifier_ = round_->content().identifier;
  }
  if (jump.song.has_value()) {
    take_song(*jump.song);
  }
  if (round_ == nullptr) {
    give_back(next_round_);
    next_round_ = nullptr;
  }
  leg_ = jump.leg;
  leg_.first_frame = frame_;
  if (jump.is_seamless) {
    recordings_.change_rate(leg_.first_position, leg_.rate, fade_frames_);
  }
  next_count_in_beat_ = 0;
  clicks_due_from_ = leg_.start;
  find_click();
  write_anchor();
}

void Player::take_song(const NewSong& song) SHEDLIGHT_REALTIME {
  give_back(clicks_);
  if (const auto* const load = std::get_if<LoadSong>(&song)) {
    give_back(band_);
    give_back(drums_);
    band_ = load->band;
    drums_ = load->drums;
    clicks_ = load->clicks;
    recordings_.take(band_, drums_);
  } else if (const auto* const replace = std::get_if<ReplaceSong>(&song)) {
    clicks_ = replace->clicks;
    // Nothing plays, so nothing has to move over.
    static_cast<void>(recordings_.set_offset(replace->offset));
  }
  ++song_count_;
}

void Player::write_anchor() SHEDLIGHT_REALTIME {
  shared_->positions.write({.frame = frame_ + limiter_.latency(),
                            .position = position(),
                            .end = leg_.end,
                            .rate = leg_.rate,
                            .entry = leg_.entry.position,
                            .beat_length = leg_.entry.beat_length,
                            .round_identifier = round_identifier_,
                            .round_count = round_count_,
                            .song_count = song_count_,
                            .range_index = static_cast<std::uint32_t>(leg_.range_index),
                            .count_in_beats = leg_.count_in_beats,
                            .state = static_cast<std::uint64_t>(leg_.state)});
}

auto Player::position() const SHEDLIGHT_REALTIME -> double {
  return leg_.first_position + (static_cast<double>(frame_ - leg_.first_frame) * leg_.rate);
}

auto Player::frames_to_end() const SHEDLIGHT_REALTIME -> std::size_t {
  return static_cast<std::size_t>(std::max(0.0, std::ceil((leg_.end - position()) / leg_.rate)));
}

auto Player::is_moving() const SHEDLIGHT_REALTIME -> bool {
  return leg_.state == SL_STATE_COUNT_IN || leg_.state == SL_STATE_PLAYING;
}

auto Player::is_interrupted() const SHEDLIGHT_REALTIME -> bool {
  return jump_.has_value() && jump_->interrupts;
}

void Player::trigger(std::size_t frames) SHEDLIGHT_REALTIME {
  if (!is_moving() || is_interrupted() || frames == 0) {
    return;
  }
  if (leg_.state == SL_STATE_COUNT_IN) {
    trigger_count_in(frames);
  } else {
    trigger_clicks(position() + (static_cast<double>(frames - 1) * leg_.rate), frames);
  }
}

void Player::trigger_count_in(std::size_t frames) SHEDLIGHT_REALTIME {
  const double last_position = position() + (static_cast<double>(frames - 1) * leg_.rate);
  while (next_count_in_beat_ < leg_.count_in_beats) {
    const double place =
        leg_.start + (static_cast<double>(next_count_in_beat_) * leg_.entry.beat_length);
    if (place > last_position) {
      return;
    }
    click_synth_.trigger(next_count_in_beat_ == 0 ? SL_CLICK_FIRST : SL_CLICK_OTHER,
                         delay_to(place, frames));
    ++next_count_in_beat_;
  }
}

void Player::trigger_clicks(double last_position, std::size_t frames) SHEDLIGHT_REALTIME {
  const auto is_due = [&](double place) -> bool {
    return place <= last_position && place < leg_.end;
  };
  if (clicks_ != nullptr) {
    const std::span<const ClickPart::Click> clicks = clicks_->clicks();
    for (; next_click_ < clicks.size() && is_due(clicks[next_click_].position); ++next_click_) {
      const ClickPart::Click& click = clicks[next_click_];
      if (sounds(click)) {
        click_synth_.trigger(click.kind, delay_to(click.position, frames));
      }
    }
  }
  clicks_due_from_ = std::nextafter(last_position, std::numeric_limits<double>::max());
}

auto Player::delay_to(double target, std::size_t frames) const SHEDLIGHT_REALTIME -> std::size_t {
  const double distance = std::ceil((target - position()) / leg_.rate);
  return static_cast<std::size_t>(std::clamp(distance, 0.0, static_cast<double>(frames - 1)));
}

auto Player::sounds(const ClickPart::Click& click) const SHEDLIGHT_REALTIME -> bool {
  if (click.kind != SL_CLICK_BETWEEN) {
    return true;
  }
  const double seconds = click.distance / (leg_.rate * sample_rate_);
  return clicks_->between() == SL_BETWEEN_ALWAYS ||
         (clicks_->between() == SL_BETWEEN_WHEN_SLOW && seconds >= slow_seconds);
}

void Player::find_click() SHEDLIGHT_REALTIME {
  next_click_ = 0;
  if (clicks_ != nullptr) {
    const auto clicks = clicks_->clicks();
    next_click_ = static_cast<std::size_t>(
        std::ranges::lower_bound(clicks, clicks_due_from_, {}, &ClickPart::Click::position) -
        clicks.begin());
  }
}

void Player::render_chunk(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME {
  recordings_.render(left, right);
  const std::span<float> clicks = std::span{clicks_scratch_}.first(left.size());
  std::ranges::fill(clicks, 0.0F);
  click_synth_.render(clicks);
  for (std::size_t index = 0; index < left.size(); ++index) {
    const float click = clicks[index] * click_level_.next();
    left[index] += click;
    right[index] += click;
  }
  limiter_.process(left, right);
}

}  // namespace shedlight
