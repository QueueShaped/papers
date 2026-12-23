import Block

/-! Indexed affine updates over the integers. -/
namespace AffineLoops

/-- Tail-recursive direct execution. -/
def loop (f : Int → Int → Int) : Nat → Int → Int → Int
  | 0, _, x => x
  | k+1, i, x => loop f k (i+1) (f i x)

/-- The mathematical recurrence peels off the last step. -/
def iterate (f : Int → Int → Int) (i x : Int) : Nat → Int
  | 0 => x
  | k+1 => f (i+k) (iterate f i x k)

theorem iterate_add (f : Int → Int → Int) (i x : Int) (k l : Nat) :
    iterate f i x (k+l) = iterate f (i+k) (iterate f i x k) l := by
  induction l with
  | zero => rfl
  | succ l ih => rw [←Nat.add_assoc, iterate, ih, iterate, Int.ofNat_add, Int.add_assoc]

theorem loop_exact (f : Int → Int → Int) (k : Nat) (i x : Int) :
    loop f k i x = iterate f i x k := by
  induction k generalizing i x with
  | zero => rfl
  | succ k ih =>
    rw [loop, ih, Nat.add_comm k 1, iterate_add]
    simp [iterate]

/-! ## Indexed affine composition -/

structure Law where
  a : Int
  b : Int
  c : Int
  deriving DecidableEq, Repr

def Law.at (p : Law) (i x : Int) : Int := p.a*x + p.b*i + p.c

/-- Compose two consecutive blocks, the first of length d. -/
def join (p q : Law) (d : Nat) : Law :=
  ⟨q.a*p.a, q.a*p.b+q.b, q.a*p.c+q.b*d+q.c⟩

theorem join_exact (p q : Law) (d : Nat) (i x : Int) :
    (join p q d).at i x = q.at (i+d) (p.at i x) := by
  have first : 1 * p.at i x = p.a*x + (p.b*i + p.c) := by
    simp [Law.at, Int.add_assoc]
  have next : 1 * q.at (i+d) (p.at i x) = q.a*(p.at i x) + (q.b*(i+d) + q.c) := by
    simp [Law.at, Int.add_assoc]
  have composed := Block.chain first next
  simp only [Int.one_mul] at composed
  rw [composed]
  simp only [join, Law.at, Int.add_mul, Int.mul_add, Int.mul_assoc]
  omega

/-- Binary powering computes the coefficients using logarithmically many joins. -/
def power (p : Law) (k : Nat) : Law :=
  if k = 0 then ⟨1,0,0⟩ else
    let m := k / 2
    let half := power p m
    let twice := join half half m
    if k%2 = 0 then twice else join twice p (m+m)
termination_by k

theorem power_exact (p : Law) (k : Nat) (i x : Int) :
    (power p k).at i x = iterate p.at i x k := by
  induction k using Nat.strongRecOn generalizing i x with
  | ind k ih =>
    rw [power]
    by_cases zero : k = 0
    · simp [zero, Law.at, iterate]
    rw [if_neg zero]
    let m := k/2
    have half := ih m (by unfold m; omega)
    have twice : (join (power p m) (power p m) m).at i x = iterate p.at i x (m+m) := by
      rw [join_exact, half, half, iterate_add]
    by_cases even : k%2 = 0
    · rw [if_pos even, twice, show m+m = k by unfold m; omega]
    · rw [if_neg even, join_exact, twice]
      exact congrArg (iterate p.at i x) (show m+m+1 = k by unfold m; omega)

end AffineLoops
