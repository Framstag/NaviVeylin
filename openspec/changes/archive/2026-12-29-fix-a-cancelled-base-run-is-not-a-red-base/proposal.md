# Proposal — a cancelled base run is not a red base

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed ✗.** The start's base-CI check (`tools/loop/run.sh:1036-1049`) reads `LOOP_BASE_CI_CMD` and treats every
answer except `success`, `passing`, `''` and `skipped` as a red base. GitHub answers `cancelled` for a run a newer
merge superseded, so a cancelled run stopped the loop at exit 3 with `base-ci-red` and the message
"the base's own CI is red (cancelled)" while the base was merely superseded (measured 2026-12-29 draining four PRs by
hand).

**Root cause, one sentence.** The base-CI case arm admits only `success|passing` and `''|skipped`, so a `cancelled`
conclusion — a superseded pipeline that holds no opinion on the base — falls into the `*` red-base refusal.

**The red test, on base `1b59c260313b1201c4e77a286da398ab35e1a94f`.** `run#aCancelledBaseRunIsNotARedBase` in
`tools/loop/tests/cases/run-10.sh` fails on the base (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`,
2026-12-29T08:01:45Z; tests=1 failures=1):

```
run#aCancelledBaseRunIsNotARedBase|   a cancelled base run is not a red base: the run starts: expected '0', got '3'
FAIL run#aCancelledBaseRunIsNotARedBase
```

**Owning requirement.** `agent-issue-loop`, added requirement "A base whose own CI answers no opinion does not
refuse the start" (the shipped spec carried no requirement for the base-CI check added by #1353).

**Surface.** `tools/look.sh "base_ci_cmd|LOOP_BASE_CI_CMD|base's own reading" --path tools` prints
`LOOK: 8 matches in 3 files` after the added case: `tools/loop/run.sh`, `tools/loop/loop.conf`, and the new case in
`tools/loop/tests/cases/run-10.sh`. One case added, no existing case rewritten; one engine arm changed.

## What changes

- `tools/loop/run.sh:1041` notes `cancelled` beside `''|skipped` instead of refusing it; `failure`, `timed_out` and
  `startup_failure` stay refusals.
- `tools/loop/loop.conf:60-71` states the cancelled reading beside the empty/skipped one.
- `guidelines/Backlog.recipes.md` section 7d states the base-CI reading rule beside the start pre-flight.
- `run#aCancelledBaseRunIsNotARedBase` asserts both halves: cancelled starts and notes, failure still stops at exit 3.

## Impact and rollback

Additive to the engine's behaviour: `tools/loop/run.sh`, `tools/loop/loop.conf`,
`tools/loop/tests/cases/run-10.sh`, `tools/loop/tests/loop-case-index.sh`,
`tools/loop/tests/loop-mutations.sh`, `guidelines/Backlog.recipes.md` and the `agent-issue-loop` delta. No compiled
file and no Android module changes. Rollback is restoring the `''|skipped)` arm at `tools/loop/run.sh:1041`; the new
case then fails again with `expected '0', got '3'`.
