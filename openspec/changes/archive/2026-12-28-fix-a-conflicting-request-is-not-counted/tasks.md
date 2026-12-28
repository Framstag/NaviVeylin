# Tasks

- [x] 1.1 Add `run#aConflictedRequestIsNotCounted` to `tools/loop/tests/cases/run-10.sh`, with its declaration row
      and its dispatch arm in `tools/loop/tests/loop-case-index.sh` (raising its `tools/loop/layout.tsv` bound to
      901); run it red on HEAD and copy the output into `evidence/red-on-base.log`
- [x] 1.2 Change `LOOP_OPEN_PRS_CMD` in `tools/loop/loop.conf` to count only requests whose `mergeable` is not
      `CONFLICTING`, and update the comment above `LOOP_MAX_IN_FLIGHT`
- [x] 1.3 Run `bash tools/loop/tests/loop-selftest.sh --case run#aConflictedRequestIsNotCounted` green and copy
      the output into `evidence/green-on-change.log`
- [x] 2.1 Prove mutation `1494.1` (already in `tools/loop/tests/loop-mutations.sh`, restored with #1453) restores
      the unfiltered count and the guard case notices; run
      `bash tools/loop/tests/loop-mutations.sh --files tools/loop/loop.conf --only 1494.1` and copy the output
      into `evidence/mutation-1494.1.log`
- [x] 3.1 State the counting rule in `guidelines/Backlog.recipes.md` section 7b
- [x] 3.2 Run `tools/check-case-names.sh`, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-openspec-hygiene.sh` and `tools/check-todo-references.sh`; record any refusal and its repair
- [x] 3.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-a-conflicting-request-is-not-counted --root .`
      and fix what it reports
- [x] 3.4 Classify the new capability spec in `tools/feature-list/specs.json`, run
      `openspec validate fix-a-conflicting-request-is-not-counted --strict`, and archive the change with
      `openspec archive --yes`
- [x] 4.1 Run the gate once and copy its XML tallies into the archived change's `evidence/` and the item's
      evidence directory
