# The continuation inherits what its predecessor concluded, not only what it read

LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

A child the run ends — at its bound, at the checkpoint, or at its exit — hands its successor three things and no
fourth: the item and its class, the patch of the work it left, and the item's tool-result ledger of the paths it
**read** (`tools/loop/prompts/worker-continuation.md:30-37`, rendered by `continuation_prep`,
`tools/loop/child.sh:952-961`). The report is the other half of what it hands, but a report is an answer to the run,
not a record of the reasoning: nothing in either prompt requires the child to write down what it established, what it
rejected and what it left, so the continuation pays the whole baseline again to re-derive the one part no diff and no
ledger carries. The engine's own comment for the ceiling states the cost
(`tools/loop/child.sh:602-606`): a continuation "is a **fresh session**, so it pays the baseline again and reads the
same documents the first worker spent its window on", measured on 2026-11-24 as four workers crossing 90 000 tokens by
a few hundred and each continuation crossing the same value about two minutes later on its own re-reading.

**Root cause.** The two worker prompts owe the ledger of what a child read and its answer, and owe nothing of what it
concluded, so a child the run ends between turns leaves no record of its reasoning and its successor re-derives it.
The fix is one obligation in both prompts — a three-part block at the item's own directory, kept as the child works —
and one check in `continuation_prep` that names that path to the continuation or records `LOOP-CONCLUSIONS: absent`.
The red case is `run#theContinuationIsHandedWhatItsFirstWorkerConcluded`; on HEAD the rendered continuation prompt
names no conclusions block, and the run records no absence for one. The requirement the gap contradicts is
`agent-issue-loop`, "A continuation inherits what its predecessor concluded" (added by this change).

## What changes

- `tools/loop/prompts/worker.md`: a section before the report block stating the obligation and its three parts.
- `tools/loop/prompts/worker-continuation.md`: a bullet naming `{{CONCLUSIONS}}` beside the ledger and the report.
- `tools/loop/child.sh`: `continuation_prep` resolves the block at the item's own directory, records
  `LOOP-CONCLUSIONS: absent` when it is not there, and renders the path into the continuation's prompt.
- Two cases in `tools/loop/tests/cases/run-7.sh` and their arms, listed in `tools/loop/tests/loop-case-index.sh`.
- `guidelines/Backlog.recipes.md`, the section the route names: the rule, beside the ledger's.

surface: 2 cases added, 0 rewritten, 0 fixtures realigned, 2 prompt files, 1 engine file, 1 guideline paragraph, 1 layout row raised — `tools/look.sh 'conclusions'` (38 matches in 18 files) and `tools/look.sh 'theContinuationIsHandedWhatItsFirstWorkerConcluded'`

## Impact

No compiled file changes, so the loop's shell self-test is the gate rather than Gradle. The block is the item's own
file, so no change directory and no patch is needed to carry it and a child cut between turns — which printed no
report — still leaves it where the run looks for it.
