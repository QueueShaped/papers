import Loop

/-! Indexed affine updates on defined bit vectors. Coefficients, index
    and accumulator wrap modulo 2^w. The iteration count stays a Nat.
    No LLVM control flow, poison or overflow flags are modeled. -/
namespace AffineLoops.Modular

structure Coeff (w : Nat) where
  a : BitVec w
  b : BitVec w
  c : BitVec w

def reduce (w : Nat) (p : Law) : Coeff w :=
  ⟨.ofInt w p.a, .ofInt w p.b, .ofInt w p.c⟩

def Coeff.at (p : Coeff w) (i x : BitVec w) : BitVec w := p.a*x + p.b*i + p.c

def slots (p : Coeff w) : Nat → BitVec w → BitVec w → BitVec w
  | 0, _, x => x
  | k+1, i, x => slots p k (i+1#w) (p.at i x)

def join (p q : Coeff w) (d : Nat) : Coeff w :=
  ⟨q.a*p.a, q.a*p.b+q.b, q.a*p.c+q.b*(BitVec.ofNat w d)+q.c⟩

/-- Every join uses only width-w arithmetic, even if k exceeds 2^w. -/
def power (p : Coeff w) (k : Nat) : Coeff w :=
  if k = 0 then ⟨1#w, 0#w, 0#w⟩ else
    let m := k / 2
    let half := power p m
    let twice := join half half m
    if k%2 = 0 then twice else join twice p (m+m)
termination_by k

private theorem at_reduce (w : Nat) (p : Law) (i x : Int) :
    (reduce w p).at (.ofInt w i) (.ofInt w x) = .ofInt w (p.at i x) := by
  simp only [reduce, Coeff.at, Law.at, BitVec.ofInt_mul, BitVec.ofInt_add]

private theorem join_reduce (w : Nat) (p q : Law) (d : Nat) :
    join (reduce w p) (reduce w q) d = reduce w (AffineLoops.join p q d) := by
  simp only [join, reduce, AffineLoops.join, BitVec.ofInt_mul, BitVec.ofInt_add]
  rfl

/-- Truncating at every join gives the same coefficients as truncating once. -/
theorem power_reduce (w : Nat) (p : Law) (k : Nat) :
    power (reduce w p) k = reduce w (AffineLoops.power p k) := by
  induction k using Nat.strongRecOn with
  | ind k ih =>
    rw [power, AffineLoops.power]
    by_cases zero : k = 0
    · rw [if_pos zero, if_pos zero]
      rfl
    rw [if_neg zero, if_neg zero]
    have half := ih (k/2) (by omega)
    by_cases even : k%2 = 0
    · rw [if_pos even, if_pos even, half, join_reduce]
    · rw [if_neg even, if_neg even, half, join_reduce, join_reduce]

private theorem slots_reduce (w : Nat) (p : Law) (k : Nat) (i x : Int) :
    slots (reduce w p) k (.ofInt w i) (.ofInt w x) = .ofInt w (loop p.at k i x) := by
  induction k generalizing i x with
  | zero => rfl
  | succ k ih =>
    rw [slots, at_reduce, loop, ←ih, BitVec.ofInt_add]
    rfl

/-- Wrapping every update agrees with reducing the exact integer answer. -/
theorem slots_exact (w : Nat) (p : Law) (k : Nat) (i x : Int) :
    slots (reduce w p) k (.ofInt w i) (.ofInt w x) =
      .ofInt w ((AffineLoops.power p k).at i x) := by
  rw [slots_reduce, loop_exact, power_exact]

/-- All machine inputs. Evaluating one powered update gives the final accumulator. -/
theorem summary_exact (p : Coeff w) (k : Nat) (i x : BitVec w) :
    (power p k).at i x = slots p k i x := by
  let q : Law := ⟨p.a.toInt, p.b.toInt, p.c.toInt⟩
  have h : reduce w q = p := by simp [reduce, q]
  rw [←h, ←BitVec.ofInt_toInt (x := i), ←BitVec.ofInt_toInt (x := x),
      power_reduce, at_reduce, slots_exact]

-- In two slots the index wraps from 255 to 0 and x goes from 254 to 249 to 236.
example : (power ⟨3#8, 2#8, 1#8⟩ 2).at 255#8 254#8 = 236#8 := by
  rw [summary_exact]
  decide

end AffineLoops.Modular
