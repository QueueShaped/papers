import Std

/-! A queue is queue-shaped. Run with Lean 4.19 and the standard library. -/
namespace QueueShape

abbrev Machine (S I O : Type) := S → I → O × S

variable {S H I O : Type}

/-- Each call produces one reply, then the next call sees the new state. -/
def replies (m : Machine S I O) (s : S) : List I → List O
  | [] => []
  | i :: rest => (m s i).1 :: replies m (m s i).2 rest

def after (m : Machine S I O) (s : S) : List I → S
  | [] => s
  | i :: rest => after m (m s i).2 rest

/-- Choose the hidden part of each destination once, when constructing the table. -/
def split (m : Machine S I O) (choose : S → H → I → H) : Machine (S × H) I O :=
  fun (s,h) i => ((m s i).1, (m s i).2, choose s h i)

theorem split_replies (m : Machine S I O) (choose : S → H → I → H)
    (s : S) (h : H) (calls : List I) :
    replies (split m choose) (s,h) calls = replies m s calls := by
  induction calls generalizing s h with
  | nil => rfl
  | cons i rest ih => simp only [replies, split, ih]

inductive Call where
  | put | take
  deriving DecidableEq, Repr

inductive Reply where
  | accepted | full | item | empty | ready
  deriving DecidableEq, Repr

/-- The state bit says whether the slot is occupied. -/
def queue : Machine Bool Call Reply
  | false, .put  => (.accepted, true)
  | true,  .put  => (.full, true)
  | false, .take => (.empty, false)
  | true,  .take => (.item, false)

/-- Agreement on every call sequence also gives agreement after a common prefix. -/
theorem continuation (m : Machine S Call Reply) (s : S) (q : Bool)
    (same : ∀ xs, replies m s xs = replies queue q xs)
    (prefixCalls rest : List Call) :
    replies m (after m s prefixCalls) rest =
      replies queue (after queue q prefixCalls) rest := by
  induction prefixCalls generalizing s q with
  | nil => exact same rest
  | cons i xs ih =>
    apply ih
    intro ys
    exact (List.cons.inj (same (i :: ys))).2

/-- Colour a state by the reply a hypothetical take would produce. -/
def occupied (m : Machine S Call Reply) (s : S) := (m s .take).1 == .item

theorem colour (m : Machine S Call Reply) (s : S) (q : Bool)
    (same : ∀ xs, replies m s xs = replies queue q xs) :
    occupied m s = q := by
  have reply : (m s .take).1 = (queue q .take).1 := (List.cons.inj (same [.take])).1
  unfold occupied
  rw [reply]
  cases q <;> rfl

/-- Conversely, every reachable row respects the colouring. The two colour
    classes need not have the same size, and the machine can have unused states. -/
theorem forced_row (m : Machine S Call Reply) (start : S)
    (same : ∀ xs, replies m start xs = replies queue false xs)
    (xs : List Call) (i : Call) :
    let s := after m start xs
    ((m s i).1, occupied m (m s i).2) = queue (occupied m s) i := by
  have h := continuation m start false same xs
  dsimp only
  rw [colour _ _ _ h]
  apply Prod.ext
  · exact (List.cons.inj (h [i])).1
  · exact colour m _ (queue (after queue false xs) i).2
      (fun ys => (List.cons.inj (h (i :: ys))).2)

/-- The start is empty. After any prefix, the next reply and colour follow the table. -/
def ValidColouring (m : Machine S Call Reply) (start : S) (c : S → Bool) : Prop :=
  c start = false ∧ ∀ (xs : List Call) (i : Call),
    let s := after m start xs
    ((m s i).1, c (m s i).2) = queue (c s) i

/-- A colouring exists exactly when every experiment agrees with the queue. -/
theorem replies_iff_colouring (m : Machine S Call Reply) (start : S) :
    (∀ xs, replies m start xs = replies queue false xs) ↔
      ∃ c, ValidColouring m start c := by
  constructor
  · intro same
    exact ⟨occupied m, colour m start false same, forced_row m start same⟩
  · rintro ⟨c, initial, rows⟩ xs
    rw [← initial]
    clear initial
    induction xs generalizing start with
    | nil => rfl
    | cons i xs ih =>
      have step : ((m start i).1, c (m start i).2) = queue (c start) i := rows [] i
      rw [replies, replies, ← step]
      exact congrArg (List.cons _) (ih _ (fun ys => rows (i :: ys)))

/-- One hypothetical take determines the colour of each reachable state. -/
theorem ValidColouring.eq_occupied {m : Machine S Call Reply} {start : S} {c : S → Bool}
    (valid : ValidColouring m start c) (xs : List Call) :
    c (after m start xs) = occupied m (after m start xs) := by
  have reply := congrArg Prod.fst (valid.2 xs .take)
  dsimp only at reply
  unfold occupied
  rw [reply]
  cases c (after m start xs) <;> rfl

abbrev Copies := Fin 4
abbrev Choice := Bool → Copies → Call → Copies
abbrev State := Bool × Copies

inductive Action where
  | put | take | restart
  deriving DecidableEq, Repr

/-- The same recovery rule applies to every table. F0 and F1 survive. -/
def withRestart (f : Choice) : Machine State Action Reply
  | s, .put => split queue f s .put
  | s, .take => split queue f s .take
  | (q,h), .restart => (.ready, q && decide (h.val < 2), 0)

def run (f : Choice) := replies (withRestart f) (false,0)

def shortTest : List Action := [.put,.restart,.take]
def incident : List Action := [.put,.put,.restart,.take]

theorem first_test (f : Choice) :
    run f shortTest = [.accepted,.ready,.item] ↔
      (f false 0 .put).val < 2 := by
  simp only [shortTest, run, replies, withRestart, split, queue, Bool.true_and]
  cases h : decide ((f false 0 .put).val < 2) <;> simp_all [queue]

/-- The second put selects a row using the private result of the first put. -/
theorem incident_iff (f : Choice) :
    run f incident = [.accepted,.full,.ready,.empty] ↔
      2 ≤ (f true (f false 0 .put) .put).val := by
  simp only [incident, run, replies, withRestart, split, queue, Bool.true_and]
  cases h : decide ((f true (f false 0 .put) .put).val < 2) <;> simp_all [queue]

def safe : Choice := fun _ _ _ => 0
def neverSaved : Choice := fun _ _ _ => 2
def damagedOnRefusal : Choice
  | true, _, .put => 2
  | _, _, _ => 0

example : run safe incident = [.accepted,.full,.ready,.item] := by decide
example : run neverSaved incident = [.accepted,.full,.ready,.empty] := by decide
example : run damagedOnRefusal incident = run neverSaved incident := by decide
example : run damagedOnRefusal shortTest = [.accepted,.ready,.item] := by decide
example : run neverSaved shortTest = [.accepted,.ready,.empty] := by decide

end QueueShape
