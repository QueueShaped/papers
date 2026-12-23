#let title = "From Collatz parity words to affine loop optimization in LLVM"
#let ink = rgb("#152f48")
#let sea = rgb("#006d68")
#let gray = rgb("#476070")
#let linecolor = rgb("#bcd0d3")
#let pale = rgb("#f1f7f6")
#set document(title: title, date: none, keywords: ("Lean", "loop optimization", "LLVM", "Collatz", "formal verification"))
#set text(font: "Libertinus Serif", lang: "en", fill: rgb("#182932"), size: 12pt)
#set par(justify: true, leading: .72em, spacing: 1em)
#let tag(txt, color: sea) = text(size: 9.5pt, fill: color, weight: "bold", tracking: 1.15pt, txt)
#set page(paper: "a4", margin: (x: 25mm, top: 24mm, bottom: 23mm),
  header: context if counter(page).get().first() > 1 {
    set text(size: 9.5pt, fill: gray)
    [#title #h(1fr) Research note]
    line(length: 100%, stroke: .45pt + linecolor)
  },
  footer: context {
    line(length: 100%, stroke: .45pt + linecolor)
    set text(size: 9.5pt, fill: gray)
    [Working draft #h(1fr) #counter(page).display("1")]
  })
#show heading.where(level: 1): set text(size: 19pt, fill: ink)
#show heading.where(level: 2): set text(size: 14.5pt, fill: ink)
#show heading: set block(above: 1.3em, below: .67em)
#show link: set text(fill: sea)
#show raw: set text(size: .85em)
#let banner(body) = block(width: 100%, fill: pale, stroke: (left: 2pt + sea),
  inset: (x: 13pt, y: 10pt), above: 10pt, below: 12pt, breakable: false, body)
#let tab(widths, aligns, head, ..items) = {
  set text(size: 11pt, number-type: "lining", number-width: "tabular")
  set par(justify: false)
  table(columns: widths, stroke: none, inset: (x: 6pt, y: 5.3pt),
       align: (col, row) => aligns.at(col) + horizon,
       table.hline(stroke: 0.75pt + ink),
       table.header(..head.map(c => text(weight: "bold", fill: ink, c))),
       table.hline(stroke: .5pt + linecolor), ..items.pos(),
       table.hline(stroke: .65pt + ink))
}
#let small(body) = block(above: 6pt, below: 10pt)[
  #set text(size: 10.5pt, fill: gray)
  #set par(justify: false, leading: .48em)
  #body
]
#let cite(n) = link(label("b" + str(n)))[\[#n\]]
#let refline(n, url, title, source) = block(above: 0.45em, below: 0.4em)[
  #set text(size: 10.7pt)
  #set par(justify: false, leading: .48em)
  #grid(columns: (19pt, 1fr), [#text(weight: "bold", fill: sea, str(n))],
    [#link(url)[#title] #source])
  #label("b" + str(n))
]

#let instructions(pair, pass) = {
  let snippet(s) = raw(s.split("\n").slice(1).join("\n"), block: true)
  banner(grid(columns: (1fr, 1fr), gutter: 15pt,
    [*Stock Clang* #snippet(pair.stock)], [*With #pass* #snippet(pair.plugin)]))
}
#let code = json("llvm/affine-assembly.json")

#tag[FORMAL METHODS   /   RESEARCH NOTE]
#block(above: 12pt, below: 14pt)[
  #set par(justify: false, leading: .34em)
  #text(size: 26.5pt, weight: "bold", fill: ink)[From Collatz parity words \
  to affine loop optimization in LLVM]
]

#banner[
  *Abstract.* We reuse one Lean lemma from a proof about Collatz
  paths to prove a formula for the final value of an indexed affine
  loop. The formula holds for every starting value and every word
  width, even when intermediate values wrap. An experimental LLVM
  pass uses it to replace fixed-count loops with a multiply and an
  add. Against stock Clang on one ARM64 core, a chain of 8,000
  calls ran 44× faster for an indexed loop and 331× faster for a
  C++ library example. These timings exclude compilation, startup and I/O.
  Lean checks the arithmetic. We test the compiler transformation.
]

= 1. Skipping a thousand draws

The following C++17 function initializes a generator, discards a
thousand values and returns the next one. Can the compiler compute
that value directly when the seed will only be known at run time?

```cpp
std::uint32_t skip(std::uint32_t seed) {
  std::linear_congruential_engine<std::uint32_t,
      1664525u, 1013904223u, 0u> g(seed);
  g.discard(1000);
  return g();
}
```

Here one step maps $x$ to $1664525x+1013904223$ modulo $2^32$.
Composing two steps gives another multiply and add. Repeated
composition gives the entire function of the seed $s$,
$ x_1001 equiv 3587844397 s + 3907123911 quad (mod 2^32). $

