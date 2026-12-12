// Standalone Typst source. All fonts ship with Typst.
#let title = "Unique factorization of finite abstract storage devices"
#let ink = rgb("#17465c")
#set document(title: title, date: datetime(year: 2026, month: 12, day: 10))
#set page(
  paper: "a4", margin: (x: 25mm, top: 24mm, bottom: 24mm), numbering: "1",
  header: context if counter(page).get().first() > 1 {
    set text(size: 9pt, fill: ink)
    [Unique factorization of abstract storage devices #h(1fr) Working draft · 10 December 2026]
    line(length: 100%, stroke: 0.4pt + ink.lighten(55%))
  },
)
#set text(font: "Libertinus Serif", size: 11pt, lang: "en")
#set par(justify: true, leading: 0.62em)
#set heading(numbering: "1.1")
#show heading: set text(fill: ink)
#show link: set text(fill: ink)
#let note(body) = block(width: 100%, inset: 9pt, fill: rgb("#edf4f6"), breakable: false, body)
#let kmt = link("https://crypto.ethz.ch/publications/files/KoMaTe09.pdf#page=12")[\[1, §5\]]
#let hashimoto = link("https://doi.org/10.2307/1969532")[\[2\]]
#align(center)[
  #text(9pt, tracking: 1pt, fill: ink)[WORKING DRAFT  /  10 DECEMBER 2026]
  #v(5pt)
  #text(20pt, weight: "bold")[Unique factorization of finite \ abstract storage devices]
  #v(3pt)
  #block(width: 100%)[
    #set par(justify: false, leading: 0.4em)
    #set text(size: 10pt, fill: ink)
    *This paper has not been independently reviewed.* \
    See #link(<methods>)[Methods and contributions] for research and AI credits.
  ]
]

*Abstract.* A reader chooses a partition of the state space and learns the block containing the stored state. Can two different lists of indecomposable devices provide exactly the same information under simultaneous reads? For finite, nonempty devices we prove uniqueness up to permutation and mutual reduction. The key step is a common refinement of two product decompositions. We align the reads using their agreement sets, split states within connected components, then recover the integer multiplicities of repeated components. Cancellation follows. The accompanying Lean development proves these results starting from the reduction maps.

= The question and the result

König, Maurer and Tessaro #kmt proved uniqueness among binary factorizations. They asked whether prime factorizations are unique when the competing factors may have arbitrary output alphabets. We address that question with explicit nonemptiness and unit conventions.

A device $D$ has a finite nonempty state set $S$, a finite nonempty set $Q$ of read names and an equivalence relation $E_q$ on $S$ for each $q in Q$. Names may initially be redundant. A reduction from $D$ to $D'$ consists of maps $f:S -> S'$ and $g:Q -> Q'$ satisfying
$ E'_(g(q))(f(x),f(y)) ==> E_q(x,y). $
Thus the target read reveals enough to recover the source answer. Write $D equiv D'$ for mutual reduction. In the product $A B$, states and reads are pairs and agreement requires agreement in both coordinates. Reductions multiply. The one-state device $1$ is a unit. A device is equivalent to $1$ exactly when every read is constant. A *prime* is a nonunit whose every product decomposition has a unit factor.

#note[
  *Theorem 1.* Every device is equivalent to a finite product of primes. Any two such lists agree up to permutation and equivalence of the factors, with repetitions counted. The unit has the empty list. Moreover, $C A equiv C B$ implies $A equiv B$.
]

The proof turns on a stronger statement. If $A B equiv C D$, then there are devices $U,V,W,Z$ with
$ A equiv U V, quad B equiv W Z, quad C equiv U W, quad D equiv V Z. $
We call this *common refinement*. None of the four pieces has to be prime.

*Why both steps matter.* Products can hide their coordinates twice. A reader sees partitions with no indication of which factor contributed which block. Even after we recover the read coordinates, two disconnected pieces may respond identically to every named read within their respective state sets. The proof first aligns the names and then recovers how many copies of each piece occur.

#heading(level: 2, numbering: none)[Methods and contributions] <methods>

Astraea proposed using the decomposition of systems into reusable parts to identify related open problems in mathematics. OpenAI Codex identified the question of König, Maurer and Tessaro, developed the common-refinement proof, drafted the paper and formalized the main results in Lean 4.

