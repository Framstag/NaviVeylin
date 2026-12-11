# Proposal — a block class is one function of the step's record

## Why

**Observed ✗.** A block's class is written by the arm that blocks, in the same call that sets the item's result: `block`
writes three globals (`outcome`, `stop_reason`, `blocked_reason`) and every arm spells its own class and its own reason
beside it (`tools/loop/evidence.sh:21`). The class this change starts with, `outside-write`, has four such sites — the
review round (`tools/loop/review-arm.sh:107`), a child the run started (`tools/loop/run.sh:1636`), the round-2 worker
(`tools/loop/run.sh:1915`) and the round-2 tail worker (`tools/loop/run.sh:1921`) — and each repeats the same reason
template around the same three facts of the record. The item's own survey counts nineteen sites across the ten classes
(issue #1169's shaping, row 1).

**Root cause, one sentence.** The verdict a block arm reaches exists only as three globals written at the arm, so a class
cannot be read, asserted or re-homed without starting the arm that writes it.

**The red test.** `block#outsideWriteIsOneFunctionOfTheRecord` fails on the base commit `fa763384c8` with the class
absent — `evidence/red-on-base.log` carries `FAIL block#outsideWriteIsOneFunctionOfTheRecord` and
`class_outside_write: Kommando nicht gefunden`, 1 of 1 case failed at 2026-12-11T22:08:00Z — and passes with the class in
place (`evidence/green-on-change.log`, 1 of 1 case passed at 2026-12-11T22:08:05Z). The case declares the one file it
can reach — `tools/loop/evidence.sh` (`tools/loop/tests/cases/block.sh:18`).

**Owning requirement.** `agent-issue-loop` — the new requirement "Each block class is one function of the step's record"
(`specs/agent-issue-loop/spec.md` in this change), whose scenario is the case above. The record it is a function of is
the landed requirement "The step's input is one named record" (issue #1315); this change adds the three sources that
`outside-write` decides on and leaves that requirement's text standing, because it says the record holds its four sources
and not that it holds nothing else.

**Owning guideline.** `LOOP-ROUTE: guidelines/Backlog.recipes.md §7e` — "Leftovers, the report and the queue" is where
the report's block classes are enumerated, and it now states that a class is one function of the record, returning the
class and the reason and writing no global.

surface: 1 case added, 1 dispatch arm, 1 mutation record, 1 guideline paragraph, 1 function and 3 record sources —
`tools/look.sh 'class_outside_write'` (7 matches in 4 files: `tools/loop/evidence.sh`, `tools/loop/layout.tsv`,
`tools/loop/events.tsv`, `tools/loop/tests/cases/block.sh`), and `tools/look.sh 'block outside-write' --path tools/loop`
(4 sites, the class this change answers).

## What changes

- `tools/loop/evidence.sh` — the record gains the three sources `outside-write` decides on (the child, the difference the
  run recorded, the process it could tie to that difference), and `class_outside_write` returns the class and the reason
  for the four sites, writing no global. `block()` is unchanged, so the nineteen arms keep writing the globals until
  `#1169-c` re-homes them.
- `tools/loop/tests/cases/block.sh` — the group's first case, `block#outsideWriteIsOneFunctionOfTheRecord`.
- `tools/loop/events.tsv`, `tools/loop/layout.tsv`, `tools/loop/loop.conf`, `tools/loop/tests/loop-case-index.sh`,
  `tools/loop/tests/loop-mutations.sh` — the rows a new print-only function, a new cases file and a new case owe.
- `guidelines/Backlog.recipes.md`, the report section — the rule, beside the list of classes it applies to.

## What does not change

The arms. Every site keeps its `block` call and its own wording until `#1169-c`, which is why the case asserts the class's
return against the text those four sites write today rather than a rehomed call.
