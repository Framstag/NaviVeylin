# Proposal — the item gate's seconds do not raise the child cap

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

`tools/loop/child.sh:35-44` computes a child's wall-clock as the larger of the floor
`LOOP_CHILD_MAX_SECONDS` (2700 s = 45 min) and what one item's gate owes `LOOP_ITEM_GATE_SECONDS`
(7200 s here). Every phase therefore runs under a two-hour cap, defeating the 45-minute child bound a
stalled phase is meant to hit. Measured 2026-12-29 on #1790 (epic #1789): the worker was cut only at the
item ceiling after polling its own gate in ten-minute sleeps, and #1551, #1790 and #1795 were cut the
same way — six hours of worker time with nothing landed (issue #1826).

Root cause in one sentence: `child_cap` takes the larger of the child floor and `LOOP_ITEM_GATE_SECONDS`,
so the item gate's clock overrides the per-child wall-clock that bounds one phase.

Evidence — red test on HEAD: `child#TheItemGateDoesNotRaiseTheChildCap` fails 1 of 1 —
XML `tests="1" failures="1" errors="0" timestamp="2026-12-29T18:28:28Z"`
(`evidence/red-on-HEAD.xml`): with `LOOP_CHILD_MAX_SECONDS=2700` and `LOOP_ITEM_GATE_SECONDS=7200`
`child_cap` answers `7200` instead of `2700`.

surface: 33 matches in 17 files — `tools/look.sh 'child_cap|TheItemGateDoesNotRaiseTheChildCap|theChildCapIsNeverBelowWhatOneItemsGateOwes' --path tools/loop`

## What Changes

- `child_cap` reads only `LOOP_CHILD_MAX_SECONDS` as its base, and a role's own
  `LOOP_CHILD_MAX_SECONDS_<ROLE>` key through the recorded bounds reader; `LOOP_ITEM_GATE_SECONDS` no
  longer raises any child.
- The old `run#theChildCapIsNeverBelowWhatOneItemsGateOwes` case is removed and replaced by the new group
  `child#TheItemGateDoesNotRaiseTheChildCap`, its row and body in `tools/loop/tests/cases/child.sh`.
- The rule's prose in `tools/loop/loop.conf`, `guidelines/Backlog.recipes.md` (the child-bound paragraph) and
  `guidelines/BacklogTooling.md` now states that the gate clock never raises a child.

## Impact

- Affected files: `tools/loop/child.sh`, `tools/loop/loop.conf`, `tools/loop/layout.tsv`,
  `tools/case-harnesses.json`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-cases.sh`,
  `tools/loop/tests/cases/run-1.sh`, `tools/loop/tests/cases/child.sh`,
  `guidelines/Backlog.recipes.md`, `guidelines/BacklogTooling.md`.
- No compiled Android code, resources or native bridge changes. Rollback: restore `child_cap`'s gate
  comparison and the previous prose and case.
