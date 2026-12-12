// Standalone Typst source, using only bundled fonts.
#let title = "What balanced agreement reveals about additive noise"
#let ink = rgb("#17465c")
#set document(title: title, date: datetime(year: 2026, month: 12, day: 12))
#set page(paper: "a4", margin: (x: 25mm, top: 24mm, bottom: 24mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 9pt, fill: ink)
    [Balanced agreement on the Boolean cube #h(1fr) Working draft · 12 December 2026]
    line(length: 100%, stroke: 0.4pt + ink.lighten(55%))
  })
#set text(font: "Libertinus Serif", size: 11pt, lang: "en")
#set par(justify: true, leading: 0.62em)
#set heading(numbering: "1.1")
#show heading: set text(fill: ink)
#show link: set text(fill: ink)
#let note(body) = block(width: 100%, inset: 9pt, fill: rgb("#edf4f6"), breakable: false, body)
#let E = math.bb("E")
#let F = math.bb("F")
#let Prob = math.bb("P")
#let endproof = box(text(fill: ink)[∎])
#let mo = link("https://arxiv.org/abs/math/0406504")[\[1\]]
#let pe = link("https://arxiv.org/pdf/1607.05675#page=6")[\[2\]]
#let dom = link("https://arxiv.org/pdf/1602.06597#page=3")[\[3\]]
#let jmw = link("https://arxiv.org/abs/2612.11578")[\[4\]]
#align(center)[
  #text(9pt, tracking: 1pt, fill: ink)[WORKING DRAFT  /  12 DECEMBER 2026]
  #v(5pt)
  #text(20pt, weight: "bold")[What balanced agreement reveals \ about additive noise]
  #v(3pt)
  #block(width: 100%)[
    #set par(justify: false, leading: 0.4em)
    #set text(size: 10pt, fill: ink)
    *This paper has not been independently reviewed.* \
    See #link(<methods>)[Methods and contributions] for research and AI credits.
  ]
]

*Abstract.* Several observers receive independently corrupted copies of one uniform binary vector. Each applies the same balanced Boolean rule. For each rule we know just the probability of unanimity. We characterize when two additive noise laws give the same answers at a single integer order. A shortest violated affine dependence in the Walsh spectrum yields a balanced rule that separates the laws at every order from that point onward. We obtain a sharp dimension bound and identify the remaining ambiguity. Optimization behaves differently. Two three-bit laws with identical distributions of three full reports can first require different optimal rules at any prescribed integer order at least four.

= How much of the experiment must we keep?

Suppose a summary retains the exact agreement probabilities of four observers for every balanced rule. Could a fifth observer expose something new? A sixth? Could we instead keep only the best rule and its score? The answers depend on what the summary records.

Let $G = F_2^d$ with $d >= 1$. A uniform hidden $X in G$ produces reports $Y_i = X + Z_i$, where the $Z_i$ are independent with common law $mu$ and independent of $X$. Coordinates of each $Z_i$ may be dependent. A rule $f: G -> {plus.minus 1}$ is balanced if $E f(X)=0$. At integer order $q >= 2$, define
$ A_q(mu,f) = Prob[f(Y_1) = dots.c = f(Y_q)]. $
The *profile* lists these scores indexed by all balanced $f$. Each experiment uses one shared rule. We study exact probabilities, with no bound on how many rules may be queried.

#note[
  *Main results.* On $d >= 3$ bits the least order whose profile determines all profiles is $2 floor((d+2)/2)$. On one or two bits, order two suffices. On three bits, even knowing the best rules and best scores at every order below a prescribed $K >= 4$, together with the entire law of three reports, can leave no common optimal choice at $K$.
]

The profile measures consensus. No ground-truth label enters the objective. Distinct laws can have the same profile at every order, so the natural object to reconstruct is an equivalence class of laws.

#heading(level: 2, numbering: none)[Methods and contributions] <methods>

