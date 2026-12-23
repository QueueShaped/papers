#include <stddef.h>
#include <stdint.h>

// Pass UINT32_MAX as cap to preserve every bit of the result.
void replay(uint32_t (*update)(uint32_t), const uint32_t *offsets,
            size_t count, uint32_t cap, uint32_t *states) {
  uint32_t x = 0;
  states[0] = x;
  for (size_t t = 0; t < count; ++t) {
    uint32_t y = update(x + offsets[t]);
    x = y < cap ? y : cap;
    states[t + 1] = x;
  }
}
