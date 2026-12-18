# Tasks — the worker runs the deterministic checks its gate's scope map selects

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
and `guidelines/Backlog.recipes.md` section 7a for the paragraph that gains the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/prompt.sh` — `prompt#workerGradesItsOwnDiffBeforeItReports` asserts that the
      rendered worker prompt names the gate's own scope map, `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh`,
      `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`, `tools/check-case-names.sh`,
      `driver#noEngineFileExceedsItsBound`, that each check names its own repair, and that the pass closes nothing,
      waives nothing and re-runs no suite.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prompt#workerGradesItsOwnDiffBeforeItReports'` fails
      on the base with `'the gate's own scope map' not found` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`).
- [x] 1.2 The case's first-line `# files:` declaration names `tools/loop/prompts/worker.md`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#everyCaseDeclaresTheFilesItCanReach'` passes.

## 2. The fix and the record that proves it can fail

- [x] 2.1 `tools/loop/prompts/worker.md` — the "Grade your own diff before you hand it over" block gains one
      paragraph: ask for the gate's own scope map (`{{GATE_CMD}} --plan --base {{BASE}}`), run every deterministic
      structural check it selects, repair what it refuses, and remember the pass closes nothing, waives nothing and
      re-runs no suite.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'prompt#workerGradesItsOwnDiffBeforeItReports'` passes
      — `evidence/after-change.log`.
- [x] 2.2 `tools/loop/tests/loop-mutations.sh` — record `1433.1` renames the named rule-routes check in the prompt so
      the case must notice the missing structural pass.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only '1433.1'` reports `red-when-mutated: 1 ·
      not-noticed: 0 · restore-failures: 0` and restores the file — `evidence/mutation-1433-1.log`.
- [x] 2.3 `tools/loop/layout.tsv` — `tests/cases/prompt.sh` bound raised to 733 lines with its reason.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` passes.
- [x] 2.4 `tools/loop/loop.conf` — `LOOP_WORKER_PROMPT_MAX_BYTES` raised from 30 500 to 32 000 with its comment
      naming the 31 476 B composed render (the paragraph's 1 055 B).
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#theWorkerPromptFitsItsBudget'` passes —
      `evidence/prompt-bound.log`.

## 3. The guideline and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7a — the self-grading paragraph names the deterministic pass and the
      checks the gate's scope map selects.
      Verify: `bash tools/check-doc-routes.sh` and `bash tools/check-rule-routes.sh` pass — `evidence/check-doc-routes.log`,
      `evidence/check-rule-routes.log`.
- [x] 3.2 `openspec/changes/fix-the-worker-runs-the-gates-structural-checks/specs/agent-issue-loop/spec.md` — one ADDED
      requirement "The change child runs the deterministic checks its gate's scope map selects" with its one scenario
      and case.
      Verify: `bash tools/check-openspec-hygiene.sh` passes — `evidence/check-openspec-hygiene.log`.

## 4. The change's own checks, archive and gate

- [x] 4.1 `bash tools/check-todo-references.sh`, `bash tools/check-case-names.sh`, `bash tools/check-portability.sh`
      and `bash tools/loop/evidence-check.sh openspec/changes/fix-the-worker-runs-the-gates-structural-checks --root .`
      pass before the archive.
      Verify: their logs under `evidence/`.
- [ ] 4.2 The change archived with the delta it merges (`openspec archive --yes`), the archive being the completion
      owed before the gate.
      Verify: the change directory is under `openspec/changes/archive/` with a date prefix, and the main spec carries
      the extended requirement.
- [ ] 4.3 The project's gate, once, from the change root: `./tools/loop/gate.sh`.
      Verify: a `LOOP-GATE:` line with `failures=0 errors=0`, quoted in the report.
