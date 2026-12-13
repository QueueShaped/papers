export const papers = [
  {
    slug: "growing-width-sat",
    number: "01",
    category: "Exact algorithms",
    title: "Counting CNF models at growing clause width",
    short: "How wide can a clause grow?",
    description:
      "Signed sparsification and interpolation, working together to count satisfying assignments as clause width grows.",
    equation: String.raw`k=o\!\left(\frac{\log n}{(\log\log n)(\log\log\log n)}\right)`,
    takeaway:
      "The draft proposes deterministic, polynomial-space exact counting in subexponential time throughout this range. Its full algorithmic analysis still awaits independent review.",
    date: "7 December 2026",
  },
  {
    slug: "hitting-set",
    number: "02",
    category: "Exact algorithms",
    title:
      "Private edges and the solution-size exponent for bounded-rank Hitting Set",
    short: "A witness for every choice",
    description:
      "A private edge identifies a selected element. That small witness makes room for the solution budget.",
    equation: String.raw`2^{O_d(k\log\log k/\sqrt{\log k})}\,|I|^{O(1)}`,
    takeaway:
      "For fixed rank, the proposed search algorithm removes one log-log factor from the exponent of the comparison bound. It uses a sparse polynomial counting lemma, not just a SAT decision assumption.",
    date: "7 December 2026",
  },
  {
    slug: "observation-width",
    number: "03",
    category: "Reusable summaries",
    title: "The width of exact observation selection",
    short: "The cost of remembering enough",
    description:
      "Which pairs of possible states can still look identical? A table of those pairs measures the width of an exact summary.",
    equation: String.raw`M=\binom r2,\qquad 2^M\;\text{or}\;3^M+1`,
    takeaway:
      "The draft gives tight worst-case summary counts for a final target bit and for interleaved targets in a nondeterministic model. These are representation-size bounds, not time lower bounds for one optimization problem.",
    date: "7 December 2026",
  },
  {
    slug: "abstract-storage",
    number: "04",
    category: "Structure & equivalence",
    title: "Unique factorization of finite abstract storage devices",
    short: "Taking a device apart",
    description:
      "Forget the implementation. Keep the distinctions its reads can make. Can this abstract device have two different prime factorizations?",
    equation: String.raw`D\simeq P_1\times\cdots\times P_m`,
    takeaway:
      "Under finite, nonempty state and read sets, the draft proves uniqueness up to permutation and device equivalence. The formalization uses classical choice and does not supply an efficient factorization algorithm.",
    date: "10 December 2026",
  },
  {
    slug: "balanced-agreement",
    number: "05",
    category: "Information & noise",
    title: "What balanced agreement reveals about additive noise",
    short: "When another observer adds nothing",
    description:
      "Complete agreement profiles can determine future profiles. A history of winning rules and scores can still miss the next decision.",
    equation: String.raw`q_*=2\left\lfloor\frac{d+2}{2}\right\rfloor\quad(d\geq3)`,
    takeaway:
      "This is the sharp order stated for complete balanced-agreement profiles. Keeping only the optimizers loses information: the preferred rules can first diverge at any prescribed integer order of at least four.",
    date: "12 December 2026",
  },
];
