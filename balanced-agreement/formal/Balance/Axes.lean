import Balance.Bound

/-! A maximal affine circuit. Translate it off zero only at the end. -/
noncomputable section
namespace Balance
open Finset
variable {d : ℕ}

lemma unit_inj : Function.Injective (unitVec (d := d)) := by
  intro i j h
  by_contra hn
  have := congrFun h j
  simp [unitVec,hn] at this

lemma axis_coord {A : Mask d} (ha : A ⊆ insert 0 (univ.image unitVec)) (i : Fin d)
    (hi : unitVec i ∈ A) : (∑ x ∈ A, x) i = 1 := by
  change Pi.evalAddMonoidHom (fun _ : Fin d => Bit) i (∑ x ∈ A, x) = _
  rw [map_sum, sum_eq_single_of_mem _ hi]
  · simp [unitVec]
  intro b hb he
  rcases mem_insert.mp (ha hb) with rfl|hx
  · rfl
  obtain ⟨j,_,rfl⟩ := mem_image.mp hx
  have n : j ≠ i := fun e => he (congrArg unitVec e)
  change unitVec j i = 0
  simp [unitVec,n]

lemma axes_free {A : Mask d} (ha : A ⊆ insert 0 (univ.image unitVec))
    (h : Closed A) : A = ∅ := by
  have sub : A ⊆ {0} := by
    intro x hx
    rcases mem_insert.mp (ha hx) with rfl|hu
    · simp
    obtain ⟨i,_,rfl⟩ := mem_image.mp hu
    have := axis_coord ha i hx
    simp [h.2] at this
  have := card_le_card sub
  rw [card_singleton] at this
  have := Nat.even_iff.mp h.1
  apply card_eq_zero.mp; omega

lemma shift_closed (A : Mask d) (t : Cube d) :
    Closed (A.image (· + t)) ↔ Closed A := by
  have inj := (Equiv.addRight t).injective
  change Function.Injective (· + t) at inj
  unfold Closed
  rw [card_image_of_injective _ inj,sum_image inj.injOn,sum_add_distrib, sum_const]
  apply and_congr_right
  rintro ⟨k,hk⟩
  rw [hk,add_smul,← smul_add,twiceC,smul_zero,add_zero]

lemma cube_room (d : ℕ) (hd : 3 ≤ d) : d+2 < 2^d := by
  induction d, hd using Nat.le_induction with
  | base => decide
  | succ n _ ih => rw [pow_succ]; omega

theorem maximal_circuit (hd : 3 ≤ d) : ∃ C : Mask d, Circuit C ∧ C.card = order d := by
  have ho : order d = 2*((d+2)/2) := if_neg (by omega)
  obtain ⟨B,hb,hcard⟩ := exists_subset_card_eq
    (show order d - 2 ≤ #(univ.image (unitVec (d := d))) by
      rw [card_image_of_injective _ unit_inj,card_univ,Fintype.card_fin]; omega)
  have nz : 0 ∉ B := by
    intro hz
    obtain ⟨i,_,hi⟩ := mem_image.mp (hb hz)
    have := congrFun hi i
    simp [unitVec] at this
  let T := insert 0 B
  have ht : T ⊆ insert 0 (univ.image unitVec) := insert_subset_insert _ hb
  have tc : T.card = order d - 1 := by unfold T; rw [card_insert_of_not_mem nz]; omega
  let s := ∑ x ∈ T, x
  have ns : s ∉ T := by
    intro hs
    have h1 := card_erase_of_mem hs
    have h2 := add_sum_erase T (fun x => x) hs
    change s + _ = s at h2
    have h3 := axes_free ((erase_subset s T).trans ht)
      ⟨Nat.even_iff.mpr (by omega), add_left_cancel (h2.trans (add_zero s).symm)⟩
    rw [h3,card_empty] at h1; omega
  let D := insert s T
  have dc : D.card = order d := by unfold D; rw [card_insert_of_not_mem ns]; omega
  have cl : Closed D := by
    refine ⟨Nat.even_iff.mpr (by omega),?_⟩
    unfold D; rw [sum_insert ns]; exact twiceC s
  have minimal (A : Mask d) (ha : A ⊆ D) (hc : Closed A) : A = ∅ ∨ A = D := by
    have aux (E : Mask d) (he : E ⊆ D) (no : s ∉ E) (ce : Closed E) : E = ∅ :=
      axes_free (fun x hx => ht ((mem_insert.mp (he hx)).resolve_left
        (fun e => no (e ▸ hx)))) ce
    by_cases h : s ∈ A
    · right
      have := card_sdiff_add_card_eq_card ha
      have := Nat.even_iff.mp hc.1
      have he := aux (D \ A) sdiff_subset (by simp [h])
        ⟨Nat.even_iff.mpr (by omega), (complement_sum cl ha).trans hc.2⟩
      exact Subset.antisymm ha (sdiff_eq_empty_iff_subset.mp he)
    exact Or.inl (aux A ha h hc)
  have small : D ⊂ univ := by
    apply ssubset_iff_of_subset (subset_univ _) |>.mpr
    by_contra! h
    have le := card_le_card (show univ ⊆ D from fun x hx => h x hx)
    rw [card_univ,card_cube] at le
    have := cube_room d hd; omega
  obtain ⟨t,_,out⟩ := exists_of_ssubset small
  have inj : Function.Injective (· + t) := (Equiv.addRight t).injective
  have card : #(D.image (· + t)) = order d := (card_image_of_injective _ inj).trans dc
  refine ⟨_,⟨?_, card_pos.mp (by rw [card]; omega), (shift_closed D t).mpr cl, ?_⟩,card⟩
  · intro hn
    obtain ⟨x,hx,he⟩ := mem_image.mp hn
    exact out ((zero_iff x t).mp he ▸ hx)
  intro A ha hc
  obtain ⟨E,he,rfl⟩ := subset_image_iff.mp ha
  rcases minimal E he ((shift_closed E t).mp hc) with rfl|rfl <;> simp
end Balance
