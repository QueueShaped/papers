import Balance.Persistence
import Mathlib.Topology.Order.IntermediateValue
import Mathlib.Topology.Instances.Real.Lemmas
import Mathlib.Topology.Algebra.Ring.Real
import Mathlib.Tactic.FunProp

noncomputable section
namespace Balance.Switch

lemma later {c : ℝ} (hc : 1/8 < c) (hu : c < 3/8) {n : ℕ} (hn : 2 ≤ n)
    (h : 0 ≤ gap n c) {m : ℕ} (lt : n < m) : 0 < gap m c := by
  induction m, lt using Nat.le_induction with
  | base => exact persist hc hu hn h
  | succ m _ ih => exact persist hc hu (by omega) ih.le

/-- At a zero of the sum of two consecutive gaps, persistence forces
strict opposite signs. No root isolation or numerical tolerance is needed. -/
theorem crossing (K : ℕ) (hk : 4 ≤ K) :
    ∃ c : ℚ, 1/8 < (c:ℝ) ∧ (c:ℝ) < 3/8 ∧
      (∀ n, 2 ≤ n → n < K → challenger n c < agree n c) ∧
      (∀ n, K ≤ n → agree n c < challenger n c) := by
  let F := fun c => gap (K-1) c + gap K c
  have hc : Continuous F := by unfold F gap kernel hi lo; fun_prop
  have hl : 0 < F (1/8) := by
    have := at_left K hk
    unfold F
    by_cases h : K = 4
    · subst K; norm_num [gap,kernel,hi,lo]
    exact add_pos (at_left _ (by omega)) this
  have hr : F (3/8) < 0 := add_neg (at_right _ (by omega)) (at_right _ (by omega))
  obtain ⟨c,⟨lc,uc⟩,he⟩ := intermediate_value_Icc' (a := 1/8) (b := 3/8)
    (by norm_num) hc.continuousOn (show (0:ℝ) ∈ Set.Icc (F (3/8)) (F (1/8)) from ⟨hr.le,hl.le⟩)
  have l := lc.lt_of_ne (by rintro rfl; exact hl.ne' he)
  have u := uc.lt_of_ne (by rintro rfl; exact hr.ne he)
  unfold F at he
  have hn : gap (K-1) c < 0 := by
    by_contra! h
    linarith [later l u (by omega) h (show K-1 < K by omega)]
  have hp : 0 < gap K c := by linarith
  -- The two strict inequalities survive on an open interval.
  have cont (n : ℕ) : Continuous (gap n) := by unfold gap kernel hi lo; fun_prop
  have op : IsOpen (Set.Ioo (1/8:ℝ) (3/8) ∩
      {x | gap (K-1) x < 0} ∩ {x | 0 < gap K x}) :=
    (isOpen_Ioo.inter (isOpen_lt (cont _) continuous_const)).inter
      (isOpen_lt continuous_const (cont _))
  obtain ⟨a,b,ab,sub⟩ := op.exists_Ioo_subset ⟨c,⟨⟨l,u⟩,hn⟩,hp⟩
  obtain ⟨r,ar,rb⟩ := exists_rat_btwn ab
  obtain ⟨⟨⟨ll,uu⟩,neg⟩,pos⟩ := sub (show (r:ℝ) ∈ Set.Ioo a b from ⟨ar,rb⟩)
  clear F hc he hl hr lc uc hn hp l u c
  let c : ℝ := r
  have l : 1/8 < c := ll
  have u : c < 3/8 := uu
  have hn : gap (K-1) c < 0 := neg
  have hp : 0 < gap K c := pos
  refine ⟨r,l,u,?_,?_⟩
  · intro n h2 lt
    have neg : gap n c < 0 := by
      by_contra! h
      rcases lt_or_eq_of_le (show n ≤ K-1 by omega) with a|rfl
      · exact (not_lt_of_ge hn.le) (later l u h2 h a)
      exact (not_le_of_gt hn) h
    apply lt_of_not_ge
    intro ge
    rw [gap_factor] at neg
    exact (not_le_of_gt neg) (mul_nonneg (sub_nonneg.mpr ge) (by positivity))
  intro n h
  have pos : 0 < gap n c := by
    rcases h.eq_or_lt with rfl|a
    · exact hp
    exact later l u (by omega) hp.le a
  rw [gap_factor] at pos
  exact sub_pos.mp (pos_of_mul_pos_left pos (by positivity))
end Balance.Switch
