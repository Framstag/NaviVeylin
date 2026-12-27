# Tasks: fix-a-case-mutates-the-live-engine

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/mutation.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `mutation#theLiveEngineIsNeverTheTarget`: it reads every case file under `tools/loop/tests/cases/` and
      fails when one aims the mutation harness at `$LOOP_ENGINE` without `--check`. Registers the name in the
      file's case list and in the dispatch table.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'mutation#theLiveEngineIsNeverTheTarget'` — red
      with the fix reverted (`evidence/red-on-HEAD.log`), green with it in place (`evidence/after-restore.log`).
- [x] 1.2 `tools/loop/layout.tsv` — raise the `tests/cases/mutation.sh` and `tests/loop-case-index.sh` rows
      with `tools/gen-layout-table.sh`, so the new case and its arm fit their bounds.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` passes.

## 2. The fix

- [x] 2.1 `tools/loop/tests/cases/mutation.sh` — copy the engine into the case's own scratch tree
      (`cp -a "$LOOP_ENGINE" "$engine"`, `tools/loop/tests/cases/mutation.sh:47`) and pass
      `--engine "$engine"` (`tools/loop/tests/cases/mutation.sh:50`), never `$LOOP_ENGINE`.
      Verify: `mutation#aSetOverItsBudgetIsRefused` and `mutation#theLiveEngineIsNeverTheTarget` pass, and the
      revert of the argument reddens the guard (`evidence/red-on-HEAD.log`).

## 3. The delta and the prose

- [x] 3.1 `openspec/changes/fix-a-case-mutates-the-live-engine/specs/agent-issue-loop/spec.md` — add the
      requirement "A loop self-test case never aims the mutation harness at the live engine" with the scenario
      the case names.
      Verify: `bash tools/check-openspec-hygiene.sh`.

## 4. Evidence

- [x] 4.1 Copy the revert-check logs and the focused case runs into `evidence/` and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-a-case-mutates-the-live-engine --root .`.
      Verify: `evidence-check: PASS` (`evidence/evidence-check.log`).
