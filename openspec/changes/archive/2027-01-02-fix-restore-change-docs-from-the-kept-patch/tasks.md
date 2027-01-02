# Tasks — a tier-B item's change documents are restored from its kept patch

Reference: `proposal.md` for the root cause and the evidence, and `guidelines/BacklogWorkflow.md` §6 for the
section that owns the readiness verdict.

## 1. The restore in the worktree engine

- [x] 1.1 `tools/loop/worktree.sh` — add `extract_patch_file` (one file's bytes out of a kept patch),
      `repair_change_docs` (restore each change document the live directory lacks, under the change's live name) and
      `cmd_repair` (the `repair <issue> [change]` command), plus the usage line and the `repair)` case arm.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prescreen#theRepairEntryPointRestoresTheChangeDocs'`.

## 2. The pre-screen restores before it reads

- [x] 2.1 `tools/loop/prescreen.sh` — before the tier-B readiness read, when the screen will write, run
      `worktree.sh repair <issue> <change>` so the checker reads a change the kept patch has restored.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prescreen#theKeptPatchRestoresTheChangeItsReadinessRefused'`.

## 3. The entry point for a person

- [x] 3.1 `tools/loop/run.sh` — the `--repair <issue>` argument, delegating to `loop_worktree repair` and stopping
      before a run starts.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prescreen#theRepairEntryPointRestoresTheChangeDocs'`.

## 4. Cases and the engine's bookkeeping

- [x] 4.1 `tools/loop/tests/cases/prescreen.sh` — the two cases above and their `loop_shell_cases` rows.
- [x] 4.2 `tools/loop/tests/loop-case-index.sh` — the two dispatch arms.
- [x] 4.3 `tools/loop/layout.tsv` — raise the bounds of `worktree.sh`, `prescreen.sh`, `run.sh` and
      `tests/cases/prescreen.sh`, and add the three new owners to `worktree.sh`'s row.
- [x] 4.4 `tools/loop/shared.tsv` — `worktree.sh` reads `loop_change_family` and `loop_change_path`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `--case 'driver#theSharedNamesAreDeclared'` and `--case 'driver#anOwnedFunctionIsInItsOwnersFile'`.

## 5. The mutation that proves the restore is load-bearing

- [x] 5.1 `tools/loop/tests/loop-mutations.sh` — record `1737.1`, which no-ops the pre-screen's repair call.
      Verify: `bash tools/loop/tests/loop-mutations.sh --files tools/loop/prescreen.sh` names `1737.1` red then green.

## 6. Evidence and archive

- [x] 6.1 Copy the case and mutation runs into the change's `evidence/` directory and the item's evidence directory.
- [x] 6.2 Classify the delta's ids in `tools/feature-list/specs.json` (none new: `agent-issue-loop` is already
      classified) and archive the change so the gate measures the tree the archive merged.