#instructions(code.skip, "AffineFold")
#small[*Figure 1.* AArch64 assembly from Clang 22.1.8 at `-O3` with libstdc++ 15.
On the left, `b.lo` repeats the discarded draws. On the right, four
instructions set up two constants and `madd` computes the return value.]

Computing a generator jump this way is classical #cite(1).
Our pass, `AffineFold`, recognizes the arithmetic after inlining
without looking for the library name. It combines the discarded steps.
Clang then folds in the final draw.

#pagebreak()
= 2. One lemma, two uses

Consider two relations $D y=A x+C$ and $E z=U y+V$ over the integers.
Multiply the second by $D$ and substitute for $D y$. This eliminates
the intermediate value $y$ without dividing by either coefficient.
Lean’s `Block.chain` proves the resulting identity.
#banner[$ (E D) z = (U A) x + (U C + D V). $]

== A given sequence of Collatz steps

The shortcut Collatz map sends an even $x$ to $x/2$ and an odd $x$
to $(3x+1)/2$. Record the parity of the input at each step. For a
word $p$ of $m$ parities with $q$ odd entries, any path from $x$ to
$y$ following that word satisfies the classical identity #cite(2)
$ 2^m y = 3^q x + C(p). $

Each step has $E=2$ and either $(U,V)=(1,0)$ or $(3,1)$.
Appending an even step preserves $C$. Appending an odd step after
$m$ steps replaces $C$ by $3C+2^m$. Starting at $C=0$ gives, for example,

#tab((1.3fr, 1.3fr, .9fr), (left, left, right),
  ([Parities so far], [Relation to the input], [Value at $x=9$]),
  [Odd], [$2 y_1=3x+1$], [14],
  [Odd, even], [$4 y_2=3x+1$], [7],
  [Odd, even, odd], [$8 y_3=9x+7$], [11])

The proof `Block.Collatz.affine` assumes the word is followed.
It gives no way to predict an arbitrary path or prove convergence.

== An indexed loop

An indexed affine loop applies the same function of the accumulator
and index at every step. The index advances by one. Suppose we have
coefficients for two blocks. The first takes $n$ steps starting at
index $i$. The second starts at $i+n$. Their outputs are
$ y = a x + b i + c, quad z = u y + v(i+n) + r. $
Set $D=E=1$ in `Block.chain`. Collecting the coefficients of $x$,
of $i$ and the constant term gives another affine block with coefficients
#banner[$ (u a, quad u b+v, quad u c+v n+r). $]

The term $v n$ accounts for the shift of the index. For example,
two updates of $3x+2i+1$ yield $9x+8i+6$. Treating the second
index as $i$ would give a constant term of 4 instead of 6.

To combine $k$ identical steps, take the three coefficients for
$floor(k/2)$ steps, compose that block with itself and append one
step if $k$ is odd. Start with the identity $(1,0,0)$ for zero steps.
This uses $O(log(k+1))$ compositions. At starting index zero,
only the first and third coefficients enter the final expression.

#pagebreak()
= 3. From integers to machine words

Suppose arithmetic wraps modulo $2^w$. Can we reduce each coefficient
as we go, even when the index wraps? Reduction preserves addition and
multiplication. These are the only operations in the composition law,
including its index correction. We use this fact twice in Lean.

- Induction on the binary powering steps proves that reducing at every
  composition gives the same coefficients as reducing the exact integer
  power (`Modular.power_reduce`).
- Induction on the number of loop iterations proves that the wrapping
  loop agrees with the exact loop reduced at the end. The integer theorem
  `power_exact` identifies its result with the powered expression.

Together these give `Modular.summary_exact` for every width, count,
starting index and accumulator. The proof audit records the following
dependencies, with the namespace `AffineLoops` omitted.

#banner[
  `Block.Collatz.affine` $arrow.r$ `Block.chain` \
  `Modular.summary_exact` $arrow.r$ `Modular.slots_exact` $arrow.r$ `power_exact` \
  #h(1.5em) $arrow.r$ `join_exact` $arrow.r$ `Block.chain`
]

== Recognizing the loop in LLVM

The pass requires a single basic block, no side effects and just
the final accumulator visible outside the loop. It collects coefficients
from additions, subtractions, constant multiplications and constant
left shifts. For an index with constant start and stride it substitutes
an affine function of the iteration number.

LLVM’s ScalarEvolution analysis must give a constant backedge count.
A loop that is entered runs once more than it branches back. The
pass keeps that count exact while computing coefficients at the
accumulator width (up to 256 bits). It replaces the final value
so LLVM can delete the loop.

For $x_(i+1)=3x_i+2i+1$ starting at $i=0$, seven doublings give
$ x_128 equiv 2324068865 x_0 + 2324068736 quad (mod 2^32). $
As an independent check, $x_i+i+1$ triples at each step, giving
$3^128 (x_0+1)-129$ modulo $2^32$.

#instructions(code.indexed, "AffineFold")
#small[*Figure 2.* The 128-step indexed loop. The optimized code loads the
additive constant and adds 129 to obtain the multiplier.]

