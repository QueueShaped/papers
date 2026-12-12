import Balance.Base
noncomputable section
namespace Balance.Switch

def Small (x : ℝ) := -4 ≤ x ∧ x ≤ 4
def Spike (s a b c d : ℝ) :=
  (s = 4 ∨ s = -4) ∧
  ((a = 2*s ∧ b = 0 ∧ c = 0 ∧ d = 0) ∨
   (a = 0 ∧ b = 2*s ∧ c = 0 ∧ d = 0) ∨
   (a = 0 ∧ b = 0 ∧ c = 2*s ∧ d = 0) ∨
   (a = 0 ∧ b = 0 ∧ c = 0 ∧ d = 2*s))
def IsSign (x : ℝ) := x = 1 ∨ x = -1

private def encode (a : Bool) : ℤ := if a then 1 else -1

private lemma of_sign {x : ℝ} (h : IsSign x) : ∃ a : Bool, x = (encode a : ℝ) := by
  rcases h with rfl | rfl
  · exact ⟨true, by simp [encode]⟩
  exact ⟨false, by simp [encode]⟩

/- Classify the four antipodal differences by checking the eight signs in
integer arithmetic. Neither the order nor the noise parameters are fixed. -/
set_option maxHeartbeats 2000000 in
set_option maxRecDepth 8192 in
set_option synthInstance.maxSize 20000 in
theorem classify {a b c d e f g h : ℝ}
    (ha : IsSign a) (hb : IsSign b) (hc : IsSign c) (hd : IsSign d)
    (he : IsSign e) (hf : IsSign f) (hg : IsSign g) (hh : IsSign h)
    (bal : a+b+c+d+e+f+g+h = 0) :
    let i := a-e
    let j := b-f
    let k := c-g
    let l := d-h
    let s := i+j+k+l
    let p := i-j-k+l
    (a = 1 ∧ b = 1 ∧ c = 1 ∧ d = 1 ∧ e = -1 ∧ f = -1 ∧ g = -1 ∧ h = -1) ∨
    (a = -1 ∧ b = -1 ∧ c = -1 ∧ d = -1 ∧ e = 1 ∧ f = 1 ∧ g = 1 ∧ h = 1) ∨
    (Small s ∧ ((Small (2*i-p) ∧ Small (2*j+p) ∧ Small (2*k+p) ∧ Small (2*l-p)) ∨
      Spike s (2*i-p) (2*j+p) (2*k+p) (2*l-p))) := by
  obtain ⟨a,rfl⟩ := of_sign ha
  obtain ⟨b,rfl⟩ := of_sign hb
  obtain ⟨c,rfl⟩ := of_sign hc
  obtain ⟨d,rfl⟩ := of_sign hd
  obtain ⟨e,rfl⟩ := of_sign he
  obtain ⟨f,rfl⟩ := of_sign hf
  obtain ⟨g,rfl⟩ := of_sign hg
  obtain ⟨h,rfl⟩ := of_sign hh
  clear ha hb hc hd he hf hg hh
  dsimp only [Small, Spike]
  norm_cast at bal ⊢
  revert a b c d e f g h
  decide +kernel

end Balance.Switch
