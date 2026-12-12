import Balance.Profile

noncomputable section
namespace Balance
variable {d q : ℕ} {μ ν : Law d}

/-- Corollary 3. The order and a single permanent witness are obtained
together, also when the first violation is a magnitude. -/
theorem first_difference (hq : 2 ≤ q) (ne : ¬ Same q μ ν) :
    ∃ r, 2 ≤ r ∧ r ≤ q ∧ (r = 2 ∨ ∃ C, Shortest μ ν C ∧ C.card = r) ∧
      (∀ k, 2 ≤ k → k < r → Same k μ ν) ∧
      ∃ f, Balanced f ∧ ∀ k, r ≤ k → score k μ f ≠ score k ν f := by
  by_cases hs : ∀ i, moment μ i ^ 2 = moment ν i ^ 2
  · obtain ⟨C,h,hc⟩ := shortest_of_not_match hs (mt matches_same ne)
    have := h.circuit.four
    refine ⟨C.card,by omega,hc,Or.inr ⟨C,h,rfl⟩,?_,shortest_witness balanced_witness hs h⟩
    exact fun k _ hk => matches_same ⟨hs, fun A h0 le cl => h.small A h0 cl (le.trans_lt hk)⟩
  push_neg at hs
  obtain ⟨s,hs⟩ := hs
  have hn : s ≠ 0 := by intro e; simp [e] at hs
  refine ⟨2,le_rfl,hq,Or.inl rfl,fun _ _ _ => by omega,χ s,⟨χ_signs s, by simp [hn]⟩,?_⟩
  intro k hk
  rw [parity_score,parity_score]
  rcases lt_or_gt_of_ne hs with h|h
  · exact (agree_strict hk h).ne
  exact (agree_strict hk h).ne'
end Balance
