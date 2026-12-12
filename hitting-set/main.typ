// Compile this file directly with Typst. All fonts ship with the compiler.
#let paper-title = "Private edges and the solution-size exponent for bounded-rank Hitting Set"
#let ink = rgb("#17465c")
#set document(title: paper-title, date: datetime(year: 2026, month: 12, day: 7))
#set page(
  paper: "a4",
  margin: (x: 25mm, top: 24mm, bottom: 24mm),
  numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 9pt, fill: ink)
    [Private edges and bounded-rank Hitting Set #h(1fr) Working draft · 7 December 2026]
    line(length: 100%, stroke: 0.4pt + ink.lighten(55%))
  },
)
#set text(font: "Libertinus Serif", size: 11pt, lang: "en")
#set par(justify: true, leading: 0.65em)
#set heading(numbering: "1.1")
#show heading: set text(fill: ink)
#show link: set text(fill: ink)
#show ref: set text(fill: ink)

#let statements = counter("statement")
#let statement(kind, body) = {
  statements.step()
  block(
    width: 100%, inset: (left: 10pt, right: 6pt, y: 5pt),
    stroke: (left: 1.3pt + ink), breakable: false,
  )[
    #context strong(text(ink, [#kind #statements.display().]))
    #body
  ]
}
#let number(target) = context link(target, str(statements.at(target).first() + 1))
#let eq(target) = [(#ref(target, supplement: none))]

#align(center)[
  #text(9pt, tracking: 1pt, fill: ink)[WORKING DRAFT  /  7 DECEMBER 2026]
  #v(9pt)
  #text(20pt, weight: "bold")[Private edges and the solution-size exponent \ for
bounded-rank Hitting Set]
  #v(5pt)
  #block(width: 100%, breakable: false)[
    #set par(justify: false, leading: 0.4em)
    #set text(size: 10pt, fill: ink)
    *This paper has never been reviewed.* \
    See #link(<methods>)[Methods and contributions] for research and AI credits.
  ]
]

#block(inset: (x: 10pt, y: 3pt))[
  #set text(size: 10pt)
  *Abstract.* For each fixed $d >= 2$, we give a deterministic polynomial-space algorithm
for finding a hitting set of size at most $k$ in an explicit hypergraph of rank at most
$d$. Its bit complexity is $2^(O_d (k log log k \/ sqrt(log k))) | I |^(O(1))$, with an
absolute exponent on the input length. The same bound holds for nonnegative integer costs
when $k$ bounds total cost. This gives the running time asked for by Kundu, Panolan,
Saurabh, Xue and Zehavi for fixed $d >= 3$. We use their positive sparsification theorem
and the sparse polynomial counting lemma in the October 25 revision of OpenAI's SAT
manuscript. The main step represents membership in a minimal hitting set by polynomials on
$O_d (k)$ bits. Each selected element has a private edge. Colors on those edges force every
unselected element to decode to zero. Linear forms over the binary field ensure that even
an element with several private edges can be recovered by a parity.
]

= The parameter and the question

Let $I$ specify a finite universe $U$, an explicit family $cal(E) ⊆ 2^U$, and an integer
budget $k >= 0$. The rank is the maximum edge size, with rank zero for the empty family. A
set $S ⊆ U$ #emph[hits] $cal(E)$ if $S ∩ E != emptyset$ for every $E in cal(E)$. With
costs $c_x in bb(Z)_(>= 0)$, write $"cost" (S) = sum_(x in S) c_x$. Unit costs give the
usual size parameter. We count bits in $| I |$, including binary costs and budget. All
logs are to base two unless written $ln$. Set
$ L = ⌈ log(k + 2) ⌉\, quad g(k) = 1 + frac(k log(2 L), sqrt(L)) . $
Thus $g(k) = Theta(k log log k \/ sqrt(log k))$ as $k → oo$.

#statement("Theorem")[
For every fixed integer $d >= 2$ there is a deterministic algorithm on instances of rank
at most $d$ that returns a hitting set $S$ with $"cost" (S) <= k$, or reports that no such
set exists. It uses $2^(O_d (g(k))) | I |^(O(1))$ bit operations and polynomial space. The
exponent of $| I |$ in the time bound is independent of $d$. The space polynomial may
depend on $d$.
] <th:main>

Under their quantitative SAT assumption, Kundu, Panolan, Saurabh, Xue and
Zehavi~#link(<bib-after>)[\[1, Theorem 6.13\]] obtain the unit-cost search bound with
$(log log k)^2$ in place of $log log k$. In #link(<bib-after>)[\[1, Section 13, p.~78\]]
they ask whether one can remove this factor of $log log k$ for every fixed $d >= 3$.
Theorem~#number(<th:main>) answers the running-time question using a particular algorithm
for counting common zeros of sparse binary polynomials~#link(<bib-eth>)[\[2, Appendix
D\]]. Whether the same improvement follows by treating the decision algorithm in the
quantitative SAT assumption as a black box is a separate question.

