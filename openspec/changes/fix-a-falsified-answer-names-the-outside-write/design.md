# Design: fix-a-falsified-answer-names-the-outside-write

## Root cause

The falsified arm in `tools/loop/run.sh` was written before the outside-write clause existed and never reads it. The
run already records any difference in the project's own tree while a child ran (`worker_write_note`) and the three
empty-tree arms append `item_outside_write_clause`, which names the paths conditionally and places the difference on
no child. A child that answers `falsified` over a tree at the base after writing the caller's tree by absolute path
therefore closes with a note and closure evidence that name no path and no caller's tree.

## The single fix

Read `falsified_write_clause="$(item_outside_write_clause)"` once at the top of the `falsified` arm
(`tools/loop/run.sh:2136`) and append `$falsified_write_clause` to both:

- `falsified_evidence`, the evidence the closure carries; and
- the `--note` in `loop_state done`, the item's skip note.

`item_outside_write_clause` already answers nothing when the item's record carries no reading, so the no-reading
record is unchanged. The verdict (`LOOP-VERDICT: skipped` and `LOOP-SKIP-VERDICT: falsified`), the closure, and the
measurement are not changed.

## Blast radius

- `tools/loop/run.sh` — the falsified arm only: one new local variable and the two append sites.
- `tools/loop/tests/cases/run-8.sh`, `tools/loop/tests/loop-case-index.sh` — the new case and its dispatch row.
- `tools/loop/tests/loop-mutations.sh` — mutation `992.1` removing the reading.
- `tools/loop/layout.tsv` — the bounds of the grown files.
- `guidelines/Backlog.md` — the paragraph in section 5 that owns the closure evidence of a falsification.

## Rollback

Removing `falsified_write_clause` from the two append sites restores the previous note and evidence byte for byte;
mutation `992.1` performs exactly that and is the check that the case notices.

## Alternatives eliminated

- Changing the verdict or refusing the falsification over a non-empty caller tree: the difference is unplaced and the
  item's own premise is still false, so the close stands. The issue states "No verdict changes".
- Adding a new sentence beside the existing one instead of the same clause: the empty-tree arms already carry one
  conditional sentence from `item_outside_write_clause`, and a second wording would make one reading two claims.

## Guideline route

LOOP-ROUTE: guidelines/Backlog.md §5
