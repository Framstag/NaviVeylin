# Tasks — the item phase's arms are the child's bodies

## 1. The two arms

- [x] 1.1 Lift `pre_gate_round` out of `tools/loop/run.sh` into `tools/loop/child.sh`, keeping its guard, its cut-retry,
      its bound restart, its refusals and its step
- [x] 1.2 Lift `corrective_round` out of `tools/loop/run.sh` into `tools/loop/child.sh`, keeping the findings it appends
      to the prompt and the retry that asks the phase once more
- [x] 1.3 The entry enters each through one call, and `pre_gate_ready` — the round's own reading — guards the second
- [x] 1.4 `tools/loop/run.sh` 3 497 → 2 585 lines; `tools/loop/child.sh` 1 093 → 1 363

## 2. The declarations that moved with them

- [x] 2.1 `phases.tsv`: drop the row for the site the entry no longer prints (the change child stopping at the diff is
      `child.sh`'s arm now), and renumber the rows below it
- [x] 2.2 `layout.tsv`: `child.sh` gains the `commit` and `note` kinds it emits, and both files carry their new bounds
- [x] 2.3 `shared.tsv`: regenerated from the engine's own derivation (`layout_shared_awk rows`), because nineteen names
      now cross the two files and a hand-written row for each is a claim nobody checks
- [x] 2.4 Five mutation records that anchored on the moved lines (`73.2`, `79.3`, `91.1`, `101.1`, `953.1`) re-pointed
      to `child.sh` with the indentation their lines have there; `892.1` and the two phase-table records follow the new
      numbers

## 3. Proof

- [x] 3.1 Case `run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies` in `tools/loop/tests/cases/run-9.sh`,
      with its arm in `loop-case-index.sh` and its row in `layout.tsv`
- [x] 3.2 Mutations `1229.1` (the entry's call replaced by `:`) and `1230.1` (the arm renamed in the file its row
      names): red 0.9 s each, restore green 0.9 s
- [x] 3.3 `--group run` 213 of 213 passed, 1 535 s; `--group driver` 66 of 66 passed
- [x] 3.4 `loop-mutations.sh --check` 511 records apply; `check-openspec-hygiene.sh` 289 (baseline 289), artifacts
      consistent; `check-doc-values.sh` six roles, prose matches config