*Where the factor goes.* After positive sparsification and pruning, each remaining branch
has at most $k L^(O_d (1))$ candidate elements. Even if we divide these among $O_d (k)$
locations, naming one of $L^(O_d (1))$ candidates at each occupied location can still cost
order $k log L$ bits. Our construction uses the edges themselves to identify selected
elements. Each member of a minimal hitting set is the unique selected element in some
edge. Prescribing colors only on the union of those edges lets us recover all membership
indicators at once.

For each residual family we build several systems of polynomial equations. Each system has
only $O_d (k)$ variables, including those needed to enforce the budget. The membership
indicators are expressions in these variables. For each minimal feasible set of the
residual family, some system encodes it. Every solution of every system gives a feasible
set. These two implications suffice for search, even if encodings overlap.

*What can we solve once?* Each interval faces the same local problem of realizing every allowed prescription using few bits. Its answer is
a short list of matrices. Even intervals with different incident edges can use the same
list. We give the precise restriction argument in @sec:reuse. The global search still
has to choose compatible entries and meet a common budget.

= The two external inputs <sec:inputs>

We state exactly the two algorithmic results used below. In later bounds a polylogarithmic
quantity in $k$ is bounded by $L^(O_d (1))$ for sufficiently large $k$.

*Positive sparsification.* By #link(<bib-after>)[\[1, Theorem 6.1 and Appendix B\]], for a
rank-$d$ upper bound, a cardinality parameter $h >= 1$, and $delta = 2^(- j)$ with integer
$j >= 2$, one can deterministically generate at most $2^(delta h)$ families $cal(H)$ on
the original universe, still of rank at most $d$, such that

+ every hitting set of the input of size at most $h$ hits at least one output family,

+ every hitting set of any output family hits the input, with no size restriction in this
  direction, and

+ every element occurs in at most $T = T_d (delta)$ edges of each output family, where
  $T_d (delta) = O_d (delta^(- (4 d - 4)))$.

The families can overlap in their solutions. In the algorithm one may use the actual
maximum frequency in the current output family as $T$.

We record why the implementation in #link(<bib-after>)[\[1, Appendix B\]] allows an
absolute input polynomial and polynomial space here. Its recursion has depth at most the
initial incidence length $D$ and $O((D + 1) 2^(delta h))$ nodes including pruned calls.
Each node has incidence length at most $D$. Its branching test searches a layer of
equal-size edges for sufficiently many edges with a common nonempty intersection. The
threshold depends on the number of elements per edge outside that intersection (the petal
size). To run the test, enumerate nonempty proper subsets $C$ of individual edges. For
each candidate, scan that layer for all edges containing $C$ and take their common
intersection. If an eligible subfamily has intersection $C$, this scan preserves that
intersection and can only increase the number of edges. Thus one can find the required
layer and petal size with at most $2^d$ scans per edge, including the analogous threshold
tests for pruning. The remaining comparisons, antichain reductions and weight calculations
take an absolute polynomial in the list sizes and arithmetic bit lengths. The thresholds
and weight denominators have $O(d(log(2 d) + j))$ bits in the cited proof. Consequently a
depth-first traversal costs $2^(delta h) 2^(O(d)) "poly" (| I |\, d\, j)$ time for $h <= |
U |$, with a polynomial of absolute degree. One need only retain the current path and
process output families one at a time.

*Contraction.* Use the lemma on counting sparse polynomial systems in
#link(<bib-eth>)[\[2, Section D.3, Lemma D.2\]]. For fixed positive integers $a\, c$ and
$N >= 20$, suppose at most $c N$ polynomials on $N$ declared bits over $bb(F)_2$ are
explicitly listed. Each has degree at most $a$ and at most $⌈ log N ⌉^c$ monomials. There
is a deterministic algorithm for counting their common zeros in
$ N^(O_(a\, c) (1)) 2^(O_(a\, c) (N log log N \/ sqrt(log N))) $
bit operations and $N^(O_(a\, c) (1))$ bits of space. This is the only counting algorithm
we invoke. @sec:checks shows how to satisfy its linear bound on the number of equations.

= Reducing to a small support <sec:reduce>

Call the union of the edges the #emph[support]. Select all zero-cost elements, remember
them for the output and discard the edges they hit. Delete every element costing more than
$k$ from the remaining edges. Ignore elements absent from all remaining edges. These
operations preserve existence since costs are nonnegative. At every stage reject the
current branch if there is an empty edge, and accept an empty family with the selections
already made. After this preprocessing a zero budget cannot pay for a nonempty family.
Write $n_0$ for the remaining support size. If $k > n_0^2$, enumerate the $2^(n_0)$
subsets directly. Since $n_0 < sqrt(k)$ this fits the theorem and avoids ever allocating
space polynomial in an exponentially large binary budget. In the rest of the proof $k <=
n_0^2$.

