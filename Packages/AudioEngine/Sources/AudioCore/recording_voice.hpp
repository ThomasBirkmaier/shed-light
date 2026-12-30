/// @file
/// Plays one place of the recording at a rate.
#ifndef SHEDLIGHT_RECORDING_VOICE_HPP
#define SHEDLIGHT_RECORDING_VOICE_HPP

#include <array>
#include <cstddef>
#include <optional>
#include <span>

#include "attack_map.hpp"
#include "parts.hpp"
#include "realtime.hpp"
#include "recording_layer.hpp"

namespace shedlight {

/// Reads the recording from a place on. At a rate of 1 it is an exact copy. At any other
/// rate only the sound between the attacks gets longer or shorter; the pitch stays.
///
/// A layer needs 65 ms from its start to its attack. With three of them, two can prepare
/// while one plays, so attacks that sound about 35 ms apart each get a fresh layer. Where they
/// follow faster, one of them or the one after them gets none and sounds softer.
class RecordingVoice {
 public:
  /// Reserves all memory.
  explicit RecordingVoice(double sample_rate);

  /// Takes another recording or none.
  void take(const Recording* recording) SHEDLIGHT_REALTIME;

  /// Starts at a position. Where it takes over from an exact copy of the same place, it goes on
  /// as one for `copied` frames, so that their waves match.
  void start(double position, double rate, double copied) SHEDLIGHT_REALTIME;

  /// Goes on at another rate. Returns false if that needs a fresh start; the voice then
  /// goes on as before.
  [[nodiscard]] auto change_rate(double position, double rate) SHEDLIGHT_REALTIME -> bool;

  /// Whether it plays an exact copy.
  [[nodiscard]] auto is_exact() const SHEDLIGHT_REALTIME -> bool { return is_exact_; }

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

  /// The frames from a position in the song to the next attack, at this rate or at the
  /// present one, whichever comes first.
  [[nodiscard]] auto until_attack(double position, double rate) const SHEDLIGHT_REALTIME -> double;

 private:
  /// The change from one layer to the next.
  struct Change {
    /// The number of the new layer.
    std::size_t layer;
    /// The frame in which the new layer starts to rise.
    double begin;
    /// The frame from which on it sounds alone.
    double end;
  };

  /// An attack at which a fresh layer can take over.
  struct Turn {
    /// The number of the attack.
    std::size_t attack;
    /// The frames until the fresh layer has to begin.
    double wait;
    /// The frames until the attack sounds.
    double until_attack;
  };

  static constexpr std::size_t max_step = 256;
  static constexpr std::size_t layer_count = 3;

  /// Whether the attacks that the layers have already prepared would still sound in their
  /// places at another rate.
  [[nodiscard]] auto stays_in_time(double position, double rate) const SHEDLIGHT_REALTIME -> bool;
  /// The first attack at which a layer can take over that begins `earliest` frames from now
  /// or later.
  [[nodiscard]] auto next_turn(double earliest) const SHEDLIGHT_REALTIME -> std::optional<Turn>;
  /// What the first layer holds on to if the voice starts at a position.
  [[nodiscard]] auto first_anchor(double position, double copied) const SHEDLIGHT_REALTIME
      -> RecordingLayer::Anchor;
  /// The number of the layer that began last.
  [[nodiscard]] auto newest() const SHEDLIGHT_REALTIME -> std::size_t {
    return change_count_ == 0 ? current_ : changes_[change_count_ - 1].layer;
  }
  void begin_turn(const Turn& turn) SHEDLIGHT_REALTIME;
  /// Lets the newest layer end at the next turn.
  void plan_turn() SHEDLIGHT_REALTIME;
  void render_stretched(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;
  void render_step(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;
  [[nodiscard]] auto clock() const SHEDLIGHT_REALTIME -> RecordingLayer::Clock {
    return {.even = position_, .rate = rate_, .frame = frame_};
  }

  double sample_rate_;
  const Recording* recording_{nullptr};
  AttackMap map_;
  std::array<RecordingLayer, layer_count> layers_;
  std::size_t current_{0};
  /// The changes that have begun, in their order. Only the first one is heard.
  std::array<Change, layer_count - 1> changes_{};
  std::size_t change_count_{0};
  bool is_exact_{true};
  double position_{0.0};
  double rate_{1.0};
  double frame_{0.0};
  std::array<float, max_step> scratch_left_{};
  std::array<float, max_step> scratch_right_{};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_RECORDING_VOICE_HPP
