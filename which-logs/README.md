# When Can I Forget?

Two teams independently decide to remove a duplicate log.
**Each change is safe on its own. Deploy both and we can no
longer tell whether a queue refused a job or lost it.**

When queue 7 accepts a job, it logs the decision. The producer
logs the acknowledgement too.

The producer team opens a pull request.

> The queue already logs this. Let's turn ours off.

Meanwhile, the queue team opens one of its own.

> The producer already logs this. Let's turn ours off.

Both teams check their change against the same running deployment.
Both checks pass.

| Change | Producer log | Queue log | Safe? |
| --- | :---: | :---: | :---: |
| Current deployment | On | On | Yes |
| Producer PR alone | Off | On | Yes |
| Queue PR alone | On | Off | Yes |
| Both PRs | Off | Off | **No** |

Suppose we deploy both. The next morning a job is missing.
The worker never got it. The queue is empty. Did it ever accept
the job?

Go back to the moment the first check passed. Suppose all we
kept from that review was the word *approved*. When the second
pull request arrived, how would we know the two were related?

**When can we forget what the first pull request said?**

## Who sees both changes?

The deployment controller is the first to see the settings that
would go live together. **Each team sends one batch covering
every queue.** The producer team goes first, then the worker team,
then the queue team. The controller reads each batch once and
gives one verdict at the end.

