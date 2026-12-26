/// @file
/// Includes the library Signalsmith Stretch.
#ifndef SHEDLOOP_SIGNALSMITH_HPP
#define SHEDLOOP_SIGNALSMITH_HPP

// The library is not ours to change, so the compiler treats it like a part of the system
// and keeps its warnings about it to itself.
#pragma GCC system_header

#include "../../third_party/signalsmith-stretch/signalsmith-stretch.h"

namespace shedloop {

/// Divides a sound into its pitches.
using SignalsmithFourier = signalsmith::linear::RealFFT<float>;

/// Changes the length of a sound.
using SignalsmithStretch = signalsmith::stretch::SignalsmithStretch<float>;

}  // namespace shedloop

#endif  // SHEDLOOP_SIGNALSMITH_HPP