Put $h = min(k\, n_0)$. Every feasible set in the remaining support has at most $h$
elements. Sparsify with
$ delta = 2^(- max(2\, ⌈ (log L) \/ 2 ⌉)) . $
Then $delta = Theta(1 \/ sqrt(L))$ and $T = L^(O_d (1))$ as an upper bound. Discard an
output family with more than $h T$ edges. Any $h$ elements hit at most $h T$ edges there.
For each remaining family retain only its support, of size at most $d h T$. Discarding
other elements of a solution preserves feasibility within that family. The reverse
implication of sparsification ensures the resulting solution still hits the input. Relabel
the support consecutively, keeping the inverse labels for output.

*Costs above a cutoff.* Set $R = ⌈ sqrt(L) ⌉$. For the current family enumerate the subset
of elements costing more than $R$ that a proposed solution selects. It has size at most $q
= ⌊ k \/ R ⌋$. For large $k$ the number of guesses is $2^(O_d (g(k)))$. Indeed, enlarge the
support size in the estimate to $v = max(k\, d h T)$. For $1 <= q <= v$,
$ sum_(i = 0)^q binom(v, i) <= (upright(e) v \/ q)^q\, quad log(upright(e) v \/ q) =
O_d (log L) . $
The first bound follows by weighting terms by $(q \/ v)^i$ in the binomial expansion. The
case $q = 0$ has one guess. With unit costs only the empty guess is needed.

Deduct the guessed cost, reject a negative balance, drop hit edges and delete all
expensive elements still present. Write $K <= k$ for the balance. We retain the original
$k$ in all size estimates. The remaining family $cal(H)$ has at most $k T$ edges, maximum
frequency at most $T$, and support $V$ of size at most $d k T$. Each cost is now in $[1\,
R]$. For cardinality accounting give element $x$ a set of $c_x$ distinct copies. The copy
universe has size at most $d k T R$. Selecting $x$ will require space for all its copies.
Copies have no role in the edges. A feasible residual solution contains an
inclusion-minimal hitting set of cost at most $K$, since deletion never increases cost.

= Encoding a minimal hitting set by private edges

For every $x in V$ introduce an expression for a color $r_x in bb(F)_2$. For every
incidence $x in E$ introduce a coefficient $a_(x\, E) in bb(F)_2$. We first treat these
values as freely specifiable, then construct them from far fewer unknown bits. Define
#[
#set math.equation(numbering: "(1)")
$ Y_x = sum_(E in cal(H)\
x in E) a_(x\, E) product_(y in E \\ { x }) r_y quad "over"  bb(F)_2\, quad W_x (r) = { E
in cal(H) : x in E\, med r_y = 1 med forall y in E \\ { x } } . $ <eq:decode>
]
An empty product equals one. In particular a singleton edge contributes its own coefficient.

#statement("Lemma")[
*(Private edges)* Let $S$ be an inclusion-minimal hitting set, $| S | <= k$. There are
consistent prescriptions on at most $d k$ color bits with the following property. For
#emph[every] completion of these colors, $W_x (r) = emptyset$ for $x in.not S$ and $W_x (r)
!= emptyset$ for $x in S$. Consequently $Y = bold(1)_S$ whenever $sum_(E in W_x (r)) a_(x\,
E) = 1$ for each $x in S$.
] <lem:private>

#emph[Proof.] For each $x in S$ there is an edge $E_x$ with $E_x ∩ S = { x }$, since
otherwise $S \\ { x }$ still hits every edge. Such an $E_x$ is private to $x$ in $S$.
Prescribe zero on $S$ and one on $union.big_(x in S) (E_x \\ { x })$. These two sets are
disjoint and together use at most $d | S |$ elements. Each $E_x$ witnesses $W_x (r) !=
emptyset$. For $x in.not S$, any incident edge contains some $y in S$ different from $x$,
making its product in #eq(<eq:decode>) zero. The coefficient condition now gives the
claim.~#h(1fr)$square.stroked$

#statement("Example")[
Take $cal(H) = { { u\, v }\, { u\, w }\, { z\, w } }$ and $S = { u\, z }$. Color $u\, z$
zero and $v\, w$ one. Then $Y_v = Y_w = 0$ regardless of coefficients. The two witnesses
for $u$ give $Y_u = a_(u\, { u\, v }) + a_(u\, { u\, w })$. Taking every coefficient equal
to one loses $u$ by parity cancellation. Instead prescribe their sum to be one and
prescribe $a_(z\, { z\, w }) = 1$. Both $u$ and $z$ are recovered even though they may
share a private neighbor $w$.
]

The difficulty is that $W_x (r)$ may depend on many unspecified colors. We will first
realize a valid coloring, then realize one linear condition per selected element for the
resulting witness sets. These are steps in the existence proof. The search algorithm does
not know the prescribed sets.

== Local linear forms

Here and below a trial specifies formulas with some unknown bits. Enumerating trials
leaves these bits symbolic. Only the final counting algorithm solves for their values.
Write $b = L^2$ throughout the construction.

