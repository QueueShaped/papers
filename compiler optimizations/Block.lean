import Init

/-!
The same elimination of an intermediate value proves the parity-word
identity below and the composition rule for integer loops in Loop.lean.
-/
namespace Block

/-- Compose two affine relations without division or an assumption on signs. -/
theorem chain {D y A x C E z U V : Int} (h₁ : D*y = A*x+C) (h₂ : E*z = U*y+V) :
    (E*D)*z = (U*A)*x+(U*C+D*V) := by
  calc
    (E*D)*z = D*(E*z) := by rw [Int.mul_comm E D, Int.mul_assoc]
    _ = D*(U*y+V) := by rw [h₂]
    _ = U*(D*y)+D*V := by rw [Int.mul_add, ←Int.mul_assoc, Int.mul_comm D U, Int.mul_assoc]
    _ = (U*A)*x+(U*C+D*V) := by rw [h₁, Int.mul_add, Int.mul_assoc, Int.add_assoc]

namespace Collatz

/-- A word is in chronological order. True marks an odd input. -/
abbrev Word := List Bool

def odds : Word → Nat
  | [] => 0
  | false::w => odds w
  | true::w => odds w + 1

def offset : Word → Int
  | [] => 0
  | false::w => 2 * offset w
  | true::w => 3^(odds w) + 2 * offset w

def follows : Word → Int → Int → Prop
  | [], x, y => x = y
  | false::w, x, y => x%2 = 0 ∧ follows w (x/2) y
  | true::w, x, y => x%2 = 1 ∧ follows w ((3*x+1)/2) y

/-- The classical block identity for the shortcut map along a given word. -/
theorem affine (h : follows w x y) : 2^w.length * y = 3^(odds w) * x + offset w := by
  induction w generalizing x with
  | nil => simpa [odds, offset] using h.symm
  | cons odd tail ih =>
    cases odd with
    | false =>
      have parity := h.1
      have step : 2*(x/2) = 1*x+0 := by omega
      simpa [Int.pow_succ, odds, offset] using chain step (ih h.2)
    | true =>
      have parity := h.1
      have step : 2*((3*x+1)/2) = 3*x+1 := by omega
      simpa [Int.pow_succ, odds, offset] using chain step (ih h.2)

/-- The path 9 → 14 → 7 → 11 illustrates this word. -/
example (h : follows [true,false,true] x y) : 8*y = 9*x+7 := affine h

end Collatz
end Block
