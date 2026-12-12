// Compile this file directly with Typst. All fonts ship with the compiler.
#let paper-title = "Counting CNF models at growing clause width"
#let ink = rgb("#17465c")
#set document(title: paper-title, date: datetime(year: 2026, month: 12, day: 7))
#set page(
  paper: "a4",
  margin: (x: 25mm, top: 24mm, bottom: 24mm),
  numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 9pt, fill: ink)
    [Counting CNF models at growing width #h(1fr) Working draft · 7 December 2026]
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
  #text(20pt, weight: "bold")[Counting CNF models at growing clause width]
  #v(3pt)
  #text(13pt)[Signed sparsification and interpolation on a discrete torus]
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
  *Abstract.* We give a deterministic polynomial-space algorithm to count the models of an
explicit CNF on $n$ variables in $2^(o(n))$ time up to a fixed polynomial in input length,
whenever the width is $o(log n \/ ((log log n) dot.op (log log log n)))$. In particular the
argument gives an affirmative answer to the question about decision at width $o(sqrt(log
n))$ recorded by Koana, Kumabe and Nederlof. Two losses become important when width grows.
We control the number of clauses by allowing cancellation in sparsification, then bound
the total degree used to test their simultaneous satisfaction. To separate the remaining
sums, we approximate incidence matrices by matrices supported on short displacements plus
corrections of small rank. Alternating two coordinate systems bounds the displacement of
every path in a matrix product. A family of cuts then permits exact interpolation with few
derivatives. Recursing on smaller groups of coordinates keeps the total number of shared
Boolean choices along each path small.
]

= The width question

How fast can clause width grow while exact satisfiability still admits subexponential time
in the number of variables? The algorithms of Claude and OpenAI
#link(<bib-Claude>)[\[3\]], #link(<bib-OpenAI>)[\[8\]] establish subexponential counting
at every fixed width. Koana, Kumabe and Nederlof #link(<bib-KKN>)[\[6, p.~2, including
footnote~4\]] give subexponential algorithms for related covering problems and single out
the range $k = o(sqrt(log n))$ for SAT as unresolved there. For perspective, their
footnote reports the range $k = o(L^(1 \/ 4) \/ sqrt(ell))$, in the notation below. Our
range includes, for example, $k = ⌊ L^(3 \/ 4) ⌋$. We study arbitrary explicit CNF, with
either sign allowed in every clause. The number of clauses may exceed every polynomial in
$n$.

All logs are binary unless marked $ln$. Let $I$ include the list of $n$ variables,
including unused ones. We count assignments to that entire list. Write $O^ast (dot.op)$ to
allow a fixed polynomial in $| I |$ in bit time. Its degree is independent of the width.
Space bounds are in bits. Put
$ L = log n\, quad ell = log L\, quad w = log ell $
for sufficiently large $n$. Raise the width bound $k$ to at least two.

#statement("Theorem")[
Let $v >= 2$ be an integer tending to infinity. Put $a = ⌈ ell + k log(2 + v) ⌉$. If
#[
#set math.equation(numbering: "(1)")
$ a v^2 ell log(2 + v ell) = O(L)\, $ <eq:condition>
]
there is a deterministic algorithm, given $v$, that counts the models of $I$ exactly in
$O^ast (2^(O(n \/ v)))$ time and polynomial space.
] <thm:main>

#statement("Corollary")[
There is a uniform polynomial-space algorithm taking $O^ast (2^(o(n)))$ time for $k = o(L
\/ (ell w))$. The following more explicit choices give the indicated exponents, with
rounding understood.
#align(center, table(
  columns: 3, align: left, inset: (x: 12pt, y: 5pt),
  stroke: none, table.hline(stroke: 0.7pt),
  table.header([*Width bound*], [$v$], [*Exponent*]),
  table.hline(stroke: 0.4pt),
  [$O(L \/ (ell^3 w^2))$], [$ell$], [$O(n \/ ell)$],
  [$O(sqrt(L))$], [$L^(1\/4) \/ ell^(3\/2)$], [$O(n ell^(3\/2) \/ L^(1\/4))$],
  [$O(1)$], [$sqrt(L) \/ ell^(3\/2)$], [$O(n ell^(3\/2) \/ sqrt(L))$],
  table.hline(stroke: 0.7pt),
))

] <cor:rates>

#emph[Proof.] For the first assertion take the largest integer $2 <= v <= ⌈ ell ⌉$ for
which the left side of #eq(<eq:condition>) is at most $L$. Each fixed integer eventually
qualifies, even using bit lengths to overestimate logs and rounding the right side down.
If none qualifies, enumerate assignments. For the table substitute directly. In the first
row $a = O(ell + L \/ (ell^3 w))$ and the final log is $O(w)$. In the next two rows the
final log is $O(ell)$, with $a = O(sqrt(L) thin ell)$ and $a = O(ell)$ respectively.
#h(1fr) $square.stroked$

A positive count decides satisfiability. Unit clauses fixing a prefix give a witness by at
most $n$ further calls. For $k$ in the subexponential range even the number of distinct
clauses is $2^(o(n))$, since it is at most $(2 n + 1)^k$. Reading repetitions is covered
by the input factor. Our objective is the width range. At fixed width the October results
already give the better exponent $O_k (n ell \/ sqrt(L))$ #link(<bib-Claude>)[\[3\]],
#link(<bib-OpenAI>)[\[8\]].

== What has to be separated

A group can be solved once if its summary retains every dependence on the other groups. For counting, suppose two groups share only a
bit $u$. If the first has two completions at $u = 0$ and five at $u = 1$, the pair
$(2,5)$ describes everything the second group needs. With $c_0$ and $c_1$ completions
on the second side the answer is $2 c_0 + 5 c_1$. Adding the first two counts before
passing them on would lose the dependence on $u$. The difficulty for arbitrary CNF is
to obtain small interfaces even when many clauses cross every obvious partition.

The proof builds on interpolation and low-rank matrix methods in
#link(<bib-OpenAI>)[\[8\]] and their exposition by O'Donnell and Hatami
#link(<bib-OD>)[\[7\]], #link(<bib-Hatami>)[\[4\]]. We give the constructions here,
including how the parameters vary. Three different costs explain the form of
#eq(<eq:condition>).

+ A width-$k$ clause has a degree-$k$ violation bit. Multiplying one test per clause could
  give degree proportional to a clause count that is superpolynomial in $n$. @sec:reduce
  first replaces the formula by a signed sum of sparse formulas. It then compresses all
  violations to $O(n)$ parity checks. A single truncation across these checks bounds their
  total degree by $O(n)$, hence the degree in literal reads by $O(n k)$.

+ @sec:localization places variables, clauses and checks on a torus. Every incidence
  matrix becomes local after subtracting a matrix of small rank. This is the geometric
  part of the proof. Readers can first take Lemma~#number(<lem:localization>) as given and
  go directly to @sec:cuts.

+ Locality still allows an entry to cross a particular cut. At each cut we zero precisely
  the troublesome reads by polynomial interpolation, paying in the degree for how often a
  given read is troublesome. We recover coefficients by finite differences and sum the
  resulting local functions recursively. The cost of this last step is controlled by how
  many variables the two children must share.

To see why sparsity matters, consider $k = ⌊ L \/ ell^(3 \/ 2) ⌋$. This lies in our range,
but $k log k$ is of order $L \/ sqrt(ell)$. A term of this order in $a$ would already
violate #eq(<eq:condition>) at $v = 2$. This is why the first reduction tracks a bound
exponential in $k log(2 + v)$ instead. Similarly, a separate degree charge for each of $k$
literal positions would be too large if the exceptional fraction per read were merely a
small constant. We make it at most $L^(- 4)$.

= Reducing to a low total degree <sec:reduce>

We first control the incidence graph. After that we must still address the number of tests
in a product. These are separate issues because $n 2^(O(a))$ can be much larger than $n$.

== Sparsification with cancellation

