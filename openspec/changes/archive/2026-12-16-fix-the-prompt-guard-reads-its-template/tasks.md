# Tasks

## 1. The case that refuses a slot-named scratch root

- [x] 1.1 Add `case_driver_aCasesScratchRootIsTheSameWidthWhateverTheSlot` to `tools/loop/tests/cases/driver.sh` (with
      its `# files: tools/loop/tests/loop-selftest.sh` first line) and its row in that file's `loop_shell_cases()`.
      *Verify*: `./tools/loop/tests/loop-selftest.sh --case 'driver#aCasesScratchRootIsTheSameWidthWhateverTheSlot'`
      selects and runs the one case — the driver's own registration check (a row, an arm and a body) runs first and
      would refuse the case before any suite minute is paid.
- [x] 1.2 Add the case's dispatch arm to `tools/loop/tests/loop-case-index.sh`.
      *Verify*: the same `--case` call above reaches the body (it reports on the slot directory, not on a missing arm).
- [x] 1.3 Run the case on this base and keep the failing output.
      *Verify*: `FAIL … the case root names its slot '0' …`, `1 of 1 cases failed`, copied to
      `.pi/issue-loop/items/1115/red-case.log` — the case is red before the fix.

## 2. The driver names the slot in a fixed width

- [x] 2.1 `start_case` in `tools/loop/tests/loop-selftest.sh` names the slot directory
      `"$selftest_case_root/$(printf '%03d' "$slot")"`, with the comment that says why the width is not the slot's own.
      *Verify*: task 1.3's case passes (`green-case.log`), and `run#theWorkerPromptFitsItsBudget` still reads a real
      render — the case body is untouched.

## 3. The rule and the note say what keeps the figure still

- [x] 3.1 `guidelines/BuildGate.md` §2a, the rule that owns `LOOP_WORKER_PROMPT_MAX_BYTES`, gains the sentence naming the
      fixed width and the case.
      *Verify*: `tools/look.sh 'refuses a name whose length moves' --path guidelines/BuildGate.md` prints it inside
      §2a.
- [x] 3.2 The note above `LOOP_WORKER_PROMPT_MAX_BYTES` in `tools/loop/loop.conf` gains the same sentence, on the
      paragraph that already explains why the bound sits above a real render.
      *Verify*: `tools/look.sh 'The pool may not move that figure' --path tools/loop/loop.conf` prints it.

## 4. Evidence and archive

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-prompt-guard-reads-its-template --root .`
      *Verify*: it reports nothing to repair.
- [x] 4.2 Archive the change with its delta (`openspec archive --yes`), then run the gate once.
      *Verify*: `LOOP-GATE:` in `.pi/issue-loop/items/1115/gate.log` carries a tally with no failure.
