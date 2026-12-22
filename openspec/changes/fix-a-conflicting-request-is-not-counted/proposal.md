# Proposal — a conflicting request is not counted against the in-flight ceiling

## Why

**Observed ✗.** `tools/loop/loop.conf:45` sets `LOOP_OPEN_PRS_CMD` to
`gh pr list --limit 100 --json number --jq length`, which counts every open pull request, including one the forge
has recorded as `CONFLICTING`. `tools/loop/state-queue.sh:45` (`loop_open_prs`) turns that command's integer into
the count, and `tools/loop/core/Tick.java:189` stops the run when `openPrs >= inFlightMax`. A conflicting request
therefore holds a slot against `LOOP_MAX_IN_FLIGHT` although the run has no route that can land it.

**Root cause, one sentence.** The project's open-pull-request count command discards the `mergeable` field that
`tools/sensors/conditions/pr-conflicts.sh:18` already reads, so the ceiling cannot distinguish a request that is
recorded as conflicting from one a route can land.

**The red test, on HEAD.** `run#aConflictedRequestIsNotCounted` in
`tools/loop/tests/cases/run-9.sh` feeds the stub forge one `CONFLICTING`, one `UNKNOWN` and one `MERGEABLE`
request and asks `state.sh tick --in-flight-max 3` to start item 21. It fails on the base commit
`0f82111193d0cdf307327eaca60d24f969b8a6d5`:

```
FAIL run#aConflictedRequestIsNotCounted
the tick refused a count below the ceiling: 3 pull requests awaiting a merge, the ceiling is 3 (LOOP_MAX_IN_FLIGHT) — nothing else starts until one of them lands: expected '0', got '3'
loop-selftest: 1 of 1 cases failed
```

(`evidence/red-on-base.log`, `evidence/red-on-base.xml`, 2026-12-19T16:56:47Z; tests=1 failures=1.)

**Owning requirement.** `agent-issue-loop` — the new requirement "A conflicting request does not hold the in-flight
ceiling" (`specs/agent-issue-loop/spec.md` in this change), whose scenarios are the case above.

**Owning guideline section.** `guidelines/Backlog.recipes.md` section 7b "What an item costs, and the bounds on it" —
this change adds the ceiling's counting rule there because the document states the loop's bounds and did not yet
state what the in-flight bound counts.

## What changes

1. **`tools/loop/loop.conf:45`** — `LOOP_OPEN_PRS_CMD` asks for `number,mergeable` and counts only requests whose
   `mergeable` is not `CONFLICTING`:
   `gh pr list --limit 100 --json number,mergeable --jq [.[]|select(.mergeable!="CONFLICTING")]|length`.
   `UNKNOWN` is not `CONFLICTING`, so a state the forge has not computed yet remains counted. The jq expression has
   no spaces because `loop_open_prs` word-splits the profile value, so one token must reach `--jq`.
2. **`tools/loop/loop.conf:32-41`** — the comment above `LOOP_MAX_IN_FLIGHT` records that the ceiling now counts
   only requests that are not recorded as conflicting, and that `UNKNOWN` is not treated as a conflict.
3. **`tools/loop/tests/cases/run-9.sh`** and **`tools/loop/tests/loop-case-index.sh`** — the guard case
   `run#aConflictedRequestIsNotCounted`, declared and dispatched.
4. **`tools/loop/tests/loop-mutations.sh`** — record `1494.1` restores the unfiltered count and proves the guard
   case fails.
5. **`guidelines/Backlog.recipes.md` section 7b** — the paragraph that states what the in-flight ceiling counts.
6. **`openspec/specs/agent-issue-loop/spec.md`** — the requirement and its two scenarios are merged by archive.

## Impact

LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

The loop's project profile (`tools/loop/loop.conf`), its shell cases and mutation records, one guideline section
and the `agent-issue-loop` capability spec. No engine script, core class, Android module or native source changes.
The fix is additive to the count and breaking to none: rollback restores the previous `LOOP_OPEN_PRS_CMD` line and
removes the case, mutation record and requirement.
