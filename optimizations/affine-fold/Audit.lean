import Lean
import Modular

/-! After `lake build`, run `lake env lean Audit.lean`.
Check each dependency against the proof term and each theorem's transitive axioms. -/
open Lean

#eval show CoreM Unit from do
  let env ← getEnv
  let paths := [
    [`Block.Collatz.affine, `Block.chain],
    [`AffineLoops.Modular.summary_exact, `AffineLoops.Modular.slots_exact,
     `AffineLoops.power_exact, `AffineLoops.join_exact, `Block.chain]]
  for n in (`AffineLoops.Modular.power_reduce :: paths.flatten).eraseDups do
    unless (env.find? n).isSome do throwError "missing declaration {n}"
    let axioms ← collectAxioms n
    for ax in axioms do
      unless [`propext, `Quot.sound, `Classical.choice].contains ax do
        throwError "unexpected axiom in {n} ({ax})"
    IO.println s!"{n} uses {axioms}"
  for path in paths do
    for (n, dep) in path.zip path.tail do
      let some proof := (env.find? n).bind (·.value? true)
        | throwError "missing proof of {n}"
      unless proof.getUsedConstants.contains dep do
        throwError "missing dependency from {n} to {dep}"
    IO.println (String.intercalate " → " (path.map toString))
