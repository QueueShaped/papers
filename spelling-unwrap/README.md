# How do you spell unwrap?

*Nine ways past a linter, and thirty lints rewritten as questions*

Our linter has a rule. Library code must not call `.unwrap()`.

Here are two functions. It rejects one of them.

```rust
fn a(x: Option<i32>) -> i32 { x.unwrap() }
fn b(x: Option<i32>) -> i32 { Option::unwrap(x) }
```

Ask the compiler what each one does.

```text
a:  _0 = Option::<i32>::unwrap(copy _1)
b:  _0 = Option::<i32>::unwrap(copy _1)
```

It's the same line. The compiler can't tell which one we wrote.

**So what did the linter see that the compiler didn't?**

## Nine ways past

The linter saw a dot. It reads the syntax tree and looks for a method
call named `unwrap`. In `b` there's no method call, so there's nothing
to find.

I tried a few more, on three of our rules.

| The rule says | I wrote |
| --- | --- |
| No `.unwrap()` | `Option::unwrap(x)` |
| | `.map(Option::unwrap)` |
| | `x.expect("")` |
| | `match x { Some(v) => v, None => panic!() }` |
| | `println!("{}", x.unwrap())` |
| No `todo!()` | `std::todo!()` |
| | `panic!("not implemented")` |
| Don't import `cli` | `use super::cli` |
| | `crate::cli::cli()` |

All nine got through.

You could argue about a couple of these. `expect` isn't `unwrap`, and
nobody promised to catch it. But look at the `println!`. That's an
ordinary `.unwrap()`, dot and all. To the parser, whatever sits between
a macro's brackets is a pile of tokens. Nobody was even trying to hide.

We could add nine more patterns. Then somebody would find a tenth.

## Who's asking?

In [an earlier essay](../generative-abstraction/README.md) we built
four billion queues that gave the same reply to every ordinary call.
They were different machines and the caller couldn't tell.

This is the same problem backwards. `a` and `b` are the same function,
and our linter can tell them apart. It's noticing a difference that
nobody asked about.

What did we want to ask? Probably something like this.

> Can this function stop the program?

That question never mentions a dot.

## Write down what's true

Suppose we ran the compiler far enough to know what every name refers
to, then wrote down everything it knew as a list of facts.

```text
resolved(e1, "Option::unwrap")
inside(e1, b)
returns("panic_default_msg", never)
```