Classical sparsification produces a union of sparse instances #link(<bib-IPZ>)[\[5\]],
#link(<bib-Calabro>)[\[1\]]. Our output has signs. For example, to impose a pending clause
$x or y$ on a formula $G$, we can count $G$ and subtract $G and not x and not y$. With
many pending clauses we subtract only the cases in which a given clause is the first
failure. We use a distribution on small sets to decide which clauses to leave pending.
This is related to conditional measures in hypergraph containers #link(<bib-CS>)[\[2\]]. A
record of which positions were newly pinned will let us count branches even when many
clauses overlap.

#statement("Lemma")[
For $v >= 2$ an integer, the indicator of a width-$k$ CNF $F$ is a pointwise integer sum
$sum_i sigma_i [F_i]$, with $sigma_i in { 1\, - 1 }$. Each $F_i$ uses the same $n$
variables, has width at most $k$, has at most $n(2 + v)^(O(k))$ clauses and at most $(2 +
v)^(O(k))$ occurrences per variable. The list has length $2^(O(n \/ v))$ and can be
streamed in that time up to a fixed polynomial in the input and the bit length of $v$,
using polynomial space.
] <lem:sparse>

#emph[Proof.] Normalize repeated clauses and literals, discard tautologies, and handle
constant formulas directly. Use the actual maximum width. Introduce $N = 2 n$ temporary
positions, one per literal, and work with positive clauses on these positions. We prove an
identity on the enlarged cube. At the end substitute $x_i$ and $1 - x_i$ back for the two
positions of variable $i$. This is an evaluation at one point for each original
assignment, with no counting multiplicity.

Put $u = 1 \/ (64 v^2)$ and $R = ⌊ 4 u N ⌋$. If $k > u N$, the number of distinct clauses
is at most $sum_(j <= k) binom(N, j) <= (e N \/ k)^k <= (e \/ u)^k$. In this case use the
single formula and proceed to the occurrence bound. Hence assume $k <= u N$.

Write $X$ for the set of positions assigned zero. A clause $E$ fails if $E ⊆ X$. Fix an
original order on all clauses. A recursive call has a set $T$ pinned to zero, a protected
list $G$ and an ordered pending list $P$. It represents the requirement $T ⊆ X$ and
satisfaction of both lists. Initially $T\, G$ are empty and $P$ is the full list. Discard
a call as zero if any required clause lies in $T$. Otherwise call it live. Define the mass
$ Z(T\, G) = sum_(T ⊆ X\, med | X | <= R\
X ⊨ G) u^(| X \\ T |) . $
In a live call, $X = T$ contributes one provided $| T | <= R$, as proved below. Call a
pending $E$ frequent if the fraction of this mass with $E ⊆ X$ is at least
$ tau_j = frac(u^j, 2^j binom(k, j))\, quad j = | E \\ T | > 0 . $
Move the first frequent clause to $G$ and repeat until none is frequent. Emit one
positive term imposing $T$ and $G$. For each remaining $E in P$ subtract the recursive
expansion with $T' = T union E$, the same $G$, and pending list the strict prefix before
$E$. Each assignment passing the emitted term and failing a pending clause occurs in
exactly one such child, determined by its first failure. This proves correctness by
induction on $| P |$. The identity holds even when $| X | > R$.

Initially $Z <= (1 + u)^N <= 2^(2 u N)$. A frequent move reduces $Z$ by at least a
fraction $tau_j >= (u \/ 3)^k$. On entering a live child via a rare clause,
$ u^j Z(T'\, G) < tau_j Z(T\, G) . $
Thus for the successive batch sizes $j_i$ on any live path,
#[
#set math.equation(numbering: "(1)")
$ t = | T | = sum_i j_i\, quad 2^t product_i binom(k, j_i) <= 2^(2 u N) . $ <eq:mass>
]
Indeed this holds at the root. At a parent satisfying it, even adding $k$ new positions
leaves at most $3 u N$ pins. The lower bound of one on $Z$ is therefore available at a
live child and proves the next inequality. Taking logarithms of the cumulative decrease
also bounds the number of frequent moves along the path by $2 u N ln(2) (3 \/ u)^k$. This
controls every emitted clause count, including unit pins.

To bound the number of calls, record $T$, the composition of $t$ into the $j_i$, and for
each selected clause the positions in that clause newly pinned at selection. The last
selected clause is the first original clause contained in $T$. Indeed selected indices
decrease, and every earlier original clause is still protected or pending, so liveness
excludes it. Recover the parent pin set by undoing the recorded positions, then repeat.
Replaying the moves determines all the lists. In particular there is no need to encode the
indices of the selected clauses. Given $T$, there are at most $2^t$ compositions. For any
one of them the number of reverse choices is at most $product_i binom(k, j_i)$, since the
clause is known before each choice. By #eq(<eq:mass>) there are at most
$ 2^(2 u N) sum_(t <= 2 u N) binom(N, t) = 2^(O(u N log(1 \/ u))) $
live calls, including the root.

For each mass comparison enumerate all sets of size at most $R$, at the same order of cost
by the binomial sum bound. The common denominator $u^(- N)$ has polynomial bit length.
Scans, moves and tests of immediate children are polynomially many per live call in the
original list size. Since $u log(1 \/ u) = O(1 \/ v)$, depth-first generation meets the
time and space bounds.

Finally substitute back. Drop terms with immediately conflicting pins or an empty clause.
No satisfiability test is needed. For any remaining term with $m$ clauses, branch on all
variables of occurrence greater than $v k m \/ n$. There are at most $n \/ v$ such
variables. Simplify in each branch, retaining their values as unit clauses. This
partitions its assignments and proves the occurrence and stream bounds. #h(1fr)
$square.stroked$

From now on count each unsigned term separately and only then apply its sign. Deciding the
individual terms and taking a disjunction would be invalid.

== Choosing sparse checks by exact comparisons

The following variant of sparse parity compression #link(<bib-OpenAI>)[\[8, Section~6\]]
uses direct enumeration of light words. Let $f(x) in { 0\, 1 }^m$ be the vector of clause
failures on $x in { 0\, 1 }^n$ in an unsigned term. We may assume $m > 0$. Here $m <= n
2^(O(a))$, $ell <= a = o(L)$, $v = O(sqrt(L))$ and $k = O(L)$ by #eq(<eq:condition>). A
check requires a binary linear combination of the entries of $f$ to vanish. We will query
exact counts of assignments passing specified lists of checks. @sec:cuts supplies these
counts directly, so the reduction has no recursive oracle assumption.

#statement("Lemma")[
We can select $O(n)$ checks, each on at most $J = 2^(O(a))$ entries, whose common passing
assignments are exactly those with $f = 0$. This uses $2^(n^(o(1)))$ queries with the same
bounds on check number and support, plus $2^(o(n \/ v))$ work up to input polynomials. The
reduction itself uses polynomial space.
] <lem:checks>

#emph[Proof.] If $m <= n$, use the individual coordinates with $J = 1$. Otherwise put $T =
⌊ n \/ L^2 ⌋ >= 1$ and $J = ⌈ 4 m \/ T ⌉$. Sample $J$ independent uniform positions with
replacement and give each a fair independent binary coefficient. Combine repeated
coefficients by parity. A word of weight $j$ passes with probability
$ p_j = frac(1, 2) (1 + (1 - j \/ m)^J) . $
Conditional on sampling a nonzero entry the parity is fair. The support of the experiment
consists of masks of weight at most $J$. There are at most $(2 m)^J = 2^(n^(o(1)))$
possible trials.

First exclude #emph[all] nonzero words of weight at most $T$. With $r$ out of $n$ rounds
remaining use potential $sum_z p_(| z |)^r$ over such words still passing. Try every next
mask and minimize the next potential. Its expectation under the experiment equals the
present potential, so the minimum cannot increase it. Initially the potential is below one
for large $n$. Indeed $p_j <= exp(- c min(J j \/ m\, 1))$ for some absolute $c > 0$, by $1
- z <= e^(- z)$ and concavity of $1 - e^(- z)$ on $[0\, 1]$. For $J j \/ m <= 1$ the
weight-$j$ contribution is at most $exp(j ln m - c n J j \/ m)$, summable to $o(1)$ as $n
J \/ m >= 4 L^2$. The other weights together contribute at most $e^(- c n) (e m \/ T)^T =
o(1)$. The final potential is integral, hence zero.

