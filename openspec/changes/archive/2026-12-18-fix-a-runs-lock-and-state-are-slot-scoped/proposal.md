# Proposal — a run's lock and state are slot-scoped

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Why

**Root cause.** The loop's run identity is still repository-wide: `tools/loop/state.sh:144` sets
`LOCK_FILE="$STATE_DIR/lock"`, `tools/loop/state.sh:1700` and `tools/loop/state.sh:1704` refuse a second run with
"one run per repository", and `tools/loop/lib.sh:215` derives one `run.json` (and `:216` one
`.pi/worktrees/loop`) for the whole repository. `tools/loop/run.sh` takes no `--slot`, so even though
`tools/loop/worktree.sh:46-66` and `LOOP_SLOTS` at `tools/loop/loop.conf:1346` already give a second slot its own
tree, the second run is refused by the first slot's lock before it can create or use that tree. A run waiting on its
gate therefore idles every other item in the repository.

**Evidence, verified against the tree (issue #1449).** `tools/look.sh 'one run per repository|LOCK_FILE|--slot|LOOP_SLOTS' --path tools/loop`
prints 32 matches in 7 files, including `tools/loop/state.sh:144`, `:1700`, `:1704`, and `tools/loop/lib.sh:215-216`.
`tools/loop/run.sh:76-100` parses no `--slot`. The red case
`state#aSecondSlotsRunIsNotRefusedByTheFirstsLock` fails on HEAD (`tests="1" failures="1"`, timestamp
`2026-12-18T14:51:46Z`, `evidence/red-on-HEAD.xml` and `evidence/red-on-HEAD.log`): with slot 1's lock held, slot 2's
`lock --slot 2` is refused with `loop: lock: unknown argument --slot`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` §"Requirement: One run at a time holds
the repository" (`:1927`) states the repository-wide lock contract; the lock paragraph of `guidelines/Backlog.recipes.md` (`:2237`)
carries the paragraph that explains the lock a run takes. The delta modifies that requirement to a slot-scoped lock
and adds the scenario `state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`.

**Surface counted before the plan.** 32 matches in 7 files (`tools/look.sh 'one run per repository|LOCK_FILE|--slot|LOOP_SLOTS' --path tools/loop`): 1 case added, 1 mutation record added, 4 mutation patterns refreshed, 2 shared-name rows added, and 6 `layout.tsv` bounds restated for the engine and test files the delta grows.

## What changes

- `tools/loop/lib.sh` — `LOOP_SLOT` (default 1) and the `loop_slot_set` helper; slot n>1 resolves
  `run-<n>.json`, `run-<n>-events.jsonl` and `.pi/worktrees/item-<n>` once, so inherited children keep the same paths.
- `tools/loop/state.sh` — every command takes `--slot <n>`, slot n>1 uses `lock-<n>` and `runs-<n>/`, and the
  refusal messages say "one run per slot".
- `tools/loop/run.sh` — `--slot <n>` is accepted and validated against `LOOP_SLOTS`; every `worktree.sh` call gets
  `--slot "$LOOP_SLOT"`.
- `tools/loop/worktree.sh` — exports the slot it was given through `loop_slot_set` so the `state.sh` calls it makes read the slot's own state.
- `tools/loop/tests/cases/worktree.sh` — the second-slot tree case initializes slot 2's state, because slot 2's
  worktree now reads `run-2.json` rather than slot 1's state.
- `tools/loop/tests/cases/state.sh`, `tools/loop/tests/loop-case-index.sh` — the new case and its dispatch arm.
- `tools/loop/tests/loop-mutations.sh` — mutation record `1402.1` plus the four patterns whose anchors the new
  `loop_worktree` call and the restated `run.sh` bound move (18.2, 18.4, 1264.1, 892.1).
- `tools/loop/layout.tsv`, `tools/loop/shared.tsv` — restated bounds, `loop_slot_set` ownership and the shared rows
  `LOOP_SLOT` and `loop_slot_set`.
- `guidelines/Backlog.recipes.md`, the lock paragraph — it says slot, `lock-<n>`, `run-<n>.json` and `runs-<n>/`.
- `openspec/specs/agent-issue-loop/spec.md` (via this change's delta) — requirement and scenario above.

Additive to the loop's contract; rollback is reverting the change's commit, which restores the single
repository-wide lock and state path.

## Impact

`tools/loop/**` only; no Android, native, build or device surface is touched. The loop self-test
(`tools/loop/tests/loop-selftest.sh`) is the gate.
