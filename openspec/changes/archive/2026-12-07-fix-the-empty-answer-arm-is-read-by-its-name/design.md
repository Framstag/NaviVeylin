# Design — the empty answer's arm is read against the name its row declares

- LOOP-ROUTE: guidelines/Backlog.md §7a

## Root cause

`tools/loop/phases.tsv:31` — the `item` row at order 6 — names `tools/loop/child.sh` as the owner of the phase that asks
a change child once more when it exited 0 and wrote none of the lines the run reads (issue #970). Since #1232 that file
holds the two bodies the row claims: `empty_answer_prep` (`tools/loop/child.sh:929`) and `empty_answer_phase`
(`tools/loop/child.sh:992`), entered from the entry at `tools/loop/run.sh:1058` and `tools/loop/run.sh:1061`. Both of
the row's claims are unread. `driver#anOwnedFunctionIsInItsOwnersFile` (`tools/loop/tests/cases/driver.sh:782`) reads
the owner column against the file's own functions and asks only that the file hold *a* function of its own, so a
rename of either body leaves the row naming a phase its owner no longer has, and every gate stays green.

## The single fix

The reading the family already carries for the pre-screen, the worktree, the worker and the continuation arms
(#1183, #1185, #1226, #1227): one case that reads the row's declaration and the three declarations beside it, and then
enters the run at the arm and reads what it left.

- `tools/loop/tests/cases/run-8.sh:1117` — `case_run_theEmptyAnswerArmIsTheChildsOwnBody`, listed at
  `tools/loop/tests/cases/run-8.sh:34`. It asserts, before the run is paid for, that `empty_answer_prep` and
  `empty_answer_phase` are each defined once in `child.sh`, that the entry enters each through one call, that the
  `item` row at order 6 names `child.sh`, that `layout.tsv`'s `child.sh` row carries both names
  (`tools/loop/layout.tsv:21`) and that `shared.tsv` declares them `child.sh` → `run.sh` (`tools/loop/shared.tsv:47`).
  Then it stages a change child that answers nothing over a tree it moved and asserts what the arm left: the retry's
  rendered prompt with every placeholder filled, its report, one `worker-answer-retry` step, and exactly one child
  started from `worker-prompt-retry.md` after the one from `worker-prompt.md`.
- `tools/loop/tests/loop-case-index.sh:726` — the index entry, without which the suite answers "no such case" and the
  gate cannot measure the reading.
- `tools/loop/tests/fixtures/pi:150` — `*retry*) report="${PI_STUB_REPORT_RETRY:-${PI_STUB_REPORT_WORKER:-$report}}"`,
  and the header line at `tools/loop/tests/fixtures/pi:19` that names the retry the fifth role. Without it the retry
  child inherits `PI_STUB_REPORT_WORKER`, so a case can stage the silence or the answer but not both.
- `tools/loop/tests/loop-mutations.sh:1777` — `1228.1`, the record that renames `empty_answer_phase` in `child.sh`. It is
  the falsification of the reading: on the tree it reddens the case at its second assertion (`expected '1', got '0'`)
  and the harness restores the file and the case is green again.

## Blast radius

Four files, all under `tools/loop/tests/`, and one spec delta. No engine file moves: the bodies, the row, the layout
cell and the two `shared.tsv` declarations are as #1232 left them. The tree this change leaves declares 631 cases
(`LOOP-MEASURE-SUITE cases=631 cmd=tools/loop/tests/loop-selftest.sh --list`) and the mutation harness selects from 506
records (`loop-mutations: selected 1 of 506 records`), each read against the file it names by
`bash tools/loop/tests/loop-mutations.sh --check`.

## Alternatives eliminated

- **A `driver#` case extending `anOwnedFunctionIsInItsOwnersFile`.** Eliminated by that case's own scope: it reads the
  *owner* column, and a name inside the owner is not a column — the case that reads a name against the file is the one
  that enters the arm, as the four earlier arms of this chain each did.
- **A case that asserts only the two function names.** Eliminated by #1228's own measurement: the names were in the
  file before the arm was lifted, so a names-only case would have been green on the base and read as a reading while
  the arm's behaviour — the prompt, the report, the step — stayed unmeasured.
- **A second mutation record under `1232.1`.** Refused: #1232's proposal records the name a run wrote on 2026-12-05 and
  measured red twice for one case, and the record this unit owes is `1228.1`, the item that wrote the row's reading.

## Rollback

Revert the four test files and the spec delta; nothing else in the tree moves. The row, the layout cell and the
`shared.tsv` declarations keep #1232's state, so the tree is exactly its base plus no case.

## The delta's own classification

`agent-issue-loop` is already a row of `tools/feature-list/specs.json:8` (`area: build-tooling`, `userVisible: false`,
`surfaces: []`), and this change introduces no new capability id, so the classification owes no line.
