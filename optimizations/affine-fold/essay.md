# Can I choose the seed last?

*A four-bit generator shows how to skip a thousand draws before the seed is known*

Give me a number. I'll use it to start a generator, throw away the
first thousand numbers it produces and hand you the next one.

```cpp
g.discard(1000);
return g();
```

Actually, take your time choosing. I'll get started on the thousand.

What could I possibly do while I wait? The first draw needs your number.
The second needs the first. Even with a thousand processors, which
draw would I give the second processor?

## Sixteen possible seeds

Let's do it by hand. Our generator triples a number and adds one.
It has four bits of storage, so 16 wraps around to zero. Pick 5
and the first four draws go like this.

```text
5 → 0 → 1 → 4 → 13
```

Now leave the starting number blank. Call it $s$.

One draw gives $3s+1$. Two give $3(3s+1)+1$, or $9s+4$.
For the next two, we already know how to do two draws. Put
$9s+4$ in the place where we put $s$.

$$
9(9s+4)+4 = 81s+40.
$$

On four bits, 81 wraps to 1 and 40 wraps to 8. Four draws add 8.
That's how 5 got to 13. Start at 13 and the same four draws take
you back to 5.

In fact, **eight draws leave every seed where it started**. A thousand
draws are 125 groups of eight. I can cross them all out. When you
tell me the seed, I'll triple it, add one and keep the low four bits.

We proved every seed comes back without following any one of them all
the way around.

## Do we need the cycle?

Look back at the moment we got $9s+4$. We knew how to do four draws
because the answer to two was itself a rule we could apply twice.
We could have kept doubling even if nothing had ever simplified to $s$.

In the [C++ example](llvm/skip.cpp), the generator has 32 bits.
Here are three rules for it. To use a row, multiply your seed by
the middle number, add the last number and keep the low 32 bits.

| Draws | Multiply by | Add |
|---:|---:|---:|
| 1 | 1,664,525 | 1,013,904,223 |
| 1,000 | 1,013,524,385 | 3,926,946,568 |
| 1,001 | 3,587,844,397 | 3,907,123,911 |

The first row comes from the library parameters. To make the second,
write 1,000 in binary, `1111101000`. The first 1 gives you the
one-draw rule. For each remaining bit, double the number of draws
covered. If the bit is 1, append one draw. The count goes from
1 to 3 to 7 to 15, and so on. The last row includes the call to `g()`.

That last row is what I can work out while you choose. It takes
two numbers to describe the answer for all 4,294,967,296 seeds.

## Pick a seed

With seed 0 you get **3,907,123,911**. With seed 1 you get
**3,200,001,012**. The second answer is smaller because the addition
wrapped around.

Here's a tempting way to write the optimizer. Run the loop twice, once
at 0 and once at 1. The first result gives the number to add. Subtract
the first from the second, wrapping as usual, and you have the multiplier.
Why bother reading the loop?

Because I could add $s(s-1)$ to my answer. You'd get the same two
results. Pick 2 and I'd be off by two.

Two examples determine the coefficients *once we know the function is
affine*. The compiler looks at the operations in the loop to establish
that shape. It can then compute both coefficients without trying any
seeds at all.

## The part we borrowed from Collatz

Start at 9. On odd numbers, triple, add one and halve. On even numbers,
just halve.

```text
 9 → 14 →  7 → 11
17 → 26 → 13 → 20
```

Both paths use the same three rules, in the order odd, even, odd.
Write down the three equations and eliminate the two intermediate
values. If you start at $x$ and finish at $y$, you get

$$
8y = 9x+7.
$$

Try 5. It's odd too. But its path goes $5,8,4,2$. On the third step
it uses the even rule, and our equation no longer applies.

That difference tells us when we can pick the seed last. In the
generator loop we know the rule at every step. For Collatz we can
do the calculation for a given sequence of parities. The calculation
doesn't tell us which sequence an arbitrary seed will follow.

In Lean, both proofs use [the same lemma](Block.lean) to eliminate
the value between two steps. The [loop proof](Modular.lean) also
shows we can let the coefficients wrap each time we combine them.

## What the compiler kept

[Jumping ahead in a generator](https://mcnp.lanl.gov/pdf_files/Proceedings_1994_TotANS_Brown_202--203.pdf#page=4)
is a familiar technique. What surprised us was how little the
[LLVM pass](llvm/AffineFold.cpp) needed to know about the library.
After inlining, it could see the arithmetic and the fixed count.
The pass has no special case for `discard`.

Clang 22.1.8 kept the loop at `-O3` and `-Ofast`. With our pass, the
[ARM64 code](llvm/affine-assembly.json) loads the two constants from the
last row and ends with

```asm
madd w0, w0, w8, w9
ret
```

In one [benchmark](paper.md#4-measurements-and-scope), 8,000 dependent
calls went from 6.51 milliseconds to 19.66 microseconds on the same core.
That measures the compiled functions and their driver, with the inputs
already in memory. Lean checks the arithmetic. We tested the compiler
rewrite separately.

Now ask me for **all** the draws.

The last row of the table still gives the right final number. It doesn't
write the thousand other numbers you just asked for.

Tell me first which answers you want to keep. You can pick the seed last.

---

[Read the paper](paper.md) · [Proofs, code and measurements](README.md)

Astraea directed the investigation. OpenAI Codex wrote this essay,
formalized the arithmetic and implemented and tested the LLVM pass.
The work awaits independent review.
