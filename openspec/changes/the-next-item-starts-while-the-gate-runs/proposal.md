<!-- reconstructed: 2026-12-18 from issue #1402, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# A run holds its only slot through every wait, so a gate, a review round and a merge poll idle the whole loop

## Why

## Container — split into two children (reshaped 2026-12-18)

The loop's lock and state live in one per-repository slot (`tools/loop/state.sh:144`), so a run is a repository
that idles through every gate, review round and merge poll. The item is wider than one change and is held here as
a container with two Task children, each item-shaped:

1. **#1449 — A run's lock and state are repository-wide, so a second slot is refused by the first's lock**
   - Per-slot lock (`$STATE_DIR/lock-<n>`), per-slot state (`run-<n>.json`, `runs-<n>/`), `run.sh --slot <n>` passed
     to `state.sh lock|init` and every `worktree.sh` call.
   - Cause: `tools/loop/state.sh:144` (`LOCK_FILE="$STATE_DIR/lock"`), `tools/loop/state.sh:1680-1708`,
     `tools/loop/lib.sh:215`, `tools/loop/run.sh:76-97`.
   - Case: `state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`. Branch

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1402 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-next-item-starts-while-the-gate-runs`.
