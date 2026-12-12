import Balance.Three

/-! Arrange the eight reports in antipodal pairs. Each pair contributes
one difference to the bias. Negating the last frequency reflects the
four differences across the hyperplane perpendicular to (1,-1,-1,1). -/
noncomputable section
namespace Balance.Switch

def sample (c s r : ℝ) := r/32 + (c-1/8)*s/8
def four (q : ℕ) (c s a b u v : ℝ) :=
  (agree q (sample c s a) + agree q (sample c s b) +
    agree q (sample c s u) + agree q (sample c s v))/4

def response (c e i j k l : ℝ) (x : X) :=
  (8*c*sign (x 0)*(i+j+k+l) + sign (x 1)*(i+j-k-l) + sign (x 2)*(i-j+k-l)
    + e*sign (x 0)*sign (x 1)*sign (x 2)*(i-j-k+l))/64

lemma balanced_sum {f : X → ℝ} (hf : Balanced f) :
    f p0 + f p1 + f p2 + f p3 + f p4 + f p5 + f p6 + f p7 = 0 := by
  have he := hf.2
  rw [avg,eight,card_cube] at he
  exact (div_eq_zero_iff.mp he).resolve_right (by positivity)

lemma response_eq {f : X → ℝ} (hf : Balanced f) {μ : Law 3} {c e : ℝ}
    (hm : μ.mass = weight c e) (x : X) :
    bias μ f x = response c e (f p0-f p4) (f p1-f p5) (f p2-f p6) (f p3-f p7) x := by
  have he : bias μ f x = ∑ z, weight c e (x+z) * f z := by
    symm
    apply Fintype.sum_equiv (Equiv.addLeft x)
    intro z
    change _ = μ.mass (x+z) * f (x+(x+z))
    rw [hm,← add_assoc,twiceC,zero_add]
  rw [he,eight]
  simp [weight,response,sign_add,p0,p1,p2,p3,p4,p5,p6,p7]
  linear_combination (balanced_sum hf) / 8

@[simp] lemma agree_neg (q : ℕ) (x : ℝ) : agree q (-x) = agree q x := by
  simp [agree,sub_eq_add_neg,add_comm]

lemma response_score (q : ℕ) (c e i j k l : ℝ) :
    let s := i+j+k+l
    let r := (1-e)*(i-j-k+l)/2
    (avg fun x => agree q (response c e i j k l x)) =
      four q c s (2*i-r) (2*j+r) (2*k+r) (2*l-r) := by
  intro s r
  let m := sample c s
  have a : response c e i j k l p0 = m (2*i-r) := by
    simp [response,p0,m,sample,s,r]; ring
  have b : response c e i j k l p1 = m (2*j+r) := by
    simp [response,p1,m,sample,s,r]; ring
  have d : response c e i j k l p2 = m (2*k+r) := by
    simp [response,p2,m,sample,s,r]; ring
  have g : response c e i j k l p3 = m (2*l-r) := by
    simp [response,p3,m,sample,s,r]; ring
  have a' : response c e i j k l p4 = -m (2*i-r) := by
    simp [response,p4,m,sample,s,r]; ring
  have b' : response c e i j k l p5 = -m (2*j+r) := by
    simp [response,p5,m,sample,s,r]; ring
  have d' : response c e i j k l p6 = -m (2*k+r) := by
    simp [response,p6,m,sample,s,r]; ring
  have g' : response c e i j k l p7 = -m (2*l-r) := by
    simp [response,p7,m,sample,s,r]; ring
  rw [avg,eight,card_cube,a,b,d,g,a',b',d',g']
  simp only [agree_neg,m,four]
  push_cast
  ring

lemma both_scores (q : ℕ) (t : Params) {f : X → ℝ} (hf : Balanced f) :
    let i := f p0 - f p4
    let j := f p1 - f p5
    let k := f p2 - f p6
    let l := f p3 - f p7
    let s := i+j+k+l
    let p := i-j-k+l
    score q (plus t) f = four q t.c s (2*i) (2*j) (2*k) (2*l) ∧
    score q (minus t) f = four q t.c s (2*i-p) (2*j+p) (2*k+p) (2*l-p) := by
  intro i j k l s p
  have hp := response_eq hf (μ := plus t) (c := t.c) (e := 1) rfl
  have hn := response_eq hf (μ := minus t) (c := t.c) (e := -1) rfl
  simp only [score,hp,hn,response_score]
  simp [i,j,k,l,s,p,show ∀ x : ℝ, (1 + 1)*x/2 = x from fun x => by ring]
end Balance.Switch
