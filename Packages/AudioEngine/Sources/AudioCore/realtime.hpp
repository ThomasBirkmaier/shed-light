/// @file
/// Marks for code that runs in the audio callback.
#ifndef SHEDLOOP_REALTIME_HPP
#define SHEDLOOP_REALTIME_HPP

/// Marks a function that the audio callback runs. The compiler then refuses every call
/// in it that can wait, such as an allocation or a lock.
#ifdef __has_cpp_attribute
#if __has_cpp_attribute(clang::nonblocking)
#define SHEDLOOP_REALTIME noexcept [[clang::nonblocking]]
#endif
#endif
#ifndef SHEDLOOP_REALTIME
#define SHEDLOOP_REALTIME noexcept
#endif

#endif  // SHEDLOOP_REALTIME_HPP