#pagebreak()
= From mutual reduction to common read coordinates

== Reduced representatives

Call a device reduced if its reads separate states and their relations are pairwise incomparable under inclusion, with equality allowed only for the same name. Choose a representative minimizing $abs(S)+abs(Q)$ in its equivalence class. The state and read images of any self-reduction, with the relations restricted to those images, give an equivalent device. The reduction maps into this image and inclusion maps back. Minimality makes both maps injective. Indistinguishable states would allow a collapse of one onto the other. If $E_q subset.eq E_r$ for distinct names, replacing $r$ by $q$ would likewise collapse a read. Both are impossible.

A reduction from a separating device is injective on states. For a self-reduction of a reduced device, the state permutation has finite order. Iterating the reduction therefore produces an inverse on states. Composing with this inverse gives the identity on states, and incomparability forces the identity on reads as well. Hence the self-reduction is invertible. Given reductions both ways between reduced devices, both composites are invertible, so the reductions are isomorphisms. An isomorphism consists of bijections on both sets that preserve and reflect every agreement.

Products of reduced devices are reduced. To check a relation inclusion in one coordinate, hold the other state fixed. Separation follows by varying all pairs of reads. We may thus view the two products as different coordinate systems on one reduced device $P$, with rows $A,B$ and columns $C,D$.

== A poset intrinsic to the device

For states $x,y$ let $H(x,y)= {q in Q : E_q(x,y)}$. Order the distinct *nonempty* sets $H(x,y)$ by reverse inclusion, with bottom $Q$. In a product each such set is a rectangle. All pairs of local nonempty agreement sets occur independently. A nonempty rectangle determines its two projections, so this poset has both product decompositions. An empty rectangle would lose its projections.

Here is the bottom-element case of poset refinement #hashimoto. Embed each factor as an axis by setting its partner to bottom. An axis is a down-set closed under existing joins. Intersect each row axis with each column axis. Any element on a row axis is the join of its two column projections. Both lie below it and therefore in the corresponding intersections. Conversely, two such elements have a join because they lie on different column axes. This join belongs to the row axis. The same reasoning applies to columns. Both reconstructions take the least upper bound of all four entries and therefore coincide. No completeness of the poset is needed.

== Reading the coordinates

Encode a read by the collection of nonempty agreement sets containing it. This profile contains bottom and determines the relation. In the four poset coordinates the profile factors both by rows and by columns. A nonempty subset of a fourfold product with these properties equals the product of its four projections. Indeed, splice two witnesses by columns to obtain a prescribed row, do the same for the other row and splice the results by rows.

The four profile projections of a read will be its four names $u,v,w,z$. The first two depend only on the $A$ read and recover it, since their product recovers its local profile. The same holds for each row and column. The set of attainable name tuples consequently factors both by rows and by columns. A second application of splicing gives the full grid of names. The global profile recovers the read, so this is a bijection. In particular the $A$ read is specified by $(u,v)$, the $B$ read by $(w,z)$, the $C$ read by $(u,w)$ and the $D$ read by $(v,z)$.

#pagebreak()
= Recovering states inside one connected component

Connect two states if they agree on some read, and take connected components. Each component of a product is the product of two components. Project chains to see one implication. Conversely, move one coordinate at a time, keeping the other fixed by reflexivity. Component membership is therefore visible to every read. Restrict to one component of $P$ and its four local components. Keep all global read names, even if some now denote identical partitions.

== Kernels from partially fixed reads

For a subset $I$ of the four positions put
$ K_I = limits(inter.big)_(a in Q_I) limits(or.big)_(q bar.v _I = a) E_q , $
where $Q_I$ is the product of name sets on $I$ and the inner join means connectivity using only the indicated reads. Thus $K_I$ identifies two states if, for every fixed choice on $I$, some chain connects them while respecting that choice. With no fixed position the kernel is universal on our component. With all positions fixed it is equality because the reads separate states.

For either product description the kernel is the product of its local kernels. At each fixed choice, project a chain or lift two local chains one at a time. A local step extends to a permitted read because the allowed names form a rectangle. Then intersect over the independently chosen fixed names. No distributive law of partition lattices is involved.

In the row presentation $K_(u v)$ is equality of the $A$ state. In the column presentation it is the product of the $u$ kernel on $C$ and the $v$ kernel on $D$. Each of $K_u,K_v$ is universal on its other column. Hence
$ K_(u v) = K_u inter K_v. $
The analogous identities hold for the other three factors. Here a subscript names positions, rather than particular values at those positions.