Regenerate the words for each comparison. Their log count is $O(T a) = O(n a \/ L^2) = o(n
\/ v)$. The $p_j$ have common denominator $2 m^J$, so even powered sums have polynomial
bit length. Keep only the selected masks between rounds.

Now exclude the remaining nonzero words #emph[attained] by assignments. Each passes a
random mask with probability at most $(1 + e^(- 4)) \/ 2 < 3 \/ 4$. For each of $3 n$
additional rounds query the unsigned passing count with each candidate appended and retain
a minimizer. Every true model is included in every query. By averaging, the number of
spurious assignments shrinks by a factor at most $3 \/ 4$. Since $2^n (3 \/ 4)^(3 n) < 1$,
none remains. Query the final list to count the models.~#h(1fr)$square.stroked$

In any one query, guess the failure bits used in more than $J v$ checks. Total incidence
bounds their number by $O(n \/ v)$. Replace them by constants in the original checks and
append one unit equality for each guess. Sum across guesses, which are disjoint when these
equalities hold. Writing residues as zero or one, the resulting $p = O(n)$ affine checks
require evenness of
$ s = H f(x) + c $
over the integers. This includes unit equalities by adding the guessed bit. Both row and
column degrees of $H$ are now $2^(O(a))$. Together with Lemma~#number(<lem:sparse>), this
gives the degree bound on both layers of incidence that we will need.

== One truncation for all the checks

For nonnegative integral $s$, the evenness indicator is $(1 + (- 1)^s) \/ 2$. Its binomial
expansion has coefficients $a_0 = 1$ and $a_j = (- 2)^j \/ 2$ for $j > 0$. Use a marker
$P$ and put $K = n + p$. Define
#[
#set math.equation(numbering: "(1)")
$ B(P\, s) = sum_(j = 0)^K P^j a_j binom(s, j)\, quad G(P\, upright(bold(s))) = product_(i
= 1)^p B(P\, s_i) med (mod med P^(K + 1)) . $ <eq:lift>
]
Here the binomials are rational polynomials. Take the representative of marker degree at
most $K$ before setting $P = 1$. At integer inputs each omitted product of total index $j
> K$ in the full finite expansion is divisible by $2^(j - p)$, hence by $2^(n + 1)$.
Consequently
$ sum_(x in { 0\, 1 }^n) G(1\, H f(x) + c) med (mod med 2^(n + 1)) $
recovers the exact unsigned answer in $[0\, 2^n]$. Perform this reduction only after
recovering the integer. Interpolation and substitution take place over $bb(Q)$. Every
retained coefficient has total degree at most $K$ in the entire vector of check inputs.
This is why the interpolation cost below is independent of $m$ once the matrices have been
localized.

= Localizing the matrices in two coordinate systems <sec:localization>

We need a common geometry for several matrices. Our starting point is the Walsh
approximation of translations in Hatami's exposition #link(<bib-Hatami>)[\[4,
Lemmas~3.2--3.4\]]. We use it on a space with two components, a position and a velocity
label. An exact permutation can travel far by keeping its velocity for many steps. In its
approximation we alternate the coordinates in which the velocity can change. A bound on
cancellation between the two coordinate systems will keep every surviving path close to
its starting position.

Write $cal(T) = (bb(Z) \/ q bb(Z))^b$. The distance on $cal(T)$ is the minimum Euclidean
norm of an integral representative of the difference. All logs in the parameter choices
are binary.

#statement("Lemma")[
*(Localization)* Let $L = log n$, $ell = log L$, and let $v >= 2$ tend to infinity.
Suppose $a >= ell$ is an integer and
$ a v^2 ell log(2 + v ell) = O(L) . $
Consider a graph on three layers of vertices (variables, violation coordinates, checks),
with $n$ variables, $n 2^(O(a))$ vertices in total and maximum degree $2^(O(a))$. Let at
most $2^(O(a))$ rational matrices of polynomial bit length be given. Each has one layer
indexing its rows and an adjacent layer indexing its columns, in either order. Nonzeros
are supported on graph edges. A vertex has one index in its layer, common to all uses of
that layer. Discard all unused edges.

In deterministic $2^("poly" (L))$ bit time and polynomial space one can choose integers
$ b = Theta (frac(L, log(2 + v ell)))\, quad t = Theta(v sqrt(ell))\, quad q = 2 t^2\,
quad q^b <= n^(1 \/ 4)\, $
assign each vertex a position in $cal(T)$, and write each matrix as
$ M = S_M + U_M V_M $
over the rationals. Each position receives at most $(1 + o(1)) n \/ q^b$ variables.
Nonzero entries of $S_M$ join positions at distance at most $4000 t sqrt(b)$. The inner
dimensions of all the products $U_M V_M$ sum to at most $n \/ L^10$. All output matrices
have polynomial bit length. These guarantees hold for sufficiently large $n$.
] <lem:localization>

== Reduction to a covering family of permutations

Here and below the choices can use integer bit lengths for logarithms. For specificity put
$L_(*) = ⌊ log n ⌋ + 1$, $ell_(*) = ⌊ log L_(*) ⌋ + 1$ and $H_(*) = ⌊ log(2 + v ell_(*)) ⌋
+ 1$ (round $v$ up to an integer). Set
$ b = ⌊frac(L_(*), 1024 H_(*))⌋\, quad a' = max {a\, ell_(*)\, ⌈frac(L_(*), v^2 ell_(*)
H_(*))⌉}\, quad x = b \/ a' . $
The hypothesis gives $x = Theta(v^2 ell)$, $a' = o(b)$, and $H_(*) = O(ell)$. In
particular $b$ tends to infinity.

