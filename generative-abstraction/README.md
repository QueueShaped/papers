# A queue is queue-shaped

*How to build four billion queues and lose one job*

Here is a bug report with a seemingly irrelevant line in it.

```text
put       → accepted
put       → full
restart   → ready
take      → empty
```

The queue has room for one job. The first job was supposed to survive a
restart. Nobody took it. Where did it go?

To reproduce the bug with fewer steps, you might delete the second
`put`. The queue refused it, after all.

That edit can make the bug disappear.

## What shape is a queue?

Suppose you're assembling a system out of interchangeable parts.
There's a hole where a queue ought to go. What would fit?

One way is to hand somebody a keyboard with two keys, `put` and `take`,
and a screen that shows the reply to each keystroke. They get to choose
the next key after reading the reply. They have no clock, no access to
the machine and, for now, no way to restart it.

Our one-slot queue starts empty. All jobs are identical. We can write
down the entire contract for this user in four rows.

| Before | Key | Reply | After |
| --- | --- | --- | --- |
| Empty | `put` | `accepted` | Full |
| Empty | `take` | `empty` | Empty |
| Full | `put` | `full` | Full |
| Full | `take` | `item` | Empty |

A single bit is enough to implement this queue. It's also necessary.
The person at the keyboard can distinguish the two states with one
`take`.

We can forget about files, pointers, locks and everything else behind
the keyboard. A two-state machine answers every question this person
can ask.

## One queue, three bits

Let's build a second queue, B. Give it three bits and start it at
`000`. The leftmost bit records occupancy. A `0` means empty and a `1`
means full. The other two bits encode a private number from 0 to 3.
We'll write `000` as `E0` for “empty, zero” and `110` as `F2` for
“full, two”.

On every call, use the leftmost bit and the four-row table to decide
what to say and what the next occupancy bit should be. Set the private
bits to `10` if we refused a job and to `00` otherwise.

![On put, put, take the one-bit queue visits 0, 1, 1, 0 and queue B visits 000, 100, 110, 000. Both reply accepted, full, item.](diagrams/01-three-bits.png)

Cover the last two bits of each state in the bottom row. What's left
is exactly the top row. The second `put` moves B from `F0` to `F2`.
Both states still have a job for the next `take`.

This works for **every** sequence of calls. Both queues start empty.
Whenever they agree about occupancy, the same key gives the same reply
and leaves them agreeing about occupancy again. Even a person choosing
the next key based on everything they've seen gets the same evidence.

## Where is the bit?

We made it easy to cover up two bits of B. What if nobody tells us
which bit to look at? What if occupancy is the parity of a thousand
bits?

Take any deterministic machine that gives the promised replies to
every finite sequence of `put` and `take`. For each state it can reach
from the start, ask one question.

**What would `take` return right now?**

If the answer is `empty`, colour the state Empty. If it's `item`,
colour it Full. We're colouring the state *before* the call. Here's
one example with five reachable states whose names tell us nothing.

![Of five private states, a and d would return empty, while b, c and e would return item. The machine starts at a. The arrows between the two colours reproduce all four rows of the queue contract.](diagrams/02-colouring.png)

The loop on Full means a refused `put` must stay in the same colour.
It can still move from `b` to `e`.

Why does this work for every implementation? Suppose two histories
lead to the same private state. Could the queue be empty after one
and full after the other? Append `take` to both. The machine has to
give the same reply from the same state, but the contract would
require two different replies. So every reachable state has exactly
one possible colour.

The start must be Empty. From every reachable state, each key must
give the reply **and** lead to the colour in the four-row table.
A wrong reply gives the machine away immediately. A wrong destination
colour gives it away one `take` later.

This works backwards too. Give us any colouring that starts Empty
and obeys those four rows. After each key the machine has given the
right reply and is in the right colour for the next key. By induction
it passes every finite experiment.

**Every implementation of this queue has the same two-colour picture.**
The two groups can be different sizes. We never needed a bound on
private memory, and the contract says nothing about unreachable states.

## Four billion ways to fill in a table

We never used B's rule for the private bits in that argument.
**How many different rules could we have chosen?**

Go back to B's three bits. This time we'll fix the colours in advance.
`E0` through `E3` are Empty and `F0` through `F3` are Full. We'll fill
in a complete table, so we'll enforce the rule even on rows a
particular machine might never reach.

Suppose the machine is in `F0` and the user presses `put`. The reply
has to be `full`. Where should the machine go next?

Any of `F0`, `F1`, `F2` or `F3` will do. In particular, **the queue can
change state while refusing a job.**

Fill in the rest of the table the same way. Copy the promised reply.
Look up whether the next state should be empty or full. Pick any one
of the four states in that group. Make each choice once, when building
the machine.

Eight states times two keys give sixteen choices, each with four options.

$$
4^{16} = 4{,}294{,}967{,}296.
$$

These are distinct labelled transition tables. Some differ only in
unreachable rows or in the names of private states. A 32-bit string
selects a whole table, two bits per choice. Start each machine at `E0`.
The same proof works for all four billion.

This is the sense in which **abstraction is generative**. Reading the
table forwards tells us which details we can forget. Reading it
backwards tells us where we have design freedom. Once we fix the
states and their colours, we can choose the destination within the
required colour independently for each row.

## Give the user a third key

Put `restart` on the keyboard. Give it the same meaning on every
machine. In `F0` and `F1` the job has a recoverable copy. In `F2` and
`F3` the job lives only in memory. Restart returns `ready` and takes
the first two states to `F0`. It takes every other state to `E0`.

Now try the obvious durability test from a fresh start.

```text
put       → accepted
restart   → ready
take      → item
```

