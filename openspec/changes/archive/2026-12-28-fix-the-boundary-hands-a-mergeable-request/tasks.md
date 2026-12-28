# Tasks

- [x] 1.1 Extend `leftovers#aCleanRequestIsLanded` in `tools/loop/tests/cases/land.sh` with a request the forge reads
      `UNKNOWN`/`UNKNOWN` and one it reads `DIRTY`/`CONFLICTING`, and the assertions that the pass hands the former and
      leaves the latter; run it red on the base and copy the output into `evidence/red-on-base.log`
- [x] 1.2 Change the landing filter in `tools/loop/close-arm.sh` to
      `select((.mergeable // "UNKNOWN") != "CONFLICTING")` and ask `gh pr list` for `mergeable`
- [x] 1.3 Run `bash tools/loop/tests/loop-selftest.sh --case leftovers#aCleanRequestIsLanded` green and copy the output
      into `evidence/green-on-change.log`
- [x] 1.4 Add mutation `1491.1` to `tools/loop/tests/loop-mutations.sh` restoring the CLEAN-only filter; run
      `bash tools/loop/tests/loop-mutations.sh --files tools/loop/close-arm.sh --only 1491.1` and copy the output into
      `evidence/mutation-1491.1.log`
- [x] 2.1 State the landing predicate in `guidelines/Backlog.recipes.md` section 7d
- [x] 2.2 Run `tools/check-case-names.sh`, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh` and
      `driver#noEngineFileExceedsItsBound`; repair what they refuse (raise the grown `layout.tsv` bounds with reason)
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-the-boundary-hands-a-mergeable-request --root .` and
      fix what it reports
- [x] 2.4 Classify the change's delta in `tools/feature-list/specs.json`, run
      `openspec validate fix-the-boundary-hands-a-mergeable-request --strict`, and archive the change with
      `openspec archive --yes`
- [x] 3.1 Run the gate once and copy its XML tallies into the archived change's `evidence/` and the item's evidence
      directory
