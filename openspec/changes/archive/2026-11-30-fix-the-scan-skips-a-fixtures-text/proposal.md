# Proposal — a scan over a cases file skips the text a fixture writes

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Observed.** `ids_of` (`tools/loop/tests/split-cases.sh:80-88`) prints an id for every `^case_<group>_<Name>() {` line
of a cases file and skips nothing, and the move pass repeats that same match at `:192-196`. Measured on the base
`5aa960b1` (2026-11-30):

```
$ bash tools/loop/tests/split-cases.sh --list | cut -f1     # 613 lines, 603 distinct
$ bash tools/loop/tests/loop-selftest.sh --list             # 594 ids
```

Eight ids print twice or three times — `stub#kept`, `stub#lost`, `stub#one`, `stub#ownsFixtureDir`, `stub#ownsGate`,
`stub#ownsNothing`, `stub#ownsRun`, `stub#two` — and nine ids stand in the tool's list that the suite does not
declare: those eight and `the#open_guard`.

**Root cause.** The scan reads raw lines, so a line the cases file's own shell never runs as a case — the body a
here-document hands to a nested suite, and the four `stub#owns*` bodies inside a quoted assignment — is counted as a
body of the file. `case_the_open_guard()` stands inside `<<'SH'` (`tools/loop/tests/loop-cases.sh:13341`) and the
`stub#owns*` bodies inside `STUB_SELECTION_CASES='…'` (`:9481`, `:9505`, `:9531`); the four `stub#kept`/`stub#lost`/
`stub#one`/`stub#two` bodies stand in four further here-documents.

**What that costs.** The duplicate check (`:258-263`) reads the same list, so it refuses **every** move on this tree —
the point a worker's turn budget is spent against. And a move that does get through cuts those lines out of the text
that writes them: one replica of the pass (`:192-206`) with all groups selected moved 361 `case_` lines, 17 of them
into `cases/stub.sh` with 7 names repeated, leaving 0 in the remainder and the fixtures' own `case_` lines gone.

**Red test.** `driver#aFixturesTextIsNotACaseBody` fails on the base `5aa960b1` — `split-cases.sh --list` prints
`alpha#Nested alpha#One alpha#One beta#Two` where the file's own shell runs two cases, `alpha#One` and `beta#Two`.
Evidence: `evidence/red-on-base.log`, `evidence/red-on-base.xml`.

**Owning requirement.** `agent-issue-loop`, "A scan over a cases file reads the file's own lines, not the text a
fixture writes" (added by this change), beside "Moving part of the cases file is a stream, not a reading".

**Owning guideline section.** `guidelines/Backlog.recipes.md`, the section "The gate and its suite", which owns what a
cases file is and what the index declares; this change adds the one sentence that says which of a cases file's lines a
scan may count.

**Surface.** The rule's own text stands in `tools/loop/tests/split-cases.sh` (`:80-88` and `:192-196`) and in
`tools/loop/tests/loop-selftest.sh:546-571`, whose scan this change does not touch: the suite's scan already skips
here-documents and exempts the `stub#owns` ids by name, and the tool takes the here-document half of it and reads a
quoted assignment as the text it is.

surface: 1 case added, 0 rewritten, 1 fixture realigned (the index's row and arm) —
`bash tools/look.sh 'case_[A-Za-z0-9]+_[A-Za-z0-9_]+\(\) \{' --path tools/loop/tests/ --files`

## What Changes

One `awk` prelude in `tools/loop/tests/split-cases.sh` that says whether the line it reads belongs to the cases
file's own shell — a here-document it opened, or a quoted assignment that does not close on its own line — called by
both `ids_of` and the move pass; the case `driver#aFixturesTextIsNotACaseBody` with its row and its arm in
`tools/loop/tests/loop-case-index.sh`; and the sentence in the guideline section "The gate and its suite" that names
the rule.
