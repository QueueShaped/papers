import Balance.Profile

noncomputable section
namespace Balance
open Finset
variable {d q : ℕ} {C : Mask d}

@[simp] lemma card_cube (d : ℕ) : Fintype.card (Cube d) = 2^d := by
  simp [Cube, Bit, Fintype.card_fun, ZMod.card]

def order (d : ℕ) := if d ≤ 2 then 2 else 2*((d+2)/2)

lemma order_two (d : ℕ) : 2 ≤ order d := by unfold order; split <;> omega

/-- Count a single fiber of the character map. Its probability is
4 / 2^|C|, and the zero input belongs to it. -/
lemma Circuit.bound (h : Circuit C) : C.card ≤ order d := by
  let y : Cube d → ℝ := fun _ => 1
  have hy : Signs y := fun _ => Or.inl rfl
  have z : both C y 0 = 1 := by
    rcases pulse_cases h.some hy 0 with ⟨_,hh⟩|⟨_,hh,_⟩|⟨_,hh,_⟩
    · have he := atom_value (C := C) (x := 0) hy (by simp [y])
      obtain ⟨i,hi⟩ := h.some
      have hz : atom C (-y) 0 = 0 := prod_eq_zero hi (by simp [y])
      simp [both, he, hz] at hh
    · exact hh
    · exact hh
  have nonneg (x : Cube d) (_ : x ∈ univ) : 0 ≤ both C y x := by
    rcases pulse_cases h.some hy x with ⟨_,hh⟩|⟨_,hh,_⟩|⟨_,hh,_⟩ <;> simp [hh]
  have low := single_le_sum nonneg (mem_univ 0)
  rw [z] at low
  have den := average_both (y := y) h (by simp [y])
  unfold avg density at den
  rw [card_cube] at den
  push_cast at den
  have le : (2:ℝ)^C.card ≤ 2^(d+2) := by
    field_simp at den
    rw [pow_add]
    nlinarith [mul_le_mul_of_nonneg_right low (show (0:ℝ) ≤ 2^C.card by positivity)]
  have lc := (pow_le_pow_iff_right₀ (by norm_num : (1:ℝ) < 2)).mp le
  have he := Nat.even_iff.mp h.closed.1
  unfold order
  split
  · have lea := card_le_univ (insert (0 : Cube d) C)
    rw [card_insert_of_not_mem h.nz, card_cube] at lea
    have l4 : 2^d ≤ 2^2 := Nat.pow_le_pow_right (by decide) (by omega)
    have := h.four; omega
  omega

def Determines (d q : ℕ) := ∀ μ ν : Law d, Same q μ ν → ∀ k, Same k μ ν

theorem upper (d : ℕ) : Determines d (order d) := by
  intro μ ν e k
  obtain ⟨hs,hp⟩ := (profile_iff (order_two d) μ ν).mp e
  apply matches_same
  by_contra hn
  obtain ⟨A,h,_⟩ := shortest_of_not_match hs hn
  exact h.diff.2.2 (hp A h.diff.1 h.circuit.bound h.circuit.closed)

lemma realize_signs {S : Mask d} {y : Cube d → ℝ} (hy : Signs y)
    (ok : ∀ A ⊆ S, Closed A → ∏ i ∈ A, y i = 1) :
    ∃ t : Cube d, ∃ e : ℝ, (e = 1 ∨ e = -1) ∧ ∀ i ∈ S, y i = e * χ i t := by
  have pos : 0 < avg (atom S y) + avg (atom S (-y)) := by
    rw [← hat_zero, ← hat_zero (atom S (-y)), atom_hat, atom_hat, ← sum_add_distrib]
    apply sum_pos'
    · intro A ha
      by_cases z : (∑ i ∈ A, i) = 0
      · rcases Nat.even_or_odd A.card with he|ho
        · simp [z,prod_neg_distrib,he.neg_one_pow,ok A (mem_powerset.mp ha) ⟨he,z⟩]
        · simp [z,prod_neg_distrib,ho.neg_one_pow]
      simp [z]
    · exact ⟨∅,by simp,by simp⟩
  have ex : ∃ t, atom S y t ≠ 0 ∨ atom S (-y) t ≠ 0 := by
    by_contra! h
    have h1 : atom S y = fun _ => 0 := funext fun t => (h t).1
    have h2 : atom S (-y) = fun _ => 0 := funext fun t => (h t).2
    rw [h1,h2,avg_const] at pos; norm_num at pos
  obtain ⟨t,ht|ht⟩ := ex
  · exact ⟨t,1,Or.inl rfl,fun i hi => by rw [one_mul,atom_match hy ht i hi]⟩
  exact ⟨t,-1,Or.inr rfl,fun i hi => by simp [atom_match hy.neg ht i hi]⟩

