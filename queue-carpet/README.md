# Where did the 33rd bit go?

A test runner checks eleven queues. It runs two tests on each one,
a short one and a long one. In each test, we put a job in, restart
the queue and try to get the job back. Write `0` if the job comes
back and `1` if it's gone.

An investigator wants both results for every queue. A dashboard wants
one light per queue. If either test loses the job, the investigator
turns that light red.

Twenty-two bits from the runner to the investigator. Eleven from the
investigator to the dashboard. Thirty-three.

**Can you get the whole job done in 32 bits, even if I get to pick the
worst possible batch?**

Yes. In both of these examples, the investigator gets all 22 results
and the dashboard gets all eleven lights.

![With fixed lengths the two messages cost 22 and 11 bits. With only queue 2 red they cost 17 and 15. With all eleven red they cost 25 and 7. Both totals are 32.](diagrams/00-the-bill.png)

The trick is to give **“all red” a short name**.

Before the tests, we agree on two dictionaries. The runner uses one
to send a name for the entire batch. The investigator looks it up,
recovers all 22 results, then uses the other dictionary to send a
name for the picture on the dashboard.

Imagine that only queue 2 is red. We already know what happened in
twenty of the tests. The other ten queues passed both. That leaves
just three possibilities. Queue 2 failed the short test, the long
test or both.

Now let all eleven lights go red. Each queue could have failed in
any of those three ways. Three choices per queue, eleven queues.
That gives us **177,147 different batches** of test results, all
with exactly the same picture on the dashboard.

Give “all red” a seven-bit name and that leaves 25 bits for the
runner. **One abbreviation just made room for 177,147 long reports.**

In exchange we let “only queue 2 is red” take 15 bits. That leaves
17 bits for the runner. We only have to find short names for three
reports to cover this case.

The runner saves five bits. The investigator spends four of them.
**We keep one.** The same two dictionaries get the total down to
32 bits for every possible batch.

## What happened to the job?

Why would the investigator care which test failed?

