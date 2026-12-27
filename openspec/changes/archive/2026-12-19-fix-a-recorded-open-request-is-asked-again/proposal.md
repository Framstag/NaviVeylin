# Proposal — a recorded-open request is asked again

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** The close arm records a request whose required check is still running as `landed: request-open`
with the request's number and check (`tools/loop/close-arm.sh:50-62`, written through
`tools/loop/state-item.sh:473-483`), and the pre-screen offers that record to the boundary as the verdict
`request-open` (`tools/loop/prescreen.sh:313-319`, `tools/loop/prescreen.sh:456-463`), but no arm ever asks the
forge again: the request stays open in the forge while the item waits for a person.

**Evidence, verified against the tree (issue #1507).** `tools/look.sh 'request-open' --path tools/loop` finds the
record written in `close-arm.sh`, read by `prescreen.sh`, and carried by `state-item.sh`; no site calls
`forge_merge_landing` for an item whose record carries `landed: request-open` (the only callers are
`close_merge`'s own first landing). The red case `land#aRequestRecordedOpenIsAskedAgain` fails on base
`220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with `the request-open resume arm could not run` — XML
`tests="1" failures="1"` (`2026-12-19T20:53:00Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the run's landing record and
the pre-screen's verdicts; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries
the paragraph this change adds beside the `request-open` rule.

**Surface counted before the plan.** `tools/look.sh 'request-open' --path tools/loop` prints
`LOOK: 30 matches in 7 files`, exactly the tenth of `LOOP_CHILD_TURNS_MAX_WORKER=300` (`tools/loop/loop.conf:251`);
`tools/look.sh 'request-open' --path guidelines/Backlog.recipes.md` adds the owning paragraph. The change edits
`tools/loop/close-arm.sh`, `tools/loop/state-item.sh`, `tools/loop/state.sh`, `tools/loop/run.sh`,
`tools/loop/report.sh`, `tools/loop/loop.conf`, `guidelines/Backlog.recipes.md`, the case
`tools/loop/tests/cases/land.sh` with its index row and mutation, and the layout bounds the growth moves.

surface: 1 case added, 1 index row and 1 mutation added, 6 engine files and 1 guideline paragraph changed —
tools/look.sh 'request-open' --path tools/loop

## What changes

- `tools/loop/close-arm.sh` — one arm answers every item whose record carries `landed.state == "request-open"`
  again through `forge_merge_landing`, records `pr-merged` (closing the item and releasing its branch) or
  `forge-merge-refused` with the reason, and counts a still-pending pass.
- `tools/loop/state-item.sh` and `tools/loop/state.sh` — the landing record carries the item's branch, and one
  verb updates the landing's outcome and pass count without rewriting the item's closure.
- `tools/loop/run.sh` — the arm runs at each boundary and at the run's end.
- `tools/loop/report.sh` and `tools/loop/loop.conf` — a still-pending request is named in the report and is not
  asked after `LOOP_REQUEST_OPEN_MAX_PASSES` passes (default 3).
- `guidelines/Backlog.recipes.md` section 7d — the rule that a recorded-open request is answered again, bounded by its
  passes.