#statement("Lemma")[
*(Simultaneous sums)* Suppose $n <= k L^(O_d (1))$ objects are ordered. Each object $x$ has
a disjoint index set $P_x$ of size at most $L^(O_d (1))$. There is a family of at most
$2^(O_d (k \/ L))$ trials, each assigning a binary linear form $ell_(x\, i)$ to every $i in
P_x$. Each trial uses in total $O_d (k)$ unknown bits, and each form involves at most $2
L^2$ bits. For every set $A$ of at most $d k$ distinguished objects, every choice of
nonempty $Q_x ⊆ P_x$ for $x in A$, and every prescription $t_x in bb(F)_2$, some trial and
some assignment satisfy
$ sum_(i in Q_x) ell_(x\, i) = t_x quad(x in A) . $
The family is enumerable in polynomial space and $2^(O_d (k \/ L) + L^(O_d (1)))$ bit
operations. Constants may depend on the fixed exponents in the hypotheses.
] <lem:linear>

#emph[Proof.] The empty input needs just one trial. Put $B = max(1\, ⌈ b n \/ k ⌉)$.
Enumerate partitions into at most $2 + ⌈ (d + 1) k \/ b ⌉$ consecutive intervals, each of
length at most $B$. For any $A$ one such partition has at most $b$ members of $A$ per
interval. Cut after every batch of $b$ members of $A$ and also every $B$ positions. The
cuts in the second rule contribute at most $k \/ b$. Encoding interval endpoints costs
$O_d ((1 + k \/ b) log(n + 2)) = O_d (k \/ L)$ bits asymptotically. Each interval has at
most $L^(O_d (1))$ indices in all.

In one interval, assign each index a row of $2 b$ coefficients. Use the same vector of $2
b$ unknowns throughout the interval and a fresh vector in each other interval. A
configuration chooses at most $b$ objects in the interval and a nonempty index subset at
each. Say a matrix covers the configuration if the corresponding sums of coefficient rows
have full row rank. Then every prescribed vector of right-hand sides has a preimage.

With independent uniform binary rows, the sums for any fixed configuration of size $s$ are
independent uniform vectors in $bb(F)_2^(2 b)$, by disjointness and nonemptiness. For
every nonzero combination of these $s$ vectors the probability of zero is $2^(- 2 b)$.
Thus the chance of a rank failure is at most $(2^s - 1) 2^(- 2 b) < 1 \/ 2$. This includes
the empty configuration.

There are at most $2^(L^(O_d (1)))$ matrices and as many configurations. Repeatedly
enumerate the matrices to find one covering at least half the remaining configurations.
The probability bound proves existence at each step by averaging. If $C$ configurations
were present initially, at most $1 + ⌈ log(C + 1) ⌉$ matrices suffice. One may recompute
which configurations remain by testing against the matrices kept so far. Only a
polylogarithmic list of polylogarithmic matrices, enumeration indices and rank
computations occupy storage. Total local time is $2^(L^(O_d (1)))$.

Try every combination of one retained matrix per interval. This adds $O_d ((1 + k \/ b)
log(2 L))$ bits to a trial index. The total number of unknowns per trial is $O_d ((1 + k \/
b) b) = O_d (k)$ asymptotically. All interval prescriptions in a good partition can be met
together because their unknowns are disjoint. Streaming the combinations gives the claimed
time and space. The assertion holds in particular with the partition fixed whenever it has
the required occupancy bound for $A$.~#h(1fr)$square.stroked$

Use Lemma~#number(<lem:linear>) first with one index per element to produce $r_x$.
Independently use it with $P_x = { (x\, E) : E in cal(H)\, med x in E }$ to produce
$a_(x\, E)$. In the second use, the desired subset consists of the incidences of $x$ with
edges in $W_x (r)$ for each $x in S$. Equation~#eq(<eq:decode>) and
Lemma~#number(<lem:private>) show that some pair of trials and assignments gives $Y =
bold(1)_S$. The two uses may have different partitions. After substitution, $deg Y_x <=
d$. Each $Y_x$ expands into at most $T(2 b)^d$ monomials before collecting like terms. No
individual $Y_x$ or $r_x$ needs its own variable.

= An integer budget with linearly many bits

It remains to certify $sum_x c_x Y_x <= K$ as an integer inequality. A counter with one
internal computation per candidate copy could consume too many bits. We provide only
$O(k)$ slots and certify that the selected copies occupy distinct active slots. We use the
two-choice placement approach of #link(<bib-after>)[\[1, Section 6\]], with orientation
choices supplied by local linear forms.

#statement("Lemma")[
*(Placing copies)* For the ordered copy universe, one can enumerate at most $2^(O_d (k \/
L))$ trials with $O_d (k)$ slots each. In a trial each copy $u$ has two specified slots
$s(u\, 0)\, s(u\, 1)$, possibly identical, and an orientation $o_u$ given by a linear form
in at most $2 L^2$ bits. All orientation forms together use $O_d (k)$ unknowns per trial.
Each slot occurs in at most $L^(O_d (1))$ endpoints $(u\, i)$. Every set of at most $k$
copies is placed injectively by $u mapsto s(u\, o_u)$ for some trial and assignment. The
enumeration costs polynomial space and $2^(O_d (k \/ L) + L^(O_d (1)))$ time.
] <lem:slots>

