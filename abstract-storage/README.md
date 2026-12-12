# Unique factorization of finite abstract storage devices

[Paper](main.pdf) · [Typst source](main.typ) · [Theorem statements](formal/Storage/Statement.lean) · [Axiom audit](formal/Storage.lean)

**Working draft, 10 December 2026. No independent review.**

## Methods and contributions

Astraea proposed using the decomposition of systems into reusable parts to identify related open problems in mathematics.

OpenAI Codex identified the factorization question, developed the mathematics, wrote the paper and formalized the main results
in Lean 4. The proof uses classical choice and gives no efficient
factorization algorithm. No claim of priority is made.

## Which question?

[König, Maurer and Tessaro, SOFSEM 2009, §5](https://crypto.ethz.ch/publications/files/KoMaTe09.pdf#page=12)
proved uniqueness among factorizations into binary devices. Could another
list of prime factors give an equivalent device if the reads are allowed to
return more than two answers?

The formal result rules this out for **finite nonempty state sets and
finite nonempty read families**. The factors need not be binary or
connected. A read is an equivalence relation on states. A reduction
chooses a state map and a read map. Agreement in the target after both
maps must imply agreement in the source. Equivalence means reducibility
both ways. The product allows all pairs of reads, chosen simultaneously.

The unit is the class of devices whose reads are all constant. A prime
must be a nonunit and every splitting must have a unit factor. This
convention prevents insertion of arbitrarily many trivial factors.

## What to inspect

* [Base](formal/Storage/Base.lean) defines the model and the direction
  of reduction. [Reduction](formal/Storage/Reduction.lean) proves that a
  representative of minimum combined state and read count is reduced,
  and that equivalent reduced representatives are isomorphic.
* [AsdAlignment](formal/AsdAlignment.lean) aligns read names by factoring
  the poset of nonempty agreement profiles. [Kernels](formal/Storage/Kernels.lean),
  [Cells](formal/Storage/Cells.lean), [Grid](formal/Storage/Grid.lean) and
  [Local](formal/Storage/Local.lean) split the connected components.
* [Labels](formal/Storage/Labels.lean) counts component types with the
  global read names held fixed. [AsdCounts](formal/AsdCounts.lean) splits
  the multiplicities over the natural numbers. [Assembly](formal/Storage/Assembly.lean)
  and [Refine](formal/Storage/Refine.lean) build the four actual devices
  witnessing `ASD.Device.common_refinement`.
* [AsdUnique](formal/AsdUnique.lean) proves prime matching in a commutative
  monoid with size and common refinement. [Factorization](formal/Storage/Factorization.lean)
  constructs those laws for the quotient of all devices by mutual reduction,
  and proves `ASD.cancellation`.
* [Statement](formal/Storage/Statement.lean) proves
  `ASD.Device.unique_prime_factors` directly for device lists and
  `ASD.Device.binary_vs_arbitrary` for the binary special case. Mapping
  each list to equivalence classes before testing permutation preserves
  repeated factors. [Examples](formal/Storage/Examples.lean) checks
  perfect devices of sizes 2, 4 and 60.

The formalization covers the partition model. Priority, the interpretation
of the original question and the correspondence of the exposition with
the code still merit independent review. The result does not cover
arbitrary directed relations, adaptive access, or cryptographic security.

## Reproduce

From this directory, compile the standalone paper with Typst 0.15.0 and
build the proof with [elan](https://lean-lang.org/install/). The formal
project pins Lean 4.19.0 and mathlib. The first build needs network access
for the dependencies. The cache command downloads the subset of prebuilt
dependencies used here. It is optional.

```sh
typst compile main.typ
cd formal
lake exe cache get Mathlib.SetTheory.Cardinal.Finite Mathlib.Data.Fintype.Quotient \
  Mathlib.Data.Fintype.Sigma Mathlib.Data.Finite.Sigma Mathlib.Data.Finite.Prod \
  Mathlib.Logic.Equiv.Sum Mathlib.Data.Fintype.Pi Mathlib.Data.Fintype.Pigeonhole
lake build
```

The build treats warnings as errors. It prints the statements of the main
theorems and fails if any of the seven audited declarations depends
transitively on axioms outside `propext`, `Quot.sound` and
`Classical.choice`. The paper and the code can be checked separately.
