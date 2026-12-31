# Design — anchor a mutation to its symbol

## Context

A record today is a literal expression applied to a whole file. The invariant lives in a shell function whose
definition is stable while lines around it move. The harness already has the file text and the restore/verify path;
constraints:

- No engine script changes; only the harness and its records.
- `--only`, `--files`, `--from-git`, `--probe`, `--check` semantics and exit codes stay.
- The migration must prove every converted record still reddens its case; no record may be silently dropped.

## Goals / Non-Goals

**Goals:** records survive line shifts; a removed symbol is reported by name; the harness owns one anchor resolver.

**Non-Goals:** changing what the mutation pass proves; parallelising the pass (`the-mutation-pass-runs-its-reds-in-
parallel` owns that); reducing the number of records.

## Decisions

### D1 — Anchor by top-level function name, not a line range or a pattern context

Alternatives:

- **Record the line plus N lines of context** (rejected): context drifts too, and the record becomes harder to read
  than the code.
- **Anchor by a comment marker `# mutation:<id>`** (rejected): a second marker in every engine file; the harness
  would edit production code to serve tests.

Chosen: the record names `file` and `symbol` (the top-level function name, already unique by
`driver#anOwnedFunctionIsInItsOwnersFile`); the harness slices the file from `symbol() {` to its closing brace.

### D2 — Ambiguity is a refusal, not first-match

Alternatives:

- **Mutate the first match** (rejected): silent wrong mutation; the case may not notice and the pass reports green on
  nothing.
- **Mutate every match** (rejected): a record is one mutation by the revert-check rule.

Chosen: `MUTATION-NOT-UNIQUE` names the symbol and the match count; the record author narrows the expression.

### D3 — Migration is a mode of the harness, not a rewrite script

Alternatives:

- **Hand-edit 624 records** (rejected): 624 review units, and a typo in one is a silent loss.
- **A separate external migration script** (rejected): a second parser of the record file maintained after the
  format changes.

Chosen: `--migrate` reads the old record, resolves its current line to the enclosing top-level function, writes the
new record, and verifies apply; the conversion report lists any unconvertible record.

## Risks / Trade-offs

- **A record targets a line outside any top-level function** → listed as unconvertible during migration and handled
  one by one in the migration task; no record is dropped silently.
- **Brace matching in shell is approximate** → the resolver requires the symbol to appear exactly once as a
  top-level `name() {` and counts braces from there; a case proves the slice includes the expected tail line.
- **The record set doubles in size with the symbol column** → measured; the size is recorded in the change's
  evidence and `layout.tsv` is restated.

## Migration Plan

1. Extend the harness with `symbol` resolution and the four `mutation#` cases (old records still valid).
2. Run `--migrate`, inspect the report; convert leftovers one by one.
3. Run `--check` and one full `--only` pass over the migrated set; update the docs.

Rollback: revert the commit; the literal-line record set returns.

## Verification

- `mutation#aRecordAppliesAfterItsFileShifts`, `mutation#aMissingSymbolIsNamedAsStale`,
  `mutation#aNonUniqueAnchorIsRefused`, `mutation#everyRecordNamesASymbol`.
- `--check` over the full migrated set reports zero stale; a spot `--only` pass red-green.
- One revert-check: shift a line above a symbol and confirm the record still applies; restore.
- No visual requirement and no device surface; no Gradle-compiled target changes.

## Open decisions

none
