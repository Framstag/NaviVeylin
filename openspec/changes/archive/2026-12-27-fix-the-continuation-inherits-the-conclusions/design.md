# Design — the continuation inherits what its predecessor concluded

## Root cause

One mechanism: the two worker prompts require a child to hand over the ledger of what it **read** and to end with its
answer, and require nothing of what it **concluded**, so the reasoning a fresh session cannot re-read is lost and the
successor re-derives it at the baseline's price (`tools/loop/child.sh:602-606`).

## The single fix

Both prompts owe a three-part block — **established** (with the pointer that proves each part), **rejected and why**,
and **left** — at `{{EVIDENCE_DIR}}/conclusions.md`, kept as the child works and not written at the end, because the
bounds this exists for are the ones that end a child between turns. `continuation_prep` (`tools/loop/child.sh`)
resolves that path, names it to the continuation, and records `LOOP-CONCLUSIONS: absent` when the file is not there.

## Why the item's own directory and not the change directory

The item offers either the change directory (`openspec/changes/<name>/`) or the item's note. The change directory is
the weaker home on both counts the run cares about:

- it needs the change name, which only the ended child's own report carries — and the child whose block matters most,
  one the bound ended between turns, is exactly the child that printed no report (the `LOOP-CHANGE` line lives in the
  report block the run reads from the tail of the stream);
- the item's stated reason, that the change directory is carried by the patch because it is gitignored, does not hold
  in this tree: `git check-ignore` reports `openspec/changes/<name>/...` as **not** ignored, and the item's evidence
  directory is not reset by `continue-item` at all, so it needs no patch to survive the split.

The item's own directory is the one path the run knows without the child's answer.

## Blast radius and rollback

Three production files (`worker.md`, `worker-continuation.md`, `child.sh`), two test files, one guideline section and
this change's own delta. Nothing compiled; a rollback is the same diff reversed. The new prompt placeholder is filled
before the child is started, which the existing case `run#theContinuationIsToldWhatItsFirstWorkerRead` already asserts
for every other placeholder.

## Alternatives the evidence eliminated

- **The change directory** — it needs the change name from a report a cut child does not print, above.
- **Reporting the block in the child's report only** — the report is the run's answer and is absent exactly when the
  bound ends the child, which is the case the item is about.
