import Balance.Base
import Mathlib.Tactic.LinearCombination

/-! A recurrence on the parity set of a monomial. Repeated frequencies
contribute nonnegative squares. Missing factors can be filled with 1. -/
noncomputable section
namespace Balance
open Finset
variable {d : ℕ}
abbrev Mask (d : ℕ) := Finset (Cube d)
abbrev Closed (A : Mask d) := Even A.card ∧ (∑ i ∈ A, i) = 0

def kernel (q : ℕ) (n : ℕ) (u : ℝ) :=
  ((1+u)^q + (-1:ℝ)^n * (1-u)^q) / 2

def partialTerm (w : Cube d → ℝ) (q : ℕ) (A : Mask d) (x : Cube d) :=
  (∏ i ∈ A, w i) * χ (∑ i ∈ A, i) x * kernel q A.card (synth w x)
def expansion (w : Cube d → ℝ) (q : ℕ) (A : Mask d) := avg (partialTerm w q A)

lemma kernel_zero (n : ℕ) (t : ℝ) :
    kernel 0 n t = if Even n then 1 else 0 := by
  rcases Nat.even_or_odd n with h|h
  · rw [if_pos h]; simp [kernel, h.neg_one_pow]
  · rw [if_neg (Nat.not_even_iff_odd.mpr h)]; simp [kernel, h.neg_one_pow]

lemma expansion_zero (w : Cube d → ℝ) (A : Mask d) :
    expansion w 0 A = if Closed A then ∏ i ∈ A, w i else 0 := by
  change avg (fun x => partialTerm w 0 A x) = _
  simp only [partialTerm, kernel_zero, Closed]
  by_cases h : Even A.card
  · simp [h, avg_mul, avg_χ]
  · simp [h, avg_const]

def nextTerm (w : Cube d → ℝ) (A : Mask d) (i : Cube d) (g : Mask d → ℝ) :=
  if i ∈ A then w i ^ 2 * g (A.erase i) else g (insert i A)

lemma next_factor (w : Cube d → ℝ) (A : Mask d) (i x : Cube d) (q : ℕ) :
    nextTerm w A i (fun B => partialTerm w q B x) =
    ((∏ j ∈ A, w j) * χ (∑ j ∈ A, j) x * kernel q (A.card+1) (synth w x)) *
      (w i * χ i x) := by
  unfold nextTerm partialTerm
  split_ifs with h
  · have hc : A.card = (A.erase i).card + 1 := (card_erase_add_one h).symm
    rw [← A.mul_prod_erase w h, ← A.add_sum_erase (fun j => j) h, χ_add, hc]
    have hk : ∀ n : ℕ, kernel q (n+1+1) (synth w x) = kernel q n (synth w x) := by
      intro n; simp [kernel, pow_succ]
    rw [hk]
    have hs : χ i x ^ 2 = 1 := by rw [sq, χ_sq]
    linear_combination -(w i ^ 2 * (∏ j ∈ A.erase i, w j) *
      χ (∑ j ∈ A.erase i, j) x * kernel q (A.erase i).card (synth w x)) * hs
  · dsimp only
    rw [prod_insert h, sum_insert h, card_insert_of_not_mem h, χ_add]
    ring

lemma partial_step (w : Cube d → ℝ) (A : Mask d) (q : ℕ) (x : Cube d) :
    partialTerm w (q+1) A x = partialTerm w q A x +
    ∑ i, nextTerm w A i (fun B => partialTerm w q B x) := by
  simp only [next_factor, ← mul_sum]
  change _ = _ + _ * synth w x
  simp only [partialTerm, kernel, pow_succ]
  ring

lemma expansion_succ (w : Cube d → ℝ) (q : ℕ) (A : Mask d) :
    expansion w (q+1) A = expansion w q A + ∑ i, nextTerm w A i (expansion w q) := by
  change avg (fun x => partialTerm w (q+1) A x) = _
  simp only [partial_step, avg_add, avg_sum]
  congr 1
  apply sum_congr rfl
  intro i _
  by_cases h : i ∈ A <;> simp only [nextTerm, h, ↓reduceIte, avg_mul, expansion]

