/// @file
/// Includes the library Signalsmith Stretch.
#ifndef SHEDLIGHT_SIGNALSMITH_HPP
#define SHEDLIGHT_SIGNALSMITH_HPP

// The library is not ours to change, so the compiler treats it like a part of the system
// and keeps its warnings about it to itself.
#pragma GCC system_header

#include "../../third_party/signalsmith-stretch/signalsmith-stretch.h"

namespace shedlight {

/// Divides a sound into its pitches.
using SignalsmithFourier = signalsmith::linear::RealFFT<float>;

/// Changes the length of a sound.
using SignalsmithStretch = signalsmith::stretch::SignalsmithStretch<float>;

}  // namespace shedlight

#endif  // SHEDLIGHT_SIGNALSMITH_HPP
