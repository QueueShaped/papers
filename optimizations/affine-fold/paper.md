# From Collatz parity words to affine loop optimization in LLVM

Working draft · 23 December 2026 · Awaiting independent review

*Abstract.* We reuse one Lean lemma from a proof about Collatz paths to
prove a formula for the final value of an indexed affine loop. The formula
holds for every starting value and every word width, even when intermediate
values wrap. An experimental LLVM pass uses it to replace fixed-count loops
with a multiply and an add. Against stock Clang on one ARM64 core, a chain
of 8,000 calls ran 44× faster for an indexed loop and 331× faster for a C++
library example. These timings exclude compilation, startup and I/O. Lean
checks the arithmetic. We test the compiler transformation.

## 1. Skipping a thousand draws

The following [C++17 function](llvm/skip.cpp) initializes a generator,
discards a thousand values and returns the next one. Can the compiler
compute that value directly when the seed will only be known at run time?

```cpp
std::uint32_t
skip(std::uint32_t seed) {
  std::linear_congruential_engine<
      std::uint32_t, 1664525u,
      1013904223u, 0u> g(seed);
  g.discard(1000);
  return g();
}
```

Here one step multiplies by 1,664,525 and adds 1,013,904,223. Composing
two steps gives another multiply and add. Working modulo $2^{32}$, we
obtain the following function of the seed $s$.

$$
x_{1001} \equiv 3587844397\,s + 3907123911.
$$

**Stock Clang**

```asm
skip:
  mov w8, #62303
  mov w10, #26125
  mov x9, #-1000
  movk w8, #15470, lsl #16
  movk w10, #25, lsl #16
.LBB0_1:
  madd w0, w0, w10, w8
  adds x9, x9, #1
  b.lo .LBB0_1
  madd w0, w0, w10, w8
  ret
```

**With AffineFold**

```asm
skip:
  mov w8, #10541
  mov w9, #64199
  movk w8, #54746, lsl #16
  movk w9, #59617, lsl #16
  madd w0, w0, w8, w9
  ret
```

*Figure 1.* AArch64 assembly from Clang 22.1.8 at `-O3` with libstdc++ 15.
In the stock build, `b.lo` repeats the discarded draws. With the pass,
four instructions set up two constants and `madd` computes the return value.

[Brown][brown] describes the classical method for computing a generator jump.
Our pass, [`AffineFold`](llvm/AffineFold.cpp), recognizes the arithmetic
after inlining without looking for the library name. It combines the
discarded steps. Clang then folds in the final draw.

## 2. One lemma, two uses

Consider two relations $Dy = Ax + C$ and $Ez = Uy + V$ over the integers.
Multiply the second by $D$ and substitute for $Dy$. This eliminates the
intermediate value $y$ without dividing by either coefficient.
Lean’s [`Block.chain`](Block.lean) proves the resulting identity.

$$
(ED)z = (UA)x + (UC + DV).
$$

### A given sequence of Collatz steps

The shortcut Collatz map sends an even $x$ to $x/2$ and an odd $x$ to
$(3x+1)/2$. Record the parity of the input at each step. For a word $p$
of $m$ parities with $q$ odd entries, any path from $x$ to $y$ following
that word satisfies the [classical identity][halbeisen]

$$
2^m y = 3^q x + C(p).
$$

Each step has $E=2$ and either $(U,V)=(1,0)$ or $(3,1)$. Appending an
even step preserves $C$. Appending an odd step after $m$ steps replaces
$C$ by $3C+2^m$. Starting at $C=0$ gives the following example.

| Parities so far | Relation to the input | Value at $x=9$ |
|---|---|---:|
| Odd | $2y_1 = 3x+1$ | 14 |
| Odd, even | $4y_2 = 3x+1$ | 7 |
| Odd, even, odd | $8y_3 = 9x+7$ | 11 |

The proof `Block.Collatz.affine` assumes the word is followed. It gives
no way to predict an arbitrary path or prove convergence.

### An indexed loop

