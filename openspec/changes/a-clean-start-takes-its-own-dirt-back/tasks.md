# Tasks — a clean start takes its own dirt back

Reference: `proposal.md` for the evidence and the fix, and `guidelines/Backlog.recipes.md` section 7a for the
paragraph that owns the rule.

## 1. The run's own start reading

- [x] 1.1 `tools/loop/lib.sh` — add `loop_start_tree_file` (the file the start-time reading is kept in) and
      `loop_start_tree_state` (sets `loop_start_state` to `clean`, `dirty` or `unknown`).
- [x] 1.2 `tools/loop/run.sh` — write the project tree's `git status --porcelain -uall` into that file before the
      run writes anything, empty when the tree read clean.
- [x] 1.3 `tools/loop/leftovers.sh` — `restore_project_difference`: a path the run's own start found clean is this
      run's own, so it is taken back rather than named `LOOP-OUTSIDE-WRITE-NOT-OURS:`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'leftovers#aCleanStartTakesItsOwnLeftoverDirtBack'`.

## 2. The retry that cannot put the path back is named

- [x] 2.1 `tools/loop/leftovers.sh` — a path this round owns and could not restore is printed under
      `LOOP-OUTSIDE-WRITE-KEPT:` from the round's own before reading, so a path that was already dirty when the
      round began is named rather than only taken back and lost.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#childWriteOutsideTheWorktreeIsNoted'`.

## 3. The cases and the record

- [x] 3.1 `tools/loop/tests/cases/land.sh`, `tools/loop/tests/loop-case-index.sh` — the new case
      `leftovers#aCleanStartTakesItsOwnLeftoverDirtBack`, which reads both arms: a path clean at the run's start is
      put back and named `LOOP-OUTSIDE-WRITE-RESTORED:`; a path the run's start found dirty stays and is named
      `LOOP-OUTSIDE-WRITE-NOT-OURS:`.
- [x] 3.2 `tools/loop/tests/cases/run-3.sh` — `run#childWriteOutsideTheWorktreeIsNoted`: the round that follows
      names the path it could not take back under `LOOP-OUTSIDE-WRITE-KEPT:` instead of calling it the caller's.
- [x] 3.3 `tools/loop/tests/loop-mutations.sh` — `1511.1`, the record that blanks the rule's line.

## 4. Gate

- [x] 4.1 The gate's suites (`bash tools/loop/tests/loop-selftest.sh --tier fast`) green, `loop-mutations.sh
      --check` applies every record, and `tools/check-portability.sh` and `tools/check-openspec-hygiene.sh` clean.