== From quotient states to actual agreements

Map the $A$ component to the pair of its local quotients by $K_u$ and $K_v$. The map is injective by the identity just proved. To prescribe two quotient values, extend representatives to global states. Take the first state's $C$ coordinate and the second state's $D$ coordinate. The resulting $A$ state realizes both values. Thus the quotient map gives a full product.

For a fixed read, project its agreeing pairs onto each quotient. The same splice works on *edges*. Lift two agreeing pairs of $A$ to $P$ by holding a $B$ state fixed. Mix their $C$ and $D$ pairs and project back to $A$. Agreement survives and both desired projections are attained. Thus the relation on $A$ is exactly the product of its projections. Each projection is an equivalence, since it is the restriction to a slice with the other coordinate held fixed. This also explains why taking the least equivalence containing each image in Lean adds no extra pairs.

The global component quotient for position $u$ identifies canonically with the local quotient in $A$. Its kernel is pulled back from $A$ and the complementary coordinate is unrestricted. Projection of an edge commutes with this identification, since edges can be lifted with the other coordinate fixed. The same holds in $C$. Thus its relation depends only on $(u,v)$ and also only on $(u,w)$. It depends only on $u$ because two names agreeing there admit an intermediate name sharing the first name’s row and the second name’s column.

#pagebreak()
= Counting and reassembling the components

Classify a quotient piece by its isomorphism type with every global read name fixed. The preceding identification shows that the type at $u$ can be computed either from the $A$ component alone or from the $C$ component alone. This is the compatibility needed to count disconnected copies. Independent renaming of reads on different components would invalidate it.

Let $a,b,c,d$ index the four sets of occurring types. Count components of $A$ by their two types, writing $f(a,b)$ for the count. Define $g(c,d)$, $h(a,c)$ and $k(b,d)$ likewise for $B,C,D$. Every pair of row components yields one global component and conversely. Counting the same global components by columns gives
$ f(a,b) g(c,d) = h(a,c) k(b,d). $
The array has a positive entry. The following integer step matters even for perfect devices, where all components are singletons.

== An integral square

For a nonzero vector of natural numbers divide by the gcd of its entries to obtain a primitive vector. Proportional nonzero vectors have the same primitive vector, since taking gcd commutes with multiplication by a positive integer. The zero vector is zero times any primitive vector.

Fix a positive entry of the displayed array. Hold $c,d$ at their chosen values and vary $b$. Every $a$-slice of $f$ is proportional to the same nonzero $a$-slice of $h$. Holding $b,d$ fixed instead gives the converse for all slices of $h$. Repeat at the other three positions. Thus there are four primitive vectors $u,v,w,z$ and positive integers $r,s,t,p$ with
$ f=r u v, quad g=s w z, quad h=t u w, quad k=p v z, $
where juxtaposition of vectors denotes outer product. For instance, after factoring $u$ from $f$, the vector of column gcds is proportional to $v$ and has an integer gcd as its multiplier.

Substitution at a positive entry gives $r s=t p$. Write $e=gcd(r,t)$, $r=e m$ and $t=e n$. Coprimality gives $s=n l$ and $p=m l$ for some positive integer $l$. Replacing $(u,v,w,z)$ by $(e u,m v,n w,l z)$ absorbs all four scalars.

#pagebreak()
== Turning counts into devices

Take $u(a)$ disjoint copies of a representative of type $a$ for every $a$ to build $U$, and similarly build $V,W,Z$. Use the same names across copies and require every read to distinguish copies. Equivalently, keep all global names on each piece and ignore the irrelevant positions. Each requested pair of piece reads can be realized by a single global name because we have the full name grid.

For each type pair $(a,b)$ there are exactly $u(a) v(b)=f(a,b)$ copy pairs. Match them bijectively to the corresponding components of $A$. The local product isomorphisms combine into a global state bijection preserving all named reads, since no edge crosses components. It follows that $A equiv U V$. The three remaining equalities follow by the same construction with the same four devices. This proves common refinement.

