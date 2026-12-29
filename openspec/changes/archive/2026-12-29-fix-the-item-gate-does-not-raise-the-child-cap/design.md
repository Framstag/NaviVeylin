# Design — the item gate's seconds do not raise the child cap

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Root cause

`tools/loop/child.sh:35-44` defines `child_cap` as the larger of `LOOP_CHILD_MAX_SECONDS` and
`LOOP_ITEM_GATE_SECONDS`. The two settings bound different things: the child wall-clock bounds one agent
phase, while the item gate clock bounds the gate the run executes outside the child. With the recorded
`2700` floor and `7200` gate every child was capped at 7200 s, so a worker that should have been ended
for stalling instead polled its gate until the item ceiling took it (issue #1826).

## Fix

`child_cap [role]` reads the floor `LOOP_CHILD_MAX_SECONDS` (default 2700 s), sanitises it as before, and
when a role is given reads that role's own `LOOP_CHILD_MAX_SECONDS_<ROLE>` through the same recorded
bounds reader that serves the per-role turn and context bounds (`loop_core bounds`). It never reads
`LOOP_ITEM_GATE_SECONDS`. The role's own key is the only thing that may raise one role above the floor.

## Blast radius

Only the shell loop's child cap and its own suite: `tools/loop/child.sh`, `tools/loop/loop.conf`,
`tools/loop/layout.tsv` (the bound for the two added comment lines), `tools/case-harnesses.json`, the
loop case index/cases, and the two guideline files stating the rule. The item-floor rule that
`LOOP_ITEM_FLOOR_MINUTES` must not be recorded below `LOOP_ITEM_GATE_SECONDS` is untouched.

## Alternatives eliminated

- **Keep the larger-of rule and reduce `LOOP_ITEM_GATE_SECONDS`** — the gate genuinely outlasts a child
  phase, so lowering the gate's number would reintroduce the #663 cuts at the item floor; the two clocks
  measure different things.
- **Raise `LOOP_CHILD_MAX_SECONDS` globally** — that removes the per-phase stall bound the engine's
  `LOOP_CHILD_STALL_MAX_SECONDS` and context bounds rely on, and gives every role an unnecessary two
  hours instead of letting only a role that needs more opt in through its own key.

## Open decisions

none

## Rollback

Restore `child_cap`'s comparison against `LOOP_ITEM_GATE_SECONDS`, the two guideline statements and the
old `run#theChildCapIsNeverBelowWhatOneItemsGateOwes` case; no state or persistent data is written.
