# The empty answer's arm is read against the name its row declares

- LOOP-ROUTE: guidelines/Backlog.md §7a

## Why

`tools/loop/phases.tsv:31` gives the `item` row at order 6 to `tools/loop/child.sh`, and since #1232 that file holds
the two bodies the row claims — `empty_answer_prep` (`tools/loop/child.sh:929`) and `empty_answer_phase`
(`tools/loop/child.sh:992`) — entered from the entry at `tools/loop/run.sh:1058` and `tools/loop/run.sh:1061`. What
no case reads is the *name*: `driver#anOwnedFunctionIsInItsOwnersFile` (`tools/loop/tests/cases/driver.sh:782`) asks
only that the owner hold a function of its own, so a body renamed in that file leaves the row naming a phase the file
no longer holds, and every gate stays green.

That is the defect #1183 wrote the row to catch, on the arm the change child's silence enters: the row and the file
agree today, and nothing in the tree would say so tomorrow. One mechanism explains it — a declaration that no case
reads against the file it names is a comment with a tab in it.

- **root cause** — `phases.tsv:31` names `child.sh` for the `item` row at order 6, and no case reads either name that
  file defines, so `driver#anOwnedFunctionIsInItsOwnersFile` is satisfied by any function in the owner.
- **red case** — `run#theEmptyAnswerArmIsTheChildsOwnBody`, which fails on this base's `child.sh` under mutation
  `1228.1` (the rename of `empty_answer_phase`) and passes again on the restore: `red-when-mutated: 1 · not-noticed: 0 ·
  restore-failures: 0` (`evidence/mutation-1228.1.log`). The case is not a second definition of the arm: it reads the
  row's own declaration and the declarations beside it, which is what the family's two existing cases do (#1226,
  #1227).
- **requirement** — `agent-issue-loop`, "The engine's phases are declared in a table": the row and the file are read in
  both directions, so a body renamed in the file its row names reddens a case.

## What changes

- `tools/loop/tests/cases/run-8.sh:34` — the case joins the shell suite's list, beside the continuation arm's;
  `tools/loop/tests/cases/run-8.sh:1117` holds the case, which reads the two names in `child.sh`, the two sites in the
  entry, the row's owner, `layout.tsv`'s `owns` cell (`tools/loop/layout.tsv:21`) and `shared.tsv`'s declaration
  (`tools/loop/shared.tsv:47`), and then runs the arm end to end: a change child that answers nothing over a tree it
  moved, the retry's prompt and report, and the `worker-answer-retry` step.
- `tools/loop/tests/loop-case-index.sh:726` — the case's own entry in the index the suite is read from.
- `tools/loop/tests/fixtures/pi:150` — the `*retry*` role: `PI_STUB_REPORT_RETRY` answers for a prompt whose name ends
  `-retry`, so a case can stage a change child that answered nothing and a retry that answered for it; the stub's
  header names it the fifth role (`tools/loop/tests/fixtures/pi:19`).
- `tools/loop/tests/loop-mutations.sh:1777` — mutation `1228.1` renames `empty_answer_phase`, so the case is read
  against a name the file no longer defines.

surface: 1 case added, 0 rewritten, 1 fixture realigned — `tools/look.sh 'theEmptyAnswerArmIsTheChildsOwnBody'`.

## Spec delta

`specs/agent-issue-loop/spec.md` — the requirement "The engine's phases are declared in a table", MODIFIED with one
scenario of its own: the run enters at the empty answer's arm, and its row names the two bodies. The scenario was owed
to this unit by #1232's own `## Spec delta: none, and why`, which named it here so the delta would be written once.

## Not closed here

- The gate section that follows the arm (`tail_after_gate` and the outside-write reading) is a later unit of the same
  chain and stands where it was, unchanged.
- The other seven open changes and the tracker are the run's, not this change's.
