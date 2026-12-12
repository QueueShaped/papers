import Balance.Axes

noncomputable section
namespace Balance
open Finset
variable {d q : ℕ} {C : Mask d}

def Positive (μ : Law d) := ∀ x, 0 < μ.mass x

lemma from_spectrum (w : Cube d → ℝ) (hw : w 0 = 1) (pos : ∀ x, 0 < synth w x) :
    ∃ μ : Law d, Positive μ ∧ moment μ = w := by
  let m := fun x => uniform d * synth w x
  have hp (x) : 0 < m x := mul_pos (by unfold uniform; positivity) (pos x)
  have he (s) : ∑ x, m x * χ s x = w s := by
    conv_rhs => rw [← hat_synth w s]
    simp only [m, uniform, hat, avg, mul_assoc, ← mul_sum, div_eq_mul_inv]
    ring
  exact ⟨⟨m,fun x => (hp x).le,by simpa [hw] using he 0⟩,hp,funext he⟩

lemma circuit_law (h : Circuit C) {a : ℝ} (ha : 0 < a) (lt : C.card * a < 1)
    {y : Cube d → ℝ} (hy : Signs y) :
    ∃ μ : Law d, Positive μ ∧ ∀ i, i ≠ 0 → moment μ i = if i ∈ C then a * y i else 0 := by
  let w := fun i => if i = 0 then 1 else if i ∈ C then a * y i else 0
  have pos (x : Cube d) : 0 < synth w x := by
    have low : ∑ _i ∈ C, -a ≤ ∑ i ∈ C, w i * χ i x := by
      apply sum_le_sum
      intro i hi
      have nz : i ≠ 0 := fun e => h.nz (e ▸ hi)
      rcases hy i with u|u <;> rcases χ_signs i x with v|v <;>
        simp [w,nz,hi,u,v] <;> linarith
    rw [sum_const,nsmul_eq_mul] at low
    unfold synth
    rw [← sum_subset (subset_univ (insert 0 C)) (by
      intro i _ hi
      simp only [mem_insert,not_or] at hi
      simp [w,hi]),sum_insert h.nz]
    have w0 : w 0 = 1 := if_pos rfl
    rw [w0,χ_zero]; linarith
  obtain ⟨μ,hp,he⟩ := from_spectrum w (if_pos rfl) pos
  exact ⟨μ,hp,fun i hi => by rw [he]; simp [w,hi]⟩

theorem sharp_pair (hd : 3 ≤ d) :
    ∃ μ ν : Law d, Positive μ ∧ Positive ν ∧
    (∀ q, q < order d → Same q μ ν) ∧ ¬ Same (order d) μ ν := by
  obtain ⟨C,h,hc⟩ := maximal_circuit hd
  let a := ((C.card : ℝ)+1)⁻¹
  have ha : 0 < a := by unfold a; positivity
  have lt : C.card * a < 1 := by
    unfold a; rw [← div_eq_mul_inv,div_lt_iff₀ (by positivity)]; linarith
  obtain ⟨s,hs⟩ := h.some
  let y := fun i => if i = s then (-1:ℝ) else 1
  obtain ⟨μ,hμ,m⟩ := circuit_law h ha lt (y := fun _ => 1) (fun _ => Or.inl rfl)
  obtain ⟨ν,hν,n⟩ := circuit_law h ha lt (y := y) (by intro i; unfold y; split <;> simp)
  have nz (i) (hi : i ∈ C) : i ≠ 0 := fun e => h.nz (e ▸ hi)
  have eq (i) (hi : i ≠ s) : moment μ i = moment ν i := by
    by_cases hz : i = 0
    · simp [hz]
    simp [m i hz, n i hz, y, hi]
  have neg : moment ν s = -moment μ s := by simp [m s (nz s hs), n s (nz s hs),y,hs]
  refine ⟨μ,ν,hμ,hν,?_,?_⟩
  · intro q hq
    apply matches_same
    constructor
    · intro i
      by_cases hi : i = s
      · subst i; rw [neg,neg_sq]
      rw [eq i hi]
    intro A hn hA closed
    by_cases sub : A ⊆ C
    · rcases h.minimal A sub closed with rfl|rfl
      · simp
      omega
    obtain ⟨i,hi,ho⟩ := not_subset.mp sub
    have ni : i ≠ 0 := fun e => hn (e ▸ hi)
    rw [prod_eq_zero hi (by simp [m i ni,ho]),prod_eq_zero hi (by simp [n i ni,ho])]
  intro e
  have hp := ((profile_iff (order_two d) μ ν).mp e).2 C h.nz hc.le h.closed
  have ne : (∏ i ∈ C, moment μ i) ≠ 0 :=
    prod_ne_zero_iff.mpr fun i hi => by simp [m i (nz i hi),hi,ha.ne']
  have he : (∏ i ∈ C, moment ν i) = -(∏ i ∈ C, moment μ i) := by
    rw [← mul_prod_erase _ _ hs, ← mul_prod_erase _ (moment μ) hs, neg, neg_mul]
    rw [prod_congr (s₁ := C.erase s) rfl (fun i hi => eq i (mem_erase.mp hi).1)]
  exact ne (by linarith)

theorem sharp_order (hq : 2 ≤ q) : Determines d q ↔ order d ≤ q := by
  constructor
  · intro h
    by_contra! hlt
    have hd : 3 ≤ d := by unfold order at hlt; split at hlt <;> omega
    obtain ⟨μ,ν,_,_,he,hn⟩ := sharp_pair hd
    exact hn (h μ ν (he q hlt) _)
  exact fun le μ ν e => upper d μ ν (lower_profiles hq le e)
end Balance