#emph[Proof.] Use the interval partitions of Lemma~#number(<lem:linear>) on copies, with
$n$ equal to the copy universe size. Fix a partition. Give each interval $64 b$ slots
disjoint from all other intervals. Independently sample two uniform slots with replacement
for each copy in the interval. For a fixed set of at most $b$ copies, failure of injective
placement implies some $t >= 2$ of them have fewer than $t$ possible slots between them.
Indeed, in a maximum partial matching start from all unmatched copies of the given set.
Follow possible edges to slots, and matched edges back to copies. Every reached slot must
be matched, since a path to an unmatched slot augments the matching. Its matched copy is
reached, and at least one reached copy was initially unmatched. Hence the reached copies
outnumber their neighboring slots.

Allowing even $t$ slots in the union bound, the failure probability is at most
$ sum_(t = 2)^b binom(b, t) binom(64 b, t) (frac(t, 64 b))^(2 t) <= sum_(t =
2)^oo (upright(e)^2 \/ 64)^t < 1 / 2 . $
The same deterministic halving argument as in Lemma~#number(<lem:linear>), now on subsets
of at most $b$ copies, gives a polylogarithmic list of assignments of slot pairs per
interval. One can test coverage even by trying both choices on all copies of the subset.
All local enumerations still take $2^(L^(O_d (1)))$ time and polynomial space.

For the orientations, apply the one-index version of Lemma~#number(<lem:linear>) on the
same partition. When there are at most $b$ distinguished copies per interval, some
assignment of pairs gives a placement and some orientation trial realizes the required
choices. Take the product of the two lists independently in each interval, and then
enumerate partitions and combinations as before. The bounds follow from the interval count
and length. In particular, each slot receives at most twice its interval length in
endpoints.~#h(1fr)$square.stroked$

#block(breakable: false)[
For a copy $u$ of $x$ define the two endpoint expressions
$ D_(u\, 0) = Y_x (1 + o_u)\, quad D_(u\, 1) = Y_x o_u . $
]
Let $p_j$ be a fresh bit for each slot $j$. For any trial in the product of the color,
coefficient and placement families, impose
#[
#set math.equation(numbering: "(1)")
$ product_(x in E) (1 + Y_x) = 0 quad (E in cal(H)), $ <eq:hit>
]
#[
#set math.equation(numbering: "(1)")
$ D_(u\,i) (1 + p_(s(u\,i))) = 0 quad ("each endpoint" (u\,i)), $ <eq:act>
]
#[
#set math.equation(numbering: "(1)")
$ D_(u\,i) D_(u'\,i') = 0 quad ((u\,i) != (u'\,i'), s(u\,i) = s(u'\,i')). $ <eq:inj>
]
All three kinds of equations are over $bb(F)_2$. Also require
#[
#set math.equation(numbering: "(1)")
$ sum_j p_j <= K quad "over the integers" . $ <eq:cost>
]
To implement #eq(<eq:cost>), pad the leaves of a binary addition tree with zeros to the
next power of two. At level $i >= 1$, each addition has $O(i)$ binary Boolean gates by
propagating carries. There are $O_d (k \/ 2^i)$ such additions, giving $O_d (k)$ gates in
all. A binary comparison with the constant $K$ costs $O(log(k + 2))$ more gates, allowing
leading zeros. Introduce a bit for each gate output and impose its truth table by one
polynomial equation. For instance AND, XOR and NOT use right-hand sides $x y$, $x + y$ and
$1 + x$, respectively. Set the accepting output to one. In gate order the equations
enforce exactly the desired comparison.

#statement("Proposition")[
The residual instance is feasible if and only if at least one trial has a common zero.
Each trial uses $O_d (k)$ bits and at most $k L^(O_d (1))$ polynomials of degree at most
$max(d^2\, 2 d + 2\, 3)$, each with at most $L^(O_d (1))$ listed monomials.
] <prop:equations>

#emph[Proof.] For any common zero decode $S = { x : Y_x = 1 }$. Equation~#eq(<eq:hit>)
ensures that it hits $cal(H)$. Each selected copy has exactly one true endpoint, even if
its two choices name the same slot. By #eq(<eq:act>) and #eq(<eq:inj>) this gives an
injection into the active slots. Thus $"cost" (S) <= sum_j p_j <= K$. Unused active slots
are harmless. This proves soundness even when a trial fails every coverage requirement
used to construct the lists.

For completeness take a minimal feasible set $S$. Lemmas #number(<lem:private>)
and~#number(<lem:linear>) yield the required $Y$. At most $K <= k$ copies must be placed,
so Lemma~#number(<lem:slots>) supplies distinct slots for them. Activate precisely those
slots and evaluate the counter. This satisfies every equation.

