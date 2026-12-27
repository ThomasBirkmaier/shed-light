/// @file
/// Changes the length of a sound without its pitch.
#ifndef SHEDLIGHT_STRETCHER_HPP
#define SHEDLIGHT_STRETCHER_HPP

#include <cstddef>
#include <memory>
#include <span>

#include "realtime.hpp"

namespace shedlight {

/// Builds a sound from overlapping blocks of a recording. The caller chooses for each
/// block which place of the recording stands in its middle.
class Stretcher {
 public:
  /// Reserves all memory.
  explicit Stretcher(double sample_rate);
  Stretcher(const Stretcher&) = delete;
  auto operator=(const Stretcher&) -> Stretcher& = delete;
  /// Takes over the memory of another one.
  Stretcher(Stretcher&& other) noexcept;
  /// Takes over the memory of another one.
  auto operator=(Stretcher&& other) noexcept -> Stretcher&;
  ~Stretcher();

  /// The frames from one block to the next.
  [[nodiscard]] auto interval() const SHEDLIGHT_REALTIME -> std::size_t { return interval_; }
  /// The frames of the recording that place() takes.
  [[nodiscard]] auto length() const SHEDLIGHT_REALTIME -> std::size_t { return length_; }
  /// How many of these frames stand after the middle of the block.
  [[nodiscard]] auto look_ahead() const SHEDLIGHT_REALTIME -> std::size_t { return look_ahead_; }
  /// The frames that render() still gives before the middle of a block placed now.
  [[nodiscard]] auto latency() const SHEDLIGHT_REALTIME -> std::size_t { return latency_; }

  /// Forgets all blocks. The next one sounds just like the recording.
  void reset() SHEDLIGHT_REALTIME;

  /// Places the next block. `speed` says how fast the recording moves around its middle.
  void place(std::span<const float> left, std::span<const float> right,
             double speed) SHEDLIGHT_REALTIME;

  /// Writes the next frames. A block has to be placed each time an interval is full.
  void render(std::span<float> left, std::span<float> right) SHEDLIGHT_REALTIME;

 private:
  struct Library;

  std::unique_ptr<Library> library_;
  std::size_t interval_{0};
  std::size_t length_{0};
  std::size_t look_ahead_{0};
  std::size_t latency_{0};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_STRETCHER_HPP
