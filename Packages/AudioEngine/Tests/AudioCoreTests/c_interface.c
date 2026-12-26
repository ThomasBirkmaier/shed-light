/// @file
/// Uses the interface from C, because a C compiler has to accept the header as well.
#include "c_interface.h"

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "AudioCore.h"

enum { block_size = 64 };

bool plays_silence_from_c(void) {
  sl_engine* engine = NULL;
  if (sl_engine_create(48000.0, &engine) != SL_STATUS_OK) {
    return false;
  }
  float left[block_size] = {1.0F};
  float right[block_size] = {1.0F};
  sl_engine_render(engine, left, right, block_size, 7);
  const uint64_t host_time = sl_engine_clock(engine).host_time;
  sl_engine_destroy(engine);
  return (host_time == 7 && left[0] >= 0.0F && left[0] <= 0.0F && right[0] >= 0.0F &&
          right[0] <= 0.0F) != 0;
}
