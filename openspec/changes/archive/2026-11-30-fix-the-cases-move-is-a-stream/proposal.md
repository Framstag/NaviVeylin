# Proposal — moving part of the cases file is a stream, not a reading

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

`tools/loop/tests/loop-cases.sh` is 1.7 MB, about 432 000 tokens — more than twice the largest context a child of
this loop may hold (`LOOP_ITEM_CONTEXT_MAX_WORKER`). Every item that asked a child to *move* part of it therefore
failed before doing the work: #1129 ended at 90 892 tokens and #1130 at 90 432, both within four minutes, each leaving
a five-file leftover patch; #1103's three attempts and its children's three more spent the same way, seven attempts
and no commit.

**Root cause.** The move was shaped as a reading: the only way to move a group of cases was for a child to open the
cases file, hold it, and rewrite it. The artifact is larger than the reader may hold, so the shape, not the volume,
is the defect — #1129 and #1130 were split by volume and died identically.

**Red test.** `driver#theCasesMoveWithoutARead` (in `tools/loop/tests/loop-cases.sh`) fails on the base tree because
`tools/loop/tests/split-cases.sh` is absent; it passes only once the tool exists and moves a group while proving the
id set survived. Evidence: `evidence/red-on-base.log`, `evidence/red-on-base.xml`.

**Owning requirement.** `agent-issue-loop`, "Moving part of the cases file is a stream, not a reading" (added by this
change). **Owning guideline section.** `guidelines/Backlog.recipes.md`, the section headed "The gate and its suite",
which owns what the cases file and the index are and who may read them: it states the two regions a case-adding change
must read and that `tools/loop/layout.tsv` bounds them. That section names no tool for moving a group, so this change
writes the tool and the row that bounds it; no prose in the guideline is replaced.

## What changes

- `tools/loop/tests/split-cases.sh` — the stream itself: one `awk` pass, the group files, the remainder, the index
  rows, the `LOOP_CASE_FILES` record, and the assertions that make a wrong move restore and fail.
- `tools/loop/tests/loop-cases.sh` — the case that runs the tool on a fixture of three groups.
- `tools/loop/tests/loop-case-index.sh` — the case's row in the declared set and its dispatch arm.
- `tools/loop/layout.tsv` — the row that bounds the new file.

## Bound it does not claim

It does not decide *which* groups move (#1129/#1130 keep that), it does not chunk a `run#` case under its own bound
(#1106), and it does not touch a case body: it moves text and proves the ids survived.
