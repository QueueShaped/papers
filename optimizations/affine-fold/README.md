# From Collatz parity words to affine loop optimization in LLVM

**[Read the paper](paper.md)** · [Essay](essay.md) · [PDF](main.pdf) · [Typst source](main.typ) · [Lean proof](Modular.lean) · [LLVM pass](llvm/AffineFold.cpp)

Working draft · 23 December 2026 · Awaiting independent review

Give a C++ library generator a seed, discard a thousand draws and
return the next one. Can a compiler skip the loop before it knows the seed?

For [this 32-bit engine](llvm/skip.cpp), stock Clang 22.1.8 with
libstdc++ 15 kept the loop. With AffineFold, the AArch64 code loads
two constants and evaluates the following expression with one multiply-add.

```cpp
return 3587844397u * seed + 3907123911u;
```

The pass recognizes the inlined arithmetic. It has no test for the
library name. Computing generator jumps by binary powering is
[classical](https://mcnp.lanl.gov/pdf_files/Proceedings_1994_TotANS_Brown_202--203.pdf#page=4).

## What connects the two proofs?

A path following a prescribed sequence of Collatz parities satisfies
an affine relation between its first and last values. The Lean lemma
[`Block.chain`](Block.lean) eliminates the intermediate value between
two such relations. The same declaration appears in the proof for
composing [indexed loop updates](Loop.lean). If the first block runs
for `n` steps, the second block starts at index `i + n`.

[`Modular.summary_exact`](Modular.lean) proves that the resulting
formula agrees with iteration for every defined bit vector, word
width, starting index and iteration count. The Collatz identity
assumes a given parity word and makes no convergence claim.

AffineFold is an experimental LLVM 22 plugin. It needs a constant
iteration count and a single-block loop with no side effects and
only its final value visible outside it. The C++ matcher, LLVM
semantics and the compiler transformation are outside the Lean proof.

## Measurements

Each entry is a median in microseconds for **8,000 dependent calls** on
one ARM Neoverse N1 core at `-O3 -fPIC`, excluding compilation, process
startup and file I/O. We checked every state against independent
iteration. Each ratio divides the unrounded medians.

| Function | Updates per call | Stock | With AffineFold | Ratio |
|---|---:|---:|---:|---:|
| [Discard 1,000 draws and draw once](llvm/skip.cpp) | 1,001 | 6,509.75 | 19.66 | 331.12× |
| [`3*x + 2*i + 1`](llvm/affine.c) | 128 | 865.47 | 19.59 | 44.19× |
| `3*x + 7` | 128 | 846.08 | 19.45 | 43.50× |
| `x + 2*i + 1` | 128 | 16.10 | 16.10 | 1.00× |

Stock Clang already reduces the last loop to adding 16,384. The
first row depends on the library implementation and on observing
only the final draw. See the [paired trials](llvm/affine.csv) and
[emitted instructions](llvm/affine-assembly.json).

A separate [six-build comparison](llvm/flags.json) found identical
machine code across `-O3`, `-Ofast` and `-O3 -ffast-math` for each
function, both with and without the pass. Clang
[deprecated `-Ofast` in version 19](https://releases.llvm.org/22.1.0/tools/clang/docs/CommandGuide/clang.html#code-generation-options).

## Reproduce

Run these commands from this directory. The Lean 4.19.0 project
needs no extra packages. The [audit](Audit.lean) checks the axioms
and prints both paths to `Block.chain`.

```sh
lake build
lake env lean -DwarningAsError=true Audit.lean
```

On Linux, use matching LLVM 22 development tools, a C++17 standard
library and Python 3. Choose an available core in place of 6.

```sh
export PATH="$(llvm-config --bindir):$PATH"
sh llvm/build.sh
python3 llvm/check_affine.py
python3 llvm/measure_affine.py --cpu 6
python3 llvm/compare_flags.py --cpu 6
```

New trials go to `llvm/build/`. The [driver](llvm/driver.c) is
compiled separately and calls the selected function through a
pointer. Load the plugin with Clang's
`-fpass-plugin=./llvm/build/AffineFold.so` or use the loop pass
`affine-fold` in `opt`. The paper uses Typst 0.15.1 and its bundled
fonts. Run `typst compile main.typ main.pdf` to rebuild it.

**AI disclosure.** Astraea directed the investigation. OpenAI Codex
drafted the paper, formalized the proofs and wrote and tested the pass.
