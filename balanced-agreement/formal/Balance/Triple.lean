import Balance.Three

/-! Flipping the last Walsh coefficient preserves the law of three reports.
The antipodal shift cancels every odd term in the product of three masses.
The remaining pairwise terms only involve squared coefficients. -/
noncomputable section
namespace Balance.Switch

private def fluct (c e : ℝ) (x : X) := weight c e x - 1/8

private lemma antipode (c e : ℝ) (x : X) : fluct c e (x + p4) = -fluct c e x := by
  simp [fluct, weight, p4, sign_add]
  ring

private lemma expand_three (c e : ℝ) (i j k : X) :
    (avg fun x => weight c e (x+i) * weight c e (x+j) * weight c e (x+k)) =
    (1/8)^3 +
      (1/8) * ((avg fun x => fluct c e (x+i) * fluct c e (x+j)) +
      (avg fun x => fluct c e (x+j) * fluct c e (x+k)) +
      (avg fun x => fluct c e (x+k) * fluct c e (x+i))) := by
  let f := fun x => weight c e (x+i) * weight c e (x+j) * weight c e (x+k)
  have he : avg f = avg (fun x => (1/2) * (f x + f (x+p4))) := by
    rw [avg_mul, avg_add, avg_shift]; ring
  have hw (x : X) : weight c e x = 1/8 + fluct c e x := by unfold fluct; ring
  rw [he, ← avg_add, ← avg_add, ← avg_mul,
      ← avg_const (α := X) ((1/8)^3), ← avg_add]
  congr 1
  funext x
  unfold f
  simp only [hw, add_right_comm x p4, antipode]
  ring

set_option maxHeartbeats 1500000 in
private lemma pair_same (c : ℝ) (i j : X) :
    (avg fun x => fluct c 1 (x+i) * fluct c 1 (x+j)) =
    (avg fun x => fluct c (-1) (x+i) * fluct c (-1) (x+j)) := by
  unfold avg
  rw [eight, eight]
  simp [fluct, weight, p0, p1, p2, p3, p4, p5, p6, p7, sign_add]
  ring

theorem same_triples (t : Params) (i j k : X) :
    triple (plus t) i j k = triple (minus t) i j k := by
  simp only [triple, plus, minus, expand_three, pair_same]

end Balance.Switch