def uniform (d : ℕ) : ℝ := (Fintype.card (Cube d) : ℝ)⁻¹
lemma spectral_inverse (μ : Law d) (x : Cube d) :
    μ.mass x = uniform d * synth (moment μ) x := by
  rw [← synth_hat μ.mass x]
  simp only [synth,hat,avg,moment,uniform,mul_sum]
  exact sum_congr rfl fun s _ => by ring

def Equivalent (μ ν : Law d) :=
  ∃ t : Cube d, ∃ e : ℝ, (e = 1 ∨ e = -1) ∧
  ∀ x, ν.mass x = uniform d + e * (μ.mass (x+t) - uniform d)

lemma same_equiv (μ ν : Law d) (h : ∀ q, Same q μ ν) : Equivalent μ ν := by
  classical
  have hs := same_sq (by decide : 2 ≤ 2) (h 2)
  let S := univ.filter (fun i => i ≠ 0 ∧ moment μ i ≠ 0)
  let y := fun i => if moment ν i = moment μ i then (1:ℝ) else -1
  have hy : Signs y := fun i => by unfold y; split <;> simp
  have he (i) : moment ν i = y i * moment μ i := by
    unfold y; split
    · simpa
    · rename_i hn
      rcases sq_eq_sq_iff_eq_or_eq_neg.mp (hs i) with k|k
      · exact False.elim (hn k.symm)
      linarith
  have ok : ∀ A ⊆ S, Closed A → (∏ i ∈ A, y i) = 1 := by
    intro A ha ho
    have hn (i) (hi : i ∈ A) := (mem_filter.mp (ha hi)).2
    have h0 : 0 ∉ A := fun h0 => (hn 0 h0).1 rfl
    have hp := ((profile_iff (q := A.card+2) (by omega) μ ν).mp (h _)).2 A h0 (by omega) ho
    have ne : (∏ i ∈ A, moment μ i) ≠ 0 := prod_ne_zero_iff.mpr fun i hi => (hn i hi).2
    apply mul_right_cancel₀ ne
    rw [one_mul, ← prod_mul_distrib]
    exact (prod_congr rfl fun i _ => (he i).symm).trans hp.symm
  obtain ⟨t,e,es,ht⟩ := realize_signs hy ok
  refine ⟨t,e,es,fun x => ?_⟩
  have main (s) : moment ν s * χ s x =
      (if s=0 then (1-e) else 0) + e * (moment μ s * χ s (x+t)) := by
    by_cases hz : s = 0
    · simp [hz]
    rw [he, if_neg hz, χ_add']
    by_cases hm : moment μ s = 0
    · simp [hm]
    rw [ht s (mem_filter.mpr ⟨mem_univ _,hz,hm⟩)]
    ring
  rw [spectral_inverse ν, spectral_inverse μ]
  simp only [synth, main, sum_add_distrib, ← mul_sum, sum_ite_eq', mem_univ, if_true]
  ring

lemma equiv_same (μ ν : Law d) (h : Equivalent μ ν) (q : ℕ) : Same q μ ν := by
  obtain ⟨t,e,es,ht⟩ := h
  intro f hf
  have hz : ∑ z, f z = 0 := by
    have a := hf.2
    unfold avg at a
    exact (div_eq_zero_iff.mp a).resolve_right (by positivity)
  have he (x) : bias ν f x = e * bias μ f (x+t) := by
    have hx : ∑ z, f (x+z) = 0 :=
      (Fintype.sum_equiv (Equiv.addLeft x) _ f (fun _ => rfl)).trans hz
    have ht' : ∑ z, μ.mass (z+t) * f (x+z) = bias μ f (x+t) := by
      apply Fintype.sum_equiv (Equiv.addRight t)
      intro z
      change _ = μ.mass (z+t) * f (x+t+(z+t))
      rw [show x+t+(z+t) = x+z from by rw [add_add_add_comm,twiceC,add_zero]]
    unfold bias
    simp only [ht, add_mul, sub_mul, mul_assoc, sum_add_distrib, sum_sub_distrib, ← mul_sum, hx, ht']
    simp [bias]
  unfold score
  rw [← avg_shift (fun x => agree q (bias μ f x)) t]
  congr 1; funext x
  rw [he]
  rcases es with rfl|rfl <;> simp [agree, sub_eq_add_neg, add_comm]

theorem all_orders_iff (μ ν : Law d) : (∀ q, Same q μ ν) ↔ Equivalent μ ν :=
  ⟨same_equiv μ ν, equiv_same μ ν⟩
end Balance
