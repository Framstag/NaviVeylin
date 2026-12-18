# Tasks — a run's lock and state are slot-scoped

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
`guidelines/Backlog.recipes.md` for the lock paragraph that changes, and `openspec/specs/agent-issue-loop/spec.md`
for the requirement the delta modifies.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/state.sh` — the case `state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`: slot 1
      locks `lock`, slot 2 locks `lock-2` and writes `run-2.json` beside slot 1's `run.json`, and a second run in
      slot 1 is still refused with exit 5.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'state#aSecondSlotsRunIsNotRefusedByTheFirstsLock'`
      fails on HEAD with `loop: lock: unknown argument --slot` — `evidence/red-on-HEAD.xml`,
      `evidence/red-on-HEAD.log`.
- [x] 1.2 `tools/loop/tests/cases/state.sh` (`loop_shell_cases`) and `tools/loop/tests/loop-case-index.sh` — one
      row and one arm for the case.
      Verify: `bash tools/loop/tests/loop-selftest.sh --list` names it.

## 2. The slot-scoped lock, state and worktree

- [x] 2.1 `tools/loop/lib.sh` — `LOOP_SLOT` (default 1), the `loop_slot_set` helper, and the slot suffix in
      `loop_resolve` for `run-<n>.json`, its events file and `.pi/worktrees/item-<n>` (suffix applied once).
      Verify: `tools/loop/tests/loop-selftest.sh --case state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`.
- [x] 2.2 `tools/loop/state.sh` — `--slot <n>` on every command, `LOCK_FILE` and `RUNS_DIR` slot-suffixed for
      n>1, ceiling check against `LOOP_SLOTS`, and "one run per slot" refusal messages.
      Verify: the red case passes, and `state#secondRunRefusesWithExit5` and `state#aDeadOwnersLockIsTakenOver`
      still pass.
- [x] 2.3 `tools/loop/run.sh` — `--slot <n>` accepted before `loop_resolve`, validated against `LOOP_SLOTS`, and
      every `worktree.sh` call routed through `loop_worktree` with `--slot "$LOOP_SLOT"`.
      Verify: `tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` and the state case.
- [x] 2.4 `tools/loop/worktree.sh` — export the given slot through `loop_slot_set` so its `state.sh` calls read the
      slot's state, and `tools/loop/tests/cases/worktree.sh` — the second-slot tree case initializes slot 2's state.
      Verify: `tools/loop/tests/loop-selftest.sh --case worktree#aSecondSlot...` — the existing worktree slot
      cases stay green (`--files tools/loop/worktree.sh`).

## 3. Bookkeeping the tables and the records

- [x] 3.1 `tools/loop/layout.tsv` — restate the bounds of the six files the delta grows (`lib.sh`, `run.sh`,
      `state.sh`, `worktree.sh`, `tests/cases/state.sh`, and `tests/loop-case-index.sh` if its length moved) and add
      `loop_slot_set` to `lib.sh`'s owns cell.
      Verify: `driver#noEngineFileExceedsItsBound` and `driver#anOwnedFunctionIsInItsOwnersFile`.
- [x] 3.2 `tools/loop/shared.tsv` — declare `LOOP_SLOT` and `loop_slot_set`.
      Verify: `driver#theSharedNamesAreDeclared`, `driver#aNameAssignedTwiceIsRefused` and
      `driver#anUndeclaredReadIsRefused`.
- [x] 3.3 `tools/loop/tests/loop-mutations.sh` — add record `1402.1` and refresh the four anchors the delta moves
      (18.2, 18.4, 1264.1, 892.1).
      Verify: `mutation#everyDeclaredRecordApplies`.
- [x] 3.4 `guidelines/Backlog.recipes.md` — the lock paragraph names the slot, `lock-<n>`, `run-<n>.json` and
      `runs-<n>/`.
      Verify: `tools/check-doc-routes.sh` and the route line `LOOP-ROUTE: guidelines/Backlog.recipes.md §7e`.

## 4. Evidence, classification and archive before the gate

- [x] 4.1 Copy the red-on-HEAD XML/log and the focused-case XML/logs into `evidence/` and the item's evidence
      directory; run `tools/loop/evidence-check.sh <change> --root .`.
- [x] 4.2 Add this change's new requirement-scenario id to `tools/feature-list/specs.json` if the delta introduces
      one; archive the change with `openspec archive --yes`.
- [x] 4.3 Run the gate once: `./tools/loop/gate.sh`; record its `LOOP-GATE:` line and stop.