The only variables are the inputs to the three sets of linear forms, the activation bits
and the gate bits. All other symbols denote expressions to be expanded. The degree bound
follows directly from the products displayed above. Since $d$ is fixed, multiplying up to
$d$ expressions of polylogarithmic length still gives polylogarithmic length. The
potentially quadratic collision list is local to each slot, whose endpoint count is
polylogarithmic. The other equations are linear in number in the combined counts of edges,
copies and gates. This proves all size claims and gives direct generation of each list.
#h(1fr) $square.stroked$

For example, if $c_x = 2$ and $c_y = 1$, selecting both requires three distinct active
slots even when both copies of $x$ have identical candidate pairs. A budget of two
therefore rejects every such assignment. The parity equations specify membership and
distinctness, while ordinary addition measures the total cost.

= Reducing the number of equations <sec:checks>

The contraction result in @sec:inputs takes only linearly many polynomials. Here we prove
the needed extension. As in the parity selection of #link(<bib-eth>)[\[2, Section 6\]],
first exclude all nonzero vectors of small weight and then minimize the count of surviving
assignments. For the present density one can afford to enumerate the small-weight vectors
explicitly. This gives a direct proof of the first stage by conditional expectation.

#statement("Lemma")[
Fix $a\, c >= 1$. On $N$ declared bits, let $P_1\, …\, P_M$ be binary polynomials of
degree at most $a$, with $M <= N lambda^c$ and at most $lambda^c$ monomials per
polynomial, where $lambda = ⌈ log(N + 2) ⌉$. Their exact common-zero count can be computed
deterministically in $2^(O_(a\, c) (g(N)))$ bit operations and polynomial space.
] <lem:count>

#emph[Proof.] The answer for $M = 0$ is $2^N$. For $1 <= M <= N$ apply contraction
directly, increasing its fixed parameter to absorb the change of logarithm convention.
Bounded $N$ can always be handled by enumeration. Assume $M > N$ and set
$ t = ⌊ N \/ lambda^2 ⌋ >= 1\, quad J = ⌈ 4 M \/ t ⌉ . $
Write $P(x)$ for the vector of the $M$ values. A mask $h in bb(F)_2^M$ tests whether $h
dot.op P(x) = 0$. Enumerate as candidates all masks with at most $J$ nonzero entries.
Equivalently, enumerate lists of $J$ positions with repetition and a binary coefficient at
each position, adding coefficients at repeated positions. Duplication causes no problem.
There are at most $(2 M)^J = 2^(lambda^(O_c (1)))$ lists. A uniform random list has a
useful exact survival probability for a fixed vector $z$ of weight $w$. Conditional on
sampling some nonzero coordinate, the parity is fair. Therefore
$ p_w = Pr_h [h dot.op z = 0] = frac(1, 2) (1 + (1 - w \/ M)^J) . $


*Stage one.* Add $N$ masks, retaining a vector if it passes every mask chosen so far. With
$r$ rounds still available consider the potential
$ Phi_r = sum_(z med "retained"\
1 <= | z | <= t) p_(| z |)^r . $
This sum includes vectors that need never arise as $P(x)$. The expected next potential
$Phi_(r - 1)$, with retention updated by a random list, is exactly $Phi_r$. Enumerate
candidates and take one minimizing the next potential. Hence the final number of retained
nonzero light vectors is at most the initial $Phi_N$.

For an absolute $alpha > 0$, $p_w <= exp(- alpha min(J w \/ M\, 1))$. Indeed $(1 - w \/
M)^J <= exp(- J w \/ M)$ and $1 - exp(- s) >= (1 - upright(e)^(- 1)) min(s\, 1)$ for $s >=
0$. For $J w \/ M <= 1$, the contribution of weight $w$ to $Phi_N$ is at most
$ exp(w(ln M - alpha N J \/ M)) . $
Since $N J \/ M >= 4 lambda^2$ and $ln M = O_c (lambda)$, the sum of these terms is
$o(1)$. The remaining weights at most $t$ contribute at most
$ exp(- alpha N) (upright(e) M \/ t)^t = o(1)\, $
because $M \/ t <= O(lambda^(c + 2))$. Thus $Phi_N < 1$ for large $N$, and no nonzero
vector of weight at most $t$ survives. This inequality can also be checked exactly, using
enumeration of assignments as a fallback for the finitely many failures.

For every candidate one can stream all the light vectors, testing previous masks anew.
Their number is bounded by
$ (upright(e) M \/ t)^t = 2^(O_c (N log lambda \/ lambda^2)) . $
In each potential comparison the summands have a common denominator $(2 M^J)^r$ and the
numerator sum uses polynomially many bits. Multiplying the enumeration time by the number
of candidates and rounds, and by polynomial arithmetic costs, fits the stated bound.
Storage is polynomial even when the enumeration time is superpolynomial.

*Stage two.* Add $3 N$ further masks. At each step choose a candidate minimizing the
number of assignments passing all masks including that candidate. Compute these counts
exactly as described below. Assignments with $P(x) = 0$ always pass. Every other survivor
has $| P(x) | > t$, hence survives a random new mask with probability at most $(1 +
upright(e)^(- 4)) \/ 2 < 3 \/ 4$. The minimizing candidate therefore reduces the number of
spurious survivors to at most $3 \/ 4$ of its previous value, even though we do not know
that number. At the end it is at most $2^N (3 \/ 4)^(3 N) < 1$. Thus the final count is
exact.

