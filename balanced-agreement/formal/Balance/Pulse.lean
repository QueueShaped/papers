import Balance.Separation

/-! Walsh transforms of antipodal pairs of sign patterns. A pattern can
be evaluated without extending it to a basis of the ambient cube. -/
noncomputable section
namespace Balance
open Finset
variable {d : ℕ} {C : Mask d} {y : Cube d → ℝ} {x i : Cube d}

def Signs (y : Cube d → ℝ) := ∀ i, y i = 1 ∨ y i = -1
lemma χ_signs (x : Cube d) : Signs (χ x) := by
  intro i
  simp only [χ, sign]; split <;> simp

lemma Signs.neg (h : Signs y) : Signs (-y) := by
  intro i
  rcases h i with he|he <;> simp [he]
lemma Signs.sq (h : Signs y) (i : Cube d) : y i * y i = 1 := by
  rcases h i with he|he <;> simp [he]
lemma Signs.ne (h : Signs y) (i : Cube d) : y i ≠ 0 := by
  rcases h i with he|he <;> simp [he]

lemma prod_χ (A : Mask d) (x : Cube d) : (∏ i ∈ A, χ i x) = χ (∑ i ∈ A, i) x := by
  induction A using Finset.induction_on with
  | empty => simp
  | @insert a A ha ih => rw [prod_insert ha, sum_insert ha, χ_add, ih]

lemma hat_sub (f g : Cube d → ℝ) (i : Cube d) :
    hat (fun x => f x - g x) i = hat f i - hat g i := by
  simp [hat, avg, sub_mul, sum_sub_distrib, sub_div]
lemma hat_smul (c : ℝ) (f : Cube d → ℝ) (i : Cube d) :
    hat (fun x => c * f x) i = c * hat f i := by
  simp only [hat, mul_assoc, avg_mul]
lemma hat_char (j i : Cube d) : hat (χ j) i = if j=i then 1 else 0 := by
  simp only [hat, ← χ_add, avg_χ, zero_iff]

def atom (C : Mask d) (y : Cube d → ℝ) (x : Cube d) : ℝ :=
  ∏ i ∈ C, (1 + y i * χ i x)
def pulse (C : Mask d) (y : Cube d → ℝ) (x : Cube d) : ℝ :=
  (2^C.card : ℝ)⁻¹ * (atom C y x - atom C (-y) x)
def both (C : Mask d) (y : Cube d → ℝ) (x : Cube d) : ℝ :=
  (2^C.card : ℝ)⁻¹ * (atom C y x + atom C (-y) x)
def density (C : Mask d) : ℝ := (2^C.card : ℝ)⁻¹ * 4

lemma atom_match (hy : Signs y) (hne : atom C y x ≠ 0) :
    ∀ i ∈ C, χ i x = y i := by
  intro i hi
  have hh := prod_ne_zero_iff.mp hne i hi
  rcases hy i with a|a <;> rcases χ_signs i x with b|b <;> simp_all only [a,b] <;> norm_num at *

lemma atom_value (hy : Signs y) (h : ∀ i ∈ C, χ i x = y i) : atom C y x = 2^C.card := by
  refine (prod_congr (s₂ := C) (g := fun _ => (2 : ℝ)) rfl ?_).trans (prod_const _)
  intro i hi
  rw [h i hi, hy.sq]; norm_num

lemma pulse_cases (hc : C.Nonempty) (hy : Signs y) (x : Cube d) :
    (pulse C y x = 0 ∧ both C y x = 0) ∨
    (pulse C y x = 1 ∧ both C y x = 1 ∧ ∀ i ∈ C, χ i x = y i) ∨
    (pulse C y x = -1 ∧ both C y x = 1 ∧ ∀ i ∈ C, χ i x = - y i) := by
  have hn : (2^C.card : ℝ) ≠ 0 := by positivity
  by_cases a : atom C y x = 0
  · by_cases b : atom C (-y) x = 0
    · left; simp [pulse, both, a, b]
    have hb := atom_match hy.neg b
    right; right
    rw [pulse, both, a, atom_value hy.neg hb]
    exact ⟨by simp [hn], by simp [hn], hb⟩
  have ha := atom_match hy a
  have b : atom C (-y) x = 0 := by
    by_contra hb
    obtain ⟨i,hi⟩ := hc
    have h := atom_match hy.neg hb i hi
    rw [Pi.neg_apply, ha i hi] at h
    exact hy.ne i (by linarith)
  right; left
  rw [pulse, both, b, atom_value hy ha]
  exact ⟨by simp [hn], by simp [hn], ha⟩

