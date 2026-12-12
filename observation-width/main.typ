// Standalone Typst source. All fonts ship with Typst.
#let title = "The width of exact observation selection"
#let ink = rgb("#17465c")
#let pale = rgb("#eaf3f3")
#set document(title: title, date: datetime(year: 2026, month: 12, day: 7))
#set page(
  paper: "a4", margin: (x: 25mm, top: 24mm, bottom: 24mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 9pt, fill: ink)
    [Exact observation selection #h(1fr) Working draft · 7 December 2026]
    line(length: 100%, stroke: 0.4pt + ink.lighten(55%))
  },
)
#set text(font: "Libertinus Serif", size: 11pt, lang: "en")
#set par(justify: true, leading: 0.62em)
#set heading(numbering: "1.1")
#show heading: set text(fill: ink)
#show link: set text(fill: ink)
#let boxnote(body) = block(width: 100%, fill: pale, inset: 10pt, radius: 2pt, body)
#let tab(..args) = align(center, table(
  stroke: (x, y) => if y == 0 { (bottom: 0.6pt + ink) },
  inset: (x: 9pt, y: 5pt), ..args,
))
#align(center)[
  #text(9pt, tracking: 1pt, fill: ink)[WORKING DRAFT  /  7 DECEMBER 2026]
  #v(1pt)
  #text(22pt, weight: "bold")[The width of exact observation selection]
  #v(1pt)
  #text(13pt, fill: ink)[How large can a reusable summary of possible observations be?]
  #v(1pt)
  #block(width: 100%, breakable: false)[
    #set par(justify: false, leading: 0.4em)
    #set text(size: 10pt, fill: ink)
    *This paper has never been reviewed.* \
    See #link(<methods>)[Methods and contributions] for research and AI credits.
  ]
]

#set par(leading: 0.56em)
*Abstract.* A finite relation describes possible readings and the answers we
want to infer. We ask which subsets of readings determine the answers on the
entire relation. Suppose a layered binary automaton of width $r$ represents
the relation. We compile the Boolean function of successful subsets in the
same order. Put $M=binom(r,2)$. With one final answer bit, the exact worst
residual width is $2^M$. With answer bits interleaved among readings, it
is exactly $3^M+1$ for nondeterministic inputs. Partial deterministic
inputs attain the first bound and come within a constant factor of the
second, with a strict gap for even $r>=6$. Examples with only $O(r^2)$
accepted words attain both leading exponents.

= Two different decision problems

A possible world is a binary word of a fixed length $d$. Each position
is either an optional *probe* or a *target*. All targets together form the
answer. A menu $B$ chooses probe positions before any readings arrive.
For the nonempty set $L$ of possible worlds, define
$ F_L (B) = 1 quad "if and only if" quad
  forall x,y in L, quad (x|_B = y|_B ==> x|_T = y|_T), $
where $T$ is the target set and the bars mean coordinate restriction.
Thus the selected columns functionally determine the target columns.
A rare possible pair matters as much as a common one.

The input machine reads *world bits*. Its edges between consecutive layers
carry binary labels, one layer transition per bit. A word belongs to $L$ if
some path from an initial state to a final state spells it.
Width bounds the number of states at any cut. Equivalently, the indicator
of $L$ is a Boolean tensor train. Its factors are the two adjacency matrices
at each position, multiplied using disjunction and conjunction with the
initial and final state vectors. Here $r$ bounds these supplied dimensions.
No assumption about minimum real tensor rank is involved.

The output machine reads *purchase bits*, one for each probe in input
order. At a cut, fixing earlier purchases leaves a Boolean function on
later purchases, called a residual. Distinct residuals require distinct
deterministic states. Conversely, taking the residuals themselves as
states realizes that width by restriction. Count constant residuals too. Cuts are between purchase decisions.
Process intervening target positions before the next decision.

#boxnote[
  *Theorem.* For $r>=2$, let $W_("last") (r)$ and $W_("mixed") (r)$ maximize the
  number of residuals at one cut over all finite inputs of width at most
  $r$, with one final target or arbitrary target positions, respectively.
  Allow nondeterministic inputs. Then
  $ W_("last") (r) = 2^M, quad W_("mixed") (r) = 3^M+1. $
]

