# Proposal — a conflicting request is not counted against the ceiling

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## What Changes

`tools/loop/loop.conf` counts only open pull requests the forge has not recorded as `CONFLICTING`, and still counts
`UNKNOWN`; the guideline paragraph and the spec requirement state the rule, and a case, its index arm, one mutation
and two layout bounds hold it.

## Why

**Root cause.** `tools/loop/loop.conf:45` sets `LOOP_OPEN_PRS_CMD` to
`gh pr list --limit 100 --json number --jq length`, which counts every open pull request without reading its
`mergeable` state. `tools/loop/state-queue.sh:45-58` (`loop_open_prs`) passes that one integer to `state.sh tick`,
which compares it with `LOOP_MAX_IN_FLIGHT` and refuses to start another item when the ceiling is reached
(`tools/loop/core/Tick.java:189-196`). A request the forge reports as `CONFLICTING` is therefore counted like a
mergeable one although it cannot be landed as it stands, so it holds a slot of the ceiling.

**Evidence, verified against the tree (issue #1494).** The red case `run#aConflictedRequestIsNotCounted` fails on base
`3057405d2c6ff5a9f7e456bae25094f7be928d1d` with `the tick refused a count below the ceiling: 3 pull requests awaiting a
merge, the ceiling is 3 (LOOP_MAX_IN_FLIGHT) — nothing else starts until one of them lands: expected '0', got '3'` —
XML `tests="1" failures="1"` (`2026-12-20T10:57:51Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.
With the profile's count excluding `CONFLICTING`, the same case passes — XML `tests="1" failures="0"`
(`2026-12-20T10:58:30Z`), `evidence/after-change.log` and `evidence/after-change.xml` — and its second half confirms
that an `UNKNOWN` request is still counted at the ceiling of 1.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the loop run's in-flight ceiling;
`guidelines/Backlog.recipes.md` section 7b "What an item costs, and the bounds on it" carries the paragraph this change
adds.

**Surface counted before the plan.**
surface: 1 case added, 1 index row added, 1 mutation row added (`1494.1`), 2 layout rows raised, 1 profile command and
its comment changed, 1 guideline paragraph added, 1 spec requirement with 2 scenarios —
`tools/look.sh 'LOOP_OPEN_PRS_CMD' --path tools/loop` (5 matches in 4 files) and
`tools/look.sh 'LOOP_MAX_IN_FLIGHT' --path tools/loop` (10 matches in 6 files); the census output is
`evidence/surface.log`.
