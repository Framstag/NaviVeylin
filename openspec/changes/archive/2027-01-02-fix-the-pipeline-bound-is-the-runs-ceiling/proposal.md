# Proposal — the pipeline's bound is the ceiling the run declares

surface: 1 row re-commanded (`tools/pr-open-count.sh`), that row's comment, 2 engine outputs, 1 issue-body line,
1 case added and 1 case widened, 1 guideline paragraph — counted on the base with `tools/look.sh 'pr-open-count'`:
8 matches in 5 files.

## Why

**Root cause.** `tools/sensors/sensors.json` declared the `pr-open-count` row's bound as its own
`"threshold": 5`, while the run's ceiling for the same quantity stands at `tools/loop/loop.conf:45`
(`LOOP_MAX_IN_FLIGHT="${LOOP_MAX_IN_FLIGHT:-20}"`). The engine compares a row against its own numeric field only
(`tools/sensors/run.sh:202` hands the row's `threshold` to the command, and
`tools/sensors/conditions/pipeline.sh:21` refuses anything that is not a number), so the alarm fired on the stale
copy: 19 open requests read as a violation against 5 and as clear against 20 (issue #1629).

**The red test.** `sensors#thePipelineBoundIsTheRunsCeiling` fails on HEAD — XML `tests=1 failures=1`
(2027-01-02T02:33:53Z), because `tools/pr-open-count.sh` is absent and the reading is taken against the registry's
number (`evidence/red-ceiling.log`). The case that reads the three pipeline rows fails on HEAD too:
`pr-open-count's command is the one the registry declares for it: expected 'tools/pr-open-count.sh', got
'tools/sensors/conditions/pipeline.sh'` (`evidence/red-forge.log`).

**The single fix.** The row's `cmd` becomes a project-side reader, `tools/pr-open-count.sh`, which reads
`LOOP_MAX_IN_FLIGHT` from the profile and runs the engine's own condition script with that ceiling; the finding the
reading emits names the bound it compared, and the item it files carries that number. The engine names no project
value (`tools/check-portability.sh` scans `tools/issues`, `tools/sensors` and `tools/loop` whole), so the reader
lives outside all three, the shape `tools/loop-quota.sh` already has.

**The requirement it serves.** `openspec/specs/backlog-sensors/spec.md` states how a row is declared and compared
but carries no requirement for the three pipeline rows issue #1179 added, so this change ADDS one: the bound of a
row that measures the run's own pipeline is the ceiling the run declares, read by the row's command. The owning
guideline section is `guidelines/BacklogTooling.recipes.md` §10 ("Portability — the engine and the project"), which
gains the rule that a bound the run declares is read through the project's command rather than copied into the
registry.

## What Changes

- The `pr-open-count` row's command is the project's reader, `tools/pr-open-count.sh`, which takes the pipeline's
  bound from the ceiling the run declares (`LOOP_MAX_IN_FLIGHT`) instead of the registry's copy.
- The finding a pipeline row emits names the bound it compared, and the item a reading files carries it.
- `guidelines/BacklogTooling.recipes.md` §10 states the rule that a bound the run declares is read through the
  project's command, in one paragraph.

## Impact

- `tools/sensors/sensors.json` — the `pr-open-count` row's `cmd` (now `tools/pr-open-count.sh`) and its comment;
  its `threshold` stays the numeric field the engine requires of every row and is never compared.
- `tools/pr-open-count.sh` — new: the reader.
- `tools/sensors/conditions/pipeline.sh` — the finding carries the bound the reading compared.
- `tools/sensors/lib.sh`, `tools/sensors/run.sh` — the finding's optional `bound`, and the filed item's
  `- **Bound**:` line read from it.
- `tools/sensors/tests/sensor-cases.sh` — the new case, and the three-row case now reads each row's declared
  command instead of asserting one script for all three.
- `guidelines/BacklogTooling.recipes.md` §10 — the rule.

Additive and reversible: nothing is deleted, and no row's reading changes except `pr-open-count`'s bound. Rollback:
revert the commit — the row returns to comparing its own `threshold` and the reader is unused.

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §10
