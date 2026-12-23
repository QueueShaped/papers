#include <cstdint>
#include <random>

// A zero modulus specifies a full-width unsigned generator.
extern "C" std::uint32_t skip(std::uint32_t seed) {
  std::linear_congruential_engine<std::uint32_t, 1664525u, 1013904223u, 0u> g(seed);
  g.discard(1000);
  return g();
}
