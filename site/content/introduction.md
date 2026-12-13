# What must a summary remember?

A useful summary is not merely shorter than the thing it describes. It keeps the distinctions that somebody will need later. A queue's occupancy bit, a table of unresolved possibilities, and a profile of experimental probabilities can all be summaries. What makes them sufficient is not their size but the questions they must still answer.

That question connects these five mathematical drafts and a queue essay. Their settings differ; their recurring challenge is to replace a complicated component without changing what the surrounding computation can learn.

**These are unreviewed working drafts, dated 7–12 December 2026.** Astraea shaped the research direction. OpenAI Codex developed the mathematical arguments, wrote the papers and companion programs, and produced the Lean formalizations. The claims below describe this collection, not independently verified resolutions of open problems.

## 1. The caller decides what counts

[A queue is queue-shaped](../generative-abstraction/) begins with a one-slot queue. With only `put` and `take` available, two states suffice: empty and full. An implementation can have many private states, provided every transition gives the promised reply and lands in the right occupancy class.

Fix four private states in each class. Eight states and two operations leave sixteen transition destinations to choose, each with four permitted choices:

$$
4^{16}=4{,}294{,}967{,}296.
$$

These are labelled transition tables, not four billion fundamentally different behaviours. Ordinary calls cannot distinguish them.

Now add `restart`. A refused write may have changed hidden durability information while leaving occupancy untouched. One queue recovers its job; another loses it. The old summary was sufficient for the old interface, not the enlarged one.

The essay expresses interchangeability through a surrounding system $E$ and an allowed question $q$:

$$
q(E[S])=q(E[T]).
$$

The quantifiers matter: which environments and which questions? This perspective connects to [De Nicola and Hennessy's testing equivalences](https://www.cmi.ac.in/~madhavan/courses/concurrency2019/literature/denicola-hennessy-tcs84.pdf#page=8). It also suggests a debugging habit: a refused operation is not necessarily an irrelevant operation.

## 2. Solve once, but preserve the interface

In [Counting CNF models at growing clause width](../growing-width-sat/), the reusable object is a sum over a group of assignments. Once shared variables and interpolation data are fixed, that sum can serve every assignment inside the other group. Private assignment bits disappear behind an interface; information needed across the cut must remain.

This is more delicate than dropping inconvenient dependencies. Some reads need actual assignment-bit values, while higher Taylor coefficients can have their contributions restored later. Polynomial space also permits recomputation: reuse does not mean keeping every answer forever.

The draft proposes exact counting in $2^{o(n)}|I|^{O(1)}$ time when

$$
k=o\!\left(\frac{\log n}{(\log\log n)(\log\log\log n)}\right),
$$

where $n$ counts variables, $k$ bounds clause width, and $|I|$ is explicit input length. This would cover the range asked about by [Koana, Kumabe and Nederlof](https://arxiv.org/pdf/2612.05927v2#page=2). It does not settle unrestricted width.

[The Hitting Set draft](../hitting-set/) reuses local coverage constructions instead. A private edge intersects an inclusion-minimal solution in exactly one selected element, providing a witness for that element. Suitable parity prescriptions encode membership; distinct active slots enforce the budget.

A construction covering a large interval can be restricted and relabelled for smaller intervals. But shared lists do not make the intervals independent: original edges and the total budget still couple their choices. The finite example even produces more global trials with one shared list. Reuse saves local construction work, not automatically every downstream cost.

The proposed exponent removes one $\log\log k$ factor from the comparison with [Kundu et al.](https://arxiv.org/pdf/2612.03668v1#page=80), using external sparsification and counting results. Here $k$ is a solution budget, not clause width.

## 3. Some summaries must be large

[The observation-selection draft](../observation-width/) asks which readings suffice to determine a target in every possible world. After making some purchase decisions, what must we retain to judge every remaining shopping list?

At a cut through a layered representation, retain which state pairs can still have identical purchased readings, and whether a matching pair already disagrees on a target. Different past purchases are equivalent only if every remaining purchase pattern gets the same answer.

For input width $r$, write $M=\binom r2$. The draft gives an exact worst-case count of $2^M$ residual Boolean functions for one final target bit. With interleaved targets and nondeterministic input, it becomes $3^M+1$: three statuses per pair, plus permanent failure.

These bounds describe an ordered representation of *all* answers. They are not time lower bounds for finding one cheapest successful purchase set. The exact deterministic maximum with interleaved targets remains open. Asking for a reusable answer to every continuation is a stronger demand than asking for one optimum.

## 4. Can reusable parts be canonical?

[The abstract-storage draft](../abstract-storage/) changes the question from summarizing a component to decomposing it. A read partitions the possible stored states; its answer identifies a block. Device equivalence means simulation in both directions under the specified state and read maps.

If a device has two decompositions into indecomposable nontrivial factors, must those factors match? [König, Maurer and Tessaro](https://crypto.ethz.ch/publications/files/KoMaTe09.pdf#page=12) raised the issue beyond binary reads.

The draft establishes uniqueness in its finite partition model, up to permutation and device equivalence. It constructs a common refinement of two decompositions and derives cancellation. Repeated factors and disconnected devices are allowed, but state sets and read families must be finite and nonempty. This is a structural result, not an efficient factorization algorithm, and it does not cover adaptive access or cryptographic security.

## 5. Remembering winners can forget the future

[The balanced-agreement draft](../balanced-agreement/) considers observers of one uniform binary vector, each corrupted by an independent additive-noise draw. Bits within a draw may be correlated. Everyone applies the same balanced Boolean rule: half its inputs produce each answer.

A rule's score is the probability of unanimous decisions. The complete profile lists scores for *every* such rule. For dimension $d\ge3$, the draft gives the sharp observer order

$$
q_*=2\left\lfloor\frac{d+2}{2}\right\rfloor
$$

at which profile equality determines equality at every later order. This concerns exact probabilities, not the sample size needed to estimate them.

Keeping only winners is weaker. For any integer $K\ge4$, the draft constructs two three-bit noise laws with identical three-report distributions and identical best scores and winning rules below $K$, yet disjoint winners from $K$ onward. Their full profiles already separate at four. A long record of successful decisions can conceal information relevant to the next one.

## 6. A proof also has an interface

The formal evidence has boundaries too. Lean checks selected steps in the first three drafts, the storage theorem under its model's assumptions, and all three main agreement results. The queue companion checks its construction, converse and failure scenarios. These are different scopes, not one blanket certification.

Independent review must still examine model choices, correspondence between prose and code, external dependencies and novelty. The invitation running through this collection is therefore both mathematical and practical: before discarding detail, name the future questions. A summary earns its usefulness by answering them.
