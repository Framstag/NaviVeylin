# Tasks — the worker prompt names the engine's three bookkeeping rules

No task compiles anything: the change touches one prompt skeleton, one cases file, the case index, two layout bound
rows and a spec delta — no Android source, no engine script and no profile field. The structural check of the files
it edits is the case that renders the prompt plus the gate's structural checks; no build is run.

## 1. The red case

- [x] 1.1 `tools/loop/tests/cases/prompt.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `prompt#theBookkeepingRulesAreInThePrompt`, its row in `loop_shell_cases` and its dispatch arm: renders the
      worker prompt and asserts the three bookkeeping rules, the `layout_shared_awk … rows` regeneration command and
      that a row raised without its reason is refused. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case 'prompt#theBookkeepingRulesAreInThePrompt'` fails on the base
      with `the prompt names the layout bound a grown engine file raises: 'layout.tsv' not found in: # Worker — one
      item, phases A–D` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`,
      `2026-12-20T12:57:20Z`).

## 2. The checklist and its declarations

- [x] 2.1 `tools/loop/prompts/worker.md` — add the short bookkeeping checklist naming the three rules, the command
      `layout_shared_awk … rows` that regenerates `shared.tsv`, and the sentence that a row raised without its
      reason is refused. Verify: the same case passes — `evidence/after-change.log`, `evidence/after-change.xml`
      (`XML tests=1 failures=0`, `2026-12-20T12:58:29Z`).
- [x] 2.2 `tools/loop/layout.tsv` — raise the `tests/cases/prompt.sh` and `tests/loop-case-index.sh` bound rows to
      the files' new sizes with the reason beside the number, and raise `LOOP_WORKER_PROMPT_MAX_BYTES` in
      `tools/loop/loop.conf` with its reason if the composed prompt crosses it. Verify:
      `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `bash tools/loop/tests/loop-selftest.sh --case 'run#theWorkerPromptFitsItsBudget'` pass.
- [x] 2.3 `openspec/changes/fix-the-worker-prompt-names-the-bookkeeping-rules/specs/agent-issue-loop/spec.md` — the
      ADDED requirement and scenario naming the case. Verify: `openspec validate
      fix-the-worker-prompt-names-the-bookkeeping-rules --strict` and `tools/check-openspec-hygiene.sh` pass.

## 3. The deterministic pass

- [x] 3.1 Run the deterministic checks the gate's plan names for this delta (`tools/check-doc-routes.sh`,
      `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`, `tools/check-todo-references.sh`,
      `tools/check-case-names.sh`) and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-the-worker-prompt-names-the-bookkeeping-rules --root .`; fix what they refuse. Verify:
      each exits 0.
