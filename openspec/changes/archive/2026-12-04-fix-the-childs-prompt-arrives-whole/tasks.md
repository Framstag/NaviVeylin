# Tasks — the child's own prompt arrives whole

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## 1. The path the adapter knows

- [x] 1.1 `tools/pi-child-events.sh`: export `LOOP_CHILD_PROMPT="$prompt"` beside `LOOP_CHILD_SESSION`, so the one path
      every child is handed is named by the adapter that handed it.
- [x] 1.2 Verify: `bash -n tools/pi-child-events.sh`, and
      `tools/look.sh 'LOOP_CHILD_PROMPT' --path tools/pi-child-events.sh`.

## 2. The class the bound holds whole

- [x] 2.1 `tools/pi-trim-result.mjs`: `childPromptBound(path, promptPath, roots)` — `0` when either path is missing and
      when `readKey` says they are not the same file, else the prompt's own length — and `bound = Math.max(bound,
      childPromptBound(path))` beside the gate-evidence class.
- [x] 2.2 Verify: `node --check tools/pi-trim-result.mjs`; the prompt is bounded above by
      `LOOP_WORKER_PROMPT_MAX_BYTES` (30 000), so the class is bounded and no key moves.

## 3. The case, and the red it carries

- [x] 3.1 `tools/loop/tests/cases/adapter.sh`: `case_adapter_theBoundExemptsTheChildsPrompt` — (a) the adapter names the
      prompt path it hands the child, (b) a 2 790 B prompt read at the recorded bound arrives whole with its tail and
      no `LOOP-TRIMMED` line, (c) a byte-identical copy under another name is still cut.
- [x] 3.2 `tools/loop/tests/loop-case-index.sh`: index the case.
- [x] 3.3 Revert-check: with `childPromptBound` returning `0` on the HEAD tree the case fails on arm (b), naming the
      cut it meets (evidence `evidence/red-on-head.log`).
- [x] 3.4 Verify: `tools/loop/tests/loop-selftest.sh --case adapter#theBoundExemptsTheChildsPrompt`, green after the
      restore (evidence `evidence/cases-1.log`).

## 4. The document the bound is stated in

- [x] 4.1 `guidelines/Backlog.recipes.md`, the paragraph "What it therefore re-reads of its own work, and the one bound
      on it": name the second class beside gate evidence, its bound, why it is bounded
      (`LOOP_WORKER_PROMPT_MAX_BYTES`), and the reads it removes (#1154's 7 to 9 and the 112 shell ranges).
- [x] 4.2 Verify: `tools/look.sh 'childPromptBound' --path guidelines/Backlog.recipes.md` names the sentence.
