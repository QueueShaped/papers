# The width of exact observation selection

This paper has never been reviewed.

## Methods and contributions

Astraea identified the need for a compact summary that preserves distinctions across all possible executions.

OpenAI Codex formulated the ordered width question and
developed the bounds and constructions. Codex drafted the paper,
formalized selected results in Lean 4 and wrote the companion checks.

[Paper](main.pdf) · [Typst source](main.typ) · [Lean](lean/Width.lean) · [Finite checks](check.py)

The input reads possible worlds. The output reads decisions about which
coordinates to observe. It accepts exactly when agreement on those
observations forces agreement on all target coordinates. The output reads
decisions in the same order as the corresponding input coordinates.

For input width $r\ge 2$, put $M=\binom r2$. At any fixed cut count the
different Boolean functions of the remaining purchases, including
constant functions. Maximize over cuts and inputs of width at most $r$.

| Targets and input | Lower bound | Upper bound |
| --- | ---: | ---: |
| One final bit, either input model | $2^M$ | $2^M$ |
| Interleaved, nondeterministic | $3^M+1$ | $3^M+1$ |
| Interleaved, partial deterministic | $2\cdot3^{M-1}+1$ | $3^M+1$ |
| Same deterministic case, even $r\ge6$ | $2\cdot3^{M-1}+1$ | $3^M$ |

The extra state records permanent failure. Section 6 shows why a
deterministic input cannot realize every clean table at one cut for
even $r\ge6$. The exact deterministic maximum with interleaved
targets remains open. A separate construction has only quadratically
many possible words and matches both leading exponents.

The bounds concern ordered representations of the answers for every
menu. They give no matching time lower bound for a single optimum.
Other orders and the relationship to prior state-complexity bounds
remain to be studied.

## What is checked

[Width.lean](lean/Width.lean) uses Lean 4.19 and Std. It models matching
prefix and suffix pairs by a common key and a Boolean disagreement flag.
It proves that the three-status summary preserves existence of a conflict
when witnesses on the two sides can be joined freely at each key. It
also proves injectivity and finite state bounds conditional on independent
coordinates and distinguishing tests. The last two lemmas include a
separate rejecting state. The automata, realization of the tests,
layer sizes and matching obstruction are written proofs.

[check.py](check.py) enumerates small languages and compares the pair
recurrence against the accepted words. In the [recorded output](results.txt),
a signature is the vector of answers to the separating suffixes. The last
column counts menus checked exhaustively. Zero means only the coded tests
ran. The 14 examples cover 10,198 coded tests and 761,344 exhaustive
menu checks, with possible overlap.

- `sparse` uses short lists of worlds.
- `exact` uses exactly the requested input width. Its general variant
  tests the deterministic construction before adding the initial marker.
- `interleaved` includes the marker. At widths two and three the checker
  also compares complete truth tables of the remaining functions at the
  chosen cut. It finds 4 and 28 distinct functions for the nondeterministic
  examples and 3 and 19 for the deterministic examples. These counts
  describe the examples. The deterministic upper bound needs a proof
  that applies to all machines.

## Reproduce from the repository root

Use Lean 4.19 and Python 3.10 or later with assertions enabled.

```sh
lean -DwarningAsError=true observation-width/lean/Width.lean
python3 -IB observation-width/check.py | diff -u observation-width/results.txt -
```
