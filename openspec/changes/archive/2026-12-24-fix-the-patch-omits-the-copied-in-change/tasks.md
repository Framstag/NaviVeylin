# Tasks — The leftover patch carries only what the item wrote

- [x] 1.1 Red case `run#thePatchCarriesOnlyWhatTheItemWrote` fails on HEAD — `evidence/red-on-HEAD.log`,
  `evidence/red-on-HEAD.xml` (tests="1" failures="1").
- [x] 1.2 In `keep_leftovers`, resolve the item's copied-in change directory from `.changeCopies[<item>].source`
  (fallback `<item dir>/change-copy.json`), skip its paths in all three path enumerations, and write the header line
  naming the directory and the number of paths left out; verify with the red case.
- [x] 1.3 Update `guidelines/Backlog.recipes.md` section 7b to state the copied-in change directory is named and not
  patched, with the count of paths left out.
- [x] 2.1 Add mutation record `1531.1` in `tools/loop/tests/loop-mutations.sh` for the exclusion, and run the
  revert-check: the case goes red when the exclusion is mutated, then green on restore —
  `evidence/mutation-1531-1.log`.
- [x] 2.2 The case passes after the change — `evidence/after-change.log`, `evidence/after-change.xml`
  (tests="1" failures="0").
- [x] 3.1 Structural checks the gate's plan names run before the gate — `evidence/structural-checks.log`.
- [x] 3.2 `bash tools/loop/evidence-check.sh openspec/changes/archive/2026-12-24-fix-the-patch-omits-the-copied-in-change --root .` passes.
- [x] 3.3 The change validated with `openspec validate fix-the-patch-omits-the-copied-in-change --strict` before archive —
  `Change 'fix-the-patch-omits-the-copied-in-change' is valid` in `evidence/structural-checks.log`.
- [x] 4.1 Rework after the rebase: the new case moves to `tools/loop/tests/cases/run-9.sh` (the last `run#` chunk,
  where a new `run#` case goes) so `run-8.sh` is back under the 1 200-line chunk bound, and the three rows whose
  files grew (`leftovers.sh`, `tests/loop-case-index.sh`, `tests/cases/run-9.sh`) are at their measured lengths
  (`tools/gen-layout-table.sh --check` green); `keep_leftovers` drops its local `record_dir` shadow so it reads the
  shared one assigned by `run.sh`, matching `tools/loop/shared.tsv`'s declared row.
- [x] 4.2 The new case clears `LOOP_SLOT_CATEGORIES` for its own run so a live slot's category filter does not hide
  the fixture item from the pre-screen; the case passes with the slot variable set — `run#thePatchCarriesOnlyWhatTheItemWrote`.
