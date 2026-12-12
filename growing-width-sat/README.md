# Counting CNF models at growing clause width

This paper has never been reviewed.

## Methods and contributions

Astraea proposed solving groups once and reusing their answers to improve the running-time exponent.

OpenAI Codex developed the counting argument and growing-width analysis. Codex drafted
the paper, formalized selected results in Lean 4 and wrote the companion
checks.

[Paper](main.pdf) · [Typst source](main.typ)

For a first reading, take the localization lemma in Section 3 as given
and go directly from Section 2 to Section 4. The key distinction is
between a read that needs the value of an assignment bit at a cut and
a higher Taylor coefficient whose contribution can be restored later.
Section 3 explains why each individual read needs this treatment at
so few cuts.

## What Lean checks

| File | Result | Assumptions and limits |
| --- | --- | --- |
| [Mass.lean](lean/Mass.lean) | `subtract_children` proves the signed indicator identity at one assignment. `transcript` bounds the product of path charges. | Uses the local decreases and a lower mass bound. The entropy and enumeration estimates are in the paper. |
| [Reverse.lean](lean/Reverse.lean) | `injective` recovers the selected row indices from the terminal restriction and masks of fresh positions. | Assumes live steps. It allows arbitrary partial restrictions, including the zero pins used here. |
| [Lift.lean](lean/Lift.lean) | `recoverCount` proves the integer parity expansion, the divisibility of omitted terms and exact modular recovery of the passing count. | Given the check inputs on a list of at most $2^n$ assignments. It leaves the construction and efficient evaluation of those inputs to the paper. |
| [Cuts.lean](lean/Cuts.lean) | `replace_component` permits replacing an entire group by its precomputed sum. `traverse_eq_total` equates recursive traversal with exhaustive summation at every depth. | Replacement requires agreement for each remaining setting and an exterior that ignores private bits. Traversal assumes locality and the stated algebraic laws. |

Each file prints dependencies on logical axioms for the indicated
results. The geometry, sparse check selection, interpolation and full
time and space analysis still require review.

## Small reconstruction example

[check.py](check.py) compares both rank substitutions and Hermite recovery
with direct enumeration on eight assignments. The lifted sum is 36,
giving four models modulo 16. Intentionally dropping higher-order
reads across a cut changes the reconstruction. The example supplies
the matrices, keeps coefficient tables and enumerates assignments.

## Run from the repository root

```sh
for file in growing-width-sat/lean/*.lean; do lean -DwarningAsError=true "$file" || exit 1; done
python3 -I growing-width-sat/check.py
```
