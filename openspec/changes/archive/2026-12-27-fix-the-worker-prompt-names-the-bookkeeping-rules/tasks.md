# Tasks

- [x] 1.1 Add `prompt#theBookkeepingRulesAreInThePrompt` to `tools/loop/tests/cases/prompt.sh`, with its arm in
      `tools/loop/tests/loop-case-index.sh`; run it red on HEAD and copy the output into `evidence/red-on-HEAD.xml`
- [x] 1.2 Add the "engine's bookkeeping rules, before the gate" checklist to `tools/loop/prompts/worker.md`
- [x] 2.1 Run `tools/loop/tests/loop-selftest.sh --case prompt#theBookkeepingRulesAreInThePrompt` green and copy
      the output into `evidence/after-change.xml`
- [x] 3.1 Raise the rows of `tools/loop/tests/cases/prompt.sh` (752) and `tools/loop/tests/loop-case-index.sh` (890)
      in `tools/loop/layout.tsv`, with the reason beside each number
- [x] 3.2 Raise `LOOP_WORKER_PROMPT_MAX_BYTES` in `tools/loop/loop.conf` and record the measurement behind it
- [x] 4.1 State the requirement in the `agent-issue-loop` spec and archive this change with its delta
- [x] 5.1 Run `bash tools/loop/evidence-check.sh openspec/changes/fix-the-worker-prompt-names-the-bookkeeping-rules --root .`
      and fix what it reports
- [x] 5.2 Run the gate once and copy its XML tallies into the change's `evidence/`
