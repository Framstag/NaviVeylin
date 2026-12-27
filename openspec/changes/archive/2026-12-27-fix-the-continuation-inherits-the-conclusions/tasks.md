# Tasks — the continuation inherits what its predecessor concluded

## 1. The obligation in the two prompts

- [x] 1.1 `tools/loop/prompts/worker.md`: a section before the report block stating the three-part block at
  `{{EVIDENCE_DIR}}/conclusions.md`, and that it is kept as the child works.
  **Verify**: `tools/look.sh 'conclusions.md' --path tools/loop/prompts/worker.md` — one match.
- [x] 1.2 `tools/loop/prompts/worker-continuation.md`: the `{{CONCLUSIONS}}` bullet beside the ledger and the report.
  **Verify**: `tools/look.sh 'CONCLUSIONS' --path tools/loop/prompts/worker-continuation.md` — one match.

## 2. The run names the path, and says when there is none

- [x] 2.1 `tools/loop/child.sh` `continuation_prep`: resolve the block at the item's own directory, render it as
  `CONCLUSIONS=`, and record `LOOP-CONCLUSIONS: absent` when the file is not there.
  **Verify**: `run#theContinuationIsHandedWhatItsFirstWorkerConcluded` and `run#aWorkerThatLeftNoConclusionsIsReported`
  — pass.

## 3. The cases

- [x] 3.1 `tools/loop/tests/cases/run-7.sh`: the two cases, named in `loop_shell_cases()`, with their arms in
  `tools/loop/tests/loop-case-index.sh`.
  **Verify**: `bash tools/loop/tests/loop-selftest.sh --case run#theContinuationIsHandedWhatItsFirstWorkerConcluded`
  and the second — pass.
- [x] 3.2 The bound: `tools/loop/layout.tsv`'s `child.sh` row raised with the reason beside it.
  **Verify**: `driver#noEngineFileExceedsItsBound` — passes.

## 4. Rules and evidence

- [x] 4.1 `guidelines/Backlog.recipes.md`, the section the route names: the rule beside the ledger's.
  **Verify**: `tools/look.sh 'conclusions.md' --path guidelines/Backlog.recipes.md` — one match.
- [x] 4.2 Evidence copied into the change's `evidence/`: the red-on-HEAD runs and the green runs of the two cases.
  **Verify**: `ls openspec/changes/fix-the-continuation-inherits-the-conclusions/evidence` names them.
- [x] 4.3 The change's own delta classified in `tools/feature-list/specs.json`, and `openspec validate --strict` the
  change.
  **Verify**: `openspec validate fix-the-continuation-inherits-the-conclusions --strict` — passes.
