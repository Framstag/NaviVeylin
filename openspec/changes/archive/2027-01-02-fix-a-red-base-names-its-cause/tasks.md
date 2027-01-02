# Tasks

## 1. The red base names its cause

- [x] 1.1 Add `run#aRedBaseNamesTheCauseItRead` to `tools/loop/tests/cases/run-10.sh`, declare it in the chunk's
      `loop_shell_cases` and index its arm in `tools/loop/tests/loop-case-index.sh`; run it on base
      `9266b1191d357b1c586b4f51fbbf10f4466afe03` and copy the output into `evidence/red-on-HEAD.log` and
      `evidence/red-on-HEAD.xml` (requirement: A red base names the cause it read)
- [x] 1.2 Add `LOOP_BASE_CI_CAUSE_CMD` to `tools/loop/loop.conf` (empty by default) and read it in `tools/loop/run.sh`
      on the refusal branch, recording its first line beside the reading
- [x] 1.3 Add the `cause` field to the `base-ci-red` row in `tools/loop/events.tsv`
- [x] 1.4 Run `run#aRedBaseNamesTheCauseItRead` green and copy the output into `evidence/green-on-change.log` and
      `evidence/green-on-change.xml`

## 2. The rule and the record

- [x] 2.1 State the cause beside the reading in `guidelines/Backlog.recipes.md` section 7d
- [x] 2.2 Run the structural checks the gate's plan names (`tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`,
      `driver#noEngineFileExceedsItsBound`) and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-a-red-base-names-its-cause --root .`
- [x] 2.3 Classify the delta's requirement in `tools/feature-list/specs.json` if its id is unnamed and run `openspec
      validate fix-a-red-base-names-its-cause --strict`

## 3. The gate

- [ ] 3.1 Run the gate once and copy its XML tallies into the archived change's `evidence/`
