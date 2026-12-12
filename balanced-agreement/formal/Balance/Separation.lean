import Balance.Criterion

noncomputable section
namespace Balance
open Finset
variable {d q : ℕ} {μ ν : Law d} {C : Mask d}

def Diff (μ ν : Law d) (C : Mask d) :=
  0 ∉ C ∧ Closed C ∧ (∏ i ∈ C, moment μ i) ≠ ∏ i ∈ C, moment ν i

structure Shortest (μ ν : Law d) (C : Mask d) : Prop where
  diff : Diff μ ν C
  least : ∀ A, Diff μ ν A → C.card ≤ A.card

lemma shortest_of_not_match (hs : ∀ i, moment μ i ^ 2 = moment ν i ^ 2)
    (bad : ¬ Matches q μ ν) : ∃ C, Shortest μ ν C ∧ C.card ≤ q := by
  unfold Matches at bad
  push_neg at bad
  obtain ⟨A,h0,ha,hr,hne⟩ := bad hs
  classical
  let D := univ.filter (Diff μ ν)
  have hD : ∀ B, B ∈ D ↔ Diff μ ν B := by simp [D]
  have hA := (hD A).2 ⟨h0,hr,hne⟩
  obtain ⟨C,hc,hmin⟩ := exists_min_image D card ⟨A,hA⟩
  exact ⟨C,⟨(hD C).1 hc,fun B hb => hmin B ((hD B).2 hb)⟩, (hmin A hA).trans ha⟩

lemma Shortest.small (h : Shortest μ ν C) (A : Mask d) (na : 0 ∉ A) (ha : Closed A)
    (lt : A.card < C.card) : (∏ i ∈ A, moment μ i) = ∏ i ∈ A, moment ν i := by
  by_contra hn
  exact (not_le_of_gt lt) (h.least A ⟨na,ha,hn⟩)

lemma complement_sum (hc : Closed C) {A : Mask d} (ha : A ⊆ C) :
    (∑ i ∈ C \ A, i) = ∑ i ∈ A, i :=
  (zero_iff _ _).mp ((sum_sdiff ha).trans hc.2)

lemma Shortest.circuit (h : Shortest μ ν C) : Circuit C := by
  obtain ⟨hz,hc,hp⟩ := h.diff
  refine ⟨hz,?_,hc,?_⟩
  · by_contra he
    rw [not_nonempty_iff_eq_empty.mp he] at hp
    simp at hp
  intro A ha a
  by_contra! hne
  have hc' := card_sdiff_add_card_eq_card ha
  have ha0 := card_pos.mpr (nonempty_iff_ne_empty.mpr hne.1)
  have hlt := card_lt_card (show A ⊂ C from ⟨ha,fun hb => hne.2 (Subset.antisymm ha hb)⟩)
  have he : Even (C \ A).card := by
    have := Nat.even_iff.mp hc.1
    have := Nat.even_iff.mp a.1
    rw [Nat.even_iff]; omega
  have he1 := h.small A (fun h0 => hz (ha h0)) a hlt
  have he2 := h.small (C \ A) (fun h0 => hz (mem_sdiff.mp h0).1)
    ⟨he, (complement_sum hc ha).trans a.2⟩ (by omega)
  apply hp
  rw [← prod_sdiff ha, ← prod_sdiff (f := moment ν) ha, he1, he2]

lemma odd_mod {n : ℕ} : Odd n ↔ n % 2 = 1 := by rw [Nat.odd_iff]

