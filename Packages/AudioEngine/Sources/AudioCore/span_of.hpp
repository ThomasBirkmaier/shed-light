/// @file
/// The only way from a pointer of the C interface to a checked list.
#ifndef SHEDLOOP_SPAN_OF_HPP
#define SHEDLOOP_SPAN_OF_HPP

#include <cstddef>
#include <span>

#include "realtime.hpp"

namespace shedloop {

// C has no type for a pointer with its length, so the caller of the C interface states
// both, and nothing here can check that they fit.
#ifdef __clang__
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunsafe-buffer-usage-in-container"
#endif
/// Joins a pointer and a length from the C interface.
template <typename Value>
[[nodiscard]] auto span_of(Value* values, std::size_t count) SHEDLOOP_REALTIME -> std::span<Value> {
  return {values, count};
}
#ifdef __clang__
#pragma clang diagnostic pop
#endif

}  // namespace shedloop

#endif  // SHEDLOOP_SPAN_OF_HPP
