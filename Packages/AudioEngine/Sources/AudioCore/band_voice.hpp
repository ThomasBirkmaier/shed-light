/// @file
/// Plays one place of the recording at a rate.
#ifndef SHEDLOOP_BAND_VOICE_HPP
#define SHEDLOOP_BAND_VOICE_HPP

#include <array>
#include <cstddef>
#include <optional>
#include <span>

#include "attack_map.hpp"
#include "band_layer.hpp"
#include "parts.hpp"
#include "realtime.hpp"

namespace shedloop {

/// Reads the recording from a place on. At a rate of 1 it is an exact copy. At any other
/// rate only the sound between the attacks gets longer or shorter; the pitch stays.
class BandVoice {
 public:
  /// Reserves all memory.
  explicit BandVoice(double sample_rate);

  /// Takes another recording or none.
  void take_band(const Band* band) SHEDLOOP_REALTIME;

  /// Starts at a position.
  void start(double position, double rate) SHEDLOOP_REALTIME;

  /// Goes on at another rate. Returns false if that needs a fresh start; the voice then
  /// goes on as before.
  [[nodiscard]] auto change_rate(double position, double rate) SHEDLOOP_REALTIME -> bool;

  /// Writes the next block.
  void render(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;

 private:
  /// The change from one layer to the other.
  struct Change {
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

  /// The first attack at which a layer can take over that begins `earliest` frames from now
  /// or later.
  [[nodiscard]] auto next_turn(double earliest) const SHEDLOOP_REALTIME -> std::optional<Turn>;
  [[nodiscard]] auto first_anchor(double position) const SHEDLOOP_REALTIME -> BandLayer::Anchor;
  void begin_turn(const Turn& turn) SHEDLOOP_REALTIME;
  /// Lets the current layer end at the next turn.
  void plan_turn() SHEDLOOP_REALTIME;
  void render_stretched(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;
  void render_step(std::span<float> left, std::span<float> right) SHEDLOOP_REALTIME;
  [[nodiscard]] auto clock() const SHEDLOOP_REALTIME -> BandLayer::Clock {
    return {.even = position_, .rate = rate_, .frame = frame_};
  }

  double sample_rate_;
  const Band* band_{nullptr};
  AttackMap map_;
  std::array<BandLayer, 2> layers_;
  std::size_t current_{0};
  std::optional<Change> change_;
  bool is_exact_{true};
  double position_{0.0};
  double rate_{1.0};
  double frame_{0.0};
  std::array<float, max_step> scratch_left_{};
  std::array<float, max_step> scratch_right_{};
};

}  // namespace shedloop

#endif  // SHEDLOOP_BAND_VOICE_HPP
