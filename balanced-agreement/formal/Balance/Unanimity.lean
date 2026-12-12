import Balance.Base

/-! Relate the algebraic score to the mass of the unanimity event under
the product law of independent noise draws and the uniform hidden input. -/
noncomputable section
namespace Balance
open Finset
open scoped Classical
variable {d q : ℕ} {f : Cube d → ℝ}

/-- Every pair of reports leads to the same decision. -/
def Unanimous (f : Cube d → ℝ) (x : Cube d) (z : Fin q → Cube d) : Prop :=
  ∀ i j, f (x + z i) = f (x + z j)

def unanimity (q : ℕ) (μ : Law d) (f : Cube d → ℝ) : ℝ :=
  avg fun x => ∑ z : Fin q → Cube d,
    if Unanimous f x z then ∏ i, μ.mass (z i) else 0

private lemma one_decision (μ : Law d) (hf : Balanced f) (x : Cube d)
    {a : ℝ} (ha : a = 1 ∨ a = -1) :
    (∑ z, if f (x+z) = a then μ.mass z else 0) = (1 + a * bias μ f x) / 2 := by
  calc
    _ = ∑ z, (μ.mass z + a * (μ.mass z * f (x+z))) / 2 := by
      apply sum_congr rfl
      intro z _
      rcases ha with rfl|rfl <;> rcases hf.1 (x+z) with h|h <;> rw [h] <;> norm_num
    _ = _ := by simp only [div_eq_mul_inv, ← sum_mul, sum_add_distrib, μ.total, ← mul_sum, bias]

private lemma all_decisions (q : ℕ) (μ : Law d) (hf : Balanced f) (x : Cube d)
    {a : ℝ} (ha : a = 1 ∨ a = -1) :
    ((1 + a * bias μ f x) / 2)^q = ∑ z : Fin q → Cube d,
      if ∀ i, f (x + z i) = a then ∏ i, μ.mass (z i) else 0 := by
  rw [← one_decision μ hf x ha, Fintype.sum_pow]
  apply sum_congr rfl
  intro z _
  by_cases h : ∀ i, f (x + z i) = a
  · rw [if_pos h]
    exact prod_congr rfl fun i _ => if_pos (h i)
  rw [if_neg h]
  push_neg at h
  obtain ⟨i,hi⟩ := h
  exact prod_eq_zero (mem_univ i) (if_neg hi)

/-- For at least one observer the two unanimous signs are disjoint.
The score is exactly the probability of agreement under the experiment. -/
theorem score_eq_unanimity (hq : 1 ≤ q) (μ : Law d) (hf : Balanced f) :
    score q μ f = unanimity q μ f := by
  unfold score unanimity
  congr 1
  funext x
  have pos := all_decisions q μ hf x (a := 1) (Or.inl rfl)
  have neg := all_decisions q μ hf x (a := -1) (Or.inr rfl)
  rw [one_mul] at pos
  rw [neg_one_mul, ← sub_eq_add_neg] at neg
  rw [agree, pos, neg, ← sum_add_distrib]
  apply sum_congr rfl
  intro z _
  let j : Fin q := ⟨0,hq⟩
  by_cases h : Unanimous f x z
  · rw [if_pos h]
    rcases hf.1 (x + z j) with hj|hj
    · have hp (i) := (h i j).trans hj
      have hn : ¬ ∀ i, f (x+z i) = -1 := fun e => by linarith [e j]
      rw [if_pos hp,if_neg hn,add_zero]
    have hn (i) := (h i j).trans hj
    have hp : ¬ ∀ i, f (x+z i) = 1 := fun e => by linarith [e j]
    rw [if_neg hp,if_pos hn,zero_add]
  have no (a : ℝ) : ¬ ∀ i, f (x + z i) = a :=
    fun e => h fun i k => (e i).trans (e k).symm
  rw [if_neg h,if_neg (no 1),if_neg (no (-1)),zero_add]
end Balance
