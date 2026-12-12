import Balance.Pulse

/-! A construction different from the majority proof in the paper. We
change a parity on one antipodal cell, or on four cells in the split case. -/
noncomputable section
namespace Balance
open Finset
variable {d : ℕ} {C U V : Mask d} {s t : Cube d}

lemma Circuit.four (h : Circuit C) : 4 ≤ C.card := by
  have hp := card_pos.mpr h.some
  have he := Nat.even_iff.mp h.closed.1
  by_contra hn
  obtain ⟨i,j,hij,eq⟩ := card_eq_two.mp (show C.card = 2 by omega)
  have hz := h.closed.2
  rw [eq, sum_pair hij] at hz
  exact hij ((zero_iff i j).mp hz)

lemma density_bound (m : ℕ) (h : m ≤ C.card) :
    0 < density C ∧ (2:ℝ)^m * density C ≤ 4 := by
  have he : (2:ℝ)^m ≤ 2^C.card := pow_le_pow_right₀ (by norm_num) h
  unfold density
  constructor
  · positivity
  calc
    _ ≤ (2:ℝ)^C.card * ((2:ℝ)^C.card)⁻¹ * 4 := by
      rw [mul_assoc]
      exact mul_le_mul_of_nonneg_right he (by positivity)
    _ = 4 := by simp

lemma hull_self (hs : s ∈ C) : InHull C s :=
  ⟨{s}, singleton_subset_iff.mpr hs, by simp, by simp⟩

lemma off_hull_char (hs : s ∈ C) (ht : ¬InHull C t) : hat (χ s) t = 0 := by
  rw [hat_char, if_neg (show s ≠ t by rintro rfl; exact ht (hull_self hs))]

lemma unsplit (h : Circuit C) (out : ¬InHull C 0) : ∃ f, Witness C f := by
  obtain ⟨s,hs⟩ := h.some
  let y : Cube d → ℝ := fun _ => 1
  have hy : Signs y := fun _ => Or.inl rfl
  let f := fun x => χ s x - 2 * pulse C y x
  have off : ∀ i, ¬InHull C i → hat f i = 0 := by
    intro i hi
    simp only [f, hat_sub, hat_smul, off_hull_char hs hi, pulse_off C y i hi]
    ring
  refine ⟨f,⟨?_, by rw [← hat_zero]; exact off 0 out⟩,?_,fun i hi => Classical.byContradiction fun hn => hi (off i hn)⟩
  · intro x
    dsimp only [f]
    rcases pulse_cases h.some hy x with ⟨a,_⟩|⟨a,_,hh⟩|⟨a,_,hh⟩
    · simpa [a] using χ_signs s x
    · right; rw [a, hh s hs]; norm_num [y]
    · left; rw [a, hh s hs]; norm_num [y]
  intro i hi
  obtain ⟨hp,hb⟩ := density_bound 4 h.four
  simp only [f, hat_sub, hat_smul, hat_char, pulse_hat h hy (by simp [y]) hi, y]
  split <;> norm_num at hb ⊢ <;> linarith

lemma odd_size (nz : 0 ∉ U) (ho : Odd U.card) (hz : (∑ i ∈ U, i) = 0) :
    3 ≤ U.card := by
  rw [odd_mod] at ho
  by_contra he
  obtain ⟨s,hs⟩ := card_eq_one.mp (show U.card = 1 by omega)
  rw [hs,sum_singleton] at hz
  exact nz (by simp [hs,hz])

def flipOn (A : Mask d) (i : Cube d) : ℝ := if i ∈ A then -1 else 1

structure Pattern (C U : Mask d) (y : Cube d → ℝ) : Prop where
  signs : Signs y
  full : ∏ i ∈ C, y i = 1
  block : ∏ i ∈ U, y i = 1

lemma Pattern.mul {y z : Cube d → ℝ} (a : Pattern C U y) (b : Pattern C U z) :
    Pattern C U (y*z) := by
  constructor
  · intro i
    rcases a.signs i with h|h <;> rcases b.signs i with g|g <;> simp [h,g]
  · simp [prod_mul_distrib, a.full,b.full]
  · simp [prod_mul_distrib, a.block,b.block]

lemma flip_pattern (A : Mask d) (sub : A ⊆ C) (ev : Even A.card)
    (side : A ⊆ U ∨ ∀ i ∈ A, i ∉ U) : Pattern C U (flipOn A) := by
  have hf (B : Mask d) (hb : A ⊆ B) : ∏ i ∈ B, flipOn A i = 1 := by
    rw [← prod_subset hb (f := flipOn A) (by intro i _ h; simp [flipOn,h])]
    rw [prod_congr rfl (g := fun _ => (-1:ℝ)) (by intro i hi; simp [flipOn, hi]),
      prod_const, ev.neg_one_pow]
  refine ⟨fun i => by unfold flipOn; split <;> simp,hf _ sub,?_⟩
  rcases side with a|a
  · exact hf _ a
  exact prod_eq_one fun i hi => if_neg (fun h => a i h hi)

structure Block (C U : Mask d) : Prop where
  sub : U ⊆ C
  odd : Odd U.card
  zero : (∑ i ∈ U, i) = 0

lemma Block.mass (b : Block C U) (h : Circuit C) {y : Cube d → ℝ} (p : Pattern C U y) :
    hat (pulse C y) 0 = density C := by
  rw [hat_zero]; exact average_pulse h p.signs p.full b.sub b.odd b.zero p.block

lemma Block.active (b : Block C U) (h : Circuit C) {y : Cube d → ℝ} (p : Pattern C U y)
    (x : Cube d) :
    pulse C y x = 0 ∨ (pulse C y x = 1 ∧ ∀ i ∈ C, χ i x = y i) := by
  rcases pulse_cases h.some p.signs x with ⟨a,_⟩|⟨a,_,c⟩|⟨_,_,c⟩
  · exact Or.inl a
  · exact Or.inr ⟨a,c⟩
  have eq := prod_congr (s₁ := U) (s₂ := U) rfl (fun i hi => c i (b.sub hi))
  rw [prod_χ, b.zero, χ_zero, prod_neg_distrib, p.block, b.odd.neg_one_pow] at eq
  norm_num at eq

lemma Block.pair (b : Block C U) (h : Circuit C) {y z : Cube d → ℝ}
    (p : Pattern C U y) (r : Pattern C U z) (hs : s ∈ C) {a : ℝ}
    (hy : y s = a) (hz : z s = a) (ht : t ∈ C) (ne : y t ≠ z t) (x : Cube d) :
    pulse C y x + pulse C z x = 0 ∨ (pulse C y x + pulse C z x = 1 ∧ χ s x = a) := by
  rcases b.active h p x with e|⟨e,g⟩ <;> rcases b.active h r x with f|⟨f,k⟩
  · left; rw [e,f,zero_add]
  · right; exact ⟨by rw [e,f,zero_add],(k s hs).trans hz⟩
  · right; exact ⟨by rw [e,f,add_zero],(g s hs).trans hy⟩
  exact (ne ((g t ht).symm.trans (k t ht))).elim

lemma hat_add (f g : Cube d → ℝ) (i : Cube d) :
    hat (fun x => f x + g x) i = hat f i + hat g i := by
  simp [hat, avg, add_mul, sum_add_distrib, add_div]
end Balance