After deployment we'll send one job to each of
[our eleven queues](https://queueshaped.github.io/papers/queue-carpet/).
Each queue starts and ends empty. A job is lost if the queue
accepted it and the worker never took it.

The controller should approve a deployment exactly when the logs
will tell us whether any job was lost, whatever happens to those
eleven jobs. We have two chances to record each event.

![The producer and the queue can each record acceptance. The queue and the worker can each record the handoff.](diagrams/01-both-ends.png)

Suppose the logs we keep are reliable and both ends of each
exchange agree. If nobody records *Accepted*, a refusal can look
just like a loss. If nobody records *Taken*, a delivery can look
just like a loss.

So the rule is **keep at least one copy of each fact**.

The producer has one logging switch per queue. The worker has
one too. The queue itself has two, one for each event.
That's **11 queues × 4 switches = 44 switches**.

![Eleven rows of four switches. Both acceptance logs are off for queue 7. The controller receives 11 producer settings, then 11 worker settings, then 22 queue settings.](diagrams/03-forty-four-switches.png)

You can spot the bug just by reading across row 7.

The controller gets the whole left column, then the whole right
column. The two middle columns arrive together, last. That's
**two bits per queue for eleven queues**. We've read 22 switches
and haven't finished checking a single pair.

## I think I can halve that

Why keep 22 bits while we wait for the queue team? For each
queue, I'll just remember the answer to one question.

> Between them, did the producer and the worker keep both logs?

That's an AND. If both switches are on, I write down a 1.
Otherwise I write down a 0. Eleven queues, eleven bits.

When the queue team replies, I'll ask the same question about
its two switches. If either side kept both logs, I'll approve
that queue. Otherwise I'll reject it.

I liked this idea right up until we tried it on queue 7.

Suppose all the other queues are fine. Here are two ways the
producer and worker could have set their switches. In both
cases the queue team sends exactly the same reply.

> We'll log *Taken* only.

| Producer | Worker | Saved bit | Safe? |
| --- | --- | :---: | :---: |
| Accepted | Off | 0 | Yes |
| Off | Taken | 0 | No |

My shortcut rejects both rows. It's wrong about the first one.
The producer records *Accepted* and the queue records *Taken*.
We have everything we need.

The second row is our two pull requests. Nobody records
*Accepted*. I can tell you twice that the worker never got
the job.

**I knew we needed something from the queue team. I'd forgotten
what to ask them for.**

## What would make me regret forgetting?

Perhaps AND was a poor choice. Could a cleverer way of packing
those 22 bits into eleven work?

Give me any two different settings of the first 22 switches
that your scheme remembers the same way. I'll pick one switch
where they differ. Say it's the producer's *Accepted* switch
for queue 7.

Here's the batch I'll send you in both cases.

> The queues log everything except acceptance on queue 7.

Now the whole verdict depends on that one switch. If the
producer kept its log, we pass. If it didn't, we fail. But you
saved the same bits and I've just handed you the same input.
Whichever answer you give, it'll be wrong once.

I can do this for **any** switch where the two settings differ.
All $2^{22}$ possibilities have to stay distinct. That's 22 bits
for our eleven queues, or $2N$ bits for $N$ queues.

## When can I forget who kept the log?

Let's give the controller the same view you had when you spotted
the bug. Read across each row, **one switch per step**.

Suppose the first six queues passed. Let's try two ways of
fixing queue 7.

In **Plan A**, the producer's *Accepted* switch arrives. It's
off. I need to remember that until the very next step, when
the queue tells me its copy is on.

In **Plan B**, the producer keeps its log and the queue turns
its copy off.

Could you set the remaining switches **the same way in both
deployments** and make just one fail?

![Plan A and Plan B swap who logs Accepted. With both Taken switches off, both plans fail. For each of the other three settings, both continue to the next queue.](diagrams/05-who-kept-the-log.png)

Turn off both *Taken* logs and both plans fail. Leave either
one on and both plans move on to queue 8. From there, whatever
you do affects them in exactly the same way.

**I can forget who kept the log as soon as I know somebody did.**

In the original two pull requests, both *Accepted* switches
were off. There I can forget even more. The deployment has
failed. I can ignore every remaining switch.

At most I need to distinguish three situations.

* We've already found a gap.
* No gap so far. The first copy is off, so we need the second.
* No gap so far. The first copy is on, so we're covered.

Three states fit in **two bits**.

## Can I do it in one bit?

Send both *Accepted* switches together. Then send both *Taken*
switches together. There's no longer a moment when I'm waiting
for the second half of a pair.

~~~python
ok = True
for a, b in pairs:
    ok &= a | b
~~~

Turns out I could use AND. I just had to wait.

The OR asks whether anyone kept a copy of this event. The AND
asks whether every event we've checked so far is covered.

Only `ok` survives from one step to the next. That's **one bit**,
however many queues we add. We still send all 44 settings.

![Each team sends a batch for all 11 queues. The 11 producer and 11 worker switches leave 22 pairs open until the queue team sends its 22 switches. In event order the controller needs two bits for single switches, or one bit for whole pairs.](diagrams/04-three-arrivals.png)

## Can I turn this log off?

We sent the same 44 settings in all three versions. What changed
was how long the controller had to wait to find out whether
somebody else kept a copy.

Back to the producer's pull request.

> The queue already logs this. Let's turn ours off.

I'd leave one question on the review.

> Will the queue **still** log this when both changes go live?

Until I've read the second pull request, I need to remember
what the first one said.

If either team withdraws its change, I can approve the deployment.
I can even forget which team withdrew it.

Then you ring me the next morning. “Where do I find the log?”

For that question, I've forgotten too much.

> I can forget the difference between two pasts exactly when
> every possible future gives the same verdict for both.

---

## A closer look

<details>
<summary>When would the eleven-bit shortcut work?</summary>

Give each queue a single switch that turns both of its logs on
or both off. The queue team can now give us only two replies.

* **Both on.** The queue covers everything. We can approve this
  row regardless of what the producer and worker did.
* **Both off.** We need the producer and worker to have kept
  both logs. That's exactly the bit we saved.

The reply that broke the shortcut, “We'll log *Taken* only”,
is impossible. So is its mirror image, “We'll log *Accepted*
only”. We can safely forget the difference between the two
rows in our example.

With independent switches the shortcut still has a use. If
it approves every queue, the deployment is safe. If it can't,
we'll need more evidence before we can reject the deployment.
For one queue it recognises seven of the nine safe plans.
The other two split the work between the queue and its callers.

</details>

<details>
<summary>Why do we need three states in event order?</summary>

Read in event order, one switch per step. Pause just before the
last switch. There's only one choice left.

| What we know so far | Last switch off | Last switch on |
| --- | :---: | :---: |
| Earlier gap | Fail | Fail |
| Need the last copy | Fail | Pass |
| Already covered | Pass | Pass |

Every row is different. If the controller used the same state for any
two rows, at least one setting of the last switch would make it give
a wrong answer.

When both switches arrive together, there's no pause in the middle
of a pair. Only two histories matter before the last pair. Either
we've already missed a pair or we're still good. Send `(1, 1)`
last and those histories give different verdicts. That's why a
single bit is both sufficient and necessary.

This works at any point in the scan. Make a row for each possible
beginning and a column for each possible ending. Fill in the verdicts.
**Two beginnings can share a state exactly when their rows match.**

To see why matching rows suffice, keep the row itself. After each
step, keep only the entries that match what just arrived. That's
half the entries for one switch, a quarter for a pair. Equal rows
stay equal. At the end a single entry gives the verdict.

Each distinct row is a *residual*. The largest number of distinct
rows at any point is the *width* for that order. We count permanent
failure as a state because the controller reports at the end. The
position in the input is given. We count what the controller retains
between steps. The inputs available during a step, the program,
the position counter and the logs themselves are outside that count.

</details>

<details>
<summary>What happens in other orders?</summary>

Pause between steps. Count the pairs of switches with one copy
already read and one still to come. Call that number $c$.

Each of those pairs may or may not need its second copy. All $2^c$
possibilities can occur. To distinguish any two, switch on everything
remaining except the second copy of a fact where they disagree.

If we've finished at least one pair, there's one more possible state.
We might have missed both copies. Every ending then fails. From
every other state we can still pass by turning on all remaining logs.

Here are the exact counts for one queue. Each dash marks a point
where the controller never pauses.

| Switches already read | 0 | 1 | 2 | 3 | 4 |
| --- | ---: | ---: | ---: | ---: | ---: |
| By team, a batch per team | 1 | 2 | 4 | — | 2 |
| By team, one at a time | 1 | 2 | 4 | 3 | 2 |
| By event, one at a time | 1 | 2 | 2 | 3 | 2 |
| By event, a pair at a time | 1 | — | 2 | — | 2 |

![In the two single-switch orders, pause after the second of four separate steps. By team both pairs are open. By event the first pair is complete.](diagrams/02-orders.png)

**What if we keep team order but finish one queue at a time?**
For a separate verdict per queue, two bits suffice. After the
producer and worker speak, we have four possible settings to
remember. Once the queue team replies we can report the verdict
and reuse those bits.

For a single verdict at the end, we need a fifth state. An earlier
queue may already have failed. That's three bits in all.

What if we send the 11 producer switches one by one, then the
11 worker switches one by one? We still have 22 open pairs when
the queue team starts. That still costs 22 bits.

If the teams send their settings hours apart, somebody has to hold
on to the early decisions. Putting a buffer in front of the
controller moves that memory cost to the buffer.

</details>

<details>
<summary>What if the logs don't come in matching pairs?</summary>

Start with the possible runs. Here are ours for one job.

| What happened | Accepted? | Taken? | Lost? |
| --- | :---: | :---: | :---: |
| Refused | No | No | No |
| Lost | Yes | No | Yes |
| Delivered | Yes | Yes | No |

Pick any two runs that give different answers to the question we
care about. At least one log we keep must distinguish them. Repeat
for every such pair. That's the whole test, even when a log can
tell us several things at once.

For instance, we need to distinguish *lost* from *refused*. We
can happily confuse *delivered* with *refused*. Either way the
answer to “Did we lose the job?” is no.

If a machine generates the possible runs, follow two copies of it.
Wherever we keep a log, require the two copies to give the same
reading. If they can finish with different answers, we've found
two runs that our logging plan can't tell apart.

[The width of exact observation selection](https://queueshaped.github.io/papers/observation-width/)
fixes the order of the switches and asks how many different rows
can arise when a small machine describes the possible runs.

</details>

<details>
<summary>Can we build some rows out of others?</summary>

Here's the shortcut we tried on queue 7, with every possible
reply from the queue team. The rows say which events the
producer and worker log between them. The columns say which
events the queue logs. A yes means we can always tell whether
the job was lost.

| Outside ↓ / Queue → | Neither | Accepted | Taken | Both |
| --- | :---: | :---: | :---: | :---: |
| Neither | no | no | no | yes |
| Accepted | no | no | yes | yes |
| Taken | no | yes | no | yes |
| Both | yes | yes | yes | yes |

Look at the two middle rows. Under *Taken*, one says yes and
the other says no. That's our counterexample. Cover up the
two middle columns, as we did when the queue had one switch,
and those rows agree everywhere that's left.

Write 1 for yes and 0 for no. Read all four columns from right to left.

~~~text
1 0 0 0
1 1 0 0
1 0 1 0
1 1 1 1
~~~

Each row has a 1 in a position where all earlier rows have a 0.
Even if we could add, subtract and scale the earlier rows, we
couldn't make the next one.

Now try the three states for event order with one switch per step.
Just before the last switch, with 1 for pass and 0 for fail, we get

~~~text
Earlier gap          0 0
Need the last copy   0 1
Already covered      1 1
~~~

Three distinct rows, but only **two independent rows**. Multiply
either of the last two by zero to get the first.

The number of distinct rows measures how many states we need here.
The number of independent rows, the *rank*, measures how many
coordinates we need if we have to recover each entry by a linear
calculation. Even over the two-element field, our three states and
our two coordinates both take two bits.

Can we save more than a row of zeros? Could a handful of independent
rows be enough to build millions of different ones?

</details>

## Notes and checks

The [checker](check.py) tries every logging plan against every possible
run for one and two queues. It checks the example where AND fails,
the case where it works, and the one-bit loop. It counts the distinct
rows at each step, including the variations on team order. For eleven
queues it evaluates the formula at those same boundaries.

~~~sh
python3 -I which-logs/check.py
~~~

Editable drawings · [Both ends of the exchange](diagrams/01-both-ends.excalidraw) · [All 44 switches](diagrams/03-forty-four-switches.excalidraw) · [Who kept the log?](diagrams/05-who-kept-the-log.excalidraw) · [Three ways to send them](diagrams/04-three-arrivals.excalidraw) · [Two single-switch orders](diagrams/02-orders.excalidraw)

Astraea and OpenAI Codex wrote this essay together.

Working draft. The example assumes reliable records and one job per
queue. The accompanying research paper has not been independently reviewed.