We will construct a set of $g <= n^(1 \/ 4)$ base colors, equally many at each position,
and at most $g 2^(4 a')$ permutations of these colors. Every ordered pair is an input and
output of at least one permutation. We write transitions with input as row index and
output as column index, so products run in chronological order. Given a bounded integer $A
>= 1$ specified below, each permutation matrix will equal a matrix supported at distance
$O(t sqrt(b))$ plus a matrix of rank at most $2^(- A a') g$.

Here is why this suffices. Let $N$ be the total number of vertices, $Delta$ the maximum of
one and the degree bound (use the actual simple graph), and $m_0$ the number of matrices.
Choose the smallest integer $A >= 15$ such that
$ (m_0 + 1) 65^2 Delta^4 N thin 2^((15 - A) a') <= n . $
This is $O(1)$ and independent of $g$. Take $Q$ to be the least multiple of $g$ at least
$64 Delta^2 sqrt(N)$, so $Q <= 65 Delta^2 sqrt(N)$. Use $Q$ full colors by adjoining a
suffix in $bb(Z) \/ (Q \/ g) bb(Z)$ to each base color. A full color inherits the base
position.

We color the graph greedily, requiring that two vertices at distance at most two have
different full colors and that no two edges have the same unordered pair of full colors.
Start with the variables. They have no edges among themselves. At each step choose a least
used full color among those allowed by the distance condition. At most $Delta^2$ colors
are excluded, so the variable load of any full color is at most
$ n \/ (Q - Delta^2) + 1 = (1 + o(1)) n \/ Q . $
Here $Q = o(n)$ since $a = o(L)$. This gives the claimed load per position.

Color the other layers in any order, capping the total load of a color at $D_0 = ⌈ 4 N \/
Q ⌉$. At most $Q \/ 4$ colors are full, and at most $Delta^2$ are excluded by distance.
The already colored neighbors of the next vertex have distinct colors. For each such
neighbor color, at most $Delta D_0$ colors have previously occurred opposite it on a
completed edge. Avoiding those colors too excludes at most another $Delta^2 D_0$. These
bounds sum to less than $Q$ by its choice. Thus this coloring succeeds.

Tensor each base permutation with each cyclic shift of the suffix. All ordered pairs of
full colors are covered, using at most $Q 2^(4 a')$ permutations with correction rank at
most $2^(- A a') Q$ each. In each matrix assign every nonzero entry to one covering
permutation. The entries assigned to a fixed permutation use each full color at most once
at either end, by uniqueness of the edge color pairs. Take the submatrix of the
permutation with just these input and output colors. It contains precisely the assigned
matching. Scale its rows by the entry weights, place them and the columns at their
original indices, and fill with zeros elsewhere. Apply these same operations to the local
and correction matrices. The support bound passes to the local matrix and the correction
rank cannot increase. Summing and taking column bases for the resulting corrections gives
total inner dimension at most
$ m_0 Q^2 2^((4 - A) a') <= n 2^(- 11 a') <= n \/ L^10 . $
This proves the reduction.

== Two coordinate systems

Use
$ C = 4(A + 20)\, quad D = ⌈ C sqrt(b a') ⌉\, quad t = ⌊frac(2^(- 18) b, D)⌋\, quad q = 2
t^2\, quad s = 4 t . $
Thus $t = Theta(sqrt(x))$, $log t <= a'$, and $s = o(b)$. All subsequent estimates are
for sufficiently large $n$. Write $B = ⌈ t \/ 2 ⌉ D <= 2^(- 18) b$. We use rational
$b$-by-$b$ matrices $R_0\, R_1$ with $R_0 = I$ and $‖ R_i^⊤ R_i - I ‖_("op") <= b^(- 2)$.
Require also that for any two vectors $p_0\, p_1$, each supported on at most $B$
coordinates,
#[
#set math.equation(numbering: "(1)")
$ frac(1, 2) (‖ p_0 ‖^2 + ‖ p_1 ‖^2) <= ‖ R_0^⊤ p_0 + R_1^⊤ p_1 ‖^2 <= 2(‖ p_0 ‖^2 + ‖ p_1
‖^2) . $ <eq:local-frames>
]
All undecorated vector norms are Euclidean.

To see existence, first take a uniformly random orthogonal matrix $O$ (equivalently,
orthonormalize independent standard Gaussian columns). For fixed unit vectors $u\, w$ the
inner product $w^⊤ O u$ has the law of the first coordinate of a uniform unit vector. Its
odd moments vanish and its moment of order $2 r$ is
$ frac(1 dot.op 3 ⋯(2 r - 1), b(b + 2) ⋯(b + 2 r - 2)) . $
Indeed a standard Gaussian has independent direction and radius, and these numerator and
denominator moments of one coordinate and the radius follow by integration by parts. The
exponential series is therefore bounded at any real $z$ by $exp(z^2 \/ (2 b))$. Taking $z
= ± b \/ 4$ gives probability at most $2 exp(- b \/ 32)$ of magnitude at least $1 \/ 4$.

On each support of size $B$, a maximal $1 \/ 8$-separated set on the unit sphere is a net
of size at most $17^B$, by packing disjoint open balls of radius $1 \/ 16$ in the ball of
radius $17 \/ 16$. The union bound over both net points and both supports costs a factor
at most $(17 e b \/ B)^(2 B)$. Its natural logarithm is below $b \/ 64$ since $B \/ b <=
2^(- 18)$. Thus some $O$ has all these inner products below $1 \/ 4$ in magnitude. The
supremum over supported unit vectors is at most $1 \/ 3$. Indeed approximating both
vectors within their supports changes the product by at most $2 \/ 8$ times that same
supremum. Expanding squares now gives #eq(<eq:local-frames>) for $I\, O$ with constants $2
\/ 3\, 4 \/ 3$.

Rounding entries of $O$ to a grid of mesh $b^(- 6)$ perturbs the matrix in operator norm
by at most $b^(- 5)$, leaving both required tests valid. Enumerate all grid matrices in
$[- 2\, 2]^(b times b)$ until one works as $R_1$. Test both inequalities on every pair of
supports by positive semidefiniteness of rational matrices. One may check all principal
minors, also for the two bounds on $R_1^⊤ R_1$. This costs $2^("poly" (L))$ bit time using
polynomial space. For each successful $R_i$ there exists an orthogonal $O_i$ within $b^(-
2)$ in operator norm, by replacing its singular values by one. Only the rational matrices
are needed in the algorithm. We call each coordinate system a frame.

== Discrete velocities and two matchings

We construct a finite set $V$ of labels with vectors $z(d) in (bb(Z) + 1 \/ 2)^b$ for $d in
V$. We need the following properties.

+ All vectors have norm at most $100 s sqrt(b)$. Each change of coordinate signs acts on
  labels, preserving the copy number of a vector. In particular write $- d$ for the
  antipode.

+ In each frame $i$ there is a permutation $P_i$ on labels commuting with the antipode.
  Except on a fraction at most $epsilon = 2^(- (A + 8) a')$ of labels it satisfies
  $ ‖ z(P_i d) - R_i z(d) ‖ <= 3 sqrt(b) . $
  Call the labels satisfying this test good in that frame.

+ Put $h(d) = z(d) - frac(1, 2) bold(1) med (mod med t)$. There is a joint law of two
  individually uniform labels $d\, u$ under which each prescribed value of $h(d) + h(u)$
  has probability at least $1 \/ (8 t^b)$.

*Discretization.* Draw a Gaussian $X$ of covariance $s^2 I$ and mean zero. Round it to the
center of its unit tile, taking half-integral centers. Keep just tiles whose centers
satisfy the norm bound. The discarded mass is $exp(- Omega(b))$, since the rounding moves
a point by at most $sqrt(b) \/ 2$ and $bb(E) exp(‖ X ‖^2 \/ (4 s^2)) = 2^(b \/ 2)$. There
are at most $T_0 = (1024 s)^b$ retained tiles. Indeed they fit in the ball of radius $(100
s + 1) sqrt(b)$, and the volume of a radius-$r$ ball is at most $(sqrt(2 pi e) thin r \/
sqrt(b))^b$, by integrating $exp(- b ‖ x ‖^2 \/ (2 r^2))$. Enumeration can keep only
prefixes admitting a completion, tested by filling the remaining coordinates with halves.

Take the integer
$ F = 2^((A + 20) a' + 20) T_0 q^b . $
Give each retained tile of mass $m$ an integer multiplicity in $[F m - 2\, F m]$,
nonnegative and identical throughout each sign orbit. Use one label per copy. This makes
the sign action free since no coordinate is zero. We have $F \/ 2 <= | V | <= F$. Treating
a copy as capacity $1 \/ F$, the total rounding loss on retained tiles is at most $2 T_0
\/ F$. Our base colors will be
$ (y\, d) in cal(T) times V\, quad g = q^b | V | . $
In particular
$ log g <= (A + 20) a' + 20 + b(14 + 5 log t) <= L \/ 4\, $
since $log t <= H_(*)$ and $a' = o(L)$. Thus all copy and tile counts are polynomially
bounded.

For a deterministic choice of multiplicities, use a certified nonnegative lower estimate
of $m$ within $1 \/ F$, multiply by $F$ and round down. The estimate can be shared across
the sign orbit. To get it, integrate the one-dimensional exponential series on each
coordinate interval. The magnitude of its argument is bounded by $J = O(b)$ and the
uniform error through degree $r$ is at most $e^J (e J \/ (r + 1))^(r + 1)$, by Taylor's
formula and the factorial bound. Together with rational intervals for the normalizing
constant this gives probabilities within intervals of width $1 \/ (b F)$ using $"poly"
(L)$ terms and bits. For example compute $pi$ from $pi \/ 4 = 4 arctan(1 \/ 5) - arctan(1
\/ 239)$ by alternating series and use bisection for square roots. Intersect the
coordinate intervals with $[0\, 1]$ before multiplying. The widths then add as an upper
bound.

*Matching a rotation.* The joint law of $X\, O_i X$ has the required Gaussian marginals.
Whenever both tiles survive, their centers obey the good-label distance test. The two
rounding displacements cost at most $(1 + ‖ R_i ‖_("op")) sqrt(b) \/ 2$, and the rotation
error costs at most $b^(- 2) (100 s + 1) sqrt(b)$. Delete pairs with a discarded endpoint
and trim excess over the rounded capacities first at one end and then at the other. The
total lost mass is at most $2 exp(- Omega(b)) + 4 T_0 \/ F <= epsilon$, since $a' = o(b)$.
Split mass among copies up to their capacities, retaining at least $1 - epsilon$.

Use a bipartite graph on antipodal pairs of labels on both sides. Include an edge if some
orientation satisfies the distance test. Its negative then works as well. Pooling the
preceding mass by antipodal pairs and scaling it by $F \/ 2$ gives a fractional matching
of size at least $(1 - epsilon) F \/ 2 >= (1 - epsilon) | V | \/ 2$. Bipartite matching
integrality gives an ordinary matching of at least this size. For example use integral
augmenting paths in the unit-capacity matching network until there is no path. The
reachable set then gives a cut of that value, also bounding every fractional matching.
Orient matched pairs along a good edge and its negative and complete the unmatched pairs
arbitrarily respecting antipodes. This constructs $P_i$ by rational tests and matching
alone.

*Coupling the residues.* Write $f$ for the density of a single Gaussian coordinate. Its
density reduced modulo $t$ is between $1 \/ (2 t)$ and $3 \/ (2 t)$. Indeed at any fixed
offset the sum of translates, multiplied by $t$, is a grid sum for the integral of $f$. On
each interval the error is bounded by $t$ times the variation there, so total error is at
most $2 t \/ (s sqrt(2 pi)) < 1 \/ 2$. The same bounds hold at variance $2 s^2$.

Let $p(i)$ be the probability that the floor of a coordinate has residue $i$ modulo $t$.
It lies in this same interval. On two residues use joint masses
$ frac(p(i) + p(j) - 1 \/ t, t) . $
They are nonnegative, with both marginals $p$. Their sum residue is uniform, because on
each cyclic antidiagonal both copies of $p$ sum to one. Independently couple the residues
this way in each coordinate, then independently sample the Gaussian vectors conditional on
their residues.

Even given any residue vector, the probability of retaining a Gaussian tile is at least $1
\/ 2$. For one coordinate the function $x^2 f(x)$ is bounded by $4 s^2$ times the density
of variance $2 s^2$, by direct comparison. Thus each conditional second moment is at most
$12 s^2$ by the residue bounds. Apply Markov's inequality to the squared norm and include
rounding. Since the two vectors are conditionally independent, each sum residue retains
joint mass at least $1 \/ (4 t^b)$ with both tiles kept. Trimming to the rounded
capacities at both ends costs at most $4 T_0 \/ F < 1 \/ (8 t^b)$ in total. Split mass
among copies as before, increase their capacities to $1 \/ | V | >= 1 \/ F$, and fill the
unused margins by any coupling (they have equal remaining totals). This proves the third
property. The algorithm will use the existence of this law without having to compute it.

== Approximate one run and control every path

Take $t$ steps, using frame $i = j med mod med 2$ at step $j$ for $1 <= j <= t$. Within
this step and for $J ⊆ { 1\, …\, b }$, let $sigma_J$ flip the coordinates of $J$ on
labels. Define a transition
$ T_J (y\, d) = (y + z(d) - z(u)\, u)\, quad u = P_i^(- 1) sigma_J P_i d . $
The displacement is integral. These transitions give a free action of the binary group,
since displacements telescope and the sign action is free. The exact step uses the full
set $J$ and then resets the label by $(y\, u) mapsto(y\, - u)$. The antipode property
gives $u = - d$, so the step adds $2 z(d)$ to the position and leaves the input label
intact.

*A sparse set of flips.* On each orbit, identified with ${ 0\, 1 }^b$, the Walsh
characters $chi_xi (J) = (- 1)^(| J ∩ xi |)$ form an orthogonal basis by pairwise
cancellation. On character $xi$ the eigenvalue of translation by $J$ is $chi_xi (J)$. In
particular the full flip has eigenvalue $(- 1)^m$ where $m = | xi |$.

Interpolate these last values at the $D + 1$ integers nearest $b \/ 2$, breaking ties
downwards, by a rational polynomial $p$ of degree at most $D$ (eventually $D < b$). Since
$m = sum_(j = 1)^b (1 - chi_xi ({ j })) \/ 2$, expanding $p(m)$ and reducing sign squares to
one expresses it as a linear combination of $chi_xi (J)$ with $| J | <= D$. Use this
combination of $T_J$ as the approximation to the full flip. The eigenvalues agree
throughout the interpolation range. Hence the relative rank of the difference, on every
orbit and on all colors, is at most
$ Pr_(m ∼ "Bin" (b\, 1 \/ 2)) { | m - b \/ 2 | >= D \/ 2 } <= 2 exp(- D^2 \/ (2 b)) <=
epsilon . $
The middle inequality follows by bounding the exponential moment of $m - b \/ 2$ at $z$
by $cosh(z \/ 2)^b <= exp(b z^2 \/ 8)$ and using $z = ± 2 D \/ b$.

Before applying the reset, zero every row and column of this approximation whose label
fails the good-label test in frame $i$. Deleting rows and then columns increases the
difference rank by at most $2 epsilon g$. Now apply the same reset as in the exact step.
Thus the rank cost per step is at most $3 epsilon g$. By telescoping products (rank cannot
increase under multiplication on either side), the rank cost for a whole run is at most $3
t epsilon g$. The exact run adds $2 t z(d)$.

*Path bound.* For each nonzero entry of the approximate product some path of nonzero
entries contributes. Fix any such path with labels $d_0\, …\, d_t$, recorded after the
respective resets. Put $w_j = (- 1)^j z(d_j)$. At step $j$ in frame $i$, both endpoints
$d_(j - 1)\, - d_j$ of the transition before the reset are good, and the difference
$ e_j = (- 1)^(j - 1) (z(P_i d_(j - 1)) - z(P_i (- d_j))) $
is supported on at most $D$ coordinates. Consequently
$ w_(j - 1) - w_j = R_i^⊤ e_j + f_j\, quad ‖ f_j ‖ <= 14 sqrt(b) . $
Indeed $e_j$ differs from $R_i (w_(j - 1) - w_j)$ by at most $6 sqrt(b)$. Applying $R_i^⊤$
costs a norm factor at most two, and $‖ R_i^⊤ R_i - I ‖_("op") <= b^(- 2)$ contributes at
most $200 s sqrt(b) \/ b^2$ additional error.

Sum the $e_j$ over steps of parity $i$ to get $p_i$, supported on at most $B$ coordinates.
The sum without alternating signs telescopes, so
$ ‖ R_0^⊤ p_0 + R_1^⊤ p_1 ‖ <= ‖ w_0 - w_t ‖ + 14 t sqrt(b) <= 214 s sqrt(b) . $
The two sides of #eq(<eq:local-frames>), used successively on $(p_0\, p_1)$ and $(- p_0\,
p_1)$, imply $‖ R_1^⊤ p_1 - R_0^⊤ p_0 ‖ <= 428 s sqrt(b)$. This change of sign gives
exactly the estimate needed for position. Indeed the actual displacement modulo $q$ is
represented by
$ sum_(j = 1)^t (z(d_(j - 1)) + z(d_j)) & = sum_(j = 1)^t (- 1)^(j - 1) (w_(j - 1) - w_j)\
 & = R_1^⊤ p_1 - R_0^⊤ p_0 + sum_(j = 1)^t (- 1)^(j - 1) f_j . $
Its norm is at most $442 s sqrt(b)$, uniformly over paths.

== Covering all ordered pairs

Fix any cyclic ordering of $V$. Precede a run by a cyclic shift of the label, writing $d$
for the shifted label. Permute labels by some $pi$ between this run and a second run. In
the exact composition the two runs together add
$ 2 t(z(d) + z(pi d)) = 2 t(h(d) + h(pi d) + bold(1)) med (mod med q)\, $
where multiplication by $2 t$ embeds residues modulo $t$ as multiples of $2 t$ modulo $q
= 2 t^2$. Allow any final adjustment in ${ 0\, …\, 2 t - 1 }^b$ to position and any final
cyclic shift of the label. If we realize every sum residue $h(d) + h(pi d)$ for every
starting label, these final choices cover all ordered pairs.

We show how to do so with few choices of the initial shift and $pi$. Consider the coupling
of uniform labels proved above. Multiplying its matrix by $| V |$ gives a doubly
stochastic matrix, hence a convex combination of permutation matrices. To see the latter,
its support admits a perfect matching by the fractional matching argument. Subtract the
minimum weight on that matching along its edges and renormalize if mass remains. Each
repetition removes at least one edge. Draw $pi$ from the resulting distribution.
Independently choose the initial shift uniformly. For any fixed starting label this
realizes exactly the coupling on $(d\, pi d)$. Consequently some choice covers at least a
$1 \/ (8 t^b)$ fraction of any remaining list of pairs (starting label, desired sum
residue).

Initially include all $| V | t^b$ such pairs. At each iteration try every initial shift.
Give edge $(d\, u)$ of a complete bipartite graph on copies of $V$ weight one if the
inverse shift of $d$ together with $h(d) + h(u)$ is still listed, and zero otherwise. The
total weight of a perfect matching counts exactly the pairs covered by its permutation for
this shift. Find a maximum cardinality matching on the edges of weight one, then extend
arbitrarily to a perfect matching. This maximizes weight. Take the best score over shifts
and delete the covered pairs. The remaining count contracts by a factor at most $1 - 1 \/
(8 t^b)$. Thus $O(t^b log g)$ choices suffice. Including the $(2 t)^b | V |$ final choices
gives $O(g log g) <= g 2^(4 a')$ permutations for large $n$.

In each permutation replace both runs by their approximations, keeping the other
transitions exact. The resulting matrix is supported at distance at most
$ 884 s sqrt(b) + 2 t sqrt(b) <= 4000 t sqrt(b)\, $
by the path bound and the final adjustment. Its difference from the exact permutation has
rank at most $6 t epsilon g <= 2^(- A a') g$. This supplies the family used in the
reduction.

*Arithmetic and uniformity.* The family, graphs and matrices above have polynomial size.
The frame search enumerates just one candidate and support test at a time. Walsh
coefficients can be computed by summing the interpolated eigenvalues against each
character and dividing by $2^b$, by orthogonality. Interpolation at consecutive integers
uses a common denominator dividing $D !$ and gives values of polynomial bit length on ${
0\, …\, b }$. Products of the step matrices may multiply their common denominators once
per step. Entry magnitudes grow by at most a factor $g$ times the largest absolute factor
entry per multiplication. The polynomially many input denominators and summands in the
reduction also cost polynomially many bits. Finally exact elimination gives a column basis
of each correction and the coordinates in that basis in polynomial bit time and space.
After clearing denominators the required ratios of minors have polynomial bit length by
the determinant bound, and one may use fraction-free elimination. All searches and tests
are deterministic. Only the frame search requires the stated allowance beyond polynomial
time. This proves Lemma~#number(<lem:localization>).

= Interpolation with recursive cuts <sec:cuts>

We now implement one affine check query after the high-occurrence guesses. The
construction below accounts for all assignment sums needed by the greedy procedure. We
first specify #emph[where] an assignment may be read, then explain how to handle the terms
that would violate this rule.

== Copying the local part of a clause

For each clause $e$ and position $j <= k$, write its literal failure factor as $c_(e j) +
(A_j x)_e$. For a positive literal $x_i$ this is $1 - x_i$, for a negative literal it is
$x_i$, and for an unused position it is $1$. Thus
$ f_e (x) = product_(j = 1)^k (c_(e j) + (A_j x)_e) . $
Apply Lemma~#number(<lem:localization>) to the $A_j$ and $H$. Their support graph
satisfies its hypotheses by @sec:reduce. Write $A_j = S_j + U_j V_j$, $H = S_H + U_H V_H$.
Stack the $V_j$ vertically as $V$, introduce $y = V x$ with parts $y_j$, and introduce $Y
= V_H f$. The sum of the lengths of $y$ and $Y$ is $r <= n \/ L^10$.

Keep one product for clause $e$ at its own position for computing $Y$. In addition, for
each nonzero $(S_H)_(i e)$ make a separate copy of its product #emph[centered at check
$i$]. Thus the $i$th check input is a constant plus $(U_H Y)_i$ and a linear combination
of products centered there. In a product the $j$th factor is
$ c_(e j) + (S_j x)_e + (U_j y_j)_e . $
Matrices may have become dense, which creates only polynomially many copies. A read is an
occurrence of a nonzero entry of $S_j$ in one particular product. The torus distance from
its center to the variable it reads is at most $8000 t sqrt(b)$, by the triangle
inequality for the two local matrices. The $U\, V$ factors will be handled algebraically.
We need no locality for them.

== A separate exceptional set for each read

Partition some of the $b$ torus coordinates into disjoint blocks $B_j$ of sizes $b_j = ⌊ b
\/ 2^(j + 1) ⌋$ for $0 <= j < s = ⌈ log v ⌉$. Ignore leftover coordinates. In this section
$s$ denotes the recursion depth. We have $b = Omega(L \/ ell)$ and $v = O(sqrt(L) \/ ell)$
by #eq(<eq:condition>), so $v = o(sqrt(b))$ and $b_j = Theta(b \/ 2^j)$. For offset $omega
in cal(T)$ and position $d$ define
$ F_j (d \, omega) = sum_(u in B_j) (frac("dist"_q (d_u\, omega_u), q) - 1 / 4)\, quad R =
⌈frac(2^18 sqrt(b ell_(*)), t)⌉ = Theta(sqrt(b) \/ v)\, $
where $"dist"_q$ is cyclic distance and $ell_(*)$ is the upper log estimate in
@sec:localization. Mark a read bad at $omega$ if the scores of its center and its variable
differ by more than $R$ in #emph[some] block.

#statement("Lemma")[
Each read is bad at a fraction at most $L^(- 4)$ of all offsets. For each fixed offset and
a uniform position, the block scores are independent and symmetric about zero, and
$ Pr(| F_j | <= R) = O(2^(j \/ 2) \/ v) . $

] <lem:bands>

#emph[Proof.] For fixed positions and uniform offset, a block difference is a sum of
independent centered terms. Each is bounded in absolute value by the corresponding cyclic
displacement divided by $q$. The sum of squared bounds is at most $8000^2 t^2 b \/ q^2$
even when the whole displacement lies in this block. Hoeffding's bound and a union bound
give
$ 2 s exp(- frac(R^2 q^2, 2 dot.op 8000^2 t^2 b)) <= L^(- 4) $
for large $n$, since $q = 2 t^2$. The exponential estimate follows also by bounding the
moment of a centered term in $[- c\, c]$ at $lambda$ by $cosh(lambda c) <= exp(lambda^2
c^2 \/ 2)$.

Now hold the offset fixed. Disjoint blocks give independence. A shift by $q \/ 2$ reverses
the sign of a coordinate's contribution. With constant probability its magnitude is at
least $1 \/ 8$. Except with probability $exp(- Omega(b_j))$, at least $Omega(b_j)$
coordinates have such magnitude by the same tail bound applied to indicators. Condition on
magnitudes and all other signs. On these $m' = Omega(b_j)$ coordinates the signs are
independent fair bits. The subsets of positive signs giving a sum in any interval of
length less than $1 \/ 4$ form an antichain, since changing one minus to plus increases
the sum by at least $1 \/ 4$. A random permutation prefix chain meets it at most once and
contains each particular subset with probability at least $1 \/ binom(m', ⌊ m' \/ 2 ⌋)$.
Thus the interval has probability $O(1 \/ sqrt(b_j))$ by the central binomial bound.
Covering the band by $O(R + 1)$ intervals proves the claim.~#h(1fr)$square.stroked$

Number the $N = q^b$ offsets from $1$ to $N$. With a single interpolation variable $T$,
multiply each read by its own polynomial
$ d_("read") (T) = product_(i "bad for this read") (1 - T \/ i) . $
At $T = 0$ every copy is correct. At $T = i$ only reads close in score on #emph[every]
block can survive. For instance, if a read is bad only at offsets 2 and 5, its multiplier
is $(1 - T \/ 2) (1 - T \/ 5)$. At offset 2 the constant term vanishes, but the linear
term in $T - 2$ still requires the variable. Ignoring such terms would change the count.

Let $d_(*)$ be the largest actual multiplier degree, or zero in the absence of reads.
Substitute the deformed products into $Y$ using the products at the clauses themselves.
Use the other copies in $S_H f$. At all $T$, substitute $y = V x$. For each marker
coefficient in #eq(<eq:lift>), the sum over all assignments now has degree at most $K k
d_(*)$ in $T$. Indeed a product has degree at most $k d_(*)$ and the two parts of a check
input are added. Hence it suffices to compute Taylor coefficients at all offsets through
order
#[
#set math.equation(numbering: "(1)")
$ h = ⌊ K k d_(*) \/ N ⌋ = O(n \/ L^3) . $ <eq:jet>
]
The $N(h + 1)$ data determine the polynomial uniquely by Hermite interpolation. The
difference of two fits would have more roots counted with multiplicity than its degree. In
particular we can recover the value at zero. The exceptional set is charged separately to
each read in this degree calculation. No single offset has to work for all reads.

== Eliminating the long-range dependencies

Fix one index $i$. Work in $bb(Q) [P\, z] \/ (P^(K + 1)\, z^(h + 1))$ with $z = T - i$,
allowing additional formal variables. We give an exact identity before summing
assignments. For a read of $x_l$ use
$ d_("read") (i) x_l + (d_("read") (i + z) - d_("read") (i)) u_l $
times its matrix entry. The vector $u$ will eventually be set to $x$. Each occurrence of
$u$ costs at least one degree in $z$. Only the constant part reads an actual assignment.
It obeys every block bound. Leave $y$ and $Y$ formal as well.

Write $hat(f)_e$ for the resulting product centered at $e$. Define $Q_e = (V_H)_(dot.op e)
hat(f)_e$. Write $hat(s)_j$ for check $j$'s input computed using the copies centered at
that check and formal $Y$. We need the substitutions, in order,
$ Y arrow.l sum_e Q_e\, quad y arrow.l V x\, quad u arrow.l x . $
The first right-hand side can itself depend on $u\, y$.

Introduce auxiliary vectors $D\, E$ of the same lengths as $Y\, y$, respectively. For
multi-indices use $X^alpha = product_l X_l^(alpha_l)$, $| alpha | = sum_l alpha_l$ and
$alpha ! = product_l alpha_l !$. Fix a target $(mu\, beta\, alpha)$ with $| mu | <= K$, $|
beta | <= k K$, $| alpha | <= h$. Form the product
#[
#set math.equation(numbering: "(1)")
$ underbrace(product_j B(P\, hat(s)_j), "one factor per check") med underbrace(product_e
exp(D dot.op Q_e), "one per clause") med underbrace(product_(l = 1)^n x_l^(alpha_l) exp(E
dot.op V_(dot.op l) x_l), "one per variable") . $ <eq:paired>
]
Use $0^0 = 1$. The exponentials denote formal series, needed only through finite degrees.

#statement("Lemma")[
Extract the coefficient of $Y^mu D^mu y^beta E^beta u^alpha$ in #eq(<eq:paired>), multiply
by $mu ! beta !$, and sum over targets. This implements all three substitutions modulo the
two truncations.
] <lem:pair>

#emph[Proof.] The $[D^mu]$ coefficient of the middle product is $(sum_e Q_e)^mu \/ mu !$.
Pairing with $[Y^mu]$ inserts the first substitution while leaving the others formal. The
last product similarly inserts $(V x)^beta$ and supplies $x^alpha$ for $u^alpha$. Total
degree in $Y$ is at most $K$ under the marker cap. Once $Y$ is replaced, total degree in
$y$ is at most $k K$ since every check input is built from degree-$k$ products. The bound
on $| alpha |$ follows from the $z$ cap. These bounds apply to the matched coefficients,
even if other monomials in the product have larger degrees.~#h(1fr)$square.stroked$

For example, a mixed term $Y_1 Y_2$ needs one contribution to each coordinate. Extracting
$D_1 D_2$ supplies all ordered choices of two clauses, including a common source. For
$Y_1^2$ extracting $D_1^2$ and multiplying by $2 !$ restores the correct multiplicities.
This avoids storing the joint assignments to the contributing clauses.

*One scalar grid point at a time.* For related polynomial-space techniques see
#link(<bib-OD>)[\[7, Appendix~A\]]. Coefficient extraction commutes with the assignment
sum. Write $X$ for all five vectors and $eta$ for their combined target. For a polynomial
or formal series $A$ use
#[
#set math.equation(numbering: "(1)")
$ [X^eta] A = frac(1, eta !) sum_(0 <= p <= eta) (- 1)^(| eta | - | p |) binom(eta, p)
thin [w_0^(| eta |)] A(w_0 p)\, $ <eq:grid>
]
where the order and binomial are componentwise. On total degree $| eta |$, the product of
forward differences kills any monomial smaller in one coordinate and gives $eta !$ on the
target. Extracting the total degree first makes the identity valid even in the presence of
higher terms. Use all formal coordinates at $w_0 p$ before truncating to that scalar
degree. Each exponential argument contains a scaled $D$ or $E$ and thus has positive
scalar order, so at most $| eta |$ powers are required. No multivariate table indexed by
exponent vectors needs to be stored.

Both the number of targets and the number of points for one target are bounded by a fixed
power of
$ (k K + 2)^r binom(n + h, h)\, quad r <= n \/ L^10 . $
Indeed each rank coordinate has polynomial range and the $n$ direct coordinates have
total at most $h$. A grid index is just a subindex. Generate multi-indices by extending
only prefixes whose sum obeys the corresponding cap. This avoids scanning $(h + 1)^n$
tuples for the direct coordinates. The logarithm of this bound is $O(n \/ L^9 + h log(2 +
n \/ h)) = o(n \/ v)$ by #eq(<eq:jet>), interpreting the second summand as zero for $h =
0$. Each scalar computation now uses only three polynomially bounded degrees, in $P\, z\,
w_0$.

== Summing the assignments in polynomial space

At a fixed offset, target and grid point, every factor in #eq(<eq:paired>) is centered at
a vertex. The only assignment dependencies are on variables within score difference $R$ of
its center in every block. In particular a distant higher-order read has already become a
scalar multiple of a power of $w_0$. Its assignment dependence is accounted for by the
fixed powers in the variable factors.

At depth $j$, start with the remaining free variables and a list of factors. Earlier
shared choices stay pinned.

+ Enumerate the settings of remaining variables with $| F_j | <= R$. For each setting,
  split the other free variables by their strict score signs.

+ Send each factor to the child of its center's sign, choosing plus at zero. A free
  variable that it still reads must go to the same child. Indeed a variable of opposite
  sign outside the band would differ by more than $R$.

+ Multiply the two child sums and add over the settings. At depth $s$ enumerate the
  remaining assignments directly.

A factor for a newly pinned variable is sent exactly once like any other factor. Empty
products equal one, and unused free variables are still summed. The disjointness of the
remaining variable sets proves the recursion by distributivity.

In the language of the opening example, let $u$ range over the shared settings at this
call. Each child returns one polynomial per setting, say $A(u)$ or $B(u)$. The parent
needs only $sum_u A(u) B(u)$. For fixed ancestor choices and interpolation data, one
evaluation of $A(u)$ serves every assignment internal to the other child. We may
discard it after multiplication. Storing a table for all contexts could cost too much
space, so the bound below charges for recomputation.

For a fixed path through $j$ levels, every remaining position had to satisfy a prescribed
strict sign outside the band in each earlier block. Each event has probability at most one
half under a uniform position. They are independent of each other and of the current band.
Multiplying the probability from Lemma~#number(<lem:bands>) by $2^(- j)$ and using the
upper load from Lemma~#number(<lem:localization>) bounds the number shared at this call by
$ O(n 2^(- j \/ 2) \/ v) . $
Similarly each leaf has $O(n 2^(- s)) = O(n \/ v)$ free variables. Summing the geometric
series, the total number of Boolean variables assigned along any path, including the final
enumeration, is $O(n \/ v)$. There are $2^s = O(v)$ sign paths. Counting also all
repetitions under different settings of shared variables, the traversal takes $2^(O(n \/
v))$ scalar operations up to polynomial factors. It can recompute child sums depth first
with only one recursion stack. Geometrically shrinking block sizes are important here.
They let the fraction in the current band grow like $2^(j \/ 2)$ while the remaining sign
region shrinks like $2^(- j)$.

== Bit costs and completion of the proof

#emph[Proof of Theorem~#number(<thm:main>).] All arithmetic after fixing the geometry is
rational. We detail the size bounds because the final modulus alone would give no
precision guarantee for intermediate divisions.

There are polynomially many matrix entries of polynomial bit length and polynomially many
copies. A common denominator for these entries, the multiplier coefficients and their
Taylor translates has polynomial bit length, by multiplying input denominators and powers
of $N !$. In #eq(<eq:lift>) and #eq(<eq:paired>) the binomial and exponential factorials
have polynomial arguments. The grid entries and scalar powers do as well. In a distributed
term of any scalar product we use only polynomially many base coefficients, since there
are polynomially many factors, the depth of nested powers is constant, and each power is
polynomial. Thus a polynomial power of the common denominator times polynomial powers of
the relevant factorials clears every such term, also in partial products. Absolute
numerators after clearing have polynomial bit length. There are at most $2^("poly" (n))$
distributed terms including the Boolean, target and grid sums, as one can specify every
choice in a distributed term in polynomially many bits. The same bit bounds therefore hold
for partial sums when using reduced fractions. This argument bounds the values stored. The
algorithm evaluates products by ordinary truncated scalar polynomial multiplication.

Hermite recovery is a rational linear system of polynomial dimension with polynomial-bit
entries. Use degree below $N(h + 1)$ to make it square. Exact elimination and the
determinant bound give polynomial bit complexity. At $T = 0$ sum the marker coefficients
and reduce the resulting integer as in #eq(<eq:lift>). Sum the disjoint guesses for an
unsigned query before greedy comparisons. Finally sum the signed term counts as integers.
Even a partial signed sum has polynomial bit length.

The costs for sparsification, guessing and the recursive traversal are each $O^ast (2^(O(n
\/ v)))$. The number of greedy queries, frame search time and total target and grid costs
per traversal setup contribute factors $2^(o(n \/ v))$. The number of offsets is
polynomial. All enumeration can stream, with polynomial space for the matrices, counters,
scalar polynomial arrays and recursion stacks. The only operations on the original
potentially large lists are fixed polynomial scans and the sparsification in
Lemma~#number(<lem:sparse>). This gives the claimed absolute input exponent.

For uniformity use upper integer bit lengths in place of logs in algorithmic parameters,
with the corresponding lower estimate where appropriate in a denominator. Constant-factor
changes preserve the estimates. For example compute $a$ with upper estimates throughout
and use $T = ⌊ n \/ L_(*)^2 ⌋$ for the light words. Use actual degrees, support tests and
rational matrix identities in every interpolation. Direct enumeration suffices if a
parameter is too small to define a step, the initial potential fails its test, or a
required construction fails. One may cap color, tile and label counts by $n$, test the
matching coverage explicitly and fall back if a cap fails. All the guarantees hold
eventually along each sequence obeying #eq(<eq:condition>). No advice about the hidden
constant or the rate at which $v$ diverges is needed.~#h(1fr)$square.stroked$

= Scope and further questions

The proof pays for constructing the separators on an arbitrary instance. It assumes no
partition supplied with the formula. The matrices that support the recursion need only be
local after a low-rank correction and at a particular interpolation point. The original
incidence graph need not have small separators.

One extension costs only a polynomial factor. To count models by Hamming weight, multiply
each variable factor in #eq(<eq:paired>) by $u_0^(x_l)$ for a new scalar $u_0$. Each
variable factor occurs once. Keep degree through $n$, use ordinary unweighted counts for
the greedy choices, and perform interpolation and final modular recovery coefficient by
coefficient. This gives minimum-cardinality models and, by adding unit clauses while
preserving the original weight target, a witness. In particular it applies to Hitting Set
when $n$ counts ground elements and $k$ bounds edge size.

For arbitrary width the proof loses its control of the local degree and of the
interpolation order. In particular it leaves open a running time of $O^ast (2^(O(n \/ log
log n)))$ for polynomially many unrestricted clauses. Even reaching width $Theta(log n)$
for subexponential counting would require an improvement over #eq(<eq:condition>). A
concrete question is whether one can control the deformation degree of a complete clause
without adding the separate degree bounds of its literal positions.

#heading(level: 2, numbering: none)[Methods and contributions] <methods>

Astraea proposed solving groups once and reusing their answers to improve the running-time exponent. The recursive cuts specify which values a group must expose at its boundary. OpenAI Codex developed the signed sparsification, interpolation and running-time arguments, drafted the paper and formalized selected results in Lean 4.

*Finite check of recovery.* The companion script `check.py` takes $(x_0 or x_1) and(not
x_0 or x_2)$, with mutually exclusive failure bits $f\, g$. One evenness test on $5 f + 3
g$ suffices. The odd multiplicities make truncation nontrivial. With two supplied rank-one
corrections it computes Taylor coefficients through order two at eight points, pairs
coefficients directly and recovers the lifted sum $36$. Reduction modulo $16$ gives the
four models. Dropping higher-order reads across a cut changes recovery on this example.
The example uses explicit coefficient tables and enumeration. It skips matrix
construction, scalar extraction and recursive summation.

*Formal coverage.* Lean checks first-failure subtraction, the mass inequalities under their
local hypotheses and reverse decoding of a live path. It also checks exact integer
recovery from the truncated parity expansion. For arbitrary recursion depth, the cut
traversal equals exhaustive summation under the locality and algebraic hypotheses.
Lean also checks that components with equal sums for every boundary setting are
interchangeable whenever the exterior ignores their private bits.
The geometric construction, interpolation algorithm and complexity bounds remain
written arguments. The full algorithm has yet to be implemented or formally verified.

#heading(numbering: none)[References]

#block[\[1\] Chris Calabro.
#link("https://cseweb.ucsd.edu/~ccalabro/dissertation_single_spaced.pdf")[#emph[The
Exponential Complexity of Satisfiability Problems]]. PhD thesis, University of California,
San Diego, 2009. See Theorem 5.15.] <bib-Calabro>