Each queried count concerns at most $4 N$ equations. A masked polynomial is an explicit
sum of at most $J$ input polynomials, with degree at most $a$ and at most $J lambda^c$
monomials. The latter is a fixed power of $⌈ log N ⌉$ up to a constant. Choose a
sufficiently large fixed parameter in the contraction lemma to dominate that bound and the
factor four in the equation count. All query hypotheses now hold. There are at most $3 N(2
M)^J + 1$ calls, so multiplying by the full time of a call still gives $2^(O_(a\, c)
(g(N)))$. Reuse working space between calls.~#h(1fr)$square.stroked$

= The complete algorithm

#emph[Proof of Theorem~#number(<th:main>).] Preprocess and traverse the positive
sparsification tree as in @sec:reduce. For each retained family and each affordable guess
of expensive elements, construct the residual trials of
Proposition~#number(<prop:equations>). Test them successively. Pad a trial with unused
bits if necessary so that its declared bit count satisfies $N >= max(k\, 20)$ and $N =
O_d (k)$ for large $k$. By Proposition~#number(<prop:equations>),
Lemma~#number(<lem:count>) applies for fixed $a\, c$ depending only on $d$. Padding has no
effect on existence.

If the count is positive, recover a common zero one bit at a time. With the prefix already
fixed, append the equation setting the next bit to zero and recompute the count. Keep zero
if it remains positive, and fix the bit to one otherwise. These pins add at most $N$
monomials of positive degree and at most $N$ constant terms across at most $N$ extra
equations. Rebuild the masks on each call. The same asymptotic bounds apply. Decode $Y$,
restore the original element labels, and adjoin the guessed expensive elements and the
free elements set aside. The residual equations guarantee the budget. The solution hits
the chosen output family, hence hits the original edges after restoration. Conversely any
original feasible solution gives an affordable solution in some surviving output family,
then in some residual instance by the correct guess. A minimal subset there is represented
in some trial. Exhausting the trials with zero counts therefore proves infeasibility.

For clarity the multiplicative time costs beyond an absolute input polynomial are bounded,
for fixed $d$, by
$ underbrace(2^(O_d (1 + k \/ sqrt(L))), "sparsification") thin underbrace(2^(O_d (g(k))),
"expensive guesses") thin underbrace(2^(O_d (k \/ L) + L^(O_d (1))), "trial construction")
thin underbrace(2^(O_d (g(k))), "counts and recovery") . $
The trial construction bound includes enumeration of all combinations of the constant
number of trial families. The counting factor uses $g(N) = O_d (g(k))$. Fixed powers of $L$
are $o(g(k))$, so the product has the asserted exponent. For bounded exceptional $k$ one
may simply branch on the elements of an unhit edge, recursing after purchase. Once free
elements have been handled the depth is at most $k$ and the branching factor at most $d$.

The preliminary scans, label conversion and arithmetic on the original binary costs have
absolute polynomial overhead. Every later use of a polynomial whose degree depends on $d$,
including contraction, acts on relabeled data of size polynomial in $k$ for fixed $d$.
That cost is absorbed in $2^(O_d (g(k)))$. The algorithm streams branches, guesses, trials
and masks. Local exhaustive searches use counters and recompute coverage. Together with
the space bounds of the two external inputs, and $k <= n_0^2$ whenever space polynomial in
$k$ is needed, this proves polynomial space in the original binary input length. #h(1fr)
$square.stroked$

= Consequences and limits

#statement("Corollary")[
If a hitting set exists and the optimum integer cost is $kappa$, an optimum set can be
recovered in $2^(O_d (g(kappa))) | I |^(O(1))$ bit operations and polynomial space.
]

#emph[Proof.] An empty edge certifies infeasibility and otherwise the full support
suffices. Test zero first, then double positive budgets starting at one until success.
Binary search the final interval and recover a witness. There are polynomially many calls
in the input bit length, since the sum of all costs has polynomial bit length. When $kappa
> 0$ the largest budget is at most $2 kappa$. This preserves the bound. #h(1fr)
$square.stroked$

For example, consider deleting vertices so that a graph contains no induced copy of any
graph in a fixed nonempty finite list. List the vertex sets of all forbidden induced
copies, placing the vertex costs on the universe. A deletion works exactly when it hits
every listed set, because the induced graph on surviving vertices is unchanged. The rank
is at most the maximum order in the list. The theorem applies after this enumeration,
whose input polynomial may depend on the list.

The budget in the cost result is numerical. Clearing rational denominators can make it
very large. The proof also keeps $d$ fixed. In particular, expanding #eq(<eq:hit>) need
not preserve a fixed degree or a fixed polylogarithmic monomial bound as $d$ grows.
Finally, a hitting set may occur in multiple sparsification branches, and multiple
assignments in one trial can decode to the same set. Summing the common-zero counts would
therefore overcount. The result concerns decision and search. It leaves the corresponding
quantitative bound for counting distinct hitting sets unresolved by this method.

