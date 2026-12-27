/// @file
/// C interface of the ShedLight audio core.
///
/// One engine keeps the only clock of the app. It plays the recording of the band,
/// that of the drums and the click from meters, and moves from round to round
/// without a gap. All three come out in one stream, so that no output delay can
/// pull them apart.
///
/// sl_engine_render is for the audio callback and never waits. Every other
/// function is for any other thread: these threads wait for each other, but never
/// for the audio callback. The audio callback takes the commands of a control
/// function at the start of its next block.

#ifndef SHEDLIGHT_AUDIO_CORE_H
#define SHEDLIGHT_AUDIO_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/// Marks a function that throws nothing.
#ifdef __cplusplus
#define SL_NOEXCEPT noexcept
#else
#define SL_NOEXCEPT
#endif

/// Marks a function that the compiler has to prove free of blocking calls.
#if defined(__cplusplus) && defined(__has_cpp_attribute)
#if __has_cpp_attribute(clang::nonblocking)
#define SL_NONBLOCKING noexcept [[clang::nonblocking]]
#endif
#endif
#ifndef SL_NONBLOCKING
#define SL_NONBLOCKING SL_NOEXCEPT
#endif

#ifdef __cplusplus
extern "C" {
#endif

/// The audio engine.
typedef struct sl_engine sl_engine;

/// What a control function reports. Unless it is SL_STATUS_OK, nothing changed.
typedef enum sl_status {
  /// The call took effect or takes effect with the next block.
  SL_STATUS_OK = 0,
  /// A null pointer, a value out of its range, or a list in the wrong order.
  SL_STATUS_INVALID_ARGUMENT = 1,
  /// Not enough memory.
  SL_STATUS_OUT_OF_MEMORY = 2,
  /// The audio callback has too many commands waiting; call again later.
  SL_STATUS_BUSY = 3,
  /// The call needs a song and none is loaded.
  SL_STATUS_NO_SONG = 4
} sl_status;

/// From `tick` on, a quarter note lasts `microseconds_per_quarter` at rate 1.
typedef struct sl_tempo_change {
  /// Where the tempo starts.
  int64_t tick;
  /// 1 to 16777215, as in a MIDI file.
  int32_t microseconds_per_quarter;
} sl_tempo_change;

/// From `tick` on, bars have `numerator` beats of one `denominator`th note. A
/// meter always starts a new bar, also where it cuts the bar before it short.
typedef struct sl_meter {
  /// Where the meter starts.
  int64_t tick;
  /// 1 to 255.
  int32_t numerator;
  /// 1, 2, 4, 8, 16, 32 or 64.
  int32_t denominator;
} sl_meter;

/// The ticks from `start` up to but not including `end`.
typedef struct sl_tick_range {
  /// The first tick of the range.
  int64_t start;
  /// The first tick after the range.
  int64_t end;
} sl_tick_range;

/// When a soft click sounds halfway between two beats.
typedef enum sl_between {
  /// Never.
  SL_BETWEEN_OFF = 0,
  /// Only while the half beat lasts at least 0.33 s at the current rate.
  SL_BETWEEN_WHEN_SLOW = 1,
  /// Always.
  SL_BETWEEN_ALWAYS = 2
} sl_between;

/// What the click counts.
typedef struct sl_click_track {
  /// Meters in the order of their ticks; the first stands at tick 0.
  const sl_meter* meters;
  /// The number of meters, at least 1.
  size_t meter_count;
  /// Ranges, such as the beats before a new section, in which every beat sounds
  /// like the first beat of a bar. In the order of their ticks, without overlap.
  const sl_tick_range* cues;
  /// The number of cues.
  size_t cue_count;
  /// When a click sounds between the beats.
  sl_between between;
} sl_click_track;

/// A recording at the sample rate of the engine. A sample that is no number or lies beyond 16
/// times full scale comes from a damaged file and is silent.
typedef struct sl_recording {
  /// The left side, or a null pointer if there is no recording.
  const float* left;
  /// The right side; a mono recording gives the same pointer for both.
  const float* right;
  /// The number of samples of each side.
  size_t frame_count;
} sl_recording;

/// A song. The engine copies all of it, so the memory is free after the call.
typedef struct sl_song {
  /// Ticks of one quarter note, 1 to 1000000, a multiple of the parts the meters need.
  int32_t ticks_per_quarter;
  /// Where the song ends, at most 24 hours after its start.
  int64_t end_tick;
  /// Tempo changes in the order of their ticks; the first stands at tick 0.
  const sl_tempo_change* tempo_changes;
  /// The number of tempo changes, at least 1.
  size_t tempo_change_count;
  /// What the click counts.
  sl_click_track click;
  /// The ticks of the drum strokes, in their order. They make no sound: they tell where the
  /// recordings have strokes that have to stay sharp at another rate.
  const int64_t* stroke_ticks;
  /// The number of ticks.
  size_t stroke_tick_count;
  /// The recording of the band. It holds the drums too, unless they have a recording of
  /// their own.
  sl_recording band;
  /// The recording of the drums alone. It starts together with that of the band.
  sl_recording drums;
  /// Tick 0 sounds together with this second of both recordings, up to 24 hours to either
  /// side. There is silence before and after a recording.
  double band_offset_seconds;
} sl_song;

/// One round: tick ranges that play one after the other without a gap.
typedef struct sl_round {
  /// Chosen by the caller; sl_position names it while the round plays.
  uint64_t identifier;
  /// Ranges within the song; each lasts at least 0.05 s at rate 1.
  const sl_tick_range* ranges;
  /// The number of ranges, 1 to 4096.
  size_t range_count;
  /// 1 is the original tempo, 0.5 half of it; 0.25 to 1.5.
  double rate;
  /// Beats counted in before the round, 0 to 16. Each is as long as a beat of the
  /// meter where the round starts, at the rate of the round. The first sounds like
  /// the first beat of a bar.
  uint32_t count_in_beats;
  /// Whether the round starts again when it ends and no next round is set.
  bool repeats;
} sl_round;

/// The kinds of click.
typedef enum sl_click_kind {
  /// The first beat of a bar, a beat in a cue and the first beat of a count-in.
  SL_CLICK_FIRST = 0,
  /// Every other beat.
  SL_CLICK_OTHER = 1,
  /// Halfway between two beats.
  SL_CLICK_BETWEEN = 2
} sl_click_kind;

/// The character of a click.
typedef enum sl_timbre {
  /// A plain short tone.
  SL_TIMBRE_BEEP = 0,
  /// A wood block.
  SL_TIMBRE_WOOD = 1,
  /// A dry stick.
  SL_TIMBRE_STICK = 2,
  /// A cowbell.
  SL_TIMBRE_BELL = 3
} sl_timbre;

/// How a kind of click sounds.
typedef struct sl_click_sound {
  /// The character.
  sl_timbre timbre;
  /// The pitch, 100 to 8000 Hz.
  double pitch_hertz;
  /// 0 is silent, 1 is full level.
  double level;
} sl_click_sound;

/// The levels of the parts; 0 is silent, 1 is the level of the source, 4 the most. Each
/// starts at 0.7, which leaves room for the sum. A limiter keeps peaks below full scale.
typedef struct sl_levels {
  /// The recording of the band.
  double band;
  /// The recording of the drums.
  double drums;
  /// All clicks.
  double click;
  /// How much louder than its level each recording plays, -24 to 24 dB. It starts at 0.
  double song_gain_decibels;
} sl_levels;

/// What the engine does.
typedef enum sl_state {
  /// Nothing plays; `tick` is where the engine stopped.
  SL_STATE_STOPPED = 0,
  /// Beats before a round; `tick` stands where the round starts.
  SL_STATE_COUNT_IN = 1,
  /// A round plays.
  SL_STATE_PLAYING = 2,
  /// The last round ended and none followed.
  SL_STATE_ENDED = 3
} sl_state;

/// What sounds at one output frame.
typedef struct sl_position {
  /// What the engine does.
  sl_state state;
  /// Where in the song.
  double tick;
  /// Where in the song, as time at rate 1 from tick 0.
  double seconds;
  /// The rate at which the song moves.
  double rate;
  /// The identifier of the round.
  uint64_t round_identifier;
  /// Counts every start of a round, repeats included, since the engine was created.
  uint64_t round_count;
  /// The range of the round that plays, from 0.
  uint32_t range_index;
  /// The beat of the count-in, from 1; 0 outside of a count-in.
  uint32_t count_in_beat;
  /// The number of beats of the count-in; 0 outside of a count-in.
  uint32_t count_in_beats;
} sl_position;

/// Where the audio callback is.
typedef struct sl_clock {
  /// The first frame of the newest block, counted since the engine was created.
  uint64_t frame;
  /// The host time given to sl_engine_render for that block.
  uint64_t host_time;
} sl_clock;

/// Creates an engine for a sample rate of 8000 to 192000 Hz and writes it to
/// `engine`.
sl_status sl_engine_create(double sample_rate, sl_engine** engine) SL_NOEXCEPT;

/// Releases an engine whose audio callback has ended for good.
void sl_engine_destroy(sl_engine* engine) SL_NOEXCEPT;

/// Suggests the gain that makes a song as loud as every other one: -16 LUFS, measured as in
/// ITU-R BS.1770 on the sum of both recordings. No sample gets louder than 1 dB below full
/// scale. For a song without a sound, it is 0. This needs no engine and takes about half a
/// second for a song of some minutes.
sl_status sl_suggest_song_gain(const sl_recording* band, const sl_recording* drums,
                               double sample_rate, double* decibels) SL_NOEXCEPT;

/// Stops and takes another song. The search for the strokes in the recordings uses all processor
/// cores and still takes some tenths of a second for a song of some minutes; until it ends, the
/// old song plays on. If calls overlap, the song of the call that began last stays.
sl_status sl_engine_load_song(sl_engine* engine, const sl_song* song) SL_NOEXCEPT;

/// Stops and takes other notes for the recordings of the loaded song, without a new search for
/// their strokes, so it returns at once. It does not read the recordings of `song` and its
/// strokes. If a call of sl_engine_load_song has not ended yet, its song comes after this one.
sl_status sl_engine_replace_song(sl_engine* engine, const sl_song* song) SL_NOEXCEPT;

/// Moves the recordings against the song, also while they play: tick 0 then sounds together
/// with this second of both, up to 24 hours to either side. That holds until the call for
/// another offset or another song. Clicks and position stay. A round that plays moves over
/// with a short crossfade.
sl_status sl_engine_set_band_offset(sl_engine* engine, double seconds) SL_NOEXCEPT;

/// Takes another click for the song, also while it plays.
sl_status sl_engine_set_click_track(sl_engine* engine, const sl_click_track* click) SL_NOEXCEPT;

/// Starts a round now and drops the next round. `start_tick` lies in a range of the
/// round; a repeat starts at the first range again.
sl_status sl_engine_play(sl_engine* engine, const sl_round* round, int64_t start_tick) SL_NOEXCEPT;

/// Puts another round in the place of the one that plays, such as the same loop with another
/// end, and drops the next round. If a range of the new round holds the place that sounds, the
/// song goes on there without a gap and `round_count` stays; the first such range counts.
/// Otherwise, or if less than 0.008 s of that range are left, the first range starts at once,
/// without a count-in. A count-in that leads to a place in the new ranges goes on. In the last
/// 0.008 s of a pass, the call takes effect after it, so a round that does not repeat ends.
/// While nothing plays, the call has no effect.
sl_status sl_engine_move(sl_engine* engine, const sl_round* round) SL_NOEXCEPT;

/// Sets the round that follows the one that plays, or none with a null pointer. In
/// the last 0.02 s of a round, the call counts for the end of the round after it. While
/// nothing plays, the call has no effect.
sl_status sl_engine_set_next_round(sl_engine* engine, const sl_round* round) SL_NOEXCEPT;

/// Fades out and stops.
sl_status sl_engine_stop(sl_engine* engine) SL_NOEXCEPT;

/// Changes the rate of the round that plays, now and for its repeats, 0.25 to 1.5. While
/// nothing plays, the call has no effect.
sl_status sl_engine_set_rate(sl_engine* engine, double rate) SL_NOEXCEPT;

/// Sets the levels of the parts, also while they play.
sl_status sl_engine_set_levels(sl_engine* engine, sl_levels levels) SL_NOEXCEPT;

/// Sets how a kind of click sounds.
sl_status sl_engine_set_click_sound(sl_engine* engine, sl_click_kind kind,
                                    sl_click_sound sound) SL_NOEXCEPT;

/// Plays one click now, to try its sound.
sl_status sl_engine_try_click(sl_engine* engine, sl_click_kind kind) SL_NOEXCEPT;

/// Writes the next `frame_count` frames. `host_time` is when the first of them
/// leaves the callback, in the unit of the caller.
void sl_engine_render(sl_engine* engine, float* left, float* right, uint32_t frame_count,
                      uint64_t host_time) SL_NONBLOCKING;

/// Tells which block the audio callback wrote last.
sl_clock sl_engine_clock(const sl_engine* engine) SL_NOEXCEPT;

/// Tells what sounds at an output frame. The answer holds for frames up to two
/// seconds before the clock, so a display can subtract the delay of its output.
sl_position sl_engine_position(const sl_engine* engine, double frame) SL_NOEXCEPT;

#ifdef __cplusplus
}
#endif

#endif
