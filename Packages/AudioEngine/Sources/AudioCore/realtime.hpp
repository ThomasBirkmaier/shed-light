/// @file
/// Marks for code that runs in the audio callback.
#ifndef SHEDLIGHT_REALTIME_HPP
#define SHEDLIGHT_REALTIME_HPP

/// Marks a function that the audio callback runs. The compiler then refuses every call
/// in it that can wait, such as an allocation or a lock.
#ifdef __has_cpp_attribute
#if __has_cpp_attribute(clang::nonblocking)
#define SHEDLIGHT_REALTIME noexcept [[clang::nonblocking]]
#endif
#endif
#ifndef SHEDLIGHT_REALTIME
#define SHEDLIGHT_REALTIME noexcept
#endif

#endif  // SHEDLIGHT_REALTIME_HPP