== Solving the local construction once <sec:reuse>

Fix $b$ and polylogarithmic upper bounds $B_0$ on interval length and $P_0$ on the
number of indices per object, taking $P_0 >= 1$. For example, take the largest interval
cap in the color, incidence and copy constructions for the residual instance, and the
largest of one and the maximum frequency. Before trying any partition, build the matrix
list in Lemma~#number(<lem:linear>) on $B_0$ objects with $P_0$ indices each. Also build
the list of slot pairs in Lemma~#number(<lem:slots>) for $B_0$ copies.

Number the objects of an actual interval injectively among the padded objects. Number
each object's indices injectively among its padded indices. A prescription on at most
$b$ objects now describes a prescription of the same size in the padded problem. Each
requested sum uses exactly the same rows, so restriction preserves its value and the
rank of the requested sums. Ignore unused rows. One index per object suffices for
colors and orientations. Likewise a placement of the images of selected copies into
distinct slots restricts to a placement of the copies.

Each interval chooses independently from the lists, using fresh bits and its own slot
labels. Edges may cross intervals. Both padded lists take $2^(L^(O_d (1)))$ time to build
and polylogarithmic space to retain. Reuse preserves the exponent. The factor of
$log log k$ saved there comes from fitting membership and budget into $O_d(k)$ bits.

#heading(level: 2, numbering: none)[Methods and contributions] <methods>

Astraea connected the counting algorithm’s reuse principle to Hitting Set, motivating the restriction argument for smaller intervals. OpenAI Codex developed that argument, the private-edge encoding and the budget analysis, drafted the paper and formalized selected results in Lean 4.

== Companion checks

*Finite check.* We tested all 168 antichains on four elements with costs $(1\, 1\, 1\,
1)$ or $(2\, 1\, 1\, 1)$ and budgets zero through three. Represent each binary linear
form by the integer mask of its input bits. Use
four independent color inputs with masks $(1\, 3\, 6\, 12)$. Split the elements into
consecutive pairs, using two fresh inputs per pair for the incidence coefficients.
Greedily retain matrices covering as many remaining configurations of
Lemma~#number(<lem:linear>) as possible, allowing both elements in a pair to be
distinguished. Order incident edges by increasing four-bit mask, with the first element in
the low bit. Break ties by the lexicographically first tuple of row masks in element and
incidence order. Try the product of the two lists. In copy order by element, use the
initial segment of the slot pairs $(0\, 0)\, (0\, 1)\, (1\, 2)\, (2\, 0)\, (1\, 2)$ and
orientation masks $(1\, 2\, 4\, 8\, 15)$ on four more inputs. Add three activation bits.

The companion script `check.py` shares the counter table across trials and tests all
budgets together. For each trial, enumerate all $2^15$ assignments, evaluating the counter
in gate order. Both runs recovered every affordable minimal hitting set and only feasible
answers in all 1,344 cases, by comparison with direct search. Each requested 672 lists.

#align(center, table(
  columns: 4, inset: (x: 10pt, y: 4pt), align: (left, right, right, right),
  stroke: none, table.hline(stroke: 0.7pt),
  table.header([*Matrix lists*], [*Builds*], [*Reuses*], [*Trials*]),
  table.hline(stroke: 0.4pt),
  [By incidence counts], [14], [658], [1,010],
  [One padded list], [1], [671], [5,376],
  table.hline(stroke: 0.7pt),
))

At most three edges contain a given element, by the antichain bound on the other three.
The padded run takes the required prefix of three rows per element. Keeping all four
matrices even when restrictions coincide increases the trial count. The experiment
uses small parameters and omits sparsification and contraction.

*Formal coverage.* Lean checks private edges, recovery under explicit coverage
hypotheses and the link between copy placement and affordability. It also checks
that parity and placement coverage pass to smaller intervals under the injections
above. The family constructions and running times remain written arguments.

#heading(numbering: none)[References]

#block[\[1\] Madhumita Kundu, Fahad Panolan, Saket Saurabh, Jie Xue and Meirav Zehavi.
#emph[After ETH: Foundations of Subexponential Parameterized Algorithms].
#link("https://arxiv.org/abs/2612.03668v1")[arXiv:2612.03668v1], 2 December 2026. See
Theorems 6.1 and 6.13, Section 13 and Appendix B.] <bib-after>

#block[\[2\] OpenAI. #emph[The Exponential Time Hypothesis is False].
#link("https://github.com/openai/math/tree/main/preprints/The-Exponential-Time-Hypothesis-is-False-October-25-2026")[Manuscript],
17 October 2026, revised 25 October 2026. See Section 6 and
#link("https://github.com/openai/math/blob/main/preprints/The-Exponential-Time-Hypothesis-is-False-October-25-2026/build/quantitative-reduction.tex")[Appendix
D, Section D.3, Lemma D.2] (source label `lem:tensor-sparse-query`).] <bib-eth>
