# Tasks

- [x] 1.1 Add `land#aReplayThatWouldAdvanceTheBaseIsRefused` and `land#aWipCommitIsNeverAdopted`, rewrite
      `land#aReplayRefusalLeavesNoConflictMarkerBehind`, declare and index them, extend
      `run#theBaseAheadOfItsRemoteIsRefused` with the report land row assertions; run them on base `3286dcf` and copy
      the output into `evidence/red-on-base.log` and `evidence/red-on-base.xml`
- [x] 1.2 In `tools/loop/worktree.sh` refuse a `Loop-Interrupted:` commit and a branch the base cannot fast-forward,
      and remove the cherry-pick replay and `restore_marked_paths`
- [x] 1.3 In `tools/loop/report.sh` add the base-ahead land action read from the recorded stop reason
- [x] 1.4 Run the five focused cases green and copy the output into `evidence/green-on-change.log` and
      `evidence/green-on-change.xml`
- [x] 1.5 Replace mutation `1672.1` with `1788.1`–`1788.3` in `tools/loop/tests/loop-mutations.sh`; run
      `bash tools/loop/tests/loop-mutations.sh --check` and `driver#everyCaseDeclaresTheFilesItCanReach`
- [x] 2.1 State the base-ahead pre-flight, the replay refusal, the cut-child refusal and the report land row in
      `guidelines/Backlog.recipes.md` section 7d
- [x] 2.2 Raise the grown `tools/loop/layout.tsv` bounds with their reasons; run `tools/check-case-names.sh`,
      `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`,
      `tools/check-todo-references.sh` and `driver#noEngineFileExceedsItsBound`
- [x] 2.3 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-a-replay-never-advances-the-base --root .` and
      fix what it reports
- [x] 2.4 Classify the change's delta in `tools/feature-list/specs.json` (the delta's capability `agent-issue-loop` is
      already classified), run `openspec validate fix-a-replay-never-advances-the-base --strict`, and archive the
      change with `openspec archive --yes`
- [ ] 3.1 Run the gate once and copy its XML tallies into the archived change's `evidence/` and the item's evidence
      directory