For example, eight input states suffice to force $2^28$ different
remaining purchase problems at one cut, even with one final target.
An explicit ordered diagram can therefore be large while a *single*
remaining problem still has a short description. The distinction
matters when choosing between answering one query and compiling for reuse.

#pagebreak()
#set par(leading: 0.62em)
= What the two copies must remember

Trim the machine to states on accepting paths. Fix the purchases made so
far. Run two copies through the prefix. At each purchased position demand
equal labels. At unpurchased probes allow every pair of labels. At targets
record any difference. Once a difference has occurred the final answers
must differ, irrespective of later labels.

For each unordered pair of current states, including equal states for now,
retain the largest applicable status in the following order.

#tab(columns: (auto, 1fr, 1fr),
  [*Status*], [*Prefix witnesses*], [*Failure on a matching suffix*],
  [Absent], [No surviving pair], [Never],
  [Agreeing], [Some pair, all agree on targets so far], [The two suffix targets differ],
  [Differing], [Some pair already differs], [Any compatible suffix],
)

Compatibility means that the two suffixes start at the indicated states,
end in acceptance and agree on every later purchase. Either ordering of
the endpoints works by exchanging copies. At fixed endpoints any compatible
suffix pair can follow any surviving prefix pair after alignment. This
proves the table. In particular a differing witness subsumes every agreeing
witness at the same pair. There is no need to remember which readings the
two prefixes shared.

To update the table, extend each present pair by all legal pairs of edges.
Carry disagreement forward, add it on unequal target labels, and combine
contributions by maximum. Start with all initial pairs agreeing. At the end
a differing entry witnesses failure. This gives an inductive implementation
of exactly the existence test above.

== Why diagonal entries cost almost nothing

Every live state has a prefix. Pairing that prefix with itself satisfies
every purchase made so far. Thus every diagonal is present. If a diagonal
ever differs, append the *same* accepting suffix on both sides. No later
purchase can repair that failure. Send the entire table to one rejecting
state. Otherwise all diagonals agree, leaving at most $3^M$ tables and
one extra state. Before a single final target only presence matters, and
the diagonals are fixed. Evaluate that target after the last purchase.
This proves both upper bounds, including the final cut where there are at
most two constant residuals.

== Compiling once and changing prices

Explore reachable tables, branching only on purchase decisions. Process
target positions without branching. Work is bounded by the appropriate
width bound times a polynomial in the explicit machine size, using ordered
dictionaries. No list of worlds is needed. Backward evaluation with cost
zero for skipping and the probe price for buying returns a cheapest good
menu. Give rejecting leaves infinite cost and disable unavailable choices.
An infinite optimum means no allowed menu succeeds. Store a minimizing branch to recover a
witness. For additive nonnegative rational prices this takes polynomial
bit work in the compiled graph and price input. A new price vector can
reuse the graph. Evidence restricting the worlds can instead be applied
by deleting incompatible input edges and trimming before compilation.
Report empty support separately if the evidence is inconsistent.

#pagebreak()
= A suffix that asks about one pair

We first describe a common ending for all lower bounds. At the cut let
the endpoints be $0,...,r-1$. From endpoint $v$ allow a choice of bit $b$.
Emit a one-hot vector of probe readings indexed by $(v,b)$ in vertex order,
mode zero before mode one. End with the single target bit $b$. At vertex
zero allow only mode zero. Retain the unused indicator as a constant zero.

This is deterministic as a recognizer of words. Until the pair of positions
for its own vertex, a path waits at that vertex and reads zeros. A one at
the first position selects mode zero. Otherwise require a one at the
second position and select mode one. A finished path emits only zeros
until the final target, which reports its mode. The first vertex can go
straight to finished zero on its required one. After the first vertex
there is one finished state. Processing the second can add a second
finished state just as its pending state disappears. Each later vertex
needs only its existing pending slot and the two shared finished states.
Thus at most $r$ states are live, including mid-pair cuts.

Suppose the prefix has no differing diagonal. To inspect $i<j$, purchase
every indicator except the two shown in a row below. Suffixes from
different endpoints can match only by hiding both ones. At a single
endpoint the two modes cannot match each other since at most one of
their positions is hidden.

