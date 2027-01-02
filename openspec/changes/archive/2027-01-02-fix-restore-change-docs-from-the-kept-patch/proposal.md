# Proposal — a tier-B item's change documents are restored from its kept patch

- LOOP-ROUTE: guidelines/BacklogWorkflow.md §6

## Why

**Root cause.** The pre-screen's tier-B readiness read is of the live source tree only. When the change directory
the item names carries no `design.md`, `tools/check-change-readiness.sh:105` records `change-unreadable`, and
`tools/loop/prescreen.sh:1001` turns that verdict line into the item's refusal. The documents a killed attempt
wrote are kept in the item's own patch — `keep_leftovers` writes them under the item directory and
`loop_leftover_patch_of` (`tools/loop/lib.sh:1174`) names the file — and that patch is applied only at `start-item`
(`resume_from_leftover`, `tools/loop/worktree.sh`), after the pre-screen has already excluded the item. So a tier-B
item whose documents survive only in its kept patch is refused at every pass and can never start, and each such item
costs a hand pass: restore the documents, add the two declaration lines the checker wants, drop the duplicate
archive.

**Evidence, verified against the tree.** The change's own delta is proven by two new cases in
`tools/loop/tests/cases/prescreen.sh`:

- `prescreen#theKeptPatchRestoresTheChangeItsReadinessRefused` deletes a prepared change's documents, keeps them in
  the item's `leftover-from-killed-run.patch`, and reads the pre-screen: on HEAD the item is refused
  `change-unreadable` (no eligible item, exit 3); with the restore it is `eligible`, the four documents are back
  under the change's live name, and no archived twin is recreated.
- `prescreen#theRepairEntryPointRestoresTheChangeDocs` runs `run.sh --repair 31` and asserts the documents are
  restored and the restore says what it restored.

The red case is the first. Mutation `1737.1` (`tools/loop/tests/loop-mutations.sh`) replaces the pre-screen's repair
call with a no-op and the first case goes red; restore, and it is green again.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement "A change the item names
is handed to its worktree" owns the readiness verdict that refuses an unreadable change; the guideline section
`guidelines/BacklogWorkflow.md` §6, "How an item becomes work", names that verdict and the `change-unreadable`
vocabulary.

**The single fix.** Restore a change's documents from the item's kept patch when the live directory has none, before
the readiness check reads it, and give a person the same restore through one entry point. No second mechanism: the
restore writes only the paths the patch carries, under the change's live name (the one `loop_change_path` derives by
stripping the archive's date prefix), and touches no label and no archive.

surface: 2 cases added, 1 mutation record, 8 files changed — `./tools/loop/measure.sh --base 3fb32fee8bf8f346bb7d2f9be8b2814e64c68136`

## What Changes

- `tools/loop/worktree.sh` — `extract_patch_file` (the bytes of one `/dev/null` → `b/<path>` diff), `repair_change_docs`
  (restore each document the live change directory lacks, under the change's live name, even when the patch names its
  archived twin), `cmd_repair` (the `repair <issue> [change]` command and its usage line).
- `tools/loop/prescreen.sh` — before the tier-B readiness read, and only when the screen will write, run
  `worktree.sh repair <issue> <change>`; the restore's lines go to the screen's stderr.
- `tools/loop/run.sh` — the `--repair <issue>` entry point for a person, delegating to `loop_worktree repair` and
  stopping; it is not a run.
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv`, `tools/loop/tests/loop-case-index.sh`,
  `tools/loop/tests/loop-mutations.sh` — the bookkeeping: raised bounds, the two new owners, the new callers, the two
  case arms and the mutation record `1737.1`.

## Impact

Additive; no existing behaviour changes. The pre-screen writes four documents into the source tree it already reads,
and only when they are absent. Rollback is the removal of the repair call and the three functions. No device, no
native code, no manifests.

## Not claiming

It does not decide a design question and does not touch a change's plan once it exists; a change whose documents the
patch does not carry is still refused `change-unreadable`. It never writes `agent/eligible` — the repair writes files
only, and the ordinary selection path owns the label.