Exactly half the tables pass. The first `put` must land in `F0` or
`F1`. The other fifteen choices remain free. The count depends on
fixing the restart rule. If each implementer could define `restart`
to leave the state untouched, every original table could pass.

Our three-bit queue B passes. So does a simpler queue A that always
sets its private bits to `00`. Both land in `F0` after accepting the
first job. Start there and offer a second job before the restart.

![After a refused put, A stays at F0 and B moves to F2. Both say ready on restart. A recovers to F0 and B resets to E0. The next take returns item from A and empty from B. Both finish at E0.](diagrams/03-third-key.png)

After `restart` only A still has a job, yet both screens say `ready`.
Only the next `take` lets the user see the difference.

There's our bug report. Queue B saved the job when it accepted it.
While refusing a second job it invalidated the recoverable copy of the
first. Until the restart, the first job was still there for the taking.

How many tables behave like B on these two tests? The first `put` has
two destinations that pass the short test. Whichever one we choose,
the refused `put` from there has two destinations that lose the job on
restart. Those choices concern different rows. Fourteen rows remain
free.

$$
2 \times 2 \times 4^{14} = 4^{15} = 1{,}073{,}741{,}824.
$$

**A quarter of the tables pass the simple durability test and fail the
one in the bug report.** That's a fraction of labelled tables, with
no assumption about how likely an engineer is to build any of them.

## The caller supplies the questions

Who brought the third key? In a running system it might be a deployment
controller. The producer still calls `put`. The worker still calls
`take`. Neither changed a line of code. A rolling deployment now puts a
restart between their calls.

[Hyrum's Law](https://www.hyrumslaw.com/) describes how, as a service
acquires users, somebody comes to depend on each observable behaviour.
It's easy to overlook a user whose only interaction with the service
is to kill it and start it again.

Here is a precise way to describe the shape of the hole. Let $E[S]$
mean the surrounding system $E$ with component $S$ plugged in. For
each allowed surrounding system $E$ and each allowed question $q$,
we require

$$
q(E[S]) = q(E[T]).
$$

If that holds, $S$ and $T$ are interchangeable for those experiments.
Suppose our allowed environments include every combination of an
allowed caller and an allowed wrapper. Then we can wrap either
component and the guarantee still holds. Any caller that could tell
the wrapped components apart could have brought that wrapper along
as part of the original experiment.

For queues A and B, the producer, deployment controller and worker
together form a particular $E$. The question $q$ is just “Did the
worker get an item?” With the third key available, the answer can
depend on which queue we installed.

## Back to the bug report

We know how to build a queue that produces the reported failure.
How much does that tell us about the queue that actually failed?

Consider a third queue, C, that keeps every job in volatile memory.
It loses the job as soon as the process restarts. On the original
four lines, B and C give identical replies. Even a perfect recording
of those replies leaves us with two different fixes to consider.
We could change how a queue accepts a job, or how it refuses one.

Run the experiment again from the same initial state, this time
without the second `put`. Read each run from top to bottom. The
handwritten notes under the replies show what each queue does
privately. The caller sees only the replies.

![Side by side, the original run and a run without the second put. In the original, B loses its saved copy on refusal and C never saves one. Both reply accepted, full, ready, empty. In the shorter run both reply accepted and ready, then B returns item and C returns empty.](diagrams/04-refused-write.png)

In the shorter run, both queues still say `ready`. Now press `take`.
If the job comes back, we can rule out C. If it's gone, we can rule
out B. Other explanations may still fit.

If we were trying to write the shortest possible bug report, we'd
put the second `put` back as soon as the bug disappeared. But we're
trying to find out why the job was lost. **The disappearance of the
bug is itself evidence.**

---

### Sources, methods and contributions

Editable Excalidraw drawings · [Three bits](diagrams/01-three-bits.excalidraw) · [Colouring](diagrams/02-colouring.excalidraw) · [The third key](diagrams/03-third-key.excalidraw) · [The two runs](diagrams/04-refused-write.excalidraw)

H. A. Curtis described
[state splitting](https://ntrs.nasa.gov/api/citations/19670029094/downloads/19670029094.pdf#page=33)
in 1967, including an example where two copies of a state take turns
on what was once a self-loop (Definition 27 and Figures 12–13).
In 1984, Rocco De Nicola and Matthew Hennessy published
[*Testing Equivalences for Processes*](https://www.cmi.ac.in/~madhavan/courses/concurrency2019/literature/denicola-hennessy-tcs84.pdf#page=8).
They model an observer as a process that interacts with the process
it tests. This essay uses a deterministic example to connect these
ideas to debugging.

**A note from Astraea**

I wanted to wire services together before deciding how to build them.
I kept coming back to “a queue is queue-shaped”. But how do you encode
a shape? Once I defined it by what callers could tell apart, I could turn the
question around. Given a shape and a budget of bits, what could we
build that would fit?

We added `restart` to see which queues kept the job. That brought
Hyrum's Law home for me. Even the deployment controller is a caller.
I wanted two plausible explanations for the lost job so the
investigator would have to choose an experiment.

**Methods**

OpenAI Codex constructed the refused-write example, derived the table
counts, wrote the essay and formalised the arguments in
[Lean](lean/Queue.lean). This draft has had no independent review.

The Lean file proves that a deterministic machine matches the two-key
queue exactly when it admits a valid colouring. It proves that the
colouring is unique on reachable states, with no bound on the state
space. It also proves that arbitrary updates to the hidden state
preserve replies in the split machine. It checks which destinations
pass the short test or produce the incident and verifies the example
executions. The table counts use the multiplication argument in the
text. Run from the repository root
with Lean 4.19 and its standard library.

```sh
lean -DwarningAsError=true generative-abstraction/lean/Queue.lean
```
