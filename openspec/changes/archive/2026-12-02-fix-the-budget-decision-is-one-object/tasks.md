# Tasks — the budget decision is one object

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The verb

- [x] 1.1 Add `tools/loop/core/Budget.java`: one `budget` verb answering `{decision, reason, item, resumeAt}` from the
      recorded state plus `--streak` and `--floor-minutes`, the five conditions in the shell's own order and the
      shell's own sentences (`--reason`/`--item` answer one field of the same decision).
- [x] 1.2 Declare it in `tools/loop/core/LoopCore.java` (one arm, one usage line) and in
      `tools/loop/core/CaseList.java` (`core#theBudgetDecisionIsOneObject`).

## 2. The caller

- [x] 2.1 Replace `cmd_next`'s `jq` reason read and its floor arithmetic in `tools/loop/state.sh` with one
      `loop_core budget` call: the stop prints the object's `reason` and exits `LOOP_STOP`, the continue enters the
      quota probe (unchanged, because it runs the project's command) and prints the object's `item`.
- [x] 2.2 Verify: `bash -n tools/loop/state.sh`, and `tools/look.sh 'cmd_next' --path tools/loop/state.sh` names the
      one caller; no `-lt` comparison of minutes and no second floor derivation remain in the file.

## 3. The case, red first

- [x] 3.1 `core#theBudgetDecisionIsOneObject` in `tools/loop/tests/loop-cases.sh`: one fixture per stop condition
      (cap, deadline, empty queue, streak, measured floor, configured minimum) and the continue case, asserting the
      object's four fields, that a run the bounds cut is no streak, and that `next` prints the object's reason and
      returns the stop status.
- [x] 3.2 Register it: the row in `tools/loop/core/CaseList.java` and the dispatch arm in
      `tools/loop/tests/loop-case-index.sh`.
- [x] 3.3 Verify red on the base: the case body with the base commit's core sources and its own declared row
      (`LOOP_CORE_DIR`), `FAIL` with `loop-core: unknown verb 'budget'` (`evidence/red-on-head.log`).
- [x] 3.4 Verify green here, in this tree: `PASS` (`evidence/cases-1.log`), and the four shipped stop cases still
      green with no body changed (`evidence/cases-2.log`).

## 4. The falsification

- [x] 4.1 Record `1120.1` in `tools/loop/tests/loop-mutations.sh`: the floor comparison inverted, so the run
      continues where it cannot pay for the next item.
- [x] 4.2 Verify: `bash tools/loop/tests/loop-mutations.sh --only 1120.1` — `RED` on the case, `green again` after
      the restore (`evidence/mutation-1120.1.log`).

## 5. The change's own evidence, then the gate

- [x] 5.1 Copy the logs into `evidence/`, confirm this delta's capability is already classified
      (`tools/feature-list/specs.json` carries `agent-issue-loop`), run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-budget-decision-is-one-object --root .` and fix what
      it reports (`evidence/evidence-check.log`).
- [x] 5.2 Archive the change with the delta it merges (`openspec archive --yes`), then run the gate **once**:
      `./tools/loop/gate.sh` — the tree it measures is the tree this change left.
