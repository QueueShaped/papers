# Optimizations

Each optimization has its own paper, implementation and checks.

## AffineFold

[From Collatz parity words to affine loop optimization in LLVM](affine-fold/paper.md) · 23 December 2026

A C++ library function discards a thousand draws and returns the next
one. The compiler can reduce the entire calculation to one multiply-add
before it knows the seed. The proof of the arithmetic uses the same
Lean lemma as a classical identity for Collatz paths.

[How a compiler skips 1,000 random numbers](affine-fold/essay.md) walks through the shortcut by hand.

[PDF](affine-fold/main.pdf) · [Proofs and checks](affine-fold/README.md) · [LLVM pass](affine-fold/llvm/AffineFold.cpp)
