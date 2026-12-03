# Tasks — the budget decision is one object

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The verb

- [x] 1.1 Add `tools/loop/core/Budget.java`: the `budget` verb answering `{decision, reason, item, resumeAt}` from the
      recorded state plus `--streak`, `--floor-minutes` and `--now`, the five conditions in `cmd_next`'s own order and
      its own sentences (`--reason`/`--item` answer one field of the same decision).
- [x] 1.2 Declare it in `tools/loop/core/LoopCore.java` (one arm, one usage line) and in `tools/loop/core/CaseList.java`
      (`core#theBudgetDecisionIsOneObject`).

## 2. The caller

- [x] 2.1 Replace `cmd_next`'s two `jq` filters, its `read -r` and its floor arithmetic with one `loop_core budget`
      call: the stop prints the object's `reason` and exits `LOOP_STOP`, the continue enters the quota probe (unchanged,
      because that command is the project's) and prints the object's `item`.
- [x] 2.2 Verify: `bash -n tools/loop/state.sh` parses, `next` names one `loop_core budget` call, and no `-lt`
      comparison of minutes and no second floor derivation remain in the file.

## 3. The case

- [x] 3.1 `core#theBudgetDecisionIsOneObject`: one fixture per condition (cap, deadline, empty queue, streak, measured
      floor, configured minimum) plus the continue case, asserting the object's four fields, that a run the bounds cut
      is no streak, and that `next` prints the object's own sentence.
- [x] 3.2 Register it: the row in `tools/loop/core/CaseList.java` and the dispatch arm in
      `tools/loop/tests/loop-case-index.sh` (a `core#` name carries no shell-cases row).

## 4. The falsification

- [x] 4.1 Record `1120.1` in `tools/loop/tests/loop-mutations.sh`: the spread the floor is derived with widened, so a
      run that can pay for the next item is refused it.
- [x] 4.2 Re-point the two records the move stranded — `68.1` (the floor follows the cheapest item, issue #674) and
      `81.2` (the streak counts refusals only, issue #786) — at `tools/loop/core/Budget.java`.
- [x] 4.3 Verify: `loop-mutations.sh --check` reports every record applying, and `--only 68.1`, `--only 81.2`,
      `--only 1120.1` each `RED` on its case and `green again` after the restore.

## 5. The suite, then the gate

- [x] 5.1 `loop-selftest.sh --group state` — 39 cases pass, the shipped stop cases among them.
- [x] 5.2 `loop-selftest.sh --case core#theBudgetDecisionIsOneObject` — `PASS`.
- [x] 5.3 The gate once, over the tree this change leaves: `./tools/loop/gate.sh` — run at the close of #1120 (`tests=1388 failures=0 errors=0`), ticked from that record.
