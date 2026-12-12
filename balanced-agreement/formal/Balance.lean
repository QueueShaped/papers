import Balance.Unanimity
import Balance.First
import Balance.Switch
import Lean.Util.CollectAxioms

/-! Public statements and a transitive axiom audit. A placeholder proof
or a dependency on an untrusted computation fails the build. -/
open Lean in
run_cmd do
  for decl in [``Balance.score_eq_unanimity, ``Balance.balanced_witness,
      ``Balance.profile_iff, ``Balance.first_difference, ``Balance.lower_profiles,
      ``Balance.sharp_order, ``Balance.sharp_pair, ``Balance.all_orders_iff,
      ``Balance.Switch.same_triples, ``Balance.Switch.crossing,
      ``Balance.Switch.prescribed_switch] do
    let deps ← collectAxioms decl
    for ax in deps do
      unless [``propext, ``Classical.choice, ``Quot.sound].contains ax do
        throwError "Unexpected axiom {ax} in {decl}"
    logInfo m!"{decl} uses {deps}"

#check Balance.score_eq_unanimity
#check Balance.profile_iff
#check Balance.first_difference
#check Balance.sharp_order
#check Balance.sharp_pair
#check Balance.all_orders_iff
#check Balance.Switch.prescribed_switch
