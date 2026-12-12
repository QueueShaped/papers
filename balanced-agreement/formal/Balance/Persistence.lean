import Balance.Criterion

/-! A second-order recurrence for the difference between the challenger
and the first coordinate, after removing a common positive factor. -/
noncomputable section
namespace Balance.Switch

def hi (c : ℝ) := (c + 3/8) / 2
def lo (c : ℝ) := (c - 1/8) / 2
def challenger (n : ℕ) (c : ℝ) := (agree n (hi c) + 3*agree n (lo c))/4
def gap (n : ℕ) (c : ℝ) := kernel n 0 (hi c) + 3*kernel n 0 (lo c) - 4*kernel n 0 c
def forcing (n : ℕ) (c : ℝ) :=
  ((hi c)^2 - c^2) * kernel n 0 (hi c) - 3*(c^2 - (lo c)^2) * kernel n 0 (lo c)

lemma gap_factor (n : ℕ) (c : ℝ) :
    gap n c = (challenger n c - agree n c) * (2 * 2^n) := by
  simp only [gap,challenger,agree,kernel,div_pow]; field_simp; ring

lemma recK (n : ℕ) (u : ℝ) :
    kernel (n+2) 0 u = 2*kernel (n+1) 0 u - (1-u^2)*kernel n 0 u := by
  rw [(kernel_pair (n+1) u).1,(kernel_pair n u).2,(kernel_pair n u).1]; ring

lemma recGap (n : ℕ) (c : ℝ) :
    gap (n+2) c = 2*gap (n+1) c - (1-c^2)*gap n c + forcing n c := by
  simp only [gap,forcing,recK]; ring

lemma positiveK (n : ℕ) (u : ℝ) : 0 < kernel n 0 u :=
  (kernel_order n (show u^2 < (u^2+1)^2 by nlinarith [sq_nonneg (u^2)])).1

lemma ratio (n : ℕ) {x y : ℝ} (h : x^2 < y^2) (hx : x^2 ≤ 1) :
    kernel (n+1) 0 x * kernel n 0 y ≤ kernel (n+1) 0 y * kernel n 0 x := by
  induction n with
  | zero => simp [kernel]
  | succ n ih =>
    rw [recK,recK]
    have pos := mul_pos (positiveK n y) (positiveK (n+1) x)
    nlinarith only [mul_nonneg (sub_nonneg.mpr hx) (sub_nonneg.mpr ih),
      mul_pos (sub_pos.mpr h) pos]

variable {c : ℝ}

lemma forcing_next (hc : 1/8 ≤ c) (hu : c < 3/8) (n : ℕ) (h : 0 < forcing n c) :
    0 < forcing (n+1) c := by
  have a : (lo c)^2 < (hi c)^2 := by unfold lo hi; nlinarith
  have b : (lo c)^2 ≤ 1 := by unfold lo; nlinarith
  have d : 0 < (hi c)^2 - c^2 := by unfold hi; nlinarith
  apply pos_of_mul_pos_left _ (positiveK n (lo c)).le
  unfold forcing at *
  nlinarith only [mul_pos h (positiveK (n+1) (lo c)),
    mul_le_mul_of_nonneg_left (ratio n a b) d.le]

lemma initial (hc : 1/8 < c) : gap 2 c < 0 ∧ gap 3 c < gap 2 c := by
  unfold gap kernel hi lo
  constructor <;> nlinarith

/-- Until the forcing term becomes positive the gap decreases below zero.
Once it is positive, a nonnegative gap that is increasing stays increasing. -/
lemma invariant (hc : 1/8 < c) (hu : c < 3/8) (n : ℕ) (hn : 2 ≤ n) :
    (gap n c < 0 ∧ gap (n+1) c < gap n c) ∨
    (0 < forcing n c ∧ (gap n c < 0 ∨ gap n c < gap (n+1) c)) := by
  induction n, hn using Nat.le_induction with
  | base => exact Or.inl (initial hc)
  | succ n _ ih =>
    rw [recGap]
    have h1 : 0 < 1-c^2 := by nlinarith
    rcases ih with ⟨neg,lt⟩|⟨pos,alt⟩
    · rcases lt_or_ge 0 (forcing n c) with hp|hp
      · exact Or.inr ⟨forcing_next hc.le hu n hp, Or.inl (lt.trans neg)⟩
      left
      exact ⟨lt.trans neg,by nlinarith only [lt,hp,mul_neg_of_pos_of_neg (show 0 < c^2 by nlinarith) neg]⟩
    right
    refine ⟨forcing_next hc.le hu n pos, or_iff_not_imp_left.mpr ?_⟩
    intro hn
    rcases alt with a|a
    · linarith [mul_neg_of_pos_of_neg h1 a]
    nlinarith only [pos, a, mul_lt_mul_of_pos_left a h1,
      mul_nonneg (sq_nonneg c) (le_of_not_gt hn)]

lemma persist (hc : 1/8 < c) (hu : c < 3/8) {n : ℕ} (hn : 2 ≤ n) (h : 0 ≤ gap n c) :
    0 < gap (n+1) c := by
  rcases invariant hc hu n hn with ⟨a,_⟩|⟨_,a|a⟩ <;> linarith

lemma at_left (n : ℕ) (hn : 4 ≤ n) : 0 < gap n (1/8) := by
  suffices hh : 0 < gap n (1/8) ∧ gap n (1/8) < gap (n+1) (1/8) ∧
      0 < forcing n (1/8) from hh.1
  induction n, hn using Nat.le_induction with
  | base => norm_num [gap,forcing,kernel,hi,lo]
  | succ n _ ih =>
    obtain ⟨hp,lt,hf⟩ := ih
    refine ⟨hp.trans lt,?_,forcing_next le_rfl (by norm_num) n hf⟩
    rw [recGap]; linarith

lemma at_right (n : ℕ) (hn : 2 ≤ n) : gap n (3/8) < 0 := by
  have lt := (kernel_order n (show (lo (3/8))^2 < (3/8:ℝ)^2 by norm_num [lo])).2.2.2.2.2 hn
  unfold gap
  rw [show hi (3/8) = 3/8 from by norm_num [hi]]
  linarith
end Balance.Switch