#block[\[2\] Marcelo Campos and Wojciech Samotij.
#link("https://arxiv.org/abs/2408.06617v2")[#emph[Towards an optimal hypergraph container
lemma]]. arXiv:2408.06617v2, 2024. See Theorem E and Section 6.] <bib-CS>

#block[\[3\] Claude (Anthropic).
#link("https://github.com/anthropics/formal-math/tree/main/eth")[#emph[A $2^(o(n))$ Time
Algorithm for 3-SAT]]. Manuscript, October 2026.] <bib-Claude>

#block[\[4\] Hamed Hatami.
#link("https://www.cs.mcgill.ca/~hatami/expositions/ETH.pdf")[#emph[Refutation of the
Exponential Time Hypothesis]]. Lecture notes, 18 November 2026. See Lemmas 3.2--3.4.]
<bib-Hatami>

#block[\[5\] Russell Impagliazzo, Ramamohan Paturi and Francis Zane.
#link("https://doi.org/10.1006/jcss.2001.1774")[Which problems have strongly exponential
complexity?] #emph[Journal of Computer and System Sciences] 63(4), 512--530, 2001.]
<bib-IPZ>

#block[\[6\] Tomohiro Koana, Soh Kumabe and Jesper Nederlof.
#link("https://arxiv.org/pdf/2612.05927v2")[#emph[Subexponential-Time Algorithms for
$k$-Set Cover and Hamiltonicity via Containers]]. arXiv:2612.05927v2, 4 December 2026.]
<bib-KKN>

#block[\[7\] Ryan O'Donnell.
#link("https://www.cs.cmu.edu/~odonnell/some_eth_false_exposition.pdf")[#emph[Some
exposition of #emph[The Exponential Time Hypothesis Is False]]]. Manuscript, 30 October
2026.] <bib-OD>

#block[\[8\] OpenAI.
#link("https://github.com/openai/math/tree/main/preprints/The-Exponential-Time-Hypothesis-is-False-October-25-2026")[#emph[The
Exponential Time Hypothesis is False]]. Manuscript, 17 October 2026, revised 25 October
2026.] <bib-OpenAI>
