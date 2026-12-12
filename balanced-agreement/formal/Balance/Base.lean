import Mathlib.Data.Real.Basic
import Mathlib.Data.ZMod.Basic
import Mathlib.Algebra.BigOperators.Ring.Finset
import Mathlib.Data.Finset.Powerset
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.GCongr

/-! Walsh analysis, including normalization and the uniform hidden-state model. -/
noncomputable section
namespace Balance
open Finset
abbrev Bit := ZMod 2
abbrev Cube (d : ℕ) := Fin d → Bit

lemma bit_cases (b : Bit) : b = 0 ∨ b = 1 := by revert b; decide

@[simp] lemma twice (b : Bit) : b + b = 0 := by revert b; decide

variable {d : ℕ}
@[simp] lemma twiceC (b : Cube d) : b + b = 0 := by ext; simp

def sign (x : Bit) : ℝ := if x = 0 then 1 else -1
@[simp] lemma sign_zero : sign 0 = 1 := if_pos rfl
@[simp] lemma sign_one : sign 1 = -1 := if_neg one_ne_zero
lemma sign_add (x y : Bit) : sign (x+y) = sign x * sign y := by
  rcases bit_cases x with rfl|rfl <;> rcases bit_cases y with rfl|rfl <;> simp
lemma sign_sq (x : Bit) : sign x * sign x = 1 := by rw [← sign_add, twice, sign_zero]

def dot (s x : Cube d) : Bit := ∑ i, s i * x i
def χ (s x : Cube d) : ℝ := sign (dot s x)
lemma χ_comm (s x : Cube d) : χ s x = χ x s := by simp [χ, dot, mul_comm]
@[simp] lemma χ_zero (x : Cube d) : χ 0 x = 1 := by simp [χ, dot]
@[simp] lemma χ_zero' (x : Cube d) : χ x 0 = 1 := by simp [χ, dot]
lemma χ_add (s t x : Cube d) : χ (s+t) x = χ s x * χ t x := by
  simp [χ, dot, add_mul, sum_add_distrib, sign_add]
lemma χ_add' (s x y : Cube d) : χ s (x+y) = χ s x * χ s y := by
  rw [χ_comm, χ_add, χ_comm x, χ_comm y]
@[simp] lemma χ_sq (s x : Cube d) : χ s x * χ s x = 1 := sign_sq _

def unitVec (i : Fin d) : Cube d := fun j => if i = j then 1 else 0
@[simp] lemma χ_unit (i : Fin d) (x : Cube d) : χ (unitVec i) x = sign (x i) := by
  simp [χ, dot, unitVec, ite_mul]

lemma χ_neg {s : Cube d} (hs : s ≠ 0) : ∃ x, χ s x = -1 := by
  obtain ⟨i, hi⟩ : ∃ i, s i ≠ 0 := by
    by_contra! h
    exact hs (funext h)
  exact ⟨unitVec i, by rw [χ_comm, χ_unit, (bit_cases _).resolve_left hi, sign_one]⟩

def avg {α : Type} [Fintype α] (f : α → ℝ) : ℝ :=
  (∑ x, f x) / Fintype.card α

lemma avg_const {α : Type} [Fintype α] [Nonempty α] (r : ℝ) :
    avg (fun _ : α => r) = r := by
  have hn : (Fintype.card α : ℝ) ≠ 0 := by positivity
  simp [avg, mul_comm, hn]

lemma avg_mul {α : Type} [Fintype α] (r : ℝ) (f : α → ℝ) :
    avg (fun x => r * f x) = r * avg f := by
  simp only [avg, ← mul_sum, mul_div_assoc]

lemma avg_add {α : Type} [Fintype α] (f g : α → ℝ) :
    avg (fun x => f x + g x) = avg f + avg g := by
  simp [avg, sum_add_distrib, add_div]

lemma avg_sum {α β : Type} [Fintype α] (s : Finset β) (f : α → β → ℝ) :
    avg (fun x => ∑ y ∈ s, f x y) = ∑ y ∈ s, avg (fun x => f x y) := by
  simp only [avg, div_eq_mul_inv, ← sum_mul]
  rw [sum_comm]

lemma avg_shift (f : Cube d → ℝ) (y : Cube d) :
    avg (fun x => f (x+y)) = avg f := by
  unfold avg
  congr 1
  exact Fintype.sum_equiv (Equiv.addRight y) _ f (fun _ => rfl)

@[simp] lemma avg_χ (s : Cube d) : avg (χ s) = if s = 0 then 1 else 0 := by
  split_ifs with h
  · subst s; exact (show χ (0 : Cube d) = fun _ => 1 from funext χ_zero) ▸ avg_const 1
  obtain ⟨x, hx⟩ := χ_neg h
  have a := avg_shift (χ s) x
  simp only [χ_add', hx, mul_neg_one, avg, sum_neg_distrib, neg_div] at a
  unfold avg
  linarith

def hat (f : Cube d → ℝ) (s : Cube d) : ℝ := avg fun x => f x * χ s x
def synth (w : Cube d → ℝ) (x : Cube d) : ℝ := ∑ s, w s * χ s x

lemma zero_iff (s t : Cube d) : s+t = 0 ↔ s=t := by
  constructor
  · intro h
    simpa [add_assoc] using congrArg (· + t) h
  · rintro rfl; simp

@[simp] lemma hat_synth (w : Cube d → ℝ) (s : Cube d) : hat (synth w) s = w s := by
  simp only [hat, synth, sum_mul, mul_assoc, ← χ_add, avg_sum, avg_mul, avg_χ, zero_iff]
  simp

lemma synth_hat (f : Cube d → ℝ) (x : Cube d) : synth (hat f) x = f x := by
  have h := hat_synth f x
  unfold synth hat avg at *
  rw [← h]
  simp only [div_eq_mul_inv, sum_mul]
  apply sum_congr rfl
  intro i _
  apply sum_congr rfl
  intro j _
  rw [χ_comm i j, χ_comm i x]
  ring

def Balanced (f : Cube d → ℝ) : Prop := (∀ x, f x = 1 ∨ f x = -1) ∧ avg f = 0
structure Law (d : ℕ) where
  mass : Cube d → ℝ
  nonneg : ∀ x, 0 ≤ mass x
  total : ∑ x, mass x = 1

def moment (μ : Law d) (s : Cube d) : ℝ := ∑ x, μ.mass x * χ s x
def bias (μ : Law d) (f : Cube d → ℝ) (x : Cube d) : ℝ :=
  ∑ z, μ.mass z * f (x + z)
def agree (q : ℕ) (u : ℝ) : ℝ := ((1+u)/2)^q + ((1-u)/2)^q
def score (q : ℕ) (μ : Law d) (f : Cube d → ℝ) := avg fun x => agree q (bias μ f x)
def Same (q : ℕ) (μ ν : Law d) := ∀ f, Balanced f → score q μ f = score q ν f

lemma bias_synth (μ : Law d) (f : Cube d → ℝ) (x : Cube d) :
    bias μ f x = synth (fun s => moment μ s * hat f s) x := by
  unfold bias synth moment
  conv_lhs => arg 2; ext z; rw [← synth_hat f (x+z)]; unfold synth
  simp only [χ_add', mul_sum, sum_mul]
  rw [sum_comm]
  exact sum_congr rfl fun s _ => sum_congr rfl fun z _ => by ring

end Balance