#tab(columns: (auto, auto, 1fr),
  [*Test*], [*Hidden positions*], [*The menu fails exactly when*],
  [Presence], [$(i,0),(j,1)$], [The prefix pair is present],
  [Disagreement], [$(i,0),(j,0)$], [The prefix pair already differs],
)

The first test supplies different final targets. The second supplies
equal ones. Their two failure bits distinguish all three statuses.
For one final target only the first test is needed.

= Exactly one bit per pair for a final target

Initialize the endpoints by reading distinct fixed-length binary codes
as unpurchased probes. A trie of the codes has at most $r$ live states
per layer. Now give each unordered pair $i<j$ one optional probe.
Every transition stays at its current endpoint. At $i$ require zero,
at $j$ require one, and elsewhere allow both labels.

#boxnote[
  *Pair erasure.* Buying this probe removes precisely the possible match
  between $i$ and $j$. For any other two endpoints the sets of allowed
  labels intersect. The choices at successive probes are independent
  conditional on the endpoints, so one can realize all the required
  equalities along a pair of paths.
]

Buy the probes for any set of pairs to erase. Every one of the $2^M$
presence patterns is realized at the cut. The common suffix separates
any two by inspecting a coordinate on which they differ. This attains
the first bound exactly with width $r$ and binary labels throughout.

#pagebreak()
= All three statuses and the extra rejecting state

With targets interleaved among the probes we can prescribe each pair's status
independently. First initialize the endpoints by the unpurchased trie
from the previous section. At successive target positions emit the
binary code of the current endpoint, staying there. Every off-diagonal
pair is now differing. Every diagonal agrees. Call a table with all
diagonals agreeing *clean*.

+ Use a first bank of pair erasers to keep exactly the off-diagonal
  pairs prescribed differing.
+ For each $i<j$ insert a purchased probe. Zero acts as the identity
  everywhere. One is possible only from endpoint zero, where it has
  two possible successors, $i$ and $j$.
+ Use a last bank of erasers to remove exactly the pairs prescribed
  absent.

In the middle step the two copies must read the same label. Two zeros
preserve everything. Two ones start at the same endpoint, where only
agreeing witnesses exist. They supply an agreeing witness at $i,j$
and preserve cleanliness. Thus every pair becomes present while the
set of differing pairs stays fixed. Induction covers paths taking
several of these transitions. The last erasers leave the prescribed
table. Append the common suffix. Its two tests distinguish all $3^M$
clean tables.

*One more residual.* Before the trie insert a probe followed by a
target that repeats its bit. Merge both branches into the trie root.
This costs width two. Buying the probe leaves all the arguments intact.
Skipping it gives permanent failure since two worlds can differ on
that bit and be identical thereafter. Buying every suffix indicator
succeeds from every clean table. It identifies the endpoint and final
bit, and two prefixes ending together agree on all earlier targets.
This separates the extra residual and proves equality.

== A partial deterministic input of the same width

A partial deterministic machine starts at one state and has at most
one successor per state and label. Keep the extra initial probe.
In the endpoint target codes let zero and one share a code, with all
others distinct. Reserve the pair $e_* = {0,1}$ as an agreeing pair.
Prescribe it absent or agreeing and prescribe any status elsewhere.

Keep $e_*$ through the first erasers along with the desired differing
pairs. In the middle step keep zero as the identity. Allow label one
only from states zero and one, sending them respectively to $i$ and $j$.
Two ones now copy a diagonal or the agreeing pair $e_*$. Distinct
sources have distinct images. This step therefore preserves cleanliness,
and the reserved pair continues to agree. The last erasers may delete $e_*$ too. Including permanent
failure gives at least $2 dot 3^(M-1)+1$ residuals. Both constructions
use $O(r^2)$ positions and at most $r$ states per layer.

#boxnote[
  *Three endpoints.* There are three pairs. The nondeterministic
  construction gives $3^3=27$ clean tables and permanent failure.
  In the deterministic construction the reserved pair can be absent
  or agreeing, giving $2 dot 3^2=18$ clean tables and permanent
  failure. These are counts for the two constructions. The next
  section asks whether any deterministic input can reach the larger
  count at a given width.
]

