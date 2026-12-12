import Balance.Crossing
import Balance.Rules
import Balance.Triple

noncomputable section
namespace Balance.Switch

def Winner (q : ℕ) (μ : Law 3) (f : X → ℝ) :=
  Balanced f ∧ ∀ g, Balanced g → score q μ g ≤ score q μ f

/-- Both signed first-coordinate rules attain the specified maximum,
and every maximizing rule is one of the two. -/
def OnlyReads (q : ℕ) (μ : Law 3) (v : ℝ) :=
  (∀ f, Winner q μ f ↔ SignedRead f) ∧ (∀ f, SignedRead f → score q μ f = v)

lemma exactly_reads {q : ℕ} {μ : Law 3} {v : ℝ}
    (tie : ∀ f, SignedRead f → score q μ f = v)
    (loss : ∀ f, Balanced f → ¬ SignedRead f → score q μ f < v) : OnlyReads q μ v := by
  refine ⟨fun f => ⟨?_,?_⟩,tie⟩
  · intro win
    by_contra hn
    have le := win.2 readBit balanced_read
    rw [tie _ (Or.inl rfl)] at le
    exact (not_le_of_gt (loss f win.1 hn)) le
  intro hf
  refine ⟨balanced_signed hf,fun g hg => ?_⟩
  rw [tie _ hf]
  by_cases e : SignedRead g
  · exact (tie g e).le
  exact (loss g hg e).le

lemma plus_best (t : Params) {q : ℕ} (hq : 2 ≤ q) : OnlyReads q (plus t) (agree q t.c) :=
  exactly_reads (fun _ h => (signed_scores t q h).1) (fun _ b n => (other_scores hq t b n).1)

lemma minus_before (t : Params) {q : ℕ} (hq : 2 ≤ q) (hl : challenger q t.c < agree q t.c) :
    OnlyReads q (minus t) (agree q t.c) := by
  apply exactly_reads (fun _ h => (signed_scores t q h).2)
  intro f b n
  rcases (other_scores hq t b n).2 with a|a
  · exact a
  exact a.trans_lt hl

lemma minus_after (t : Params) {q : ℕ} (hq : 2 ≤ q) (hw : agree q t.c < challenger q t.c) :
    Winner q (minus t) majority ∧ ∀ f, Winner q (plus t) f → ¬ Winner q (minus t) f := by
  constructor
  · refine ⟨balanced_majority,fun g hg => ?_⟩
    rw [majority_score]
    by_cases h : SignedRead g
    · exact ((signed_scores t q h).2.trans_lt hw).le
    rcases (other_scores hq t hg h).2 with a|a
    · exact (a.trans hw).le
    exact a.le
  intro f a b
  have he := ((plus_best t hq).1 f).mp a
  have le := b.2 majority balanced_majority
  rw [majority_score,(signed_scores t q he).2] at le
  exact (not_le_of_gt hw) le

private lemma reflect_three (c s i j k l : ℝ) :
    let p := i-j-k+l
    four 3 c s (2*i) (2*j) (2*k) (2*l) =
      four 3 c s (2*i-p) (2*j+p) (2*k+p) (2*l-p) := by
  intro p
  unfold four sample agree
  dsimp only [p]
  ring

lemma same_three (t : Params) : Same 3 (plus t) (minus t) := by
  intro f hf
  rw [(both_scores 3 t hf).1,(both_scores 3 t hf).2]
  exact reflect_three _ _ _ _ _ _

/-- Theorem 6, including a common value below K and a concrete maximizing
rule on each side afterwards. The full profiles already separate at four. -/
theorem prescribed_switch (K : ℕ) (hk : 4 ≤ K) :
    ∃ μ ν : Law 3, Positive μ ∧ Positive ν ∧
      (∀ i j k, triple μ i j k = triple ν i j k) ∧
      Same 3 μ ν ∧ ¬ Same 4 μ ν ∧ readBit ≠ -readBit ∧
      (∀ q, 2 ≤ q → q < K → ∃ v, OnlyReads q μ v ∧ OnlyReads q ν v) ∧
      (∀ q, K ≤ q → Winner q μ readBit ∧ Winner q ν majority ∧
        ∀ f, Winner q μ f → ¬ Winner q ν f) := by
  obtain ⟨c,hc,hu,low,high⟩ := crossing K hk
  let t : Params := ⟨c,hc,hu⟩
  have win (q : ℕ) (h : K ≤ q) : Winner q (plus t) readBit ∧ Winner q (minus t) majority ∧
      ∀ f, Winner q (plus t) f → ¬ Winner q (minus t) f :=
    ⟨((plus_best t (q := q) (by omega)).1 _).mpr (Or.inl rfl),
      minus_after t (by omega) (high q h)⟩
  refine ⟨plus t,minus t,weight_pos t 1 (Or.inl rfl),weight_pos t (-1) (Or.inr rfl),
    same_triples t,same_three t,?_,read_distinct,?_,win⟩
  · intro eq
    have he := upper 3 _ _ eq K
    obtain ⟨a,_,disjoint⟩ := win K le_rfl
    apply disjoint _ a
    refine ⟨a.1,fun g hg => ?_⟩
    rw [← he g hg,← he readBit a.1]
    exact a.2 g hg
  exact fun q hq h => ⟨_,plus_best t hq,minus_before t hq (low q hq h)⟩
end Balance.Switch
