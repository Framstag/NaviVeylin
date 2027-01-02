# Tasks — the parked submodule patch is taken against `HEAD`

## 1. The red case, before the engine line

- [x] 1.1 Add `run#aParkedSubmodulePatchCarriesAStagedNewFile` to `tools/loop/tests/cases/run-10.sh`: a
      `submodule_fixture` project, a kept worktree carrying the module with a new file **staged** in it, a
      `fix/issue-<n>-` marker, and one untracked leftover beside it so the start reads the tree as a leftover.
      Declare the row in that file's `loop_shell_cases` and the arm in `tools/loop/tests/loop-case-index.sh`.
      Verified by: `bash tools/loop/tests/loop-selftest.sh --list | grep -c 'run#aParkedSubmodulePatchCarriesAStagedNewFile'`
      prints `1`, and `driver#everyCaseDeclaresTheFilesItCanReach` is green for the new body. The case opens with
      `unset LOOP_SLOT`: a session started as a slot child carries one, and slot 2 moves the engine's worktree to
      `.pi/worktrees/item-<n>`, where the parking step then reads a module this case never touched — measured
      2027-01-01, a worker session at slot 2.
- [x] 1.2 Run the case on HEAD and keep its output as `evidence/red-on-HEAD.log`: it fails on the patch's missing
      `new file mode` hunk. Verified by: the suite exits `1` and the log names
      `the parked patch carries the new file the child staged`.

## 2. The engine line

- [x] 2.1 `tools/loop/run.sh:467`: take the parked patch with `git -C "$sub" diff HEAD`, and say in the block's own
      comment that the object is `HEAD` so a staged addition is carried. Verified by: the case of 1.1 passes.
- [x] 2.2 Keep the untracked copy path as it stands (`tools/loop/run.sh:469-478`): a file still untracked is copied
      whole and the case asserts that copy beside the patch. Verified by: the same case, second and third assertion.

## 3. The bookkeeping the delta owes

- [x] 3.1 Raise `tests/cases/run-10.sh` in `tools/loop/layout.tsv` to the number of lines the file now holds, with the
      reason beside it. Verified by: `driver#noEngineFileExceedsItsBound` is green.
- [x] 3.2 One sentence in `guidelines/Backlog.recipes.md`, section 7e naming the object the parked patch is taken against.
      Verified by: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` are green.
- [x] 3.3 The capability delta and its scenario under `agent-issue-loop`, naming the case of 1.1. Verified by:
      `tools/check-openspec-hygiene.sh` is green and `tools/loop/evidence-check.sh <change dir> --root .` reports no
      finding.
- [x] 3.4 Keep the change's evidence under `evidence/`: the red log, the after-change log, the measure block and the
      structural checks' output. Verified by: `tools/loop/evidence-check.sh` finds every file it names.
- [x] 3.5 Rebase onto the run's base `b3463bb`: the declaration conflict in `tools/loop/layout.tsv` was re-measured (the
      row carries the merged file's 607 lines, not the larger of the two sides' 600), and the turn-bound table row this
      document states for the tail was restated to the 120 `tools/loop/loop.conf` records, because a diff touching this
      document selects `tools/check-doc-values.sh`. Verified by: `driver#noEngineFileExceedsItsBound`,
      `tools/check-doc-values.sh` and `tools/tests/check-doc-values-selftest.sh` are green.

## 4. The gate

- [x] 4.1 Run the deterministic checks the gate's own scope map selects for this diff
      (`./tools/loop/gate.sh --plan --base 5d2615212035f14726e1e9ed912251b9e35b0292`) and repair what they refuse.
- [ ] 4.2 Run `./tools/loop/gate.sh` once, detached, and copy the tally into the change's `evidence/`. Verified by:
      the gate log's last line begins `LOOP-GATE:` and reports `failures=0`.
