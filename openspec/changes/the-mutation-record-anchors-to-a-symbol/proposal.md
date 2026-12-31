# Proposal — a mutation record names the symbol it mutates, not a literal line

## Why

**Measured 2026-12-31 on the committed tree.** `tools/loop/tests/loop-mutations.sh` declares **624 records** (2 525
lines). Each record names a file and quotes an exact line or expression from that file; any refactor shifts the line
and the record stops applying (`MUTATION-DID-NOT-APPLY`):

- The file was edited in **157 commits in December 2026**.
- A record's staleness is discovered only when `--check` or the pass runs (`guidelines/Backlog.recipes.md`,
  `#264`: two records stood stale until the next hand-run set).
- `#1857`: the case-name gate and mutation `892.1` went stale on the base, reddening every pull request.
- Each record is effectively a second test suite written in literal text matching, maintained separately from the
  case it exercises.

The record's meaning is "mutate this function's rule"; the line it quotes is an accident of the file's current
layout.

## What Changes

- **The record target becomes a symbol.** A record names the file and the top-level function (or core symbol) whose
  body it mutates; the harness resolves the expression inside that symbol's own span at run time. A record carries
  no line number and no anchor that moves when lines above the symbol move.
- **A stale record names the symbol.** A record whose symbol no longer exists fails `--check` naming the symbol and
  the case, rather than silently skipping or reporting an inapplicable line.
- **An ambiguous match is refused.** An expression that matches more than once inside the span is refused
  (`MUTATION-NOT-UNIQUE`) rather than mutating the first match.
- **Migration is mechanical and verified**: a `--migrate` mode (or one-shot converter) converts all 624 records to
  symbol targets and proves each one applies and reddens its case; any record it cannot convert is listed.
- **Scope**: `tools/loop/tests/loop-mutations.sh`, `tools/loop/tests/loop-mutations-selftest.sh` and the records
  only. No engine behaviour, no command line, no dependency, no device.
- **Additive to what a pass proves, breaking to the record format**: `--check`, `--list`, `--only`, `--files`,
  `--from-git`, `--probe` and exit codes stay. Rollback: revert the commit; literal-line records return.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: one ADDED requirement — a mutation record names the symbol it mutates, and a missing or
  ambiguous symbol is named, never skipped.

## Impact

- `tools/loop/tests/loop-mutations.sh` — record parser carries `file` + `symbol` + expression; span resolution;
  `MUTATION-NOT-UNIQUE`; `--migrate`.
- `tools/loop/tests/loop-mutations-selftest.sh` — cases for line shift, missing symbol, duplicate anchor and the
  converted baseline.
- `tools/loop/tests/cases/mutation.sh`, `loop-case-index.sh` — the four new `mutation#` cases.
- `tools/loop/layout.tsv` — bound restatement for the grown harness and its case file.
- `guidelines/Backlog.md` §7d / `guidelines/Backlog.recipes.md` §7d — the record format paragraph.
- Gate: `tools/loop/tests/loop-mutations-selftest.sh` and `tools/loop/tests/loop-mutations.sh --check`, then the
  full loop suite once. No Gradle build and no device check are owed.

surface: 624 mutation records and the 2 525-line harness; counted with
`bash tools/loop/tests/loop-mutations.sh --list | wc -l` and `wc -l tools/loop/tests/loop-mutations.sh`
