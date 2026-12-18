# A stale branch is a row

LOOP-ROUTE: guidelines/BacklogTooling.md §9

## Why

The loop keeps every branch whose patch the base does not carry — that rule is what stops it losing work, and it is
also the only thing that happens to a branch. Nothing measures the population: not its size, not its age, not whether
its item is still open, not whether its patch has landed since by another route.

Measured on 2026-12-17: `origin` carries **26 branches, 14 of them `fix/issue-*`**, and the run's own exit sweeps report
`36 kept (carries work the base does not have)` — and `147 kept` earlier the same night. `tools/sensors/conditions/`
holds four conditions and none of them reads a branch; `pr-conflicts` watches open *requests*, which a kept branch may
never have had, and `worktree.sh prune-landed` is a **writer** that removes what it can and reports a count in a log
line nobody reads twice.

## What changes

1. **A `stale-branch` row** in `tools/sensors/sensors.json` and a condition script beside the other four, reading
   `git for-each-ref` for every branch the run keeps — its head's age, the item number its name carries, whether the
   tracker still holds that item open, and whether the base already carries its patch.
2. **One issue per stale branch** (fingerprint `branch`): the row's subject is the branch, and the action a person takes
   is per branch — land it or delete it.
3. **A closure that needs no person**: a row whose branch is gone, or whose patch the base now carries, closes itself at
   the next iteration. That is `prune-landed`'s reading, taken by a reader instead of a writer.
4. **The bound is a recorded figure** — an age in days, in the registry, with the measurement that chose it beside it.

## Impact

- `tools/sensors/sensors.json` (the row), `tools/sensors/conditions/stale-branch.sh` (the reader), and the two cases in
  `tools/sensors/tests/sensor-cases.sh`.
- Nothing in the loop changes: the sensor reports, `worktree.sh prune-landed` keeps removing what it may, and the item a
  filed issue becomes is a person's to process — a sensor-filed issue is never eligible on creation.

## surface

surface: one iteration's rows over today's repository — `bash tools/sensors/run.sh --only stale-branch --dry-run`