#pagebreak()
= A strict gap for deterministic inputs

#boxnote[
  *Proposition.* For even $r>=6$, partial deterministic inputs with
  interleaved targets have worst residual width between
  $2 dot 3^(M-1)+1$ and $3^M$, inclusive. The exact maximum remains open.
]

Suppose equality held in the nondeterministic bound. At one cut we
would need all $3^M$ clean tables on $r$ live states, since every other
table gives permanent failure. In particular we need the following
whole family at one layer. For each perfect matching $P$, all pairs
are present, with exactly the edges of $P$ differing. Fix one prefix
of purchases witnessing each such table.

We show this forces the same family one layer earlier. All predecessor
tables are clean, since repeating any live outgoing edge would propagate
a differing diagonal. A state *splits* if it has two distinct successors.

*Targets.* Two labels at one state would force a differing diagonal or
a fixed differing edge in every output by pairing that state with itself.
Both are impossible. Thus every predecessor has one successor. All $r$
destinations are live, so this is a permutation. Every predecessor pair
must be present in every witness. Different labels at two states would
again force a fixed differing edge. The target therefore preserves the
whole family up to relabeling.

*Probes with no split.* The successor map is again a permutation.
Every pair passes through, since every output pair is present. For any
given witness, compatibility of the two edge labels depends only on
the endpoints and purchase. Hence all earlier disagreements at that
pair transmit as well, and a probe creates none. The family pulls back.

*Probes with a split.* No witness can skip this probe. Indeed each
matching edge must come from a differing predecessor pair. If skipped,
the entire product of their successor sets must consist of matching
edges. Both sets must be singletons. Covering all $r$ destinations
would exhaust the predecessors, leaving none to split.

Thus every witness buys the probe. Each distinct predecessor pair has
a fixed set $S$ of at most two unordered images, one per common label.
By determinism a diagonal contributes no off-diagonal image. For a
uniform random $P$, a pair can contribute disagreements only if all of
$S$ lies in $P$, with no loop. A singleton thus contributes at most
$1/(r-1)$ edges in expectation. Two distinct images contribute at most
$2/((r-1)(r-3))$, by exposing the mates of two vertices for disjoint
edges. Intersecting edges contribute zero together. The second bound
is strictly smaller for $r>=6$.

We need $r/2=M/(r-1)$ edges. Equality forces $r$ predecessors and a
loop-free singleton image for every pair. Every two predecessor states
therefore share a label. For a binary alphabet one label works everywhere.
It maps states injectively because no image is a loop. It thus gives a permutation. All other common
labels give the very same unordered images. Consequently presence and
disagreement both pull back under that permutation. This completes the
backward step in all cases. Iterating reaches the initial layer, where
no target disagreement is possible, a contradiction.

#pagebreak()
= The leading exponents persist on short lists of worlds

The stationary erasers can generate many words. A separate construction
uses only quadratically many. Take $n>=2$ endpoints and one block for
each $i<j$. Every accepting path selects exactly one block, marking its
tag probe with a one. All other blocks emit zeros throughout. Always
purchase the tag probes in the prefixes used for the lower bound.

In the selected block allow the following choices after the tag. The
first two columns are probe readings and the third is a target.

#tab(columns: (auto, auto, auto, auto, auto),
  [*Choice*], [*Ordinary*], [*Marked*], [*Target*], [*Endpoint*],
  [Baseline], [0], [0], [0], [$i$],
  [Ordinary jump], [1], [0], [0], [$j$],
  [Marked jump], [0], [1], [1], [$j$],
)

Purchase both probe positions to remove the possible match, only the
marked position to retain an agreeing match, or only the ordinary
position to retain a differing match. The excluded jump in either
single-purchase case has a unique reading on the purchase. Tags
separate blocks. Hence no differing diagonal can appear. Choices for
all pairs are independent.

A deterministic machine needs the $n$ finished endpoint slots, one
waiting slot and at most one transient slot. At a selected tag the
transient holds the choice. An ordinary jump can enter $j$ immediately.
On a zero ordinary bit inspect the marked bit. A zero enters $i$ and
a one uses the transient until its required target one sends it to $j$.
Finished endpoints read zeros in later block positions. Disallow paths
still waiting at the cut. Append the common suffix, now permitting both
modes also at vertex zero. This uses at most $n+1$ suffix states and
changes neither test. There are exactly $6 binom(n,2)$ words.

