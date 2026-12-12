# Private edges and the solution-size exponent for bounded-rank Hitting Set

This paper has never been reviewed.

## Methods and contributions

Astraea connected the counting algorithm’s reuse principle to Hitting Set, motivating the restriction argument for smaller intervals.

OpenAI Codex developed the private-edge encoding, restriction proof and
running-time analysis. Codex drafted the paper, formalized selected results in Lean 4
and wrote the companion checks.

[Paper](main.pdf) · [Typst source](main.typ)

The example in Section 4 explains why simply adding all the private
witnesses modulo two can erase a selected element. The proof introduces
linear forms that prescribe the required parity for each selected
element simultaneously. It then accounts for integer costs by assigning
a distinct active slot to each unit of selected cost.

## What Lean checks

[PrivateEdges.lean](lean/PrivateEdges.lean) imports only `Std`.
Its main statements and hypotheses are as follows.

- `PrivateWitness.private_row` obtains a private edge from failure of
  deletion of each selected element.
- `PrivateWitness.recover` proves exact membership recovery for a
  minimal hitting set under two explicit coverage hypotheses on the
  available colors and incidence coefficients.
- `SlotEquations.equations_iff` proves that the endpoint equations
  enforce injection into active slots. Repeated candidate slots are allowed.
- `CopyBudget.budget_sound` derives affordability from those equations
  and a cap on active slots. `CopyBudget.budget_complete` constructs
  suitable activations given an injective placement within budget.

[Reuse.lean](lean/Reuse.lean) checks the step that lets us solve one
local coverage problem and use its answer for many intervals.

- `IntervalReuse.reuse_sums` transfers simultaneous parity prescriptions
  along injections of objects and their incidence indices.
- `IntervalReuse.reuse_slots` transfers two-choice placement to a smaller
  collection of copies. Distinct slots stay distinct.

Both statements assume coverage of the larger family. Each interval
can choose different entries and inputs. Neither statement assumes
that the original hypergraph splits into independent components.

Both files print the logical axioms used by the main results. The
construction of the trial families, gate implementation, external
sparsification and counting results, and full running-time proof are
outside this formalization.

## Finite encoding test

[check.py](check.py) checks all 168 antichains on four elements at
two cost vectors and four budgets. It checks private edges, compatible
color completions, prescribed incidence parities and copy placement,
including the binary counter. Every affordable minimal hitting set
appears, and every decoded answer is feasible. Both runs use small
fixed parameters and exhaustive search in place of the large solver.

Each run requests 672 local matrix lists. The first builds a list for
each pair of incidence counts and reuses it whenever those counts
recur. The second builds one list for the largest pair, then ignores
unused rows. It retains all four entries even when two restrictions
coincide. A trial combines one matrix for each of the two intervals
and tests all four budgets together.

| How lists are shared | Lists built | Reuses | Trials |
| --- | ---: | ---: | ---: |
| Equal incidence counts | 14 | 658 | 1,010 |
| One padded list | 1 | 671 | 5,376 |

This comparison counts local constructions and global trials. A
construction and a trial can take different amounts of time.

## Run from the repository root

```sh
for file in hitting-set/lean/*.lean; do lean -DwarningAsError=true "$file" || exit 1; done
python3 -I hitting-set/check.py
```