def Below (w v : Cube d → ℝ) (n : ℕ) :=
  ∀ C : Mask d, C.card ≤ n → Closed C → (∏ i ∈ C, w i) ≤ ∏ i ∈ C, v i

variable {w v : Cube d → ℝ}
lemma expansion_le (sqeq : ∀ i, w i ^ 2 = v i ^ 2) (q : ℕ) (A : Mask d)
    (le : Below w v (q+A.card)) : expansion w q A ≤ expansion v q A := by
  induction q generalizing A with
  | zero =>
    rw [expansion_zero, expansion_zero]
    split_ifs with h
    · exact le A (by omega) h
    exact le_rfl
  | succ q ih =>
    rw [expansion_succ, expansion_succ]
    apply add_le_add (ih A (fun C hc h => le C (by omega) h))
    apply sum_le_sum
    intro i _
    unfold nextTerm
    split_ifs with h
    · rw [sqeq]
      apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
      exact ih _ (fun C hc h' => le C (by have := card_erase_add_one h; omega) h')
    · apply ih
      intro C hc h'
      rw [card_insert_of_not_mem h] at hc
      exact le C (by omega) h'

lemma expansion_lt (sqeq : ∀ i, w i ^ 2 = v i ^ 2) (q : ℕ) (A C : Mask d)
    (le : Below w v (q+A.card)) (sub : A ⊆ C) (size : C.card ≤ q+A.card)
    (rel : Closed C) (lt : (∏ i ∈ C, w i) < ∏ i ∈ C, v i) :
    expansion w q A < expansion v q A := by
  induction q generalizing A with
  | zero =>
    have e := eq_of_subset_of_card_le sub (by omega)
    rw [e, expansion_zero, expansion_zero, if_pos rel, if_pos rel]
    exact lt
  | succ q ih =>
    rw [expansion_succ, expansion_succ]
    have step : ∀ i, nextTerm w A i (expansion w q) ≤ nextTerm v A i (expansion v q) := by
      intro i
      unfold nextTerm
      split_ifs with h
      · rw [sqeq]
        apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
        exact expansion_le sqeq q _ (fun D hd h' => le D (by have := card_erase_add_one h; omega) h')
      · apply expansion_le sqeq
        intro D hd h'
        rw [card_insert_of_not_mem h] at hd
        exact le D (by omega) h'
    by_cases h : A = C
    · apply add_lt_add_of_lt_of_le _ (sum_le_sum fun i _ => step i)
      exact ih A (fun D hd h' => le D (by omega) h') sub (by rw [h]; omega)
    apply add_lt_add_of_le_of_lt (expansion_le sqeq q A (fun D hd h' => le D (by omega) h'))
    obtain ⟨i,hi,ha⟩ := Set.not_subset.mp (show ¬ (C : Set (Cube d)) ⊆ A from
      fun back => h (Subset.antisymm sub back))
    apply sum_lt_sum (fun i _ => step i)
    refine ⟨i, mem_univ _, ?_⟩
    simp only [nextTerm, if_neg (show i ∉ A from ha)]
    have hi' : i ∉ A := ha
    apply ih (insert i A) _ (insert_subset hi sub)
    · rw [card_insert_of_not_mem hi']; omega
    · rw [card_insert_of_not_mem hi']
      exact fun D hd h' => le D (by omega) h'

lemma score_expansion (q : ℕ) (μ : Law d) (f : Cube d → ℝ) :
    score q μ f = (2/(2:ℝ)^q) * expansion (fun s => moment μ s * hat f s) q ∅ := by
  unfold score expansion
  rw [← avg_mul]
  congr 1
  funext x
  simp only [partialTerm, prod_empty, sum_empty, χ_zero, one_mul, kernel, card_empty, pow_zero,
    agree, div_pow, bias_synth]
  ring

end Balance