Astraea framed the problem of determining when further observations stop distinguishing systems and when the remaining ambiguity changes a decision. We study these questions separately by comparing full agreement profiles and sets of optimal rules. OpenAI Codex derived the balanced witnesses, sharp bound and optimizer construction, drafted the paper and formalized all three main results in Lean 4.

#pagebreak()
= What one order determines

For $s in G$ put $chi_s(x)=(-1)^(s dot x)$ and $lambda_s(mu) = E chi_s(Z_1)$. Write $hat(f)_s = E[f(X) chi_s(X)]$. Orthogonality gives Fourier inversion with characters $chi_s$. Balance removes the constant term from the conditional mean
$ h_mu(x) = E[f(Y_1) mid X=x] = sum_(s != 0) lambda_s(mu) hat(f)_s chi_s(x). $
Given $X$, the decisions are independent signs with this common mean. Adding the probabilities of the two unanimous events gives
$ A_q(mu,f) = 2^(1-q) sum_(0 <= j <= q, j " even") binom(q,j) E[h_mu(X)^j]. $ <profile>

For comparison, mixed moments of the *full* reports are
$ E[ product_(i=1)^q chi_(s_i)(Y_i) ] =
  bold(1) {sum_i s_i = 0} product_(i=1)^q lambda_(s_i)(mu). $
These moments determine the joint law by inversion. This is the Fourier product test familiar from reconstruction by translated patterns (Pebody #pe, Theorem 8). Agreement only supplies particular sums of even-degree terms. The question is whether every relevant difference still appears in one such sum.

#note[
  *Theorem 1 (one-order criterion).* Fix $q >= 2$. The profiles of $mu$ and $nu$ at order $q$ agree if and only if both conditions hold.

  + $abs(lambda_s(mu)) = abs(lambda_s(nu))$ for every $s$.
  + On $S = {s != 0 : lambda_s(mu) != 0}$ put $delta_s = lambda_s(nu)/lambda_s(mu)$. For every even set $C subset.eq S$ of size at most $q$ with $sum_(s in C) s=0$, we have $product_(s in C) delta_s = 1$.
]

*Proof, first steps.* On expanding the moment of degree $j$, the surviving ordered tuples have frequency sum zero. Delete pairs of identical entries. The remaining set is even and sums to zero. The first condition handles the deleted pairs, and the second handles the rest. This proves sufficiency.

For necessity take $f=chi_s$ with $s != 0$. Its score is a polynomial in $abs(lambda_s)^2$ with nonnegative coefficients and strictly positive linear coefficient. Thus the profile recovers every magnitude. The zero frequency has moment one for both laws.

Suppose the second condition fails. Choose a smallest violating set $C$, of size $r <= q$. No proper nonempty even subset of $C$ sums to zero, since its complement would also sum to zero and one part would violate the condition. Equivalently, the vectors $(1,s)$ for $s in C$ form a minimally dependent set over $F_2$, called a circuit. We have $r >= 4$.

*Isolation.* Let $H$ be the affine span of $C$. Then $H inter S = C$. Indeed, an extra point $t$ in the intersection is the sum of an odd subset $U$ of $C$. Its complement also sums to $t$. Both parts have size at least three since $t$ lies outside $C$. Adjoin $t$ to each part. The two shorter even relations have sign products multiplying to $-1$ since $delta_t^2=1$, a contradiction.

#pagebreak()
= A balanced rule that isolates the difference

The remaining step is to realize a witness with a single Boolean rule. The usual freedom to query an individual product of Fourier coefficients is unavailable here.

*Lemma 2.* For the circuit $C$ and affine span $H$ above, there is a balanced sign function $f$ whose Fourier support is contained in $H$ and for which $hat(f)_s != 0$ at every $s in C$.

