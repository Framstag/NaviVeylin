# Design — land the core one verb at a time

## Context

The typed core is already built, compiled once per source digest and unit-tested (`tools/loop/core/`, 22 `core#`
cases). The seven stalled changes try to move five protocol values (state, verdict, bounds, spend, budget, events,
print sites, guards) in one programme with serial dependencies. Constraints:

- Every script keeps its CLI, exit codes and human output; the 784-case suite stays one harness.
- The core cannot own supervision (fork, process group, kill tree); that stays shell by design.
- Each slice must be shippable by one loop item in one session.

## Goals / Non-Goals

**Goals:** a landing order measured by a falling `jq` count and unchanged cases; stalled big changes retired as
slices land; each slice ≤3 tasks.

**Non-Goals:** moving supervision into the JVM; changing the state file or event vocabulary in this change (other
slices do); reducing the suite's wall clock (the-gate-owes-the-fast-tier owns that).

## Decisions

### D1 — Slice by script, not by protocol value

Alternatives:

- **Slice by value across all scripts** (rejected): the `the-bounds-spend-and-budget-are-typed` shape — a change wide
  enough to need five scripts green at once and 23 tasks.
- **One big rewrite of all protocol values** (rejected): 32 tasks, 0 done in 10 days, and no landing in between.

Chosen: one slice is one script's one computation; the protocol value's other scripts follow as separate changes.

### D2 — The existing core verb is the only new dependency

Alternatives:

- **New core verbs as the first slice** (rejected): a slice cannot be green on its own and proves no boundary kept.
- **Keep the shell and only add core helpers later** (rejected): that is the present state.

Chosen: use a verb the core already exposes; a missing verb is its own preceding slice with its own `core#` cases.

### D3 — A slice closes the stalled change it completes, or reshapes it

Alternatives:

- **Leave all seven open as a programme** (rejected): they are the reason nothing lands; 0/124 tasks in 10 days.
- **Close all seven up front** (rejected): their requirements are still owed.

Chosen: each slice names the stalled change it contributes to and either closes it with the slice's commit or
re-cuts it to the remaining scripts, one task per slice.

## Risks / Trade-offs

- **A script's jq expression resists a verb's current output shape** → extend the verb with a typed field and a
  `core#` case in the same slice; if that makes the slice exceed three tasks, land the verb extension first, as its
  own slice.
- **The report's output changes by a byte** → the `report#` cases assert exact lines; the slice must be green on the
  unchanged cases before the human line is declared equal.
- **The stalled changes' requirements get lost** → the slice that closes one cites the shipped requirement it now
  satisfies in its archive record.

## Migration Plan

1. First slice in this change: `report.sh` spend lines → `spend`; cases unchanged; `jq` count 76 → 0 for those lines.
2. Each following slice is a new change (`the-prescreen-verdict-reads-the-core`, etc.), named as it lands.
3. Update `guidelines/Backlog.md` §7 and `guidelines/Backlog.recipes.md` §7c with the one-slice rule.

Rollback: revert the slice's commit; the shell computation returns and its cases stay green.

## Verification

- `report#` cases before/after are identical and green; `core#` cases prove the verb output;
  `grep -c 'jq ' tools/loop/report.sh` falls to the number of non-spend sites (recorded in evidence).
- One mutation record in `tools/loop/tests/loop-mutations.sh` makes the verb's field wrong and requires a `report#`
  case to fail; restore and rerun green.
- No visual requirement and no device surface; no Gradle-compiled target changes.

## Open decisions

none