An indexed affine loop applies the same function of the accumulator and
index at every step. The index advances by one. Suppose we have coefficients
for two blocks. The first takes $n$ steps starting at index $i$. The second
starts at $i+n$. Their outputs are

$$
\begin{aligned}
y &= ax + bi + c, \\
z &= uy + v(i+n) + r.
\end{aligned}
$$

Set $D=E=1$ in `Block.chain`. Collecting the coefficients of $x$ and $i$
and the constant term gives another affine block with coefficients

$$
\bigl(ua,\; ub+v,\; uc+vn+r\bigr).
$$

The term $vn$ accounts for the shift of the index. For example, two
updates of $3x+2i+1$ yield $9x+8i+6$. Treating the second index as $i$
would give a constant term of 4 instead of 6.

To combine $k$ identical steps, take the three coefficients for
$\lfloor k/2 \rfloor$ steps, compose that block with itself and append
one step if $k$ is odd. Start with the identity $(1,0,0)$ for zero steps.
This uses $O(\log(k+1))$ compositions. At starting index zero, only the
first and third coefficients enter the final expression.

## 3. From integers to machine words

Suppose arithmetic wraps modulo $2^w$. Can we reduce each coefficient as
we go, even when the index wraps? Reduction preserves addition and
multiplication. These are the only operations in the composition law,
including its index correction. We use this fact twice in Lean.

- Induction on the binary powering steps proves that reducing at every
  composition gives the same coefficients as reducing the exact integer
  power ([`Modular.power_reduce`](Modular.lean)).
- Induction on the number of loop iterations proves that the wrapping
  loop agrees with the exact loop reduced at the end. The integer theorem
  [`power_exact`](Loop.lean) identifies its result with the powered
  expression.

Together these give [`Modular.summary_exact`](Modular.lean) for every
width, count, starting index and accumulator. In the [proof audit](Audit.lean)
each arrow points to a declaration used by the preceding one. We omit the
namespace `AffineLoops`.

- `Block.Collatz.affine` → `Block.chain`
- `Modular.summary_exact` → `Modular.slots_exact` → `power_exact` →
  `join_exact` → `Block.chain`

### Recognizing the loop in LLVM

The pass requires a single basic block, no side effects and just the final
accumulator visible outside the loop. It collects coefficients from
additions, subtractions, constant multiplications and constant left shifts.
For an index with constant start and stride it substitutes an affine
function of the iteration number.

LLVM’s ScalarEvolution analysis must give a constant backedge count.
A loop that is entered runs once more than it branches back. The pass
keeps that count exact while computing coefficients at the accumulator
width (up to 256 bits). It replaces the final value so LLVM can delete
the loop.

For the [indexed update](llvm/affine.c) $x_{i+1} = 3x_i + 2i + 1$
starting at $i=0$, seven doublings give the following result modulo $2^{32}$.

$$
x_{128} \equiv 2324068865\,x_0 + 2324068736.
$$

As an independent check, $x_i + i + 1$ triples at each step, giving
$3^{128}(x_0+1) - 129$ modulo $2^{32}$.

**Stock Clang**

```asm
indexed:
  mov w8, #-1
.LBB0_1:
  add w9, w0, w0, lsl #1
  add w8, w8, #2
  cmp w8, #255
  add w0, w8, w9
  b.ne .LBB0_1
  add w0, w9, w8
  ret
```

**With AffineFold**

```asm
indexed:
  mov w8, #31104
  movk w8, #35462, lsl #16
  add w9, w8, #129
  madd w0, w0, w9, w8
  ret
```

*Figure 2.* The 128-step indexed loop. The optimized code loads the
additive constant and adds 129 to obtain the multiplier.

## 4. Measurements and scope

Starting at zero, a [C driver](llvm/driver.c) makes 8,000 dependent calls,
adding a pseudorandom 32-bit offset to the previous result before each call
(seed 3109). All 8,001 values written to memory matched independent
stepwise iteration modulo $2^{32}$ in Python.

*Table 1.* Median microseconds per 8,000 calls at `-O3`.

