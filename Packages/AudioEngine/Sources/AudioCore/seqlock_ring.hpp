/// @file
/// A short history that one thread writes and others read without waiting.
#ifndef SHEDLIGHT_SEQLOCK_RING_HPP
#define SHEDLIGHT_SEQLOCK_RING_HPP

#include <array>
#include <atomic>
#include <bit>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <type_traits>

#include "realtime.hpp"

namespace shedlight {

/// Keeps the last `capacity` values. A reader gets a value whole or not at all: it reads
/// the number of the entry before and after the value and drops a value that changed in
/// between. The words are atomics, because a value may be written while it is read.
template <typename Value, std::size_t capacity>
class SeqlockRing {
  static_assert(std::is_trivially_copyable_v<Value>, "A value is copied word by word.");
  static_assert(sizeof(Value) % sizeof(std::uint64_t) == 0, "A value fills whole words.");
  static_assert(std::atomic<std::uint64_t>::is_always_lock_free, "An atomic must not lock.");

 public:
  /// Adds a value; for the one writing thread.
  void write(const Value& value) SHEDLIGHT_REALTIME {
    const std::uint64_t number = count_.load(std::memory_order_relaxed);
    Entry& entry = entries_[number % capacity];
    // An odd version says that the entry is being written.
    entry.version.store((2 * number) + 1, std::memory_order_relaxed);
    std::atomic_thread_fence(std::memory_order_release);
    const auto words = std::bit_cast<Words>(value);
    for (std::size_t index = 0; index < words.size(); ++index) {
      entry.words[index].store(words[index], std::memory_order_relaxed);
    }
    entry.version.store((2 * number) + 2, std::memory_order_release);
    count_.store(number + 1, std::memory_order_release);
  }

  /// How many values have been written; for any thread.
  [[nodiscard]] auto count() const SHEDLIGHT_REALTIME -> std::uint64_t {
    return count_.load(std::memory_order_acquire);
  }

  /// The value with a number from 0 to count() - 1, or nothing if a newer value took its
  /// place; for any thread.
  [[nodiscard]] auto read(std::uint64_t number) const SHEDLIGHT_REALTIME -> std::optional<Value> {
    const Entry& entry = entries_[number % capacity];
    const std::uint64_t version = (2 * number) + 2;
    if (entry.version.load(std::memory_order_acquire) != version) {
      return std::nullopt;
    }
    Words words{};
    for (std::size_t index = 0; index < words.size(); ++index) {
      words[index] = entry.words[index].load(std::memory_order_relaxed);
    }
    std::atomic_thread_fence(std::memory_order_acquire);
    if (entry.version.load(std::memory_order_relaxed) != version) {
      return std::nullopt;
    }
    return std::bit_cast<Value>(words);
  }

 private:
  using Words = std::array<std::uint64_t, sizeof(Value) / sizeof(std::uint64_t)>;

  struct Entry {
    std::atomic<std::uint64_t> version{0};
    std::array<std::atomic<std::uint64_t>, sizeof(Value) / sizeof(std::uint64_t)> words{};
  };

  std::array<Entry, capacity> entries_{};
  std::atomic<std::uint64_t> count_{0};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_SEQLOCK_RING_HPP
