# Tasks

- [x] 1.1 Add `run#aCancelledBaseRunIsNotARedBase` to `tools/loop/tests/cases/run-10.sh`, declare it in the chunk's
      `loop_shell_cases` and index its arm in `tools/loop/tests/loop-case-index.sh`; run it on base
      `1b59c260313b1201c4e77a286da398ab35e1a94f` and copy the output into `evidence/red-on-HEAD.log` and
      `evidence/red-on-HEAD.xml` (requirement: A base whose own CI answers no opinion does not refuse the start)
- [x] 1.2 In `tools/loop/run.sh:1040` admit `cancelled` beside `''|skipped`; state the cancelled reading in the
      comment above the check and in `tools/loop/loop.conf:60-71`
- [x] 1.3 Add mutation `1813.1` in `tools/loop/tests/loop-mutations.sh`, run
      `bash tools/loop/tests/loop-mutations.sh --check` and the focused mutation for `1813.1`
- [x] 1.4 Run `run#aCancelledBaseRunIsNotARedBase` green and copy the output into `evidence/green-on-change.log` and
      `evidence/green-on-change.xml`
- [x] 2.1 State the base-CI reading rule in `guidelines/Backlog.recipes.md` section 7d beside the start pre-flight
- [x] 2.2 Run the structural checks the gate's plan names (`tools/check-doc-routes.sh`,
      `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`,
      `tools/check-case-names.sh`, `driver#noEngineFileExceedsItsBound`) and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-a-cancelled-base-run-is-not-a-red-base --root .`
- [x] 2.3 Classify the delta's capability in `tools/feature-list/specs.json` if its requirement id is unnamed, run
      `openspec validate fix-a-cancelled-base-run-is-not-a-red-base --strict`, and archive the change with
      `openspec archive --yes`
- [ ] 3.1 Run the gate once and copy its XML tallies into the archived change's `evidence/`
