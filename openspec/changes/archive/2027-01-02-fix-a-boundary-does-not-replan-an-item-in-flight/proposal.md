# Proposal — a boundary does not re-plan an item in flight

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** `tools/loop/state-queue.sh:208-212` (`cmd_queue` on the base) builds the new `.queue`'s exclusion
set from `.items` alone (`([.items[].issue] | unique) as $handled`), while an item the run is working is recorded
in `.live` (`tools/loop/state-item.sh:33`) with a `lock`, and only closure deletes that lock and sets `ended`
(`tools/loop/state-item.sh:584`). The item is in `.live`, not yet in `.items`, so a boundary re-read (#1486) writes
it back into `.queue` inside its own lifetime.

**Evidence, verified against the tree (issue #1511).** The red case
`run#aBoundaryDoesNotReplanAnItemInFlight` fails on base `4c6f53db22c1a7eff5cb956864e5a446d56dfb80` with the guard
absent: `the boundary does not queue the item the run holds in flight: … expected '22', got '21,22'` — XML
`tests="1" failures="1"` (`2027-01-02T19:49:30Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. After
the fix the same case passes — XML `tests="1" failures="0"` (`2027-01-02T19:49:39Z`), `evidence/after-change.log`
and `evidence/after-change.xml`. The revert-check mutation `1511.2` reddens it again and restores green —
`evidence/mutation-1511-2.log`.

**The item's recorded decision.** The gate's fast-tier step had refused this change's set on a 3 888.58 s
projection at 2 workers against the 3 000 s ceiling, with zero failing case; the recorded option (1) is honoured by
running the gate with `LOOP_SELFTEST_SET_MAX_SECONDS=20000` (`.pi/loop-env.sh`), above the projection, so the
inputs the change moved are priced rather than refused.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop state's record and
queue write; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the paragraph
this change adds, beside the #1472 and #1488 boundary paragraphs.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 1 engine file edited (`state-queue.sh`), 1 mutation record added, 2
layout rows' bounds raised (`state-queue.sh`, `tests/cases/run-9.sh`), 1 guideline paragraph added, 1 capability
delta — `tools/look.sh 'already recorded is never queued again|cmd_queue|aBoundaryDoesNotReplan'`
(`LOOK: 28 matches in 21 files`).

## What Changes

1. **`cmd_queue` excludes the items the run holds in flight.** The exclusion set becomes the issues in `.items`
   plus the issues of active `.live[]` rows (`lock != null`), so a boundary re-read never re-queues an item whose
   child is still running.
2. **The refusal is recorded.** For each candidate this write drops because the run holds it in flight and it is
   not already in `.items`, the write emits `queue: refused #<issue> — the run holds it in flight` through
   `loop_note`; the pre-screen discards the verb's stdout, so stderr is where the record survives.
3. **The rule is stated once in the guideline and once in the capability delta**, with the guard
   `run#aBoundaryDoesNotReplanAnItemInFlight` and the mutation `tools/loop/tests/loop-mutations.sh` 1511.2.
