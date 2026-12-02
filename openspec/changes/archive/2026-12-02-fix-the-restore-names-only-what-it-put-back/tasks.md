# Tasks — #1142, the restore names only what it put back

## 1. The case (`tools/loop/tests/cases/run-3.sh`)

- [x] 1.1 `run#childWriteOutsideTheWorktreeIsNoted`'s `RESTORED` assertion expects the two paths the round really put
      back (`demo-owned.txt`, `openspec/changes/demo/x.md`), and a new `assert_not_contains` reads the caller's
      unrestorable path out of that line. Verification: the case run against production at HEAD — red, one case, one
      failure (`evidence/red-on-base.log`).

## 2. The restore (`tools/loop/leftovers.sh`)

- [x] 2.1 The tracked arm's `restored=` append moves inside its `git … checkout --` success test; the untracked arm's
      inside `[ ! -e "$LOOP_ROOT/$p" ]` after `clean` and `rm`. The path list, the index test, the `KEPT` reading and the
      exit status are unchanged. Verification: `run#childWriteOutsideTheWorktreeIsNoted` green on the change, its
      `KEPT` and `NOT-OURS` assertions untouched.

## 3. The mutation record (`tools/loop/tests/loop-mutations.sh`)

- [x] 3.1 `1142.1` replaces the tracked arm's conditional append with the unconditional one the defect had, so the new
      assertion reddens and nothing else does. Verification: `loop-mutations.sh --only 1142.1` red then green.

## 4. The rule text (`guidelines/Backlog.recipes.md`, `tools/loop/layout.tsv`)

- [x] 4.1 The guideline's take-the-difference-back paragraph gains one sentence: `LOOP-OUTSIDE-WRITE-RESTORED:` carries only the
      paths the restore put back, and a path it could not is named by the `KEPT` reading alone. Verification:
      `tools/check-doc-routes.sh` and `tools/check-doc-values.sh` green (the route is
      `LOOP-ROUTE: guidelines/Backlog.recipes.md §7a`).
- [x] 4.2 `layout.tsv`'s `leftovers.sh` row carries the file's new length against a raised bound, with the reason in the
      note. Verification: `driver#noEngineFileExceedsItsBound`, `driver#everyEngineScriptIsInTheTable`.

## 5. The evidence

- [x] 5.1 `evidence/red-on-base.log`, `evidence/green-on-change.log`, `evidence/mutation-1142.1.log`.
- [x] 5.2 `evidence/mutations-check.log` — `tools/loop/tests/loop-mutations.sh --files tools/loop/leftovers.sh`:
      9 of 486 records selected, `red-when-mutated: 9 · not-noticed: 0 · restore-failures: 0`.
- [x] 5.3 `evidence/evidence-check.log` — `bash tools/loop/evidence-check.sh <this change> --root .`.
- [x] 5.4 the gate's own tally is the run's `LOOP-GATE:` line, kept beside the item (`gate.log`), not written into
      this change after it was measured.