lemma atom_hat (C : Mask d) (y : Cube d → ℝ) (i : Cube d) :
    hat (atom C y) i = ∑ A ∈ C.powerset, (∏ j ∈ A, y j) *
      (if (∑ j ∈ A, j) = i then 1 else 0) := by
  have he (x : Cube d) : atom C y x =
      ∑ A ∈ C.powerset, (∏ j ∈ A, y j) * χ (∑ j ∈ A, j) x := by
    simp only [atom, prod_one_add, prod_mul_distrib, prod_χ]
  simp only [hat, he, sum_mul, avg_sum, mul_assoc, ← χ_add, avg_mul, avg_χ, zero_iff]

lemma prod_neg_distrib (U : Mask d) (w : Cube d → ℝ) :
    (∏ i ∈ U, -w i) = (-1 : ℝ)^U.card * ∏ i ∈ U, w i := by
  simpa only [neg_one_mul, prod_const] using
    (prod_mul_distrib (s := U) (f := fun _ => (-1:ℝ)) (g := w))

lemma average_both (h : Circuit C) (prod : (∏ i ∈ C, y i) = 1) :
    avg (both C y) = density C := by
  change avg (fun x => _ * (atom C y x + atom C (-y) x)) = _
  rw [avg_mul, avg_add, ← hat_zero, ← hat_zero (atom C (-y)), atom_hat, atom_hat,
    ← sum_add_distrib]
  unfold density
  congr 1
  have hs : C ≠ ∅ := h.some.ne_empty
  calc
    _ = ∑ A ∈ C.powerset, ((if A = ∅ then (2:ℝ) else 0) + (if A=C then 2 else 0)) := by
      apply sum_congr rfl
      intro A ha
      have ha' := mem_powerset.mp ha
      by_cases hh : Closed A
      · rcases h.minimal A ha' hh with he|he
        · subst A; simp [Ne.symm hs]; norm_num
        · subst A
          simp [h.closed.2, hs, prod, prod_neg_distrib, h.closed.1.neg_one_pow]; norm_num
      have hn : A ≠ ∅ := fun he => hh (by rw [he]; simp [Closed])
      have hn' : A ≠ C := fun he => hh (he.symm ▸ h.closed)
      by_cases z : (∑ j ∈ A, j) = 0
      · have ho := Nat.not_even_iff_odd.mp (show ¬Even A.card from fun e => hh ⟨e,z⟩)
        simp [z, hn, hn', prod_neg_distrib, ho.neg_one_pow]
      simp [hn,hn',z]
    _ = 4 := by rw [sum_add_distrib]; simp; norm_num

lemma pulse_hat (h : Circuit C) (hy : Signs y) (prod : (∏ i ∈ C, y i) = 1)
    (hi : i ∈ C) : hat (pulse C y) i = y i * density C := by
  rw [← average_both h prod, ← avg_mul]
  unfold hat
  congr 1
  funext x
  rcases pulse_cases h.some hy x with ⟨a,b⟩|⟨a,b,c⟩|⟨a,b,c⟩
  · simp [a,b]
  · simp [a,b,c i hi]
  · simp [a,b,c i hi]

lemma pulse_off (C : Mask d) (y : Cube d → ℝ) (i : Cube d) (hi : ¬ InHull C i) :
    hat (pulse C y) i = 0 := by
  unfold pulse
  rw [hat_smul, hat_sub, atom_hat, atom_hat]
  suffices hh : ∀ A ⊆ C, (∏ j ∈ A, y j) * (if (∑ j ∈ A, j) = i then 1 else 0) =
      (∏ j ∈ A, (-y) j) * (if (∑ j ∈ A, j) = i then 1 else 0) by
    rw [sum_congr rfl (fun A ha => hh A (mem_powerset.mp ha)), sub_self, mul_zero]
  intro A ha
  split_ifs with he
  · have ev := Nat.not_odd_iff_even.mp (show ¬Odd A.card from fun ho => hi ⟨A,ha,ho,he⟩)
    simp [prod_neg_distrib, ev.neg_one_pow]
  simp

lemma average_pulse (h : Circuit C) (hy : Signs y) (prod : (∏ i ∈ C, y i) = 1)
    {U : Mask d} (hu : U ⊆ C) (ho : Odd U.card) (hz : (∑ i ∈ U, i) = 0)
    (hp : (∏ i ∈ U, y i) = 1) : avg (pulse C y) = density C := by
  rw [← average_both h prod]
  congr 1
  funext x
  rcases pulse_cases h.some hy x with ⟨a,b⟩|⟨a,b,_⟩|⟨_,_,c⟩
  · rw [a,b]
  · rw [a,b]
  have eq := prod_congr (s₁ := U) (s₂ := U) rfl (fun i hi => c i (hu hi))
  rw [prod_χ, hz, χ_zero, prod_neg_distrib, hp, ho.neg_one_pow] at eq
  norm_num at eq

end Balance
