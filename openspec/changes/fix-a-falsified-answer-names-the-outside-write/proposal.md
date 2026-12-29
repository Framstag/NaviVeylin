# Proposal: fix-a-falsified-answer-names-the-outside-write

## Why

**Root cause.** The `falsified` arm of `tools/loop/run.sh:2124` closes an item on `falsified_evidence` and a
`loop_state done` note that say only "the premise does not hold", and never reads `item_outside_write_clause`
(`tools/loop/run.sh:2136` after this change). A child that answers `skipped`/`falsified` after writing the caller's
own tree by absolute path leaves the item tree at the run's base and the work in the project's own tree; the run holds
that reading (`worker_write_note`), but the falsified record and the closure evidence name neither the paths nor the
caller's tree. The three empty-tree arms already append the clause; the falsified arm was the one arm left out
(issue #992).

**Evidence** ⊨:

- Red on the base: `run#aFalsifiedAnswerNamesTheOutsideWrite` fails because the note is
  `the premise does not hold: 'notes/dropped.txt' not found in: the premise does not hold`
  (`evidence/red-on-HEAD-992.xml`, `evidence/red-on-HEAD-992.log`, 2026-12-20T04:11:57Z).
- Fix: `tools/loop/run.sh` reads `item_outside_write_clause` into `falsified_write_clause` and appends it to
  `falsified_evidence` and to the item's `--note`; the verdict and the closure stay what they were.
- Mutation `992.1` empties `falsified_write_clause` and the case goes red, then green when restored
  (`evidence/mutation-992.1.log`).
- Focused cases pass (`evidence/focused-cases-992.xml`, `evidence/focused-cases-992.log`).

## What Changes

Record the reading beside the falsified outcome — in the item's skip note and in the closure evidence — with the same
conditional clause the pre-gate reading, the `uncommitted` block and the could-not-start stop append. No verdict
changes: a falsification over an empty tree stays a close.

**Guideline route.**

LOOP-ROUTE: guidelines/Backlog.md §5
