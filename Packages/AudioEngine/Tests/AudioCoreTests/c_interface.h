/// @file
/// A test written in C.
#ifndef SHEDLIGHT_C_INTERFACE_H
#define SHEDLIGHT_C_INTERFACE_H

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Plays a block of an engine without a song; whether it was silent.
bool plays_silence_from_c(void);  // NOLINT(modernize-use-trailing-return-type): C has none.

#ifdef __cplusplus
}
#endif

#endif