In [the blog post](https://queueshaped.github.io/papers/generative-abstraction/),
queue 2 has room for one job. A producer calls `put` to leave a job for a worker.
Once the queue says `accepted`, it promises to keep the job until a
worker calls `take`, even across a restart.

We put in job A. Then we tried to put in job B. The queue said `full`.
We restarted it and tried to collect A.

It said `empty`. Nobody had taken A.

That was the **long test**. For the **short test** we started fresh
and left out the one step that seemed irrelevant. We never offered B.

![Two runs of queue 2 start empty and accept job A. The short test restarts the queue and gets A back. In the long test the queue refuses B before the restart and returns empty afterwards. In short, long order the results are 0 and 1.](diagrams/02-queue-two.png)

A came back.

Now we have a reason to look at the code that refuses a job. Perhaps
it damaged the saved copy of A. If both tests had failed, we'd want
to check whether A ever made it to disk.

**Same red light. Different places to look for the bug.**

## How to bring the 33rd bit back

The engineer on call sends us a message.

> Go ahead and send the test results tonight. We might want to flag
> only the queues that failed both tests. I'll confirm in the morning.

Under the original rule, queue 2 is red. Under the proposed rule,
it's green. The worst-case bill is **32 bits if we know the rule
tonight** and **33 bits if we learn it tomorrow**.

The engineer can tell us the rule in the morning, but waiting costs
us a bit. By then, the runner has already sent the report without
knowing which dashboard pictures would get short names.

There's a second way to lose the saving. Run the short tests on one
machine and the long tests on another. Have each send its results
independently. The first place the two sets of results meet is at
the investigator. By then both machines have already paid.

At eleven queues those changes cost the same. Try a hundred.

| Who sends the results? | 11 queues | 100 queues |
| --- | ---: | ---: |
| One runner, rule known in advance | 32 bits | 291 bits |
| One runner, rule chosen later | 33 bits | 292 bits |
| Two independent runners, rule known in advance | 33 bits | 300 bits |

Waiting until morning costs at most one extra bit for the entire
batch. Separating the runners costs about one extra bit for every
ten queues.

## What are we still free to ask?

Going from 33 bits to 32 costs us a little flexibility. We keep
every test result. We give up the option of waiting until morning
to decide what red means.

Now put all eleven red lights back on the dashboard.

Imagine you're the investigator. You're about to delete the test
results. I'd like you to keep the picture and enough information
to answer **one question** tomorrow, without running the tests again.

> Did the job come back when we left out the second `put`?

If I tell you tonight that I'll ask about queue 2, you need to save
**one extra bit**. Yes or no.

If I wait until tomorrow to pick the queue, you need **eleven extra
bits**. I'm still only going to ask once.

Why? Any subset of the eleven queues could have passed the short
test and failed the long one. The rest could have failed both.
That's 2,048 possible lists of yeses and nos behind the same red
lights. If you give two lists the same record, I can pick a queue
where they disagree.

Now the lab tells us something about how it runs these experiments.

> A queue has to pass the short test before we'll admit it to this batch.

How many extra bits do you need now?

**Zero.** Whichever queue I pick, the answer is yes.

In fact, look at those eleven red lights again. A moment ago they
were consistent with 177,147 different batches. Now they tell us
exactly what happened. Every queue passed the short test and failed
the long one.

The picture hasn't changed. The queues haven't taken another step.
What changed is what we know about the world they ran in.

And if everyone knows the lab's rule in advance, we can even cut
the traffic to **22 bits**. Send eleven lights down each wire. Green
means both tests passed. Red means only the long test failed. The
investigator can recover every result.

I keep coming back to two questions whenever I try to work out how
much state a system needs.

*What am I still free to ask you tomorrow?*

*What have you already promised me today?*

**Perhaps the real 33rd bit was the questions we saved for tomorrow.**

---

## A closer look

<details>
<summary>When can we send all the results in 22 bits?</summary>

The last example counts **memory** beyond a picture we already have.
The original puzzle counts **traffic** on two wires. The lab's promise
can change both.

Keep the original rule. Send the eleven lights to the investigator,
who forwards them to the dashboard. That's 11 + 11 = 22 bits.

* **In the original lab**, the investigator has to settle for the
  lights. Reports `01` and `11` both turn queue 2 red. We have lost
  the answer to the question that helped us find the bug.
* **In the new lab**, everyone knows in advance that the short test
  passed. Green means `00` and red means `01`. The very same messages
  recover every test result, even if we insist on the original job.

We count traffic for admitted batches. Running the admission test
and reporting rejected queues are outside that bill. If the promise
arrives after we send the report, it can still help us interpret the
evidence. It can't shorten a message we've already sent.

### What gets bigger, and what gets smaller?

Take a fixed set of possible batches. Two batches can share a record
if they agree on every question we need to answer. Adding a question
can split a group. A question whose answer we can already work out
leaves every group intact.

In the original lab, if all the lights are red and I may pick any of
$k$ queues, all $2^k$ patterns of short-test answers are possible.
The number of possible records grows exponentially. The memory needed
to pick out one record grows by a single bit per queue.

A guarantee from the environment can remove whole groups. Here it
leaves one. A recorder that saves just the lights suddenly qualifies,
even though we haven't changed a line of its code.

### When do 22 bits suffice?

On our two wires, fix a rule for which all 2,048 pictures are possible.
**A 22-bit worst-case bill is possible exactly when the investigator
can answer every required question from the lights alone.**

If so, send the picture twice. For the converse, pick one batch per
picture. Each wire must distinguish all 2,048 pictures on these
batches, so the average length on each wire is at least eleven bits
by Kraft's inequality.

Suppose the investigator also has to distinguish two batches with the
same picture. At least one extra word in the first dictionary is now
needed. That leaves strictly less than the whole tree for the 2,048
selected words. Their average length must exceed eleven bits, so at
least one batch costs more than 22 in total.

</details>

<details>
<summary>What if we compile both rules tonight?</summary>

### The Futamura projections

Imagine giving the engineer a tiny programming language with just
two programs, `either` and `both`.

Our interpreter `I(rule, batch)` builds a pair of dictionaries for
the rule, then uses them to send the batch. In both cases the
investigator gets queue 2's `01` back. Run `either` and the light
goes red. Run `both` and it stays green.

We can build the dictionaries before a single test has run. How
much further can we take that idea?

A *specialiser* `S` takes a program and its first input. It does
what it can with that input and gives us a program that takes the
rest. The fun starts when `S` can specialise its own code.

1. **Fix the rule.** `S(I, either)` gives us a **program** waiting
   for a batch. We can reuse it every night we run `either`.
2. **Fix the interpreter.** Suppose we want to run `S(I, rule)`
   for a different rule each night. Specialise `S` with `I` as
   its first input. `S(S, I)` gives us a **compiler** waiting for
   a rule. Give it `either` and out comes the program from step 1.
3. **Fix the specialiser.** Now look at `S(S, I)`. What if we
   leave the interpreter open too? `S(S, S)` gives us a **compiler
   generator**. Give it our interpreter and out comes the compiler
   from step 2.

Those are the [three Futamura projections](https://www.cs.utexas.edu/~novak/jonesgomardsestoft.pdf#page=85).
Now feed in the interpreter, the rule and the batch, in that
order. We get exactly the messages we started with.

~~~text
  generator(I)(either)(batch)
= compiler(either)(batch)
= program(batch)
= I(either, batch)
~~~

Here's the catch. **We can have both programs sitting on disk
tonight and still need 33 bits in the worst case.**

We got down to 32 bits by designing the two dictionaries together
for the chosen rule. Compiling both rules gives us both pairs of
dictionaries. The runner still has to send one message tonight.
Which pair will the engineer want in the morning?

</details>

<details>
<summary>What do the 17-bit and 15-bit messages actually say?</summary>

We write the short result first. Queue 2 passed the short test and
failed the long one, so its report is `01`. Every other queue reports
`00`. Here's how the runner collects the two rows of results.

~~~text
Queue        1  2  3  4  5  6  7  8  9 10 11
Short        0  0  0  0  0  0  0  0  0  0  0
Long         0  1  0  0  0  0  0  0  0  0  0
Batch       00 01 00 00 00 00 00 00 00 00 00
~~~

![Queue 2 reports 01 and the ten others report 00. Only the second light is red. The runner sends 00000000010000011 and the investigator sends 111111111111101, for a total of 17 + 15 = 32 bits.](diagrams/01-two-messages.png)

### How can 17 bits say as much as 22?

There are $4^{11}=2^{22}$ possible batches. If every name has to be
the same length, we need all 22 bits. Our dictionary gives four
batches 16-bit names, 129 batches 17-bit names and some batches
names as long as 25 bits.

The runner looks up our batch and sends `00000000010000011`.
Stop the transmission one bit early. After the first 16 bits, exactly
two entries in the investigator's dictionary still fit.

![The two batches share the first 16 bits, 0000000001000001. A final 0 means queue 3 failed both tests. A final 1 means queue 2 failed the long test. All other tests passed.](diagrams/03-seventeenth-bit.png)

The next bit is `1`. That settles it. No longer name starts with
`00000000010000011`, so the investigator knows to stop. **The
investigator has recovered all 22 test results** before a single bit
has gone to the dashboard.

What did that shortcut cost us? Take our 17-bit name and append any
five bits. There are $2^5=32$ ways to do it. We've given up **32
possible 22-bit names** to name this one batch. We make room elsewhere
by letting other names grow. A single unused 22-bit prefix can hold
eight different 25-bit names.

### Where did those 15 bits come from?

Only three batches turn just the second light red. The ten green
queues must all have reported `00`. Queue 2 could have failed the long
test, the short test or both. Here are the three entries.

| Queue 2 reports | Runner sends | Investigator sends |
| :---: | --- | --- |
| **`01`** | **`00000000010000011`** | **`111111111111101`** |
| `10` | `00000000010000100` | `111111111111101` |
| `11` | `00000000010000101` | `111111111111101` |

We're on the first row. Turn each `00` into a green light (`0`) and
every other pair into a red light (`1`). That gives `01000000000`.
The investigator looks up that picture in the second dictionary
and sends its 15-bit name, `111111111111101`. The dashboard looks
it up in reverse and lights up queue 2. Try the other two rows.
The first message changes. The second stays exactly the same.

The [calculation below](#why-exactly-15) explains how the dictionaries
assign those lengths.

</details>

<details>
<summary>How do we build the dictionaries? Why eleven queues?</summary>

### What counts as a bit?

Here are all four reports the investigator might receive.

| Short, long | One possible explanation | Loss in at least one test? | Loss in both tests? |
| --- | --- | :---: | :---: |
| `00` | The queue saved A and kept it safe. | No | No |
| `01` | Refusing B damaged the saved copy of A. | Yes | No |
| `10` | Refusing B flushed A from memory to disk. | Yes | No |
| `11` | A only ever lived in memory. | Yes | Yes |

We'll use the original rule, where either loss turns the light red.
Every ordered batch is possible, including repetitions. The investigator
needs the exact batch and the dashboard needs the lights in queue order.

~~~text
Runner ── test results ──▶ Investigator ── lights ──▶ Dashboard
~~~

The dashboard sees only the second message. Each wire has its own binary
*prefix code* for a whole batch. No valid word starts with another valid
word on that wire, so the reader knows when to stop. Everyone knows the
batch size and the codebooks. There are no length headers, timing hints
or replies.

Each wire charges the same price per bit. **Add the two bills for the
same batch**, then take the worst batch.

### Why the two messages fit

The first wire sometimes needs 25 bits and the second sometimes
needs 16. Those peaks occur on different batches. If the two links
have separate hard limits, the original 22 and 11 are optimal.

Start at the dashboard. For each string of lights $y$, count how many
batches give that answer. Call the count $n_y$. For example, with three
queues, red–green–red means

~~~text
{01, 10, 11} × {00} × {01, 10, 11}     3 × 1 × 3 = 9 batches
~~~

Suppose the second wire spends $b_y$ bits on that answer. If there are
several words for it, keep the shortest. To meet a total budget of $K$,
each of those nine batches now has at most $K-b_y$ bits on the first
wire.

A word of length $a$ takes up a fraction $2^{-a}$ of a binary tree.
Use `01` and a quarter of the tree is spoken for. By Kraft's inequality,
a list of lengths fits exactly when those fractions add up to at most
one. To build the code, take the shortest words first, always picking
the leftmost free branch.

Give every first message its full allowance. Shortening it would only
take up more of the tree. So the test for the two codes to fit is

$$
\sum_y n_y\,2^{-(K-b_y)}\le 1
\quad\Longleftrightarrow\quad
\sum_y n_y\,2^{b_y}\le 2^K.
$$

Picture the $2^K$ slots at depth $K$ of the first tree. A batch that
leaves $b_y$ bits for the dashboard occupies at least $2^{b_y}$ slots.
**Every extra bit on the second wire doubles the space its group needs
in the first tree.**

That gives us a recipe for choosing the second code. Start with one
weight $n_y$ per answer. Take out the two smallest weights $u,v$ and
put back $2(u+v)$. Repeat until one number remains. Call it $M$.

Here's the whole calculation for two queues. The four possible light
patterns have weights 1, 3, 3 and 9.

~~~text
1   3   3   9       merge 1 and 3
    3   8   9       merge 3 and 8
        9  22       merge 9 and 22
           62       fits under 64, so six bits suffice
~~~

This is [exponential Huffman coding](https://arxiv.org/pdf/cs/0511003#page=3).
It gives the smallest possible sum. An optimal tree can be taken to
have two children at every fork. Put the two smallest weights on a
deepest pair of sibling leaves. Swapping a smaller weight deeper can
only help. Collapsing those siblings removes one bit from each path,
so doubling their combined weight keeps the sum unchanged. Now we
have the same problem with one fewer leaf.

| Queues | Minimum $M$ | Smallest $K$ with $2^K\ge M$ | Fixed widths |
| ---: | ---: | ---: | ---: |
| 1 | 8 | 3 | 3 |
| 2 | 62 | 6 | 6 |
| 9 | 75,115,328 | 27 | 27 |
| 10 | 557,579,392 | 30 | 30 |
| **11** | **4,197,876,352** | **32** | **33** |

Ten queues just miss $2^{29}=536{,}870{,}912$. Eleven slip under
$2^{32}=4{,}294{,}967{,}296$. The [program](check.py) checks every
smaller positive batch size too.

### Could we send just one bit for “all clear”?

Give `0` to “everything's fine” and start every other dashboard message
with `1`. That reserves half the second tree for one answer. Run the
same merges on the other 2,047 answers and put the result on the other
branch. Even the best such tree gives $M=8{,}395{,}425{,}026$. We're
back to 33 bits.

### Why exactly 15?

Find `01000000000` among the 2,048 possible pictures. Put a pencil
mark beside its weight, **3**. Each time the marked weight gets
merged, move the mark to its parent. Ignore merges elsewhere.

Our 3 first meets another 3, giving $2(3+3)=12$. The 12 eventually
meets a 27, giving $2(12+27)=78$. Here's the start and end of the
marked path in our [encoder](check.py).

| Merge | Marked weight | Other weight | Parent |
| ---: | ---: | ---: | ---: |
| 1 | 3 | 3 | 12 |
| 2 | 12 | 27 | 78 |
| 3 | 78 | 81 | 318 |
| … | … | … | … |
| 15 | 1,429,721,984 | 669,216,192 | 4,197,876,352 |

Each merge puts one more fork above our picture. Coming back down
from the root takes **15 left-or-right choices**, one bit each. That
leaves $32-15=17$ bits for each of the three batches in the worked
example. If we break ties differently, a different picture might get
this length. Fifteen is a property of this particular dictionary.

The merges settle the lengths. To pick the actual digits, we assign
the shortest words first, taking the first free binary number each
time. Within a length we go in order of the light patterns, then
in order of the reports. Start counting at zero.

For example, the runner has already used four 16-bit words. Each
rules out two 17-bit words, one ending in `0` and one in `1`. That's
eight slots taken. Another 123 batches come before ours at length
17. So our batch gets number $8+123=131$, written with leading zeros
to fill 17 bits. The same count on the dashboard side gives us the
second message.

| Wire | Slots blocked + earlier words | Written in binary |
| --- | ---: | --- |
| Runner to investigator | 8 + 123 = 131 | `00000000010000011` |
| Investigator to dashboard | 32,746 + 19 = 32,765 | `111111111111101` |

To see both possibilities at bit 17, all fifteen merges and the
three dictionary entries, run `python3 -I queue-carpet/check.py --example`.

</details>

<details>
<summary>Why does the bit come back? What changes at a hundred queues?</summary>

### I'll tell you in the morning

Back to the engineer on call. One rule will apply to the entire batch.
If a light goes red when *either* test fails, we've just seen how to
spend 32 bits.

If the engineer wants to flag queues that failed *both* tests, we can
do that in 32 bits too. Flip the test bits and run the same code.
The investigator can undo the flip to recover the original reports.
The dashboard flips each light, since “both runs failed” means
“neither run succeeded”.

What if we wait until the runner has sent its message?

Here's a way to spend at most one extra bit. Tonight the runner tries
both first codes on the actual batch and picks the shorter word. It
sticks a `0` or a `1` on the front to tell the investigator which book
to open. The investigator can now recover every result.

In the morning, the investigator uses the second code for the rule
the engineer chose. Before adding the tag, the runner spent at most
what it would have spent had it known that choice all along. So the
total is at most $32+1$.

In this scheme **the extra bit says which codebook the runner used
last night**. It can't say which rule the engineer will choose tomorrow.

Could a cleverer code get rid of it? Here's how to prove it can't.

#### One test bit is enough to catch us out

Whatever the runner sends tonight has to leave enough room for *either*
of tomorrow's bills. So for each batch we can pick just one of the two
bills to charge in our lower bound. We can even use a different choice
on different batches, since the guarantee has to hold for every batch
and every choice.

Look at the short test on the **first queue**.

| First short result | Charge the code for | First light then equals |
| --- | --- | --- |
| `0` | Either | The first long result |
| `1` | Both | The first long result |

In the top half, the first light can go either way, with exactly one
way to get each colour. The other ten lights have the familiar one
or three possibilities apiece. So the list of weights for this half
is **two copies of the ten-queue list**. The bottom half has the same
weights with red and green exchanged.

The two halves get separate dashboard codes. Run the merges on that
doubled list and even the best code for each half takes at least
2,230,317,568 slots in the first tree. Tonight's messages all have to
fit in **one** tree, so we have to add the two counts.

$$
2\times 2{,}230{,}317{,}568
=4{,}460{,}635{,}136 > 2^{32}.
$$

We counted only the two messages on the wires. Even with the
engineer's announcement left off the bill, waiting cost us one bit.

### What if we run the tests on separate machines?

Tell everyone the rule is *either* well in advance. This time one
machine runs all the short tests and another runs all the long ones.
Each sends its own prefix-coded message to the investigator. Neither
can see the other's results or message.

~~~text
Short tests ──▶ Investigator ──▶ Dashboard
Long tests  ──↗
~~~

Each machine has to distinguish all 2,048 possible strings of eleven
results. If two short strings got the same message, we could hold the
long string fixed and the investigator could never tell which batch
we ran.

Now take a pencil and cross out every batch where the two machines
disagree anywhere. Just for the proof. The machines still have to
handle all the batches.

| Short results | Long results | Lights |
| --- | --- | --- |
| `000…000` | `000…000` | `000…000` |
| `000…001` | `000…001` | `000…001` |
| … | … | … |
| `111…111` | `111…111` | `111…111` |

Read down any column. Every eleven-bit string appears exactly once.
A prefix code for 2,048 distinct messages needs at least eleven bits
on average when you count each once. That's Kraft's inequality again,
using the arithmetic–geometric mean inequality.

Add the three averages. On the rows we kept, the average bill is at
least 33. **Some single row costs at least 33 bits.** Eleven bits on
each wire achieves it.

The original runner could look at the two strings together and decide
how much room to leave for the lights. We've moved that first meeting
of the two strings one hop down the line. By then both machines have
already paid.

### What happens at a hundred queues?

The codebook tag works once for the **whole batch**, however large.
Even with a menu of $m$ rules, we can pick the shortest first word
and pay at most $\lceil\log_2 m\rceil$ extra bits over the most expensive
advance choice, provided every first code recovers the full batch.

The two-machine proof, on the other hand, works for every batch size
$n$. It costs exactly $3n$ bits to do the job that way.

#### How to check a hundred queues

There are $4^{100}$ batches and $2^{100}$ strings of lights. We can
price the advance choice starting with just **101 counts**. A string with
$r$ red lights has weight $3^r$, and there are $\binom{100}{r}$ such
strings. Whenever the smallest weight occurs more than once, merge
its pairs in bulk. Otherwise merge the two smallest as before. We
get 291 bits without writing down a single codeword.

The tag gives us 292 for a late choice. To rule out 291, sharpen the
trick we used on the first queue. This time charge *either* when the
batch contains at least as many `00`s as `11`s. Charge *both* otherwise.

For *either*, a pattern with $r$ red lights has $100-r$ copies of `00`.
If $j$ of its reds came from `11`, the rest must be `01` or `10`. So keep
only the terms with $j\le 100-r$ in the count

$$
\sum_{j=0}^{r}\binom{r}{j}2^{r-j}=3^r.
$$

For *both*, swap the colours and the roles of `00` and `11`. Use a strict
inequality because we already charged the ties. We can drop any
zero weights, which only makes the task easier. [Merge each list
separately](check.py) and add the two root weights. They exceed the
$2^{291}$ available slots by just under 1.7%. We need the extra bit.

</details>

<details>
<summary>How much can we save? A picture of the answer</summary>

### How much is it worth to see both results?

For one queue, the two weights are 1 and 3. Take their square roots
and add them. Write $Z=1+\sqrt{3}$. For $n$ queues, multiplying out
the brackets gives $\sum_y\sqrt{n_y}=Z^n$.

Why square roots? The two trees have opposite needs. A verdict with
a short word occupies more of the second tree and less of the first.
Multiply the two terms together and the length cancels. For an optimal
second code, Cauchy–Schwarz and Kraft give

$$
Z^{2n}
=\left(\sum_y\sqrt{n_y\,2^{b_y}}\sqrt{2^{-b_y}}\right)^2
\le M\sum_y 2^{-b_y}\le M.
$$

Give each verdict a share $\sqrt{n_y}/Z^n$ of the second tree. Round
the negative base-two logarithm of each share up to a whole bit. The
shares still fit, and the sum we pay is less than twice the ideal one.
So $Z^{2n}\le M<2Z^{2n}$. Rounding the overall budget up costs less
than one more bit per batch.

The worst-case cost per queue for one runner therefore tends to

$$
2\log_2(1+\sqrt{3})=2.89996862695\ldots
$$

Separating the runners costs **0.100031 bits per queue** in the limit.
Waiting until morning costs **zero per queue** in the limit. Both cost
us the very same bit at eleven.

#### Which questions let us save anything at all?

Ask only whether the **long** run lost the job. The four reports now
fall into two pairs. Substitute $\sqrt{2}+\sqrt{2}$ for $Z$ and the
lower bound is exactly three bits per queue, even with one runner
and plenty of notice.

This works for any finite list of reports grouped by their answers.
If the $q$ possible answers have group sizes $d_1,\ldots,d_q$, the
same proof gives a limiting cost of $2\log_2\sum_i\sqrt{d_i}$. Compare
that with pricing each wire separately. By Cauchy–Schwarz,

$$
\left(\sum_i\sqrt{d_i}\right)^2\le q\sum_i d_i,
$$

with equality exactly when every group has the same size. Take logs
and the right side is the sum of the two separate rates.
**We can save bits precisely when some answers leave the investigator
with more possibilities than others.**

### Draw the question

Give each report a row and each answer a column. Mark the four possible
cells. Inside each marked rectangle, draw the same picture for the
next queue.

![The clear column contains 00. The alarm column contains 01, 10 and 11. Repeating the pattern gives sixteen rectangles for two queues and 256 for four.](carpet.svg)

Keep going forever. This is a Bedford–McMullen carpet. You can measure
its dimension by counting boxes of one size, or by allowing a cover to
use smaller pieces where that helps. The [classical dimension formulas](https://arxiv.org/pdf/2111.05625#page=5)
give different answers here.

| Dimension | For this carpet | Twice that number |
| --- | ---: | ---: |
| Box | $1+\log_4(4/2)=1.5$ | 3 |
| Hausdorff | $\log_2(\sqrt{1}+\sqrt{3})$ | 2.899969… |

The square roots come from the grid's aspect ratio in logarithms,
$\log 2/\log 4$. [McMullen's 1984 paper](https://abel.math.harvard.edu/~ctm/papers/home/text/papers/carpets/carpets.pdf)
does the calculation with the axes exchanged.

For this grid and these equally priced wires, **twice the gap between
the dimensions is the limiting saving per queue from letting one
runner see both tests**.

The per-queue cost of waiting until morning vanishes in the limit.
You could know both dimensions to a thousand decimal places and
still miss the 33rd bit.

</details>

<details>
<summary>What do probability and tensors have to do with it?</summary>

### Two incompatible ideas of “uniform”

Pick a report uniformly. The light is red three quarters of the time.
Pick a colour uniformly. It's red half the time. We never specified how
often queues fail, yet these two distributions tell us exactly how much
we can save.

Write $P=(1/4,3/4)$ and $Q=(1/2,1/2)$. Measure the mismatch between
a distribution $R$ and $P$ in bits using
$D_{\rm KL}(R\Vert P)=\sum_i R_i\log_2(R_i/P_i)$, omitting zero terms.
Then

$$
3-2\log_2(1+\sqrt{3})
=-2\log_2\sum_i\sqrt{P_i Q_i}
=\min_R\left[D_{\rm KL}(R\Vert P)+D_{\rm KL}(R\Vert Q)\right].
$$

For a proof of this [Rényi divergence identity](https://arxiv.org/pdf/1206.2459#page=17),
normalise $\sqrt{P_i Q_i}$ to a distribution $R^*$. Expanding the sum
of divergences gives the middle expression plus $2D_{\rm KL}(R\Vert R^*)$.
The minimum occurs at $R^*$. Its two weights are in the ratio
$1:\sqrt{3}$, exactly the shares of the ideal second tree.

### A tensor with four nonzero entries

We originally came to this puzzle through
[Euclidean prices for tensors](https://github.com/openai/math/blob/main/preprints/Euclidean-geometry-in-the-asymptotic-spectrum-of-tensors-November-24-2026/build/intro.tex#L10-L53).
Place the runner, investigator and dashboard at 0, 1 and 2 on a line.
Write $e_x$ for the vector with a single 1 at position $x$ and zeros
elsewhere. For one queue the tensor listing the allowed triples is

$$
T=\sum_x e_x\otimes e_x\otimes e_{g(x)},
$$

where $x$ is the report and $g(x)$ its verdict. Grouping by verdict
gives two blocks disjoint at all three sites. Within a block only
the first two sites share a variable label. They are one unit apart,
so a block of size $k$ has price $\log_2 k$. The whole span is two.
Under the preprint's [normalisation for direct sums](https://github.com/openai/math/blob/main/preprints/Euclidean-geometry-in-the-asymptotic-spectrum-of-tensors-November-24-2026/build/prices.tex#L79-L105),
we add $2^{\text{price}/2}$ over the blocks. That gives $1+\sqrt{3}$.

Converting back gives precisely the limiting traffic. That left a
practical question. Could we actually send the messages for that price?

Now we can print the bits.

</details>

## Sources, methods and checks

Editable Excalidraw drawings · [The two bills](diagrams/00-the-bill.excalidraw) · [Queue 2's two tests](diagrams/02-queue-two.excalidraw) · [The messages](diagrams/01-two-messages.excalidraw) · [The 17th bit](diagrams/03-seventeenth-bit.excalidraw)

For more than two levels of detail, [Martin et al., Proposition A.2](https://proceedings.mlr.press/v162/martin22a/martin22a.pdf#page=11)
give the entropy calculation for a hierarchy of choices. The equal
group size test has a geometric counterpart in [Kenyon and Peres'
criterion, restated by Feng](https://arxiv.org/pdf/2405.03213#page=17).
At each level, count how many finer groups sit inside each coarser one.

**A note from Astraea**

I wanted to know what the geometry of tensors could tell us about
abstraction. We'd already seen how much of a queue you could forget
once you knew what its callers cared about. I wondered whether we
could do the same thing with the messages between them. Couldn't
we just send one bit when everything was fine? What if we gave each
caller a different level of detail?

I kept running into the same idea from opposite directions. Every
question I wanted to keep open could force me to remember more. Every
guarantee I could get from the environment might let me forget something.

**Methods**

Astraea and OpenAI Codex wrote this essay together. Astraea framed
the missing bit as the price of keeping a choice open. She shaped
the walkthrough of the two messages, connected the puzzle to the
Futamura projections and proposed the closing joke.

Codex derived the coding construction and the arguments for separate
runners and a late choice of rule, checked the literature, drew the
figures and implemented the [encoder and checks](check.py).

The coding, divergence and dimension formulas have established
histories. We make no priority claim. This draft has had no independent
review.

Run the checks from the repository root with Python 3.10 or later.

~~~sh
python3 -I queue-carpet/check.py
python3 -I queue-carpet/check.py --all-eleven
~~~

The first command compares the optimiser with exhaustive tree shapes
for one and two queues, round-trips every batch through four queues
and checks both ends of each code range through twelve. It checks
the one-bit all-clear and late-choice bounds, tests both choices
after decoding a tagged message on small batches and checks the costs
for every feasible pair of eleven-light verdict strings. It also
compares the grouped calculation with the explicit trees and checks
both the advance and late prices for a hundred queues. It counts
the possible short-test answers behind an all-red screen and checks
that the lights recover every admitted batch under the lab's guarantee.

The second command additionally sends and decodes all 4,194,304
eleven-queue batches under the original “either” rule. The optimality
arguments are in the text.
