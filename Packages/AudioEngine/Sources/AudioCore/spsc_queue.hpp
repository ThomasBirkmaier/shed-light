/// @file
/// A queue between two threads in which neither waits for the other.
#ifndef SHEDLIGHT_SPSC_QUEUE_HPP
#define SHEDLIGHT_SPSC_QUEUE_HPP

#include <array>
#include <atomic>
#include <cstddef>
#include <optional>
#include <type_traits>

#include "realtime.hpp"

namespace shedlight {

/// A queue with one writing and one reading thread and room for `capacity` values.
template <typename Value, std::size_t capacity>
class SpscQueue {
  static_assert(std::is_trivially_copyable_v<Value>, "A copy must not allocate.");
  static_assert(std::atomic<std::size_t>::is_always_lock_free, "An atomic must not lock.");

 public:
  /// Appends a value; for the writing thread. Returns false when the queue is full.
  [[nodiscard]] auto push(const Value& value) SHEDLIGHT_REALTIME -> bool {
    const std::size_t end = end_.load(std::memory_order_relaxed);
    if (end - begin_.load(std::memory_order_acquire) == capacity) {
      return false;
    }
    values_[end % capacity] = value;
    end_.store(end + 1, std::memory_order_release);
    return true;
  }

  /// Takes the oldest value; for the reading thread.
  [[nodiscard]] auto pop() SHEDLIGHT_REALTIME -> std::optional<Value> {
    const std::size_t begin = begin_.load(std::memory_order_relaxed);
    if (begin == end_.load(std::memory_order_acquire)) {
      return std::nullopt;
    }
    const Value value = values_[begin % capacity];
    begin_.store(begin + 1, std::memory_order_release);
    return value;
  }

 private:
  std::array<Value, capacity> values_{};
  std::atomic<std::size_t> begin_{0};
  std::atomic<std::size_t> end_{0};
};

}  // namespace shedlight

#endif  // SHEDLIGHT_SPSC_QUEUE_HPP
