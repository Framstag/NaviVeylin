# Tasks — land the core one verb at a time

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate: `tools/loop/tests/loop-selftest.sh`
(`--group report --group core` while iterating, the full suite once). No Gradle build and no device check are owed
(`guidelines/Build.md` §2, the scope block).

## 1. First slice: the report's spend lines read the core

- [ ] 1.1 Record the baseline: `grep -c 'jq ' tools/loop/report.sh` (76 at 2026-12-31) and the `report#` case list;
  write both to the change's evidence. Satisfies `A protocol verb lands in one change that keeps the boundary`.
- [ ] 1.2 `tools/loop/report.sh` — replace the spend computation's `jq` expressions with one call to the existing
  `spend` verb; the human lines and exit codes stay byte-identical.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group report --group core` green, no test edited; the `jq` count
  for the spend computation is zero.
- [ ] 1.3 `tools/loop/core/Cases.java` / `tools/loop/tests/loop-cases.sh` — `core#aReplacedScriptHasNoJqForIt` and
  `core#aCoreSliceNamesNoSuccessorDependency`; `report#spendComesFromTheCoreVerb` asserts one spend line through the
  verb.
  Verify: the three cases green via `--group report --group core`.
- [ ] 1.4 `tools/loop/tests/loop-mutations.sh` — one record making the verb's spend field wrong and requiring
  `report#spendComesFromTheCoreVerb` to fail. Revert-check: apply the mutation, confirm that case fails for the right
  reason, restore, rerun green (`tools/loop/tests/loop-mutations.sh --only <id>`).

## 2. The stalled changes retire or re-cut

- [ ] 2.1 `openspec/changes/` — record which stalled change this slice contributes to (`the-run-state-is-typed`,
  `run-event-stream-is-typed`, `the-bounds-spend-and-budget-are-typed`, `loop-protocol-core-in-java`): close the one
  this slice satisfies with the slice's commit and the shipped requirement it serves, or re-cut the others to one
  task per script. Verify: `bash tools/check-change-readiness.sh --all` reports every remaining open change `ok`;
  `bash tools/check-openspec-hygiene.sh` passes.
- [ ] 2.2 `guidelines/Backlog.md` §7, `guidelines/Backlog.recipes.md` §7c — state the one-slice landing rule and the
  no-successor-dependency refusal. Verify: `bash tools/check-doc-routes.sh`.

## 3. Close the change

- [ ] 3.1 `tools/loop/layout.tsv` — restate bounds for the files this slice grows (report.sh, driver/case files).
  Verify: `driver#noEngineFileExceedsItsBound`.
- [ ] 3.2 Run the full suite once; record the tally and the `jq` count before/after in evidence; name the exclusions
  (Gradle build and device check not owed).
  Verify: `bash tools/loop/tests/loop-selftest.sh` green.
