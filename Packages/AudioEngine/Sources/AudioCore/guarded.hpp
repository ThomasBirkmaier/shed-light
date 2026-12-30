/// @file
/// Marks for what a mutex guards.
#ifndef SHEDLIGHT_GUARDED_HPP
#define SHEDLIGHT_GUARDED_HPP

// Only CMakeLists.txt turns the marks on. They need a standard library that marks its own mutex:
// with any other, each mark would be a finding itself and stop the build of the app.
#ifdef SHEDLIGHT_CHECKS_LOCKS
/// Marks a member that only the holder of the mutex uses. Clang then refuses every other use.
#define SHEDLIGHT_GUARDED_BY(mutex) __attribute__((guarded_by(mutex)))
/// Marks a function that only the holder of the mutex calls.
#define SHEDLIGHT_REQUIRES(mutex) __attribute__((requires_capability(mutex)))
#else
#define SHEDLIGHT_GUARDED_BY(mutex)
#define SHEDLIGHT_REQUIRES(mutex)
#endif

#endif  // SHEDLIGHT_GUARDED_HPP