*Proof.* We use two facts about majority on $2m+1$ independent uniform signs. It has only odd-degree terms because negating every input negates the output. Each singleton coefficient is $b_m = 2^(-2m) binom(2m,m)$, the probability of a tie among the remaining votes. Its full coefficient is
$ 2^(-2m) sum_(i=0)^m (-1)^i binom(2m+1,i) = (-1)^m b_m, $
by pairing opposite inputs and telescoping Pascal's identity. Both coefficients are nonzero, including for one input. Independent frequency vectors give independent fair characters since their joint linear map has full row rank.

*Case 1. The origin lies outside $H$.* No odd subset of $C$ sums to zero. Any $r-1$ members are linearly independent by minimality, and the remaining member is their sum. Take majority of those $r-1$ characters. Its frequencies are odd sums of members of $C$, hence lie in $H$. Its singleton and full coefficients cover $C$.

*Case 2. The origin belongs to $H$.* Now some odd subset sums to zero, as does its complement. Call the two blocks $U,V$, of odd sizes $u,v >= 3$. They are the only odd zero-sum subsets, since a third would have a nonempty proper even zero-sum symmetric difference with $U$. Delete one member of each block. What remains is an independent basis for the linear space $H$, and each omitted member is the sum of its block's basis vectors.

Start with two pairs of independent bits, indexed from the low bit, and regard each bit $b$ as the sign $(-1)^b$. Define $g$ on four bits to equal $-1$ on integers $0,1,2,3,4,5,8,12$ and $+1$ elsewhere. This is balanced. Direct summation gives

#align(center, table(columns: 7, align: center, stroke: none, inset: (x: 8pt, y: 3pt),
  table.hline(stroke: 0.6pt + ink), [Mask $s$], [1], [2], [3], [4], [8], [12],
  table.hline(stroke: 0.35pt + ink), [$16 hat(g)_s$], [−4], [−8], [−4], [−4], [−8], [−4],
  table.hline(stroke: 0.6pt + ink)))

In block $U$ feed the first input of its pair the majority of $u-2$ basis characters, and the second the last basis character. Do the same for $V$. These four inputs remain independent fair signs. In the expansion of $g$, the two singleton terms in each pair supply every basis frequency via the singleton coefficients above. The product term of that pair supplies the omitted frequency via the full coefficient. No other term contributes to those frequencies, since each substituted input uses a disjoint group and has zero mean. All terms lie in $H$. #endproof

*Conclusion of Theorem 1.* By isolation the active frequencies of $h_mu$ and $h_nu$ are exactly $C$. A surviving term has odd multiplicity on either no frequencies or all of $C$. In the second case it flips sign. All such terms for $mu$ have the same sign, that of $product_(s in C) lambda_s(mu) hat(f)_s$, since extra factors occur in pairs. They occur at degree $r$ and cannot cancel at any $q >= r$ because all weights are positive. #endproof

#pagebreak()
= A sharp bound and the remaining ambiguity

*Corollary 3 (first difference).* Unequal magnitudes are detected at order two. With equal magnitudes, the first distinguishing order is the size of the shortest violated even relation, or infinity if none exists. The same witness works at all larger integer orders. Thus equality at one order implies equality at every smaller order at least two.

#note[
  *Theorem 4 (sharp order).* The least integer $Q(d) >= 2$ for which equality of profiles at that order implies equality at every order is
  $ Q(d) = cases(2 & "if " d=1 " or " 2, 2 floor((d+2)/2) & "if " d >= 3.) $
  The lower bounds hold for laws assigning positive mass to every point.
]

*Proof.* A minimal dependence of the lifted vectors $(1,s)$ in dimension $d+1$ has at most $d+2$ members, and its size is even by the first coordinate. In dimensions one and two there are fewer than four available nonzero frequencies.

For odd $d >= 3$, take the standard basis together with its sum. The only nonempty dependence is the full set, of even size $d+1$. For even $d >= 4$, partition the basis into blocks of sizes $2$ and $d-2$. Adjoin the sum of each block. Within each enlarged block the unique nonempty dependence has odd size. The spans are disjoint except for zero, so only their union is a nonempty even dependence. Its size is $d+2$.

