# What balanced agreement reveals about additive noise

[Read online](paper.md) · [PDF](main.pdf) · [Typst source](main.typ) · [Lean proofs](formal/Balance.lean) · [Finite example](lean/Agreement.lean) · [Exact checks](check.py)

**Working draft, 12 December 2026. No independent review.**

## Methods and contributions

Astraea framed the problem of determining when further observations stop distinguishing systems and when the remaining ambiguity changes a decision. OpenAI Codex developed the mathematical model, constructed the balanced witnesses and optimizer examples, proved the bounds in the draft, wrote the paper and checks, and formalized all three main results and the finite example in Lean 4.

## Three results

A hidden uniform binary vector generates reports by adding independent draws from a single noise law modulo two. The bits within a draw can be correlated. Each observer applies the same balanced binary rule. For each such rule, its score is the probability that everyone agrees. The complete list, indexed by rule, is the **profile**. We study exact probabilities.

1. [Theorem 1 and Lemma 2](main.pdf#page=2) characterize profile equality at any integer order $q\ge2$. Walsh magnitudes must match, and the relative signs must multiply to one on every even zero-sum subset of the nonconstant support of size at most $q$. A single balanced rule witnesses the first violation and continues to distinguish the laws at every larger order.
2. [Theorem 4 and Corollary 5](main.pdf#page=4) give the sharp order $2\lfloor(d+2)/2\rfloor$ for $d\ge3$ and order two in dimensions one and two. Complete profiles identify noise laws up to translation and possible reflection about the uniform distribution.
3. [Theorem 6](main.pdf#page=5) gives a pair of three-bit laws for any prescribed integer $K\ge4$. Their full three-report distributions match. Their best scores and sets of winners coincide below $K$, then the sets of winners are disjoint at every order from $K$ on. Their **full profiles** first separate at four, even for large $K$.

The observer bound concerns the order of the experiment. It does not bound the number of rules queried or the precision needed to estimate probabilities.

## Formal proofs

[Balance.lean](formal/Balance.lean) lists the main statements and checks their dependencies. The build fails if any of them depends on an axiom outside `propext`, `Classical.choice` and `Quot.sound`. This includes dependencies introduced by unfinished proofs.

| Paper | Lean | What the proof checks |
| --- | --- | --- |
| Experiment, §1 | [`score_eq_unanimity`](formal/Balance/Unanimity.lean) | For every positive observer count, the score equals the probability of unanimous decisions, summed over independent noise draws and the shared uniform input. |
| Theorem 1 and Lemma 2 | [`profile_iff`, `balanced_witness`](formal/Balance/Profile.lean) | The criterion holds for every dimension and every integer order at least two. The [product test](formal/Balance/Criterion.lean) compares moments directly. With equal magnitudes, products containing a zero vanish for both laws, and the remaining tests compare signs. |
| Corollary 3 | [`first_difference`](formal/Balance/First.lean), [`lower_profiles`](formal/Balance/Profile.lean) | A single balanced rule distinguishes the laws at the first discrepancy and every larger order. |
| Theorem 4 | [`sharp_order`, `sharp_pair`](formal/Balance/Sharp.lean) | The bound is necessary and sufficient. In every dimension at least three, strictly positive laws attain it. |
| Corollary 5 | [`all_orders_iff`](formal/Balance/Bound.lean) | The residual ambiguity is translation and optional reflection about uniform, subject to nonnegative masses. |
| Theorem 6 | [`prescribed_switch`](formal/Balance/Switch.lean) | For every integer $K\ge4$, the full triple laws agree, the profiles first differ at four, and the winners first separate at $K$ and stay disjoint. |

The formal proofs take several different routes from the paper. For Lemma 2 they modify a parity rule on selected [patterns of signs](formal/Balance/Pulse.lean). For the sharp lower bound they [translate an affine circuit](formal/Balance/Axes.lean) away from zero. For Theorem 6 they [classify eight decisions](formal/Balance/Discrete.lean) without fixing the order or the noise parameter. A [recurrence](formal/Balance/Persistence.lean) controls the sign of the score gap. At a zero of the sum of two consecutive gaps, the earlier gap must be negative and the later one positive. The strict inequalities hold on an open interval, so [the parameter can be rational](formal/Balance/Crossing.lean).

The paper compares profiles from order two onward. For every rule and law, the algebraic formula in Lean gives $A_1=1$ and $A_0=2$. Including those constants in the all-orders equivalence adds no information. Only positive orders have the probability interpretation used here.

## Reproduce

Run `make agreement` from the repository root to build the general proofs. The project pins Lean and mathlib to v4.19.0. The first run needs network access for dependencies. To fetch prebuilt mathlib dependencies before building, run the following from the repository root.

```sh
cd balanced-agreement/formal
lake exe cache get
lake build
```

The paper and the separate finite checks use Typst 0.15.0, Lean 4.19.0 with the standard library, and Python 3.10 or later. Run these commands from the repository root.

```sh
typst compile balanced-agreement/main.typ
lean -DwarningAsError=true balanced-agreement/lean/Agreement.lean
python3 -I balanced-agreement/check.py
```

The [standalone Lean file](lean/Agreement.lean) checks the example with $K=4$ and $(a,c)=(100,101)/500$. It verifies positive integer weights totaling 4000 per law, then checks all 512 ordered triples and enumerates all 70 balanced rules. Each rule is an eight-bit truth table, with bit $y$ giving the decision on report $y$. The two maximizing masks for the positive law are 85 and 170. The negative law has the eight translated majorities. Agreement numerators have denominator $8\cdot4000^q$. The kernel checks the statements by reduction.

The [Python program](check.py) uses integers throughout. It checks all 2,187 three-bit choices of spectral support and relative signs at a fixed common nonzero magnitude with the first spectrum positive. It compares the criterion with direct agreement profiles at orders two through six, up to complement. It also checks both forms of the witness through circuit size 14, the exact four-bit gap, and explicit examples with first optimizer switches from 4 through 64. For each switch it enumerates all balanced rules at orders 2, 3, $K-1$, $K$, $K+1$ and $2K$. These are finite cross-checks of the written proofs.

## Prior work and scope

[Pebody, Theorems 8 and 10](https://arxiv.org/pdf/1607.05675#page=6) gives the underlying Fourier test and family of reconstruction examples. [Domokos, Theorem 2.1](https://arxiv.org/pdf/1602.06597#page=3) treats separation by invariant monomials. The question here is whether the much more restricted probabilities of unanimity for shared balanced rules expose every relevant discrepancy at its first possible order.

[Mossel and O’Donnell](https://arxiv.org/abs/math/0406504) and [Javanmard, Mirrokni and Woodruff](https://arxiv.org/abs/2612.11578) study independent bit errors. The model in this draft allows dependence within a noise draw. Section 7 compares the results and lists the references. No claim of priority is made.
