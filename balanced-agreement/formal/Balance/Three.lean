import Balance.Sharp

noncomputable section
namespace Balance.Switch
open Finset
abbrev X := Cube 3

def pt (a b c : Bit) : X := fun i => if i = 0 then a else if i = 1 then b else c
abbrev p0 := pt 0 0 0
abbrev p1 := pt 0 0 1
abbrev p2 := pt 0 1 0
abbrev p3 := pt 0 1 1
abbrev p4 := pt 1 1 1
abbrev p5 := pt 1 1 0
abbrev p6 := pt 1 0 1
abbrev p7 := pt 1 0 0

lemma points : (univ : Finset X) = {p0,p1,p2,p3,p4,p5,p6,p7} := by
  symm
  apply eq_of_subset_of_card_le (subset_univ _)
  rw [card_univ,card_cube]
  decide

lemma eight (f : X → ℝ) : ∑ x, f x =
    f p0 + f p1 + f p2 + f p3 + f p4 + f p5 + f p6 + f p7 := by
  rw [points]
  simp only [sum_insert (by decide : p0 ∉ ({p1,p2,p3,p4,p5,p6,p7} : Finset X)),
    sum_insert (by decide : p1 ∉ ({p2,p3,p4,p5,p6,p7} : Finset X)),
    sum_insert (by decide : p2 ∉ ({p3,p4,p5,p6,p7} : Finset X)),
    sum_insert (by decide : p3 ∉ ({p4,p5,p6,p7} : Finset X)),
    sum_insert (by decide : p4 ∉ ({p5,p6,p7} : Finset X)),
    sum_insert (by decide : p5 ∉ ({p6,p7} : Finset X)),
    sum_insert (by decide : p6 ∉ ({p7} : Finset X)),sum_singleton,add_assoc]

lemma forall_eight (P : X → Prop) : (∀ x, P x) ↔
    P p0 ∧ P p1 ∧ P p2 ∧ P p3 ∧ P p4 ∧ P p5 ∧ P p6 ∧ P p7 := by
  have h : (∀ x, P x) ↔ ∀ x ∈ (univ : Finset X), P x := by simp
  rw [h,points]
  simp [forall_mem_insert]

@[simp] lemma pt0 (a b c : Bit) : pt a b c 0 = a := rfl
@[simp] lemma pt1 (a b c : Bit) : pt a b c 1 = b := rfl
@[simp] lemma pt2 (a b c : Bit) : pt a b c 2 = c := rfl

def weight (c e : ℝ) (x : X) :=
  (1 + c * sign (x 0) + (sign (x 1) + sign (x 2) +
      e * sign (x 0) * sign (x 1) * sign (x 2))/8)/8

structure Params where
  c : ℝ
  lower : 1/8 < c
  upper : c < 3/8

lemma weight_total (c e : ℝ) : ∑ x, weight c e x = 1 := by
  rw [eight]
  norm_num [weight,p0,p1,p2,p3,p4,p5,p6,p7]; ring

lemma weight_pos (t : Params) (e : ℝ) (he : e = 1 ∨ e = -1) (x : X) :
    0 < weight t.c e x := by
  have hh (i : Fin 3) : sign (x i) = 1 ∨ sign (x i) = -1 := by unfold sign; split <;> simp
  unfold weight
  rcases he with rfl|rfl <;> rcases hh 0 with a|a <;> rcases hh 1 with b|b <;>
    rcases hh 2 with c|c <;> rw [a,b,c] <;> linarith [t.lower,t.upper]

def plus (t : Params) : Law 3 :=
  ⟨weight t.c 1,fun x => (weight_pos t 1 (Or.inl rfl) x).le,weight_total _ _⟩
def minus (t : Params) : Law 3 :=
  ⟨weight t.c (-1),fun x => (weight_pos t (-1) (Or.inr rfl) x).le,weight_total _ _⟩

/-- Probability of the ordered triple (i,j,k), including repeated reports. -/
def triple (μ : Law 3) (i j k : X) :=
  avg fun x => μ.mass (x+i) * μ.mass (x+j) * μ.mass (x+k)

end Balance.Switch