Call the constructed set $C$ and set $r=abs(C)$. Give the nonconstant Walsh moments the common value $a$ on $C$ and zero elsewhere, with $0<a<1/r$. For the second law negate one of these moments. Both inverse transforms are probability laws, since their masses are
$ 2^(-d) (1 + a sum_(s in C) sigma_s chi_s(x)) >= 2^(-d)(1-r a)>0 $
for either sign pattern $sigma$. The first violation occurs at $r$. #endproof

*Corollary 5 (all orders).* With $u_0=2^(-d)$, two probability laws have identical profiles at all orders precisely when there are $t in G$ and $epsilon in {plus.minus 1}$ such that
$ nu(x) = u_0 + epsilon (mu(x+t)-u_0). $

*Proof.* Write $delta_s = (-1)^(b_s)$. By Theorem 1, every dependence among the lifted vectors gives the same dependence among the bits $b_s$. Thus $(1,s) mapsto b_s$ extends linearly to their span, then to the ambient space, so $b_s = b + t dot s$. Inverting the transform proves the formula. Conversely $h_nu(x)=epsilon h_mu(x+t)$ preserves all even moments. The reflected law is allowed only if its masses are nonnegative. #endproof

*Four bits.* Use masks $1,2,3,4,8,12$ with $a=1/7$ and flip mask 12. Three full reports already distinguish the laws via $E[chi_4(Y_1) chi_8(Y_2) chi_12(Y_3)]=plus.minus 1/343$. Every balanced agreement score matches through five observers. At six, the difference for $g$ in Lemma 2 is $2^(2-6) 6! (1/7)^6 product_(s in C) hat(g)_s = 45 / 120472576$.

#pagebreak()
= Identical triples can require different decisions

A summary might keep just the maximizers and maximum value at each order. Here such summaries can stay identical long after the complete profiles have separated.

#note[
  *Theorem 6 (prescribed change of optimizer).* For every integer $K >= 4$ there exist two strictly positive laws on three bits with identical joint distributions of three reports. For $2 <= q < K$ both have the same maximum score and exactly the same two maximizing rules. For every $q >= K$ the sets of maximizing rules are disjoint.
]

*Construction.* For a report $x$, write $s_i = chi_(e_i)(x)$ for its three signs, with the low bit first. Put $p=s_1 s_2 s_3$. For $0<a<c<3a$ and $c+3a<1$, put
$ mu_±(x) = 1/8 (1 + c s_1 + a s_2 + a s_3 plus.minus a p). $
Here $mu_+$ and $mu_-$ use opposite signs on the triple product. These positive laws have four nonzero nonconstant frequencies $P = {e_1,e_2,e_3,e_1+e_2+e_3}$. They are normalized instances of Pebody's construction #pe for rational parameters, up to translation and scaling. A product with zero frequency sum that changes sign must contain the triple frequency an odd number of times, hence each singleton an odd number of times. This takes at least four factors. The full-report formula in §2 proves equality of triple laws.

*The positive sign.* Define $D_q(t)=2^(-q)((1+t)^q+(1-t)^q)$, strictly increasing on $[0,1]$ for $q >= 2$. The score is $E D_q(abs(h_mu))$. Since $P$ consists of all odd frequencies, the conditional mean under $mu_+$ is
$ a ( f(x)-f(x+bold(1)) )/2 + (c-a) hat(f)_(e_1) s_1, $
where $bold(1)$ flips every bit. Its absolute value is at most $c$, strictly less everywhere unless $abs(hat(f)_(e_1))=1$. Thus only $plus.minus s_1$ maximize, attaining $D_q(c)$.

*The negative sign.* Every balanced three-bit sign rule is either a signed character or has four nonzero coefficients of magnitude $1/2$. Indeed, balance makes its nonconstant coefficients multiples of $1/2$ by counting overlap with a character's positive half. Parseval gives the alternatives. In the second case the four masks sum to zero. Otherwise the coefficient of $f^2$ at the sum of any two of them would be twice their nonzero product, contradicting $f^2=1$.