lemma Shortest.isolated (h : Shortest μ ν C)
    (hs : ∀ i, moment μ i ^ 2 = moment ν i ^ 2)
    (t : Cube d) (ht : moment μ t ≠ 0) (hull : InHull C t) (tn : t ≠ 0) : t ∈ C := by
  by_contra out
  obtain ⟨A,ha,oddA,eq⟩ := hull
  obtain ⟨hz,hc,hp⟩ := h.diff
  have hc' := card_sdiff_add_card_eq_card ha
  have oddB : Odd (C \ A).card := by
    have := Nat.even_iff.mp hc.1
    rw [odd_mod] at oddA ⊢
    omega
  have eqB := (complement_sum hc ha).trans eq
  have aux : ∀ B : Mask d, B ⊆ C → Odd B.card → (∑ i ∈ B, i) = t → 3 ≤ B.card := by
    intro B hb ho he
    rw [odd_mod] at ho
    by_contra hn
    obtain ⟨u,hu⟩ := card_eq_one.mp (show B.card = 1 by omega)
    rw [hu, sum_singleton] at he
    exact out (hb (by simp [hu,he]))
  have ba := aux A ha oddA eq
  have bb := aux _ sdiff_subset oddB eqB
  have add : ∀ B : Mask d, B ⊆ C → Odd B.card → (∑ i ∈ B, i) = t →
      B.card + 1 < C.card →
      moment μ t * (∏ i ∈ B, moment μ i) = moment ν t * ∏ i ∈ B, moment ν i := by
    intro B hb ho he hlt
    have nt : t ∉ B := fun hmem => out (hb hmem)
    rw [← prod_insert nt, ← prod_insert nt]
    apply h.small
    · simp [Ne.symm tn, show (0 : Cube d) ∉ B from fun h0 => hz (hb h0)]
    · constructor
      · rw [card_insert_of_not_mem nt, Nat.even_iff]
        rw [odd_mod] at ho
        omega
      · rw [sum_insert nt, he, twiceC]
    rw [card_insert_of_not_mem nt]; exact hlt
  have h1 := add A ha oddA eq (by omega)
  have h2 := add _ sdiff_subset oddB eqB (by omega)
  apply hp
  apply mul_left_cancel₀ (pow_ne_zero 2 ht)
  calc
    _ = (moment μ t * (∏ i ∈ C \ A, moment μ i)) * (moment μ t * ∏ i ∈ A, moment μ i) := by
      rw [← prod_sdiff (f := moment μ) ha]; ring
    _ = _ := by rw [h2, h1, hs, ← prod_sdiff (f := moment ν) ha]; ring

lemma shortest_witness
    (existsW : ∀ A : Mask d, Circuit A → ∃ f, Witness A f)
    (hs : ∀ i, moment μ i ^ 2 = moment ν i ^ 2) (h : Shortest μ ν C) :
    ∃ f, Balanced f ∧ ∀ k, C.card ≤ k → score k μ f ≠ score k ν f := by
  obtain ⟨f,w⟩ := existsW C h.circuit
  refine ⟨f,w.1,fun k hc => ?_⟩
  have iso : ∀ i, moment μ i ≠ 0 → InHull C i → i ≠ 0 → i ∈ C := by
    intro i hi hh
    exact h.isolated hs _ hi hh
  have hp : (∏ i ∈ C, moment μ i * hat f i) ≠ ∏ i ∈ C, moment ν i * hat f i := by
    rw [prod_mul_distrib, prod_mul_distrib]
    exact fun he => h.diff.2.2 (mul_right_cancel₀ (prod_ne_zero_iff.mpr w.2.1) he)
  rcases lt_or_gt_of_ne hp with lt|lt
  · exact (detect_lt h.circuit hc w hs iso lt).ne
  · have iso' : ∀ i, moment ν i ≠ 0 → InHull C i → i ≠ 0 → i ∈ C := by
      intro i hi
      apply iso
      intro hi'
      have hi2 := hs i
      rw [hi',zero_pow (by decide : 2 ≠ 0)] at hi2
      exact hi (sq_eq_zero_iff.mp hi2.symm)
    exact (detect_lt h.circuit hc w (fun i => (hs i).symm) iso' lt).ne'
lemma same_matches_of_witness
    (existsW : ∀ A : Mask d, Circuit A → ∃ f, Witness A f)
    (hq : 2 ≤ q) (e : Same q μ ν) : Matches q μ ν := by
  have hs := same_sq hq e
  by_contra hn
  obtain ⟨C,h,hc⟩ := shortest_of_not_match hs hn
  obtain ⟨f,hf,ne⟩ := shortest_witness existsW hs h
  exact ne q hc (e f hf)
end Balance
