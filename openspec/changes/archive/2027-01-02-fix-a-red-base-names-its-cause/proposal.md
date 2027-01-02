# Proposal — a red base names the cause it read

LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Observed ✗.** The start's base-CI check (`tools/loop/run.sh:1076-1087`) reads `LOOP_BASE_CI_CMD` and, on a red
conclusion, stops the run at exit 3 with `base-ci-red reading=failure`. The reading is one word, so the refusal names
nothing of the cause: a reader re-derives the failing job, step and test from the pipeline log by hand. Measured
2027-01-02: slot 1 spent ~50 minutes refusing at exit 3 in eight attempts (`run.sh exited 3 after 110–144s`), and the
whole diagnosis took four commands.

**Root cause, one sentence.** The base-CI refusal carries the reading's word and no cause, so a red reading that is
one flaky unit test in an otherwise-clean suite is recorded and named exactly like a build failure.

**The red test, on base `9266b1191d357b1c586b4f51fbbf10f4466afe03`.** `run#aRedBaseNamesTheCauseItRead` in
`tools/loop/tests/cases/run-10.sh` fails on the base (`evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`,
TIMESTAMP 2027-01-02T20:55:39Z; tests=1 failures=1): the refusal does not name the cause the profile's command read (the case reports
`and names the cause beside it: 'Build Debug APK / Run unit tests' not found`).

**Owning requirement.** `agent-issue-loop`, added requirement "A red base names the cause it read" (the shipped spec
carries "A base whose own CI answers no opinion does not refuse the start" but no cause for a red one).

**Surface.** `tools/look.sh "base_ci_cmd|LOOP_BASE_CI_CMD|base's own reading" --path tools` prints `LOOK: 9 matches in
3 files` after the added case (8 in 3 before it): `tools/loop/run.sh`, `tools/loop/loop.conf` and the new case in
`tools/loop/tests/cases/run-10.sh`. One case added, no existing case rewritten; one engine arm changed; one field
added to `tools/loop/events.tsv`.

## What changes

- `tools/loop/loop.conf` names `LOOP_BASE_CI_CAUSE_CMD`, empty by default: the profile that owns the conclusion also
  owns the cause it reports.
- `tools/loop/run.sh` reads that command on the refusal branch only and records its first line beside the reading.
- `tools/loop/events.tsv`: `base-ci-red` gains a `cause` field, so the refusal states it and the run's record carries
  it.
- `guidelines/Backlog.recipes.md` section 7d states the cause beside the reading.
- `run#aRedBaseNamesTheCauseItRead` asserts both halves: a red base with a cause command names it, and with no cause
  command the refusal is unchanged.

## Impact and rollback

Additive. An empty `LOOP_BASE_CI_CAUSE_CMD` — the default — leaves the refusal as it was, so the rollback is unsetting
the key or removing the arm; the new case then fails again with the cause not named. No compiled file and no Android
module changes, so the delta owes the shell suites and the structural checks rather than a build. No new capability:
`agent-issue-loop` is unchanged and already classified in `tools/feature-list/specs.json`.