Unless the four masks are $P$, at most two belong to $P$ since three determine the fourth. Then $abs(h_(mu_-)) <= (c+a)/2 < c$. Among signed characters only $plus.minus s_1$ attain $D_q(c)$. On $P$ the signs of the four coefficients must have an odd number of negatives by evaluation at the origin. All eight patterns occur by translating
$ M(x) = (s_1+s_2+s_3-p)/2, $
the majority rule. Indeed the three singleton signs can be chosen independently. Translation preserves the score. Only these eight rules can challenge the first coordinate.

#pagebreak()
= Placing the change at any integer order

Under $mu_-$ the conditional mean of $M$ is $(c s_1 + a s_2 + a s_3 + a p)/2$. Its magnitude is $H=(c+3a)/2$ on the two unanimous strings and $L=(c-a)/2$ on the other six. In particular $0<L<c<H<1$. The difference between the majority and first-coordinate scores is
$ Delta_q = 1/4 D_q(H) + 3/4 D_q(L) - D_q(c)
  = 2^(1-q) sum_(j=1)^floor(q/2) binom(q,2j) B_j, $
$ B_j = (H^(2j)+3 L^(2j))/4 - c^(2j). $

*Persistence of a win.* We have $B_1=3(a^2-c^2)/4 < 0$. The signs of $B_j$ change only once, from negative to positive, ignoring zeros. Indeed
$ R(t) = 1/4 (H/c)^(2t) + 3/4 (L/c)^(2t) - 1 $
is strictly convex, vanishes at zero, is negative at one and tends to infinity. Its sign at $j$ is that of $B_j$.

If $Delta_q >= 0$, the sum must contain a positive term. Passing to $q+1$ multiplies the old binomial weights by $(q+1)/(q+1-2j)$, strictly increasing in $j$. Take a multiplier strictly between the last negative term's ratio and the first positive term's ratio. The reweighted sum strictly exceeds that multiplier times the old sum. Any new term is positive as well. Hence $Delta_(q+1)>0$.

*Choosing the parameters.* Fix $a=1/8$ and temporarily include $a <= c <= 3a$. At $c=a$ the second moments tie and every $B_j$ for $j>=2$ is positive, so $Delta_q>0$ for every $q>=4$. At $c=3a$ we have $H=c$ and $L<c$, giving $Delta_q<0$. For $K=4$ take $c$ just above $a$, since $Delta_2$ and $Delta_3$ are then negative. For $K>4$, take the largest zero of the polynomial $Delta_(K-1)$ in this interval. It is interior and persistence gives $Delta_K>0$ there. Just to its right, $Delta_(K-1)<0$ and $Delta_K>0$. Choose a rational $c$ there. Persistence implies strict losses at all earlier orders and strict wins at all later ones. This proves Theorem 6. #endproof

*An exact example.* Take $a=100/500$ and $c=101/500$. These are separate parameters for $K=4$. The following are exact terminating decimals.

#align(center, table(columns: 3, align: (left, right, right), inset: (x: 9pt, y: 4pt), stroke: none,
  table.hline(stroke: 0.6pt + ink), [Shared rule], [$A_4(mu_+,f)$], [$A_4(mu_-,f)$],
  table.hline(stroke: 0.35pt + ink),
  [First coordinate], [*0.155811120802*], [0.155811120802],
  [Majority], [0.155352780050125], [*0.155958780050125*],
  table.hline(stroke: 0.6pt + ink)))

Every selector receiving only the common triple law and previous optimal scores and rules must produce the same output distribution on the pair. The two winning sets are disjoint, so its success probability is at most one half on at least one law. This statement concerns choosing an exact optimizer, even with unlimited computation.

#pagebreak()
= Interpretation and prior work

