# Proposal — a waiting request is recorded and re-read, not worked again

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Why

**Root cause.** A run that finishes an item while the forge's required check is still running records
`landed: request-open` in the item's entry (`tools/loop/state-item.sh:473`), but `close_write_closure`
(`tools/loop/close-arm.sh:272`) still called `loop_labels close`, taking the item's in-progress mark off and closing
it; the pre-screen (`tools/loop/prescreen.sh:304`) never read `.landed.state`, so the item was queued for a child
again and the request number was not carried to the boundary (issue #1485).

**Evidence, verified against the tree (issue #1485).** The red case `land#aRequestOpenItemIsNotWorkedAgain` fails on
base `0e50bfa9a56e73264426e65375be601815309571` with the change absent: `a waiting request keeps the item's
in-progress mark — the closure writes no label transition: expected '0', got '1'` — XML `tests="1" failures="1"`
(`2026-12-19T14:47:22Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`. The case then exercises the
pre-screen: with the record present, the item is excluded with the verdict `request-open` and request `9077`, is not
queued again, and another eligible item is still offered to a child.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the pre-screen's verdicts and the
run's item record; `guidelines/Backlog.recipes.md` section 7d "Refusals, records and the landing" carries the
paragraph this change adds.

**Surface counted before the plan.** `tools/look.sh 'aRequestOpenItemIsNotWorkedAgain'` names the case, its index arm
and mutation 1485.1 in 3 files; `tools/look.sh 'request-open' --path tools/loop` adds the record site in
`close-arm.sh`, the pre-screen read in `prescreen.sh`, and the exclusion carry in `state-queue.sh`. Three production
files, one case, one index row, one mutation record and the layout bounds the growth moves.

## What changes

- `tools/loop/close-arm.sh` — `close_write_closure` sets `closure` to `skipped` while the pending landing is
  `request-open`, so no close label transition is written and the item keeps its in-progress mark; the branch is
  already left in place by `close_merge`. The record written by `done` still carries `landed: request-open` with the
  request's number.
- `tools/loop/prescreen.sh` — reads `.items[].landed.state == "request-open"` from the run's state and gives the
  item the verdict `request-open`, the request number as its evidence and `request` field; an exclusion for the item
  is not queued again.
- `tools/loop/state-queue.sh` — carries the `request` number of the pre-screen's record into the exclusion so the
  boundary reads it beside the verdict.
- `tools/loop/tests/cases/land.sh`, `tools/loop/tests/loop-case-index.sh`, `tools/loop/tests/loop-mutations.sh` — the
  guard `land#aRequestOpenItemIsNotWorkedAgain` and mutation 1485.1.
- `tools/loop/layout.tsv` — bounds restated for the grown engine and case files.
- `guidelines/Backlog.recipes.md` section 7d — the paragraph recording the rule.
