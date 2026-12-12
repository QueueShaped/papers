import Balance.Discrete
import Balance.Scores
import Balance.Persistence

noncomputable section
namespace Balance.Switch

def readBit (x : X) := sign (x 0)
def majority (x : X) :=
  (sign (x 0) + sign (x 1) + sign (x 2) - sign (x 0)*sign (x 1)*sign (x 2))/2
def SignedRead (f : X → ℝ) := f = readBit ∨ f = -readBit

lemma read_distinct : readBit ≠ -readBit := by
  intro h
  have := congrFun h p0
  norm_num [readBit,p0] at this

lemma balanced_read : Balanced readBit := by
  constructor
  · rw [forall_eight]
    norm_num [readBit,p0,p1,p2,p3,p4,p5,p6,p7]
  rw [avg,eight]
  norm_num [readBit,p0,p1,p2,p3,p4,p5,p6,p7]

lemma balanced_majority : Balanced majority := by
  constructor
  · rw [forall_eight]
    norm_num [majority,p0,p1,p2,p3,p4,p5,p6,p7]
  rw [avg,eight]
  norm_num [majority,p0,p1,p2,p3,p4,p5,p6,p7]

lemma balanced_signed {f : X → ℝ} (h : SignedRead f) : Balanced f := by
  rcases h with rfl|rfl
  · exact balanced_read
  constructor
  · intro x
    rcases balanced_read.1 x with a|a <;> simp [a]
  have := balanced_read.2
  simpa [avg, Finset.sum_neg_distrib] using this

lemma score_neg (μ : Law 3) (q : ℕ) (f : X → ℝ) :
    score q μ (-f) = score q μ f := by
  simp [score,bias,Finset.sum_neg_distrib]

lemma signed_scores (t : Params) (q : ℕ) {f : X → ℝ} (h : SignedRead f) :
    score q (plus t) f = agree q t.c ∧ score q (minus t) f = agree q t.c := by
  have aux := both_scores q t balanced_read
  norm_num [readBit,p0,p1,p2,p3,p4,p5,p6,p7] at aux
  have hs : sample t.c 8 4 = t.c := by unfold sample; ring
  simp only [four,hs] at aux
  have exactRead : score q (plus t) readBit = agree q t.c ∧
      score q (minus t) readBit = agree q t.c := by constructor <;> linarith
  rcases h with rfl|rfl
  · exact exactRead
  rwa [score_neg,score_neg]

lemma majority_score (t : Params) (q : ℕ) : score q (minus t) majority = challenger q t.c := by
  have h := (both_scores q t balanced_majority).2
  norm_num [majority,p0,p1,p2,p3,p4,p5,p6,p7] at h
  rw [h,four,show sample t.c 4 8 = hi t.c by unfold sample hi; ring,
    show sample t.c 4 0 = lo t.c by unfold sample lo; ring]
  unfold challenger; ring

lemma small_diff {x y : ℝ} (hx : IsSign x) (hy : IsSign y) : Small (2*(x-y)) := by
  rcases hx with rfl|rfl <;> rcases hy with rfl|rfl <;> norm_num [Small]

lemma small_score {q : ℕ} (hq : 2 ≤ q) (t : Params) {s r : ℝ} (hs : Small s) (hr : Small r) :
    agree q (sample t.c s r) < agree q t.c := by
  have a : 0 < t.c-1/8 := sub_pos.mpr t.lower
  have l : -t.c < sample t.c s r := by
    unfold sample; linarith [hr.1,mul_le_mul_of_nonneg_left hs.1 a.le]
  have u : sample t.c s r < t.c := by
    unfold sample; linarith [hr.2,mul_le_mul_of_nonneg_left hs.2 a.le]
  apply agree_strict hq
  nlinarith [mul_pos (sub_pos.mpr u) (sub_pos.mpr l)]

lemma four_small {q : ℕ} (hq : 2 ≤ q) (t : Params) {s a b u v : ℝ}
    (hs : Small s) (ha : Small a) (hb : Small b) (hu : Small u) (hv : Small v) :
    four q t.c s a b u v < agree q t.c := by
  unfold four
  linarith [small_score hq t hs ha,small_score hq t hs hb,small_score hq t hs hu,
    small_score hq t hs hv]

lemma spike_score (q : ℕ) (t : Params) {s a b u v : ℝ} (h : Spike s a b u v) :
    four q t.c s a b u v = challenger q t.c := by
  have hl : agree q (sample t.c s 0) = agree q (lo t.c) := by
    rcases h.1 with h|h
    · rw [show sample t.c s 0 = lo t.c by rw [h]; unfold sample lo; ring]
    rw [show sample t.c s 0 = -lo t.c by rw [h]; unfold sample lo; ring,agree_neg]
  have hh : agree q (sample t.c s (2*s)) = agree q (hi t.c) := by
    rcases h.1 with h|h
    · rw [show sample t.c s (2*s) = hi t.c by rw [h]; unfold sample hi; ring]
    rw [show sample t.c s (2*s) = -hi t.c by rw [h]; unfold sample hi; ring,agree_neg]
  rcases h.2 with ⟨rfl,rfl,rfl,rfl⟩|⟨rfl,rfl,rfl,rfl⟩|⟨rfl,rfl,rfl,rfl⟩|⟨rfl,rfl,rfl,rfl⟩ <;>
    simp only [four,hh,hl,challenger] <;> ring

lemma other_scores {q : ℕ} (hq : 2 ≤ q) (t : Params) {f : X → ℝ} (hf : Balanced f)
    (hn : ¬ SignedRead f) :
    score q (plus t) f < agree q t.c ∧
    (score q (minus t) f < agree q t.c ∨ score q (minus t) f = challenger q t.c) := by
  have cl := classify (hf.1 _) (hf.1 _) (hf.1 _) (hf.1 _) (hf.1 _) (hf.1 _) (hf.1 _) (hf.1 _)
    (balanced_sum hf)
  rcases cl with h|h|⟨hs,h⟩
  · exfalso; apply hn; left; apply funext
    rw [forall_eight]
    simpa [readBit,p0,p1,p2,p3,p4,p5,p6,p7] using h
  · exfalso; apply hn; right; apply funext
    rw [forall_eight]
    simpa [readBit,p0,p1,p2,p3,p4,p5,p6,p7] using h
  rw [(both_scores q t hf).1,(both_scores q t hf).2]
  constructor
  · exact four_small hq t hs (small_diff (hf.1 _) (hf.1 _)) (small_diff (hf.1 _) (hf.1 _))
      (small_diff (hf.1 _) (hf.1 _)) (small_diff (hf.1 _) (hf.1 _))
  rcases h with ⟨a,b,c,d⟩|h
  · exact Or.inl (four_small hq t hs a b c d)
  exact Or.inr (spike_score q t h)
end Balance.Switch