| Update | $k$ | Stock | Pass | Gain |
|---|---:|---:|---:|---:|
| $3x+2i+1$ | 128 | 865.47 | 19.59 | 44.19× |
| $3x+7$ | 128 | 846.08 | 19.45 | 43.50× |
| Discard + draw | 1,001 | 6,509.75 | 19.66 | 331.12× |
| $x+2i+1$ | 128 | 16.10 | 16.10 | 1.00× |

The column $k$ counts updates per call. Each gain divides the stock
median by the median with the pass, before rounding.

Stock Clang already reduces the last loop to adding $128^2$. Both builds
emit the same instruction. The largest gain depends on discarding 1,000
values in this library implementation. If each draw must be returned,
the pass cannot eliminate those outputs.

**Protocol.** We used Clang 22.1.8 at `-O3 -fPIC`, libstdc++ 15 and
one Neoverse N1 core on Linux. After four warmups per build, 60 paired
trials alternated build order. Each trial timed one Python `ctypes` call to
the same driver, changing only the function pointer. Compilation, startup,
file I/O and result checks were outside the timer. The [paired trials](llvm/affine.csv)
and [instruction listings](llvm/affine-assembly.json) accompany the paper.

**Compiler flags.** On the same host, `-O3`, `-Ofast` and `-O3 -ffast-math`
produced byte-identical machine code for each of the four functions.
We compared flags separately in the stock and plugin builds. The
[flag comparison](llvm/flags.json) records the function bytes and
timings from this separate experiment.

### Verification boundary and prior work

Lean proves equality on defined bit vectors. The C++ pass freezes the
starting value and emits arithmetic without overflow flags. LLVM’s
`poison` and `undef`, trip-count analysis and correctness of the IR
rewrite are outside the proof. In [regression tests](llvm/check_affine.py)
the pass folded 262 loops and left 11 negative cases unchanged. All 1,284
checked native results matched.

[Brown][brown] describes binary powering for generator jumps.
[Blelloch][blelloch] composes recurrences for parallel scans.
[Kincaid et al.][kincaid] derive closed forms for numerical loops and
[Bhat et al.][bhat] verify compiler rewrites in Lean.

### Reproduce the results

Run the following commands in the paper’s source directory with Lean 4.19.0
and LLVM 22. Choose an available core in place of 6. The [companion guide](README.md)
lists the build requirements and the files each test checks.

```sh
lake build
lake env lean Audit.lean
cd llvm
sh build.sh
python3 check_affine.py
python3 measure_affine.py --cpu 6
python3 compare_flags.py --cpu 6
```

## References

1. F. B. Brown. [Random Number Generation with Arbitrary Strides][brown].
   *Transactions of the American Nuclear Society* 71, 202–203, 1994.
2. Halbeisen and Hungerbühler. [Optimal bounds for the length of rational Collatz cycles][halbeisen].
   *Acta Arithmetica* 78, §2, 1997.
3. Blelloch. [Prefix Sums and Their Applications][blelloch].
   *Synthesis of Parallel Algorithms*, §1.4, 1993.
4. Kincaid, Breck, Cyphert and Reps. [Closed Forms for Numerical Loops][kincaid].
   POPL 2019.
5. Bhat, Keizer, Hughes, Goens and Grosser. [Verifying Peephole Rewriting in SSA Compiler IRs][bhat].
   ITP 2024.

[brown]: https://mcnp.lanl.gov/pdf_files/Proceedings_1994_TotANS_Brown_202--203.pdf#page=4
[halbeisen]: https://www.math.ch/norbert.hungerbuehler/publications/Optimal_bounds_for_the_length_of_rational_Collatz_cycles.pdf
[blelloch]: https://www.cs.cmu.edu/afs/cs/academic/class/15451-s14/www/LectureNotes/PrefixSumBlelloch.pdf
[kincaid]: https://doi.org/10.1145/3290368
[bhat]: https://doi.org/10.4230/LIPIcs.ITP.2024.9
