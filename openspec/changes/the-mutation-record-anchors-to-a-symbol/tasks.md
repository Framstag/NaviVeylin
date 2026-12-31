# Tasks — anchor a mutation to its symbol

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate:
`tools/loop/tests/loop-mutations-selftest.sh`, `tools/loop/tests/loop-mutations.sh --check`, the `mutation` group of
`tools/loop/tests/loop-selftest.sh`, then the full loop suite once. No Gradle build and no device check are owed
(`guidelines/Build.md` §2, the scope block).

## 1. The resolver and its cases

- [ ] 1.1 `tools/loop/tests/loop-mutations.sh` — parse a record's `file` + `symbol` + expression; resolve the symbol's
  span; apply the expression only inside it; refuse a missing symbol and a non-unique match
  (`MUTATION-NOT-UNIQUE`). Satisfies `A mutation record names the symbol it mutates`.
  Verify: an existing record rewritten with a `symbol` applies against an unchanged file.
- [ ] 1.2 `tools/loop/tests/cases/mutation.sh` and `loop-case-index.sh` — `mutation#aRecordAppliesAfterItsFileShifts`,
  `mutation#aMissingSymbolIsNamedAsStale`, `mutation#aNonUniqueAnchorIsRefused`.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group mutation` green.
- [ ] 1.3 `tools/loop/tests/loop-mutations-selftest.sh` — the harness's own case for the shift, the missing symbol and
  the duplicate match. Revert-check: remove the uniqueness guard, confirm
  `mutation#aNonUniqueAnchorIsRefused` fails for the right reason, restore, rerun green.
  Verify: `bash tools/loop/tests/loop-mutations-selftest.sh` green.

## 2. Migrate the record set

- [ ] 2.1 `tools/loop/tests/loop-mutations.sh` — `--migrate` converts each record to a `symbol` target and reports
  any unconvertible record; the report is saved to the change's evidence.
  Verify: `bash tools/loop/tests/loop-mutations.sh --migrate` lists a result per record.
- [ ] 2.2 Convert the unconvertible records one by one (each with its file and enclosing symbol named in the evidence);
  case `mutation#everyRecordNamesASymbol` asserts no record carries a line number. Satisfies the migration scenario.
  Verify: `bash tools/loop/tests/loop-mutations.sh --list | wc -l` is 624 (or the named difference), and
  `--check` reports zero stale.
- [ ] 2.3 `guidelines/Backlog.recipes.md` §7d — the record format paragraph names `file` + `symbol` and the
  `MUTATION-NOT-UNIQUE` refusal. Verify: `bash tools/check-doc-routes.sh`.

## 3. Close the change

- [ ] 3.1 `tools/loop/layout.tsv` — restate bounds for the harness and case files this change grows.
  Verify: `driver#everyEngineScriptIsInTheTable` (or its successor), `driver#noEngineFileExceedsItsBound` until
  `the-engine-bound-table-retires` lands.
- [ ] 3.2 Run a full `--only` pass over the migrated records (or a named subset if the pass ceiling refuses) and the
  full loop suite once; record tallies and any exclusion in evidence.
  Verify: `bash tools/loop/tests/loop-selftest.sh` green.