For a single final target delete the marked jump and the marked
probe and target bit in each block. Buying the ordinary probe erases the
pair and skipping it keeps the pair. There are $4 binom(n,2)$ words.
For $r>=4$, setting $n=r-2$ gives $3^binom(r-2,2)$ and $2^binom(r-2,2)$ distinct
residuals respectively, matching both leading quadratic exponents.

= Limits of the conclusion

The bound concerns the frontier after a prefix, counting different
remaining functions even when a reduced ordered binary decision
diagram skips tests. Each function needs its own node or terminal,
possibly at a later level. Thus the lower bounds apply to total
diagram size, including terminals. A count of nodes bearing just the
very next variable can be smaller.

Order matters. In this last family fix the tag purchases as above and
read the suffix purchases first. Their $2n$ bits fit in $2^(2n)$ states.
Now check each block separately against those purchases, since different
tags cannot collide. Each block has at most six words and a constant
number of purchase bits. This gives width $2^O(n)$ for that restricted
function in the new order. A total-size upper bound can multiply frontier width by the number
of decisions and add the terminals. These results imply no
corresponding hardness for adaptive queries or finding just one optimum.

#pagebreak()
= Context and verification

Comparing two possible executions is a standard way to test diagnosis.
Bittner, Bozzano, Cimatti and Olive study symbolic synthesis of which
sensors permit diagnosis using a paired system and sensor configuration
variables #link("https://es-static.fbk.eu/people/bozzano/publications/astra2011.pdf")[[1]].
Their temporal setting has its own diagnosis condition. Here every word
has the same finite length and observations are aligned by coordinate.

One can also express failure by existentially quantifying two paths
consistent with the purchases and disagreeing on the answer. Width
growth under quantification is a general theme in knowledge compilation,
including the work of Capelli and Mengel
#link("https://doi.org/10.4230/LIPIcs.STACS.2019.18")[[2]].
Ordered decision diagrams and tensor trains are standard representations
#link("https://doi.org/10.1109/TC.1986.1676819")[[3]],
#link("https://doi.org/10.1137/090752286")[[4]].

The claim here concerns the number of residual functions for this
particular observation-selection map. The pair erasers, the two ways
to supply agreeing witnesses and the matching obstruction give the
quantitative bounds.

#heading(level: 2, numbering: none)[Methods and contributions] <methods>

Astraea identified the need for a compact summary that preserves distinctions across all possible executions. The method tracks pairs of executions that the purchased observations still cannot distinguish. OpenAI Codex formulated the ordered width question, derived the bounds, drafted the paper and formalized selected results in Lean 4.

== Companion checks

The Python companion builds both types of machine, checks their
live layer widths, enumerates small languages and compares purchase tests
with direct inspection of pairs of words. These finite checks complement
the constructions for general $r$.

The Lean companion proves the local joining rule when prefix and suffix
witnesses combine freely at each key. It proves conditional counting
bounds for independent binary or ternary coordinates, including one
reserved binary coordinate and a separate rejecting state. The machine
constructions, realization of the tests, width accounting and matching
obstruction are written proofs. The companion directory gives commands.

== References

+ B. Bittner, M. Bozzano, A. Cimatti and X. Olive.
  #link("https://es-static.fbk.eu/people/bozzano/publications/astra2011.pdf")[Symbolic synthesis of observability requirements for diagnosability].
  See also the #link("https://dblp.org/rec/conf/aaai/BittnerBCO12.html")[AAAI 2012 paper].
+ F. Capelli and S. Mengel.
  #link("https://doi.org/10.4230/LIPIcs.STACS.2019.18")[Tractable QBF by knowledge compilation]. STACS, 2019.
+ R. E. Bryant. #link("https://doi.org/10.1109/TC.1986.1676819")[Graph-based algorithms for Boolean function manipulation].
  IEEE Transactions on Computers, 1986.
+ I. V. Oseledets. #link("https://doi.org/10.1137/090752286")[Tensor-train decomposition].
  SIAM Journal on Scientific Computing, 2011.
