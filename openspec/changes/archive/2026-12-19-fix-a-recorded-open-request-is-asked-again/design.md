# Design — a recorded-open request is answered again

## Root cause

The close arm writes `landed: request-open` with the request's number and check, and the pre-screen offers that
record to the boundary as the verdict `request-open`, but no arm calls `forge_merge_landing` again for the
recorded item, so the forge's request is never taken after its check finishes.

## The single fix

`close_arm.sh` gains `resume_request_open_landings`: it reads every item whose `.landed.state` is `request-open`
(and whose pass count is below `LOOP_REQUEST_OPEN_MAX_PASSES`, default 3 in `loop.conf`), and asks the forge again
through the existing `forge_merge_landing` (`forge_merge_landing` sets `forge_merge_reason` for each refusal).
The outcome is written through a new `state.sh landing-result` verb in `state-item.sh`: `pr-merged` records the
commit and merge fields, closes the item through `loop_labels close` and releases the branch through
`worktree.sh release-branch`; `forge-merge-refused` records the reason; a still-pending answer increments the
record's `passes` and keeps `landed.state` `request-open`. The run calls the arm at each item boundary and at the
run's end, the item's `done` record carries its branch (`--landing-branch`) so old records fall back to the forge's
`headRefName` when it is absent, and `report.sh` prints a `requests waiting:` line naming every recorded-open
request with its pass count and saying when it is no longer asked.

## Blast radius

`tools/loop/close-arm.sh`, `tools/loop/state-item.sh`, `tools/loop/state.sh`, `tools/loop/run.sh`,
`tools/loop/report.sh`, `tools/loop/loop.conf`, `guidelines/Backlog.recipes.md` section 7d, the case
`tools/loop/tests/cases/land.sh`, its index row, mutation 1507.1, `tools/loop/shared.tsv` and the restated bounds in
`tools/loop/layout.tsv`. No compiled file changes, so the structural checks and the shell suite stand in for the
build gate.

## Alternatives eliminated

- **Waiting inline in `close_merge`** holds the slot for the length of a CI run (20–40 minutes), which is what
  `LOOP_MAX_IN_FLIGHT` exists to avoid; the record exists so the landing is resumed, not waited for.
- **Asking only at the run's end** never reaches a second pass in a run whose budget ends after one item, so the
  bounded retry rule would be unobservable; the arm runs at each boundary and at the end.
- **Never recording a refusal** leaves the request-open record for ever and asks the forge again on every boundary;
  recording `forge-merge-refused` with its reason settles the item's landing the way the first refusal does.

## Open decisions

none

## Rebase reconciliation (2026-12-27)

#1507's requirement — the run asks again "at a boundary or its end" — supersedes the 2026-12-26 observation `run#aBoundEndedChildWithCommitsEndsDone` asserted (the delivered item's record staying `request-open` after the run), which no shipped requirement owns; the case now asserts both moments in order (issue #1597's record written first, this change's end-run ask second).

This change's own delivery path also owed the branch it published: `run.sh`'s bound-ended delivery recorded `--landing-state request-open --landing-request <n>` without `--landing-branch`, so the resume fell back to the forge's `headRefName` and answered about another request's head — fixed, and its own assertion and mutation (`1507.3`) now hold it.
