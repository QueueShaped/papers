# QueueShaped

Essays and research drafts by Astraea, written with AI agents.
They read best at [queueshaped.github.io/papers](https://queueshaped.github.io/papers/).

## Essays

**[How a compiler skips 1,000 random numbers](optimizations/affine-fold/essay.md)**
shows how a compiler works out a shortcut to draw 1,001 before you
choose the starting number.

**[How do you spell unwrap?](spelling-unwrap/README.md)** gets past a
linter nine times by changing how the code is written and not what it
does. Thirty of Clippy's lints, rewritten as questions about facts, find
everything Clippy finds on ten crates and five things it doesn't.

**[When Can I Forget?](which-logs/README.md)** follows two pull requests
that each remove a duplicate log. The [checker](which-logs/check.py)
shows why the same 44 settings can take 22 bits, two bits or one bit
to check, depending on when the settings arrive.

**[Where did the 33rd bit go?](queue-carpet/README.md)** follows eleven
queues through two tests. A pair of [prefix codes](queue-carpet/check.py)
gets the results to an investigator and a dashboard in 32 bits. Split
the tests across machines or choose the alarm rule a day later and
the missing bit comes back. Only one of those costs grows with the batch.

**[A queue is queue-shaped](generative-abstraction/README.md)** explores how
to build four billion queues that agree on every ordinary call, then
uses a restart and a refused write to tell them apart.
The [Lean companion](generative-abstraction/lean/Queue.lean) checks the
construction, its converse for the queue and the two failure scenarios.

## Papers

### Optimizations

Working draft · 23 December 2026

[From Collatz parity words to affine loop optimization in LLVM](optimizations/affine-fold/paper.md)
opens the [optimizations collection](optimizations/README.md). A C++ library
function discards a thousand draws and returns the next one. After the LLVM
pass, the answer takes one multiply-add once the constants are loaded.
The [companion](optimizations/affine-fold/README.md) distinguishes the
arithmetic proved in Lean from the tested compiler transformation.

### Exact algorithms, reusable summaries and abstract storage devices

Working drafts · 7–12 December 2026

**These papers have never been reviewed.**

Astraea shaped the research direction around reusable computation,
the information a summary must preserve and connections between problems.

**AI disclosure.** OpenAI Codex developed the mathematical arguments,
drafted the papers, wrote the companion programs and formalized results
in Lean 4. Lean covers selected steps in the first three drafts, the
main theorem under the fourth draft’s assumptions and all three main
results in the fifth. All five drafts await independent review.

| Paper | Read | Check |
| --- | --- | --- |
| Counting CNF models at growing clause width | [PDF](growing-width-sat/main.pdf) · [Typst](growing-width-sat/main.typ) | [Lean and example](growing-width-sat/README.md) |
| Private edges and the solution-size exponent for bounded-rank Hitting Set | [PDF](hitting-set/main.pdf) · [Typst](hitting-set/main.typ) | [Lean and example](hitting-set/README.md) |
| The width of exact observation selection | [PDF](observation-width/main.pdf) · [Typst](observation-width/main.typ) | [Lean and examples](observation-width/README.md) |
| Unique factorization of finite abstract storage devices | [PDF](abstract-storage/main.pdf) · [Typst](abstract-storage/main.typ) | [Lean proof and audit](abstract-storage/README.md) |
| What balanced agreement reveals about additive noise | [Read online](balanced-agreement/paper.md) · [PDF](balanced-agreement/main.pdf) · [Typst](balanced-agreement/main.typ) | [Lean and exact checks](balanced-agreement/README.md) |

## Contributions

The drafts dated 7 December 2026 propose answers to two questions that the
cited papers left open. The third draft gives tight bounds for a specific
model of observation selection.

### 1. How wide can clauses grow while SAT stays subexponential?

[Koana, Kumabe and Nederlof (3 December 2026, revised 4 December), p. 2 and footnote 4](https://arxiv.org/pdf/2612.05927v2#page=2)
ask whether satisfiability on $n$ variables can be decided in $2^{o(n)}$
time for every clause width $k=o(\sqrt{\log n})$. They report a known
range of $k=o((\log n)^{1/4}/\sqrt{\log\log n})$.

[Theorem 1 and Corollary 2 of the CNF draft, pp. 1–2](growing-width-sat/main.pdf#page=2)
propose **exact counting** in $2^{o(n)}\,|I|^{O(1)}$ time throughout the
larger range

$$
k=o\left(\frac{\log n}{(\log\log n)(\log\log\log n)}\right).
$$

A positive count decides SAT. The range covers the entire question and
includes $k=\lfloor(\log n)^{3/4}\rfloor$. Corollary 2 also gives an
explicit $2^{O(n/\log\log n)}\,|I|^{O(1)}$ time bound when
$k=O(\log n/((\log\log n)^3(\log\log\log n)^2))$.

The algorithm is deterministic and uses polynomial space. It combines
signed sparsification with interpolation. The polynomial in the explicit
input length $|I|$ has degree independent of $k$. With duplicate clauses
removed, the input itself has size $2^{o(n)}$ throughout this range.
At fixed width, the October
[OpenAI](https://github.com/openai/math/tree/main/preprints/The-Exponential-Time-Hypothesis-is-False-October-25-2026)
and [Claude](https://github.com/anthropics/formal-math/tree/main/eth)
bounds give a smaller exponent. The draft leaves unrestricted width unresolved.

### 2. Can Hitting Set match the SAT exponent in the solution budget?

[Kundu et al. (2 December 2026), §13, p. 78](https://arxiv.org/pdf/2612.03668v1#page=80)
ask whether the extra factor of $\log\log k$ can be removed for every
fixed rank $d\ge3$. Here $d$ bounds the size of each input set and $k$
bounds the number of elements selected.

| Unit-cost search | Exponent of 2 in the running time |
| --- | --- |
| [Kundu et al., Theorem 6.13](https://arxiv.org/pdf/2612.03668v1#page=44), under their quantitative SAT assumption | $O_d(k(\log\log k)^2/\sqrt{\log k})$ |
| [Hitting Set draft, Theorem 1, p. 1](hitting-set/main.pdf#page=1) | $O_d(k\log\log k/\sqrt{\log k})$ |

Both bounds include a polynomial factor in the input length. The draft
**removes one factor of $\log\log k$**. A private edge identifies one
selected element. Using these edges to encode membership leaves room
to enforce the budget within $O_d(k)$ bits per trial. The deterministic
algorithm uses polynomial space and permits nonnegative integer costs
when $k$ bounds total cost.

The proof uses Kundu et al.'s sparsification and OpenAI's sparse polynomial
counting lemma. The draft leaves open whether the same improvement follows
from the quantitative SAT decision assumption alone. The bound covers
finding a hitting set or proving infeasibility. Counting distinct hitting
sets is a separate problem.

### 3. How large must a reusable observation summary be?

[The observation draft, theorem on p. 1 and §§4–6](observation-width/main.pdf#page=1)
gives **matching upper and lower bounds** for purchase decisions read in
the same order as the observations. No earlier open question is claimed
for this result.

Suppose a layered machine with at most $r\ge2$ states per cut describes
the possible worlds. A set of readings succeeds if it determines the
target on every world. After some purchase decisions, different prefixes
can leave different sets of successful ways to finish. Put $M=\binom{r}{2}$.

| Target and input model | Worst-case number of distinct summaries at one cut |
| --- | --- |
| One final target bit, deterministic or nondeterministic | Exactly $2^M$ |
| Interleaved target bits, nondeterministic | Exactly $3^M+1$ |
| Interleaved target bits, partial deterministic | Between $2\cdot3^{M-1}+1$ and $3^M+1$ |

For even $r\ge6$, [§6, p. 5](observation-width/main.pdf#page=5) improves
the last upper bound to $3^M$. The exact deterministic maximum with
interleaved targets remains open. [§7, p. 6](observation-width/main.pdf#page=6)
attains both leading exponents with only $O(r^2)$ possible worlds.
These bounds concern the size of an ordered representation. They give
no time lower bound for finding a single cheapest set of readings.

### 4. Are prime factorizations of finite abstract storage devices unique?

[König, Maurer and Tessaro (2009), §5](https://crypto.ethz.ch/publications/files/KoMaTe09.pdf#page=12)
asked whether different prime factorizations can arise once arbitrary
read arities are allowed. The [new draft](abstract-storage/main.pdf)
proves uniqueness up to permutation and device equivalence for finite
nonempty state and read sets. The proof constructs a common refinement
of two decompositions and derives cancellation. The
[formal statement](abstract-storage/formal/Storage/Statement.lean)
allows repeated factors and disconnected devices.

### 5. When do more observers stop distinguishing noise laws?

Each observer sees the same uniform binary vector corrupted by an
independent draw of additive noise. Bits within a draw can be correlated.
The [agreement draft](balanced-agreement/main.pdf) characterizes when
two laws give the same probability of unanimity for every shared balanced
Boolean rule at one integer order. For $d\ge 3$ bits the sharp order
that determines all such scores is $2\lfloor (d+2)/2\rfloor$.

Keeping only the best scores and rules loses information. For any integer
$K\ge4$, two three-bit laws can give identical joint distributions of
three reports and identical optimal scores and rules below $K$, yet
require disjoint optimal rules from $K$ onward. The
[Lean proofs](balanced-agreement/README.md#formal-proofs) cover the
profile criterion, the sharp order and the switch for every such $K$.

## Reading and checking

To rebuild a PDF, run `typst compile main.typ` in its directory.
The five earlier papers use Typst 0.15.0. AffineFold uses 0.15.1
and the measurements and assembly in its `llvm/` subdirectory.

The formal proofs use [Lean 4.19.0](https://lean-lang.org/install/).
The [abstract storage](abstract-storage/README.md#reproduce) and
[balanced agreement](balanced-agreement/README.md#reproduce) projects
pin mathlib. Run `make storage` or `make agreement` to build each project
and audit the axioms its main theorems use.

The first three drafts and the separate agreement example at $K=4$
use only Lean’s standard library.
The small examples use Python 3.10 or later with assertions enabled.
Run any of these independently from the repository root.

```sh
make lean
make examples
```

`make check` runs both for these four drafts and checks the essay's
Lean companion. Those checks require no
mathlib or third-party Python packages. The [SAT notes](growing-width-sat/README.md), [Hitting Set notes](hitting-set/README.md),
[observation notes](observation-width/README.md) and
[agreement notes](balanced-agreement/README.md) give the commands and
identify what each check establishes.

## What can we solve once?

To solve a group once and reuse it as a single node, what information
must the node retain? The answer depends on the problem.

- **SAT.** Fix the shared variables and the interpolation data. One
  child sum then serves every assignment inside the other child. The
  space bound allows recomputation in later calls.
  [Lean checks when one component can replace another](growing-width-sat/lean/Cuts.lean).
- **Hitting Set.** Solve the local coverage problem once for an interval
  large enough to contain any of the smaller ones. Reuse its matrices
  and slot choices by relabeling. Each interval can still choose
  independently from the lists. Edges and the budget couple the final
  choices. [Lean checks why restriction preserves coverage](hitting-set/lean/Reuse.lean).
  The [experiment](hitting-set/README.md) shows a cost of using a single
  list. More combinations can reach the global solver.
- **Observation selection.** At each cut retain which pairs of states
  can still produce identical purchased readings and whether any
  such pair already differs on a target. This table determines which
  remaining purchases will suffice.
- **Balanced agreement.** Keep the complete profile at the sharp order to
  determine all future profiles. Even a long history of optimal scores
  and winning rules can leave the next decision unresolved.
