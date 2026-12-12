import Balance.Witness

noncomputable section
namespace Balance
open Finset
variable {d : ℕ} {C U : Mask d}

set_option maxHeartbeats 1400000 in
lemma split_witness (h : Circuit C) (b : Block C U) : ∃ f, Witness C f := by
  let V := C \ U
  have vn (i : Cube d) (hi : i ∈ V) : i ∉ U := (mem_sdiff.mp hi).2
  have vs : V ⊆ C := sdiff_subset
  have cards : V.card + U.card = C.card := card_sdiff_add_card_eq_card b.sub
  have oddV : Odd V.card := by
    have := odd_mod.mp b.odd
    have := Nat.even_iff.mp h.closed.1
    rw [odd_mod]; omega
  have cu := odd_size (fun hz => h.nz (b.sub hz)) b.odd b.zero
  have cv := odd_size (fun hz => h.nz (vs hz)) oddV ((complement_sum h.closed b.sub).trans b.zero)
  obtain ⟨s,hs,u,hu,su⟩ := one_lt_card.mp (show 1 < U.card by omega)
  obtain ⟨t,ht,v,hv,tv⟩ := one_lt_card.mp (show 1 < V.card by omega)
  have hsC := b.sub hs
  have hns : s ≠ 0 := fun e => h.nz (e ▸ hsC)
  have snv : s ∉ V := fun hi => vn s hi hs
  let a : Cube d → ℝ := fun _ => 1
  let p := flipOn (U.erase s)
  let r := flipOn {s,u} * flipOn {t,v}
  let l := r * flipOn (V.erase t)
  have ha : Pattern C U a := ⟨fun _ => Or.inl rfl,by simp [a],by simp [a]⟩
  have hp : Pattern C U p :=
    flip_pattern _ (Subset.trans (erase_subset _ _) b.sub)
      (by rw [Nat.even_iff]; have := card_erase_add_one hs; have := odd_mod.mp b.odd; omega)
      (Or.inl (erase_subset _ _))
  have hr : Pattern C U r := by
    have h1 : ({s,u} : Mask d) ⊆ U := insert_subset hs (singleton_subset_iff.mpr hu)
    have h2 : ({t,v} : Mask d) ⊆ V := insert_subset ht (singleton_subset_iff.mpr hv)
    exact (flip_pattern _ (Subset.trans h1 b.sub) (by simp [su]) (Or.inl h1)).mul
      (flip_pattern _ (Subset.trans h2 vs) (by simp [tv]) (Or.inr fun i hi => vn i (h2 hi)))
  have hl : Pattern C U l :=
    hr.mul (flip_pattern _ (Subset.trans (erase_subset _ _) vs)
      (by rw [Nat.even_iff]; have := card_erase_add_one ht; have := odd_mod.mp oddV; omega)
      (Or.inr fun i hi => vn i (mem_of_mem_erase hi)))
  have hps : p s = 1 := by simp [p,flipOn]
  have hrs : r s = -1 := by
    have st : s ≠ t := fun e => snv (e.symm ▸ ht)
    have sv : s ≠ v := fun e => snv (e.symm ▸ hv)
    simp [r,flipOn,st,sv]
  have hls : l s = -1 := by simp [l,hrs,flipOn,snv]
  let f := fun x => χ s x - 2 * ((pulse C a x + pulse C p x) - (pulse C r x + pulse C l x))
  have formula (i : Cube d) :
      hat f i = (if s=i then 1 else 0) - 2 * ((hat (pulse C a) i + hat (pulse C p) i) -
        (hat (pulse C r) i + hat (pulse C l) i)) := by
    simp only [f, hat_sub, hat_smul, hat_add, hat_char]
  refine ⟨f,⟨?_,?_⟩,?_,?_⟩
  · intro x
    have neq : a u ≠ p u := by simp [a,p,flipOn,Ne.symm su,hu]; norm_num
    have neq' : r v ≠ l v := by
      have hh := hr.signs.ne v
      simp only [l, Pi.mul_apply, flipOn, mem_erase.mpr ⟨Ne.symm tv,hv⟩, if_true]
      intro he; exact hh (by linarith)
    dsimp only [f]
    rcases b.pair h ha hp hsC (a := 1) rfl hps (b.sub hu) neq x with he|⟨he,hx⟩ <;>
      rcases b.pair h hr hl hsC hrs hls (vs hv) neq' x with hg|⟨hg,hy⟩
    · simpa [he,hg] using χ_signs s x
    · left; rw [he,hg,hy]; norm_num
    · right; rw [he,hg,hx]; norm_num
    · linarith
  · rw [← hat_zero, formula, if_neg hns, b.mass h ha, b.mass h hp, b.mass h hr, b.mass h hl]
    ring
  · intro i hi
    rw [formula, pulse_hat h ha.signs ha.full hi, pulse_hat h hp.signs hp.full hi,
      pulse_hat h hr.signs hr.full hi, pulse_hat h hl.signs hl.full hi]
    obtain ⟨hd,hb⟩ := density_bound 6 (show 6 ≤ C.card by omega)
    norm_num at hb
    have ho : i ∈ U ∨ i ∈ V := or_iff_not_imp_left.mpr fun hn => mem_sdiff.mpr ⟨hi,hn⟩
    by_cases si : s = i
    · subst i; rw [hps,hrs,hls,if_pos rfl]; change (1:ℝ) - 2*((1*_+_) - _) ≠ 0; linarith
    rw [if_neg si]
    have hai : a i = 1 := rfl
    rw [hai]
    rcases ho with hU|hV
    · have hpi : p i = -1 := if_pos (mem_erase.mpr ⟨Ne.symm si,hU⟩)
      have hli : l i = r i := by
        have hni : i ∉ V := fun hi => vn i hi hU
        simp [l,flipOn,hni]
      rw [hpi,hli]
      rcases hr.signs i with e|e <;> rw [e] <;> linarith
    have hpi : p i = 1 := if_neg fun he => vn i hV (mem_of_mem_erase he)
    rw [hpi]
    by_cases ti : t = i
    · subst i
      have hrt : r t = -1 := by
        have tn := vn t ht
        have ts : t ≠ s := fun e => tn (e.symm ▸ hs)
        have tu : t ≠ u := fun e => tn (e.symm ▸ hu)
        simp [r,flipOn,ts,tu]
      have hlt : l t = -1 := by simp [l,flipOn,hrt]
      rw [hrt,hlt]; linarith
    have hli : l i = - r i := by simp [l, flipOn, Ne.symm ti, hV]
    rw [hli]; ring_nf; linarith
  · intro i hi
    apply Classical.byContradiction; intro hn
    have hn' : s ≠ i := fun e => hn (e ▸ hull_self hsC)
    apply hi
    rw [formula, if_neg hn', pulse_off C a i hn, pulse_off C p i hn, pulse_off C r i hn,
      pulse_off C l i hn]
    ring

theorem balanced_witness (C : Mask d) (h : Circuit C) : ∃ f, Witness C f := by
  by_cases hn : InHull C 0
  · obtain ⟨U,hu,ho,hz⟩ := hn
    exact split_witness h ⟨hu,ho,hz⟩
  exact unsplit h hn

/-- Theorem 1. Matching magnitudes plus all short even zero-sum products. -/
theorem profile_iff {q : ℕ} (hq : 2 ≤ q) (μ ν : Law d) :
    Same q μ ν ↔ Matches q μ ν :=
  ⟨same_matches_of_witness balanced_witness hq, matches_same⟩

/-- The profile at one order determines each lower order. -/
theorem lower_profiles {q k : ℕ} {μ ν : Law d} (hq : 2 ≤ q) (hk : k ≤ q)
    (e : Same q μ ν) : Same k μ ν := by
  obtain ⟨hs,hp⟩ := (profile_iff hq μ ν).mp e
  exact matches_same ⟨hs, fun A hz ha hc => hp A hz (ha.trans hk) hc⟩

end Balance