*Example.* Write $C_n$ for a perfect device with $n$ states and a single read returning the state. Then $C_6 C_10 equiv C_15 C_4$. There is just one type of component in each position, a singleton, so the four tables contain the numbers $6,10,15,4$. A refinement is
$ mat(3, 2; 5, 2). $
The row products are $6,10$ and the column products are $15,4$. Counting types without their multiplicities would replace all four entries by ones, losing the entire example.

= Prime lists and cancellation

Reduced state count is well defined, multiplicative and equal to one exactly at the unit. Splitting a nonunit into two nonunits strictly decreases this count on each side. Thus prime factorizations exist.

Suppose $P X equiv Y T$ with $P,Y$ prime and $T$ a product of the remaining primes. Refine the equality as
$ P equiv a b, quad X equiv c d, quad Y equiv a c, quad T equiv b d. $
If $a$ is a nonunit then $b,c$ are units. This matches $P$ with $Y$ and leaves $X equiv T$. Otherwise $b equiv P$ and $c equiv Y$. Apply induction to $P d equiv T$, matching $P$ farther down the list and retaining $d$ as the remainder. Restoring $Y$ gives exactly $X$. The empty list cannot contain a prime divisor by state count. Repeated matching proves uniqueness, and deleting the same multiset from equal prime lists proves cancellation. This proves Theorem 1.

*Binary consequence.* A nontrivial device with at most two answers per read is prime. Otherwise choose a nonconstant read from each nontrivial factor. Their paired read distinguishes four answers, which cannot be simulated by any binary read. Hence any factorization into binary devices agrees with every prime factorization, even one initially allowed to contain nonbinary factors.

#pagebreak()
= What the formalization establishes

The accompanying Lean 4 development uses a finite nonempty type for the states and another for read names. It compares devices by reductions in both directions. Repeating an identical partition under several names has no effect, since the maps on names need not be injective. For example, a device returning the full state under either of two names is equivalent to one returning it under a single name.

#note[
  *Where to check the claim.* The theorem #raw("ASD.Device.unique_prime_factors") quantifies over actual lists of devices. For each device it supplies a prime list and proves that every other prime list gives a permutation of the same equivalence classes. Its only argument is the device. Common refinement is a proved lemma.
]

#align(center, table(
  columns: (1.55fr, 2.25fr),
  inset: 5pt,
  stroke: (x, y) => if y == 0 { (bottom: 0.6pt + ink) },
  table.header([*Lean files*], [*Role in the argument*]),
  [Base, Reduction], [Reductions, minimality and isomorphism],
  [AsdAlignment], [Poset axes and the full read grid],
  [AsdKernel, Kernels, Cells], [Paths, components and cell quotients],
  [Grid, Local], [Lifting, splicing and splitting agreements],
  [Labels, AsdCounts], [Named types and integral multiplicities],
  [Assembly, Refine], [Actual common factors up to reduction],
  [AsdUnique, Factorization], [Prime matching and device classes],
  [Statement], [Raw device lists and binary factors],
))

The file #raw("Storage.lean") audits the transitive axiom dependencies of the principal theorems during the build. Only propositional extensionality, classical choice and quotient soundness are permitted. The #link("https://github.com/GradExMachina/papers/tree/main/abstract-storage")[companion repository] includes the pinned dependencies and reproduction commands.

The proof uses classical choice, including the choice of representatives and of bijections between equally large finite sets. It gives no running time for finding a decomposition. A different question asks whether a table given without factor coordinates can be recognized efficiently as a product. We make no claim about that problem here.

The result concerns simultaneous reads, one from each factor. It does not treat sequential adaptive access, probabilistic devices, or security against an adversary. The kernel proof verifies the formal statements. The translation from the published question to these definitions, the exposition and the status of priority remain open to independent scrutiny.

#heading(numbering: none)[References]

#block[\[1\] Robert König, Ueli Maurer and Stefano Tessaro.
#link("https://crypto.ethz.ch/publications/files/KoMaTe09.pdf")[#emph[Abstract Storage Devices]].
SOFSEM 2009, Lecture Notes in Computer Science 5404, pp. 341–352. See Definitions 1–3 and the question following Theorem 3. #link("https://arxiv.org/abs/0706.2746")[Long version].]

#block[\[2\] Junji Hashimoto.
#link("https://doi.org/10.2307/1969532")[#emph[On Direct Product Decomposition of Partially Ordered Sets]].
Annals of Mathematics 54 (1951).]