#pagebreak()
= 4. Measurements and scope

Starting at zero, a C driver makes 8,000 dependent calls, adding a
pseudorandom 32-bit offset to the previous result before each call
(seed 3109). All 8,001 values written to memory matched independent
stepwise iteration modulo $2^32$ in Python.

#let fmt(x, digits: 2) = {
  let n = str(int(calc.round(x * calc.pow(10, digits))))
  while n.len() <= digits { n = "0" + n }
  n.slice(0, -digits) + "." + n.slice(-digits)
}
#let times(group, col) = {
  let us(build) = {
    let a = group.filter(r => r.at(col) == build).map(r => int(r.at(col+1))).sorted()
    assert(a.len() == 60)
    (a.at(29) + a.at(30)) / 2000
  }
  let (p, q) = ("stock", "plugin").map(us)
  (fmt(p), fmt(q), fmt(p/q)+"×")
}
#let affine = csv("llvm/affine.csv").slice(1)
#let affine-row(name, expr) = {
  let g = affine.filter(r => r.at(0) == name)
  (expr, g.first().at(4), ..times(g, 7))
}
#tab((1.85fr, .5fr, 1fr, 1.15fr, .8fr), (left,right,right,right,right),
  ([Update], [$k$], [Stock (µs)], [With pass (µs)], [Ratio]),
  ..affine-row("indexed", [$3x+2i+1$]),
  ..affine-row("flat", [$3x+7$]),
  ..affine-row("skip", [Discard + draw]),
  ..affine-row("sum", [$x+2i+1$]))

#small[*Table 1.* Median microseconds per 8,000 calls. The column $k$ counts
updates per call. Ratios divide the unrounded medians.]

Both builds reduce the last loop to adding $128^2$. The largest gain
depends on the library implementation and on the caller needing
none of the 1,000 discarded draws.

*Protocol.* Clang 22.1.8 `-O3 -fPIC`, libstdc++ 15, one Linux
Neoverse N1 core. After four warmups per build, 60 paired trials
alternated build order. Each trial timed one Python `ctypes` call to
the same driver, changing only the function pointer. Compilation,
startup, file I/O and result checks were outside the timer.

*Compiler flags.* On the same host, `-O3`, `-Ofast` and #box[`-O3 -ffast-math`]
produced byte-identical machine code for each of the four functions.
We compared flags separately in the stock and plugin builds.
See `llvm/flags.json` or run #box[`python3 llvm/compare_flags.py --cpu 6`].

== Verification boundary and prior work

Lean proves equality on defined bit vectors. The C++ pass freezes
the starting value and emits arithmetic without overflow flags.
LLVM’s `poison` and `undef`, trip-count analysis and correctness of
the IR rewrite are outside the proof. In regression tests the pass
folded 262 loops and left 11 negative cases unchanged. All 1,284
checked native results matched.

Brown #cite(1) describes binary powering for generator jumps.
Blelloch #cite(3) composes recurrences for parallel scans.
Kincaid et al. #cite(4) derive closed forms for numerical loops and
Bhat et al. #cite(5) verify compiler rewrites in Lean.

#banner[
  #set par(justify: false)
  *Full bundle.* In Lean 4.19.0 run `lake build` and #box[`lake env lean Audit.lean`].
  For LLVM 22 run #box[`sh llvm/build.sh`], #box[`python3 llvm/check_affine.py`]
  and #box[`python3 llvm/measure_affine.py --cpu 6`], choosing an available core.
]

== References

#refline(1, "https://mcnp.lanl.gov/pdf_files/Proceedings_1994_TotANS_Brown_202--203.pdf#page=4",
  [Random Number Generation with Arbitrary Strides.], [F. B. Brown, _Trans. Am. Nucl. Soc._ 71, 202–203, 1994.])
#refline(2, "https://www.math.ch/norbert.hungerbuehler/publications/Optimal_bounds_for_the_length_of_rational_Collatz_cycles.pdf",
  [Optimal bounds for the length of rational Collatz cycles.],
  [Halbeisen & Hungerbühler, _Acta Arithmetica_ 78, §2, 1997.])
#refline(3, "https://www.cs.cmu.edu/afs/cs/academic/class/15451-s14/www/LectureNotes/PrefixSumBlelloch.pdf",
  [Prefix Sums and Their Applications.], [Blelloch, _Synthesis of Parallel Algorithms_, §1.4, 1993.])
#refline(4, "https://doi.org/10.1145/3290368",
  [Closed Forms for Numerical Loops.], [Kincaid, Breck, Cyphert & Reps, POPL 2019.])
#refline(5, "https://doi.org/10.4230/LIPIcs.ITP.2024.9",
  [Verifying Peephole Rewriting in SSA Compiler IRs.], [Bhat, Keizer, Hughes, Goens & Grosser, ITP 2024.])