*How much does a summary preserve?* In dimension three the complete fourth-order profile suffices forever, whereas no fixed number of earlier lists of winners and winning scores suffices uniformly to predict the next winner. In Theorem 6 the complete profiles first differ at four, even when the change of optimizer comes much later. The construction gives matching full report laws only through three observers. Whether the optimizer can first separate at arbitrarily large $K$ under identical laws of all $K-1$ reports remains open here.

*Different rules per observer.* The optimization obstruction also holds if each observer chooses its own balanced rule. For each fixed hidden input and output sign, bound the product of the $q$ conditional probabilities by the arithmetic mean of their $q$th powers. Sum over the signs and average over the hidden input. Agreement is at most the mean of the individual shared-rule scores. A shared maximizer attains the upper bound, and every rule in an optimal tuple must itself be a shared maximizer. Thus no tuple can be optimal for both laws after the switch.

*Related work.* Mossel and O'Donnell #mo study non-interactive agreement with independent bit errors. Javanmard, Mirrokni and Woodruff #jmw treat symmetric stability for the product noise operator, including the balanced integer orders two through nine. Our paired laws allow dependence within a noise draw. The comparison in §6 is related to the interpolation and zero-counting arguments of Barnes and Özgür \[5\] and Yu \[6, 7\]. We use an elementary integer-order argument for a specific pair of laws.

Pebody #pe, Theorems 8 and 10, supplies the reconstruction criterion and the underlying family in §5. For the numerical example, complement all three bits in his §4 weight function with slopes $(202,200,200)$ and intercepts $(99,299)$ or $(299,99)$, then divide by 4000. Domokos #dom, Theorem 2.1, relates separating invariant monomials to zero-sum relations. Here translation and sign act on frequency $s$ with weight $(1,s)$. Our question is whether the restricted unanimity scores can expose the relevant discrepancy at the very first possible order. Lemma 2 constructs the balanced test that does so.

*Scope and checks.* The full-support examples have zeros in the Walsh spectrum. If all moments are nonzero, equality of triple laws gives $delta_s delta_t delta_(s+t)=1$ with $delta_0=1$, forcing a translation. The results describe exact identifiability and give no sample complexity guarantee. The Lean project proves Theorems 1, 4 and 6 and Corollaries 3 and 5. Its proofs use different witnesses and a recurrence for the score gap. A separate Lean file checks the $K=4$ example by enumeration. We make no claim of priority.

#heading(numbering: none)[References]
#block[
  #set text(size: 9.5pt)
  #set par(leading: 0.42em, spacing: 0.45em, hanging-indent: 1.6em)
  \[1\] E. Mossel and R. O'Donnell. #link("https://arxiv.org/abs/math/0406504")[Coin flipping from a cosmic source: On error correction of truly random bits.] arXiv:math/0406504.

  \[2\] L. Pebody. #link("https://arxiv.org/abs/1607.05675")[Set reconstruction on the hypercube.] _Discrete Analysis_ 2017:17.

  \[3\] M. Domokos. #link("https://arxiv.org/abs/1602.06597")[Degree bound for separating invariants of abelian groups.] arXiv:1602.06597.

  \[4\] A. Javanmard, V. Mirrokni and D. P. Woodruff. #link("https://arxiv.org/abs/2612.11578")[A proof of the symmetric $q$-stability conjecture for Boolean functions on $[1/2,9]$.] arXiv:2612.11578.

  \[5\] L. P. Barnes and A. Özgür. #link("https://arxiv.org/abs/2004.01277")[The Courtade–Kumar most informative Boolean function conjecture and a symmetrized Li–Médard conjecture are equivalent.] arXiv:2004.01277.

  \[6\] L. Yu. #link("https://arxiv.org/abs/2104.08740")[On the $Phi$-stability and related conjectures.] arXiv:2104.08740.

  \[7\] L. Yu. #link("https://arxiv.org/abs/2410.10147")[Local optimality of dictator functions with applications to Courtade–Kumar and Li–Médard conjectures.] arXiv:2410.10147.
]
