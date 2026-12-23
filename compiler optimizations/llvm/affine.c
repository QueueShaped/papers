#include <stdint.h>

// Each operation on x uses unsigned arithmetic modulo 2^32.
uint32_t indexed(uint32_t x) {
  for (uint32_t i = 0; i < 128; ++i)
    x = 3u * x + 2u * i + 1u;
  return x;
}

uint32_t flat(uint32_t x) {
  for (uint32_t i = 0; i < 128; ++i)
    x = 3u * x + 7u;
  return x;
}

// Stock LLVM can already sum the first 128 odd numbers.
uint32_t sum(uint32_t x) {
  for (uint32_t i = 0; i < 128; ++i)
    x = x + 2u * i + 1u;
  return x;
}
