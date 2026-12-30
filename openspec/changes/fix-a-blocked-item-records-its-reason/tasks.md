# Tasks — a blocked item records its reason

- [x] 1.1 Add `state#aBlockedItemRecordsItsReason` and its arm, declare its files, run it on base
      `3a54da2c9ef5fb9136887e58016c748340efdca6` and copy the red output into `evidence/red-on-HEAD.log` and
      `evidence/red-on-HEAD.xml`
- [x] 1.2 Add `block_stop_class_for_refusal` to `tools/loop/worktree-arm.sh`, pass `--stop-reason` on the
      refused-start arm (`:227`) with the first-clause note fallback, and classify the other direct blocked writes
      at `:109`, `:131`, `:313` and `tools/loop/run.sh:846`
- [x] 1.3 Extend the closed vocabulary and its usage error in `tools/loop/state-item.sh` with `branch-carries-work`,
      `base-moved` and `gate-red`
- [x] 1.4 Run the focused cases green and copy the output into `evidence/green-on-change.log` and
      `evidence/green-on-change.xml`
- [x] 2.1 State the new classes and the direct arm's mapping in `guidelines/Backlog.recipes.md` section 7e
- [x] 2.2 Raise the grown `tools/loop/layout.tsv` bounds with their reasons and add the new owned helper; run
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh`, `tools/check-case-names.sh` and `driver#noEngineFileExceedsItsBound`
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-a-blocked-item-records-its-reason --root .` and
      fix what it reports
- [x] 2.4 Classify the change's delta in `tools/feature-list/specs.json` (the delta's capability
      `agent-issue-loop` is already classified), run `openspec validate fix-a-blocked-item-records-its-reason --strict`,
      and archive with `openspec archive --yes`
- [ ] 3.1 Run the gate once and copy its XML tallies into the archived change's `evidence/` and the item's evidence
      directory