Now a lint is a question about the list. In
[Datalog](https://en.wikipedia.org/wiki/Datalog) it looks like this,
lightly trimmed.

```prolog
stops("Option::unwrap").
stops("Option::expect").
stops(P)     :- returns(P, never).

can_panic(F) :- inside(E, F), resolved(E, P), stops(P).
can_panic(F) :- inside(E, F), resolved(E, G), can_panic(G).
```

Read `:-` as “if”. The last line says that a function can panic if it
mentions one that can. Wrapping the call in a helper doesn't help.

I got the third line wrong the first time. I'd listed the panic
functions by name, and `std::todo!()` walked straight past me. It calls
one I hadn't heard of. **I'd built a better linter and then checked
the spelling.**

The compiler already knows which functions never return. Ask it that,
and the names stop mattering. Seven of the nine tricks end in a panic,
and this rule finds all seven. A one-line question about who refers to
`cli` finds the other two.

## Is that a real linter?

Nine tricks that I made up aren't much of a test. I wanted somebody
else to write the exam.

[Clippy](https://github.com/rust-lang/rust-clippy) is Rust's linter. It
has 841 lints, and its tests come with an answer key. We took the lints
with a test file of their own, drew thirty at random before building
the engine, and tried to write each one as a question. A finding only
counted if it landed on the same line and column as Clippy's.

| | Lints that match exactly | Findings |
| --- | ---: | ---: |
| First try | 19 of 30 | 379 of 408 |
| After fixing our mistakes | 30 of 30 | 408 of 408 |

The thirty lints came to 241 lines of rules, plus a page of vocabulary
they share. Here's the whole of one that finds `v.truncate(0)`, where
`v.clear()` would do.

```prolog
clearable("Vec"). clearable("VecDeque"). clearable("OsString"). clearable("String").
report("manual_clear", E) :-
    method(E, "truncate"), child(E, "arg", 0, A), int_value(A, 0),
    child(E, "receiver", _, R), adjusted_type(R, T), peel_refs(T, U), type_is(U, N), clearable(N).
```

Of course the second row looks good. We'd seen the answers by then.
So we ran both linters over ten published crates, a quarter of a
million lines. Clippy found 84 problems there, from eight of the thirty
lints. We found the same 84.

We also found five that Clippy didn't.

## Five extra answers

My first thought was that we had five bugs. Here's one of them, from
`regex-automata`.

```rust
struct StateIter<'a, T> {
    trans: &'a Transitions<T>,
    id: usize,
}

impl<'a, T> fmt::Debug for StateIter<'a, T> {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        f.debug_struct("StateIter").field("id", &self.id).finish()
    }
}
```

Clippy has a lint for a handwritten `Debug` that leaves out a field.
This one leaves out `trans`. The author may well have meant to, but
that's exactly what the lint is there to ask. Why didn't it?

Take away the `'a` and it does.

Before it looks for missing fields, Clippy checks that `self` really is
the struct in question. It does that by asking whether two types are
**equal**. One of them carries the lifetime from the `impl` and the
other carries the lifetime from the `struct`. They're the same struct
with different lifetimes, so the answer is no, and Clippy moves on.

Our rule asks whether they have the same *name*. All five of the extra
findings are structs with a lifetime.

So Clippy had our problem too. **It could tell apart two things that
the question didn't care about.**

## The bill

I should mention that it's slow.

On our own project, 51,000 lines, Clippy adds about a third of a second
to an ordinary build. We add 49 seconds. That's about 140 times slower.
On two other projects it was closer to 20 and 50.

We write down 7.6 million facts, 249 MB of them, read them all back in,
and think for half a minute. Then we report a single redundant type
annotation. Clippy finds it too.

Then somebody changes one line, and we do it all again.

## What can we forget?

Say `load` calls `parse`, and `parse` calls `unwrap`. You edit `parse`.
Do we have to look at `load` again?

It depends what you changed. Suppose you rename a variable. Every fact
about the inside of `parse` might be new. But `load` only ever had one
question for it.

> Can you panic?

If the answer was yes and it's still yes, nothing we concluded about
`load` can have changed. We can stop there. Everything we knew about
the body of `parse` reaches `load` as **one bit**.

We've been here before. In [*When Can I Forget?*](../which-logs/README.md)
a deployment controller had to decide what to remember about one team's
pull request while it waited for the other. The answer was this.

> I can forget the difference between two pasts exactly when
> every possible future gives the same verdict for both.

For a linter, the past is the function you just edited and the future
is the rest of the program. **Two versions of a function are the same
when no question from outside can tell them apart.**

That's also what was wrong with the dot. `x.unwrap()` and
`Option::unwrap(x)` are two pasts, and there was never a question we
cared about that would separate them.

## Then somebody asks something new

The controller's story had a catch. It threw away everything except
the verdict, and the next morning you rang to ask where the log was.

Our linter will get that call. We want people, and the agents writing
code alongside them, to add rules whenever they like. Say we've kept
one bit for `parse`, and tomorrow's rule asks whether it touches the
network.

One bit doesn't know.

So the summary can only be as small as the questions we've already
thought of. For anything else we have to go back to the source. That's
all right. **We can afford to forget what we know how to look up.**

We haven't built this part yet. I'd like to know how many bits a
function needs once thirty rules are asking.

---

### Notes and checks

Timings compare the extra time over `cargo check` for the same thirty
lints on one 16-core machine. Clippy's share is small enough to be
noisy, so read the ratios as rough.

The ten crates are `aho-corasick`, `clap_builder`, `hashbrown`, `http`,
`itertools`, `regex-automata`, `semver`, `serde_json`, `syn` and `url`.
Our first run over them also reported all 84, along with nine extras.
Four were our mistakes. We fixed two rules and ran it again.

Reading Clippy's source was part of writing the rules. None of the
thirty lints needs to follow a value through a program, so this says
nothing yet about the ones that do.

The one-bit argument is for a fixed set of rules and a `load` that
hasn't changed. Explaining a finding takes more than a bit, since the
explanation runs through `parse`. Functions that call each other in a
loop need more care too, because each can be the other's only evidence.
Build systems and compilers already stop early when a recomputed answer
comes out the same.

A companion paper, [*The width of exact observation selection*](../observation-width/README.md),
asks a related question. Which readings do you have to record to be sure
of an answer? It treats small finite machines, not programs, and its
worst cases are exponential. We haven't applied it here.

CodeQL and others have treated programs as databases for years. We make
no claim to the idea.

**A note from Astraea**

I have been looking for ways to ask more questions about the code, and
do so in a mechanical\* way, and eventually very, very quickly. I think
that this is the right way. I might publish the progression, but I don't
think I will publish the code just yet.

All the essays and experiments I've done seem to converge towards a new
paradigm in software engineering, where agents allow us to skip the
tedious work of writing what is effectively boilerplate code and focus
on the nature of the problem itself.

\* By mechanical I mean code-generated. Agents are a form of codegen too,
but I'd put them down as something different.

**Methods**

The direction is Astraea's: treat code as a database of facts, make every
lint a query, and prove it by rewriting Clippy. She also saw that
*When Can I Forget?* already described what an incremental linter can
throw away. Claude Opus 5.6, which had been arguing for a language model
as the judge, built the engine and the rules, ran the comparisons and
wrote the first draft. We edited it together. This draft has had no
independent review. The code isn't public yet, so for now you'll have to
take the numbers on trust.
