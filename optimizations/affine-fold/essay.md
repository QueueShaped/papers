# How a compiler skips 1,000 random numbers

*You only want number 1,001. How can the computer get it without generating the first thousand?*

Pick a number. Double it and add 1. Now double the result and add 1 again.

Here’s a shorter way to get the same answer. **Multiply your original
number by 4 and add 3.**

You haven’t told me your number, yet I can already tell you the shortcut.
We taught a compiler to do the same thing for a C++ random number
generator.

## Where did the 3 come from?

Say you picked 2. Doubling it and adding 1 gives 5. Doing it again gives 11.

Your starting number got doubled twice. That explains the 4.
Now follow the two 1s you added.

- The first 1 was part of the 5, so it got doubled in the next step.
- The second 1 came at the end and stayed a 1.

Together they added 3. So you could go straight to **4 × 2 + 3 = 11**.

Try 10 instead. The long way takes you from 10 to 21 to 43.
The shortcut gives **4 × 10 + 3 = 43**.

## How do two steps become 1,001?

The shortcut has the same shape as the original rule. You multiply,
then you add. So you can combine two copies of the shortcut, too.

Multiply by 4 twice and you’ve multiplied by 16. The first 3 you
added becomes 12, and the second 3 brings the total to 15.
Now you can do four steps at once.

```text
2 → 5 → 11 → 23 → 47
16 × 2 + 15 = 47
```

To see how to reach 1,001, work backward.

- For 1,001 steps, take the rule for 1,000 and add one more step.
- For 1,000 steps, use the rule for 500 twice.
- For 500 steps, use the rule for 250 twice.

Keep halving even counts and subtracting one from odd counts.
Soon you’re back at one step, whose rule you know. Work forward
again, combining rules as you go. **However many steps a rule
covers, you still need just two numbers to describe it.**

## What the compiler found

Here’s what our [C++ program](llvm/skip.cpp) asks a generator to do.

```cpp
g.discard(1000);
return g();
```

Throw away the first thousand numbers and give me the next one.
Even with Clang’s `-Ofast` setting, our program still calculated
every number it threw away.

This generator always gives the same sequence for the same starting
number, called the *seed*. Our [compiler extension](llvm/AffineFold.cpp)
spotted the rule inside the library. Each step multiplies by
1,664,525 and adds 1,013,904,223.

The compiler combines the steps once, when it builds the program.
When you run it, you supply the seed and the program takes this shortcut.

**Multiply the seed by 3,587,844,397 and add 3,907,123,911.**

Both rules store the result in 32 bits. To do that by hand, remove
whole groups of 4,294,967,296 and keep the remainder. This is called
*wrapping*. You get the same answer whether you wrap after every
step or just once at the end.

## Pick a seed

With seed 1, the shortcut gives 7,494,968,308 before wrapping.
Subtract 4,294,967,296 and you’re left with **3,200,001,012**.
That’s exactly what the generator returns on its 1,001st draw.

## Where Collatz comes in

We’d already used [the same algebra](Block.lean) in a proof about
Collatz. In the version we studied, you halve an even number.
For an odd number, you triple it, add 1 and halve the result.

Take **9 → 14 → 7**. You could triple 9, add 1 and divide by 4
to get straight to 7. That shortcut depends on the first number
being odd and the next one even. With this generator, every seed
follows the same rule at every step.

In both cases we used the same few lines of proof to eliminate the
number in the middle. Lean, a proof checker, verified that
[combining the rules this way](Modular.lean) gives the same answer
for every seed, even with wrapping. We tested the compiler code separately.

## Was it worth it?

[Jumping ahead in this kind of generator](https://mcnp.lanl.gov/pdf_files/Proceedings_1994_TotANS_Brown_202--203.pdf#page=4)
is a decades-old technique. Here we left the library alone. We
never taught the compiler what `discard` means. By recognizing the
arithmetic, it also sped up [two loops that generate no random
numbers](llvm/affine.c).

In our [test on one ARM64 core](paper.md#4-measurements-and-scope),
8,000 calls to the C++ example took 6.51 milliseconds with Clang
at `-O3` and 0.020 milliseconds with our extension. That’s about **330 times
faster** for this example. We timed the code with the inputs already
in memory.

The compiler needs to know how many steps you want to skip, and you
have to be willing to throw those results away. But you can pick a
fresh seed every time you run the program. The same shortcut works.

---

[Read the paper](paper.md) · [Proofs, code and measurements](README.md)

Astraea directed the investigation. OpenAI Codex wrote this essay,
formalized the arithmetic and implemented and tested the LLVM pass.
The work awaits independent review.
