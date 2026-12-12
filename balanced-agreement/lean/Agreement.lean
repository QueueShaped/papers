import Std

/-! Exact finite experiment. All probabilities use integer weights.
    X is uniform on the 3-bit cube. Given X, each observer independently
    reports X XOR Z, where Z has one of the two laws below. -/
namespace Agreement
set_option maxHeartbeats 8000000
set_option maxRecDepth 8192

abbrev Law := Nat → Nat
def a : Law := fun z => [901,499,501,499,501,499,501,99][z]?.getD 0
def b : Law := fun z => [701,699,701,299,701,299,301,299][z]?.getD 0
def cube := List.range 8
def mass (f : Nat → Nat) := (cube.map f).sum

theorem laws : mass a = 4000 ∧ mass b = 4000 ∧
    cube.all (fun z => a z > 0 && b z > 0) = true := by decide +kernel

-- The probability of a given ordered triple has denominator 8 * 4000^3.
def triple (w : Law) (i j k : Nat) :=
  mass fun x => w (x ^^^ i) * w (x ^^^ j) * w (x ^^^ k)

theorem identical_three_reads :
    cube.all (fun i => cube.all fun j => cube.all fun k =>
      triple a i j k == triple b i j k) = true := by decide +kernel

-- Bit y of mask is the decision on report y. Balanced masks have four ones.
def balanced := (List.range 256).filter fun mask =>
  mass (fun y => (mask.testBit y).toNat) == 4

-- Numerator of Pr[all q decisions agree], denominator 8 * 4000^q.
def score (w : Law) (q mask : Nat) :=
  mass fun x =>
    let t := mass fun y => if mask.testBit y then w (x ^^^ y) else 0
    t^q + (4000-t)^q

def winners (w : Law) (q : Nat) :=
  let scores := balanced.map fun m => (m, score w q m)
  let best := scores.foldl (fun acc p => max acc p.2) 0
  (scores.filter fun p => p.2 == best).map Prod.fst

theorem enumeration : balanced.length = 70 := by decide +kernel

theorem optimal_a : winners a 4 = [85,170] := by decide +kernel
theorem optimal_b : winners b 4 = [23,43,77,113,142,178,212,232] := by decide +kernel

-- Mask 170 reads bit 0 and mask 232 takes the majority.
theorem reversal :
    score a 4 170 > score a 4 232 ∧ score b 4 170 < score b 4 232 := by
  decide +kernel

#print axioms identical_three_reads
#print axioms optimal_a
#print axioms optimal_b
end Agreement
