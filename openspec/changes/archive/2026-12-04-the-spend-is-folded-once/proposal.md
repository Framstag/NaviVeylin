# Proposal — the item's spend is folded once, in the core

## Why

One shell function, `child_usage_json` in `tools/loop/state.sh` (249 lines, called once at `:1061`), folds a child's
event stream in `jq` — turns, tokens, the context worst case, tool calls, per role and per phase, and the share after
the item's first gate. It is the largest single block of the stringly protocol, and the report reads its answer as
`metrics.*`. Two of those figures are a `max` over a stream, the kind of expression that is right until a rotation
changes the stream's shape: a rotated record is a lower bound, and a re-summed one reports a smaller maximum silently.

The earlier reading of this — a re-sum at 47 `report.sh` call sites — predates `the-print-sites-are-converted` and
is not the tree: the report's lines already read the folded answer. Measured 2026-12-04: no guideline re-sums a
transcript either.
`loop-protocol-core-in-java` (#891) moved the run's state and a child's verdict into `tools/loop/core/`; this is the
last of the three values the recorded decision on #908 splits into items of their own.

## What Changes

- **`Spend.java`** — one fold per item's event stream, answering turns, tokens, the context worst case, tool calls,
  the per-role and per-phase split, the share after the item's first gate, and a `rotation` field.
- **`report.sh`'s spend lines read the verb** and are byte-identical on a fixture stream; the line gains the rotation
  note where the verb names one, in the wording the rotated child stream already uses.
- **The boundary does not move.** Every script keeps its command line, its exit codes and its human output.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. `agent-issue-loop` gains one requirement: the spend is folded once by the core.

## Impact

Code: `tools/loop/core/Spend.java` (new), `tools/loop/core/LoopCore.java`, `tools/loop/report.sh`,
`tools/loop/tests/loop-cases.sh` (two Java cases).

Guidelines: none. `guidelines/Build.md` §10k is a stub for the route-row census (`BuildNative.md` §10k) and states
nothing about a spend; a grep of `guidelines/` on 2026-12-04 finds no recipe that re-sums an event stream.

Rollback: revert the commit; the report's lines are unchanged, so the rollback point is any task boundary.

LOOP-ROUTE: guidelines/Backlog.md §7
