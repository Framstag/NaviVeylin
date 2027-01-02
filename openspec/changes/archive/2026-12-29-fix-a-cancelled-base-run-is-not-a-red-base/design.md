# Design — a cancelled base run is not a red base

## Root cause

`tools/loop/run.sh:1036-1049` matches the base's CI conclusion in a `case` whose only non-refusal arms are
`success|passing` and `''|skipped`. GitHub reports a superseded pipeline as `cancelled`, which therefore reaches the
`*)` arm: `loop_emit base-ci-red` and `stop_run` at exit 3.

## The single fix

- `tools/loop/run.sh:1041` admits `cancelled` beside `''|skipped`, so the existing note arm prints
  `the base's CI '<cmd>' answered 'cancelled' — the base's own reading is not applied` and the run continues.
- The comment above the check (`tools/loop/run.sh:1034-1035`) and the key's documentation
  (`tools/loop/loop.conf:60-62`) state that a cancelled run is no opinion on the base.
- `guidelines/Backlog.recipes.md` section 7d states the rule beside the start pre-flight.
- `run#aCancelledBaseRunIsNotARedBase` (`tools/loop/tests/cases/run-10.sh`) proves both arms with a stubbed
  `LOOP_BASE_CI_CMD`: `cancelled` starts the run and emits the note, `failure` stops it at exit 3 with the red-base
  reading; mutation `1813.1` removes `cancelled` from the arm and the case must go red.

## Blast radius and rollback

One engine file's case arm and comments, the profile comment, one new case plus its index arm, one mutation record,
one guideline paragraph and the `agent-issue-loop` delta. No compiled code and no Android module. Rollback deletes
`cancelled` from the arm and the case returns to the `expected '0', got '3'` red it shows on the base.

## Alternatives eliminated

- Treating `cancelled` as `success|passing` is impossible: a cancelled pipeline never ran its checks, so it is not a
  green base — it is the arm the comment already names, "a check that cannot be made is not a red base".
- Filtering `cancelled` out in the project's `LOOP_BASE_CI_CMD` script is not the engine's fix: any project command
  that reports a GitHub conclusion can return `cancelled`, and the engine owns the conclusion-to-refusal mapping.
- Treating `cancelled` as a refusal is the defect itself and would keep a superseded run blocking every start.
