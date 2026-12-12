import Balance.Expansion

noncomputable section
namespace Balance
open Finset
variable {d : ℕ}

lemma kernel_pair (q : ℕ) (u : ℝ) :
    kernel (q+1) 0 u = kernel q 0 u + u * kernel q 1 u ∧
    u * kernel (q+1) 1 u = u * kernel q 1 u + u^2 * kernel q 0 u := by
  constructor <;> simp only [kernel, pow_succ] <;> ring

lemma kernel_order (q : ℕ) {x y : ℝ} (h : x^2 < y^2) :
    0 < kernel q 0 x ∧ kernel q 0 x ≤ kernel q 0 y ∧
    0 ≤ x * kernel q 1 x ∧ x * kernel q 1 x ≤ y * kernel q 1 y ∧
    (1 ≤ q → x * kernel q 1 x < y * kernel q 1 y) ∧
    (2 ≤ q → kernel q 0 x < kernel q 0 y) := by
  induction q with
  | zero => simp [kernel_zero]
  | succ q ih =>
    obtain ⟨hp,he,hn,ho,hs,_⟩ := ih
    rw [(kernel_pair q x).2, (kernel_pair q y).2, (kernel_pair q x).1, (kernel_pair q y).1]
    have hlt : x^2 * kernel q 0 x < y^2 * kernel q 0 y :=
      lt_of_lt_of_le (mul_lt_mul_of_pos_right h hp)
        (mul_le_mul_of_nonneg_left he (sq_nonneg _))
    exact ⟨by linarith, by linarith, add_nonneg hn (mul_nonneg (sq_nonneg _) hp.le),
      by linarith, fun _ => by linarith, fun hq => add_lt_add_of_le_of_lt he (hs (by omega))⟩

lemma agree_strict {q : ℕ} (hq : 2 ≤ q) {x y : ℝ} (h : x^2 < y^2) :
    agree q x < agree q y := by
  have hh := (kernel_order q h).2.2.2.2.2 hq
  simp only [kernel, pow_zero, one_mul] at hh
  simp only [agree, div_pow, ← add_div]
  exact div_lt_div_of_pos_right (by linarith) (by positivity)

@[simp] lemma moment_zero (μ : Law d) : moment μ 0 = 1 := by simp [moment, μ.total]
@[simp] lemma hat_zero (f : Cube d → ℝ) : hat f 0 = avg f := by simp [hat]
lemma parity_score (q : ℕ) (μ : Law d) (s : Cube d) :
    score q μ (χ s) = agree q (moment μ s) := by
  suffices hi : ∀ x, agree q (bias μ (χ s) x) = agree q (moment μ s) by
    simp_rw [score, hi, avg_const]
  intro x
  have hb : bias μ (χ s) x = χ s x * moment μ s := by
    simp only [bias, moment, χ_add', mul_sum]
    exact sum_congr rfl fun _ _ => by ring
  rw [hb]
  unfold χ sign
  split_ifs <;> simp [agree, sub_eq_add_neg, add_comm]

lemma same_sq {q : ℕ} {μ ν : Law d} (hq : 2 ≤ q) (h : Same q μ ν) (s : Cube d) :
    moment μ s ^ 2 = moment ν s ^ 2 := by
  by_cases hs : s = 0
  · simp [hs]
  have hb : Balanced (χ s) :=
    ⟨fun x => by unfold χ sign; split <;> simp, by simp [hs]⟩
  have h' := h _ hb
  rw [parity_score, parity_score] at h'
  exact le_antisymm (le_of_not_gt fun hlt => (agree_strict hq hlt).ne h'.symm)
    (le_of_not_gt fun hlt => (agree_strict hq hlt).ne h')

def Matches (q : ℕ) (μ ν : Law d) :=
  (∀ i, moment μ i ^ 2 = moment ν i ^ 2) ∧
  ∀ C : Mask d, 0 ∉ C → C.card ≤ q → Closed C →
    (∏ i ∈ C, moment μ i) = ∏ i ∈ C, moment ν i

lemma matches_same {q : ℕ} {μ ν : Law d} (h : Matches q μ ν) : Same q μ ν := by
  intro f hf
  rw [score_expansion, score_expansion]
  congr 1
  have hs : ∀ i, (moment μ i * hat f i)^2 = (moment ν i * hat f i)^2 :=
    fun i => by rw [mul_pow, mul_pow, h.1]
  have hp : ∀ C : Mask d, C.card ≤ q + (∅ : Mask d).card → Closed C →
      (∏ i ∈ C, (moment μ i * hat f i)) = ∏ i ∈ C, (moment ν i * hat f i) := by
    intro C hc hr
    rw [prod_mul_distrib, prod_mul_distrib]
    by_cases hz : 0 ∈ C
    · have h0 := prod_eq_zero hz (show hat f 0 = 0 by rw [hat_zero, hf.2])
      simp [h0]
    rw [h.2 C hz (by simpa using hc) hr]
  exact le_antisymm (expansion_le hs q ∅ fun C hc hr => (hp C hc hr).le)
    (expansion_le (fun i => (hs i).symm) q ∅ fun C hc hr => (hp C hc hr).ge)

structure Circuit (C : Mask d) : Prop where
  nz : 0 ∉ C
  some : C.Nonempty
  closed : Closed C
  minimal : ∀ A ⊆ C, Closed A → A = ∅ ∨ A = C

def InHull (C : Mask d) (x : Cube d) :=
  ∃ A ⊆ C, Odd A.card ∧ ∑ i ∈ A, i = x

def Witness (C : Mask d) (f : Cube d → ℝ) :=
  Balanced f ∧ (∀ i ∈ C, hat f i ≠ 0) ∧ (∀ i, hat f i ≠ 0 → InHull C i)

lemma detect_lt {q : ℕ} {μ ν : Law d} {C : Mask d} {f : Cube d → ℝ}
    (c : Circuit C) (hc : C.card ≤ q) (w : Witness C f)
    (hs : ∀ i, moment μ i ^ 2 = moment ν i ^ 2)
    (iso : ∀ i, moment μ i ≠ 0 → InHull C i → i ≠ 0 → i ∈ C)
    (lt : (∏ i ∈ C, moment μ i * hat f i) < ∏ i ∈ C, moment ν i * hat f i) :
    score q μ f < score q ν f := by
  rw [score_expansion, score_expansion]
  apply mul_lt_mul_of_pos_left _ (by positivity)
  have he : ∀ i, (moment μ i * hat f i)^2 = (moment ν i * hat f i)^2 :=
    fun i => by rw [mul_pow, mul_pow, hs]
  apply expansion_lt he q ∅ C _ (empty_subset _) (by simpa) c.closed lt
  intro A _ hA
  by_cases sub : A ⊆ C
  · rcases c.minimal A sub hA with rfl|rfl
    · simp
    · exact lt.le
  obtain ⟨i,hi,ho⟩ := not_subset.mp sub
  have hz : moment μ i * hat f i = 0 := by
    by_contra h
    exact ho (iso i (left_ne_zero_of_mul h) (w.2.2 i (right_ne_zero_of_mul h)) (fun ei => (right_ne_zero_of_mul h) (by rw [ei, hat_zero, w.1.2])))
  have hz' : moment ν i * hat f i = 0 := by
    have := he i
    rw [hz] at this
    exact sq_eq_zero_iff.mp (by simpa using this.symm)
  rw [prod_eq_zero hi hz, prod_eq_zero hi hz']

end Balance
