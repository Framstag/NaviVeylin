# Tasks — the empty answer's arm is `child.sh`'s two bodies

- LOOP-ROUTE: guidelines/Backlog.md §7

## 1. The bodies

- [x] 1.1 `tools/loop/child.sh`: `empty_answer_prep` (`:929`) beside `continuation_phase` — the arm's comment, the
      tree reading (`worktree.sh head` against `base`, then the worktree's own status), the three guards, the
      `LOOP_RETRY_MAX` entry the retry spends, the `worker-continuation.md` render into `worker-prompt-retry.md` with
      `PATCH=none` and the `change-not-answer-retry` emit. It leaves `empty_answer_ask` at `1` when the silence is
      asked once more, `0` when it is not.
- [x] 1.2 `tools/loop/child.sh`: `empty_answer_phase` (`:992`) — `run_child` into `worker-report-retry.md`, the three
      names the arms below read (`worker_report`, `worker_prompt`, `worker_exit`), the reading of the project tree
      the child left, and the `step A --name worker-answer-retry` record with its two byte counts.
- [x] 1.3 Verify the arm is the region it replaces, statement by statement:
      `evidence/arm-vs-region.log` — 34 statements in `run.sh:1054-1125` of the base against 40 in the two bodies,
      differing only by the two headers, the two braces, `empty_answer_ask=0`/`=1`, the early return that reads it,
      and the `progress item` line that stayed in the entry.

## 2. The entry keeps its site

- [x] 2.1 `tools/loop/run.sh`: the base's `:1054-1125` becomes `:1054-1062` — the comment naming the owner, the call
      to `empty_answer_prep` (`:1058`), and inside one `if` on `empty_answer_ask` the `progress item` site the table
      reads at order 6 (`:1060`) and the call to `empty_answer_phase` (`:1061`).
- [x] 2.2 Verify: the gate-report aliases at `run.sh:1066-1071` name the same three variables, so the arms below read
      the retry's answer where they read the first child's, and the three run cases that read the arm are green —
      `run#aPhaseThatWroteNothingIsAskedOnceMore`, `run#anEmptyAnswerOverACommitIsTheChangePhasesFailure` and
      `run#anEmptyAnswerOverWorkIsRetriedBeforeTheStop` (`evidence/cases-targeted.log`).

## 3. The declarations

- [x] 3.1 `tools/loop/layout.tsv:21`: `empty_answer_prep` and `empty_answer_phase` added to `child.sh`'s `owns` after
      the worker arm they sit beside; the bound stays `1293` (the file reads 1114 lines) and the note is unchanged.
- [x] 3.2 `tools/loop/phases.tsv` — unchanged: the `item` row at order 6 (`:31`) already names `child.sh` with
      `worker-report item_dir` as what it reads and `worker-prompt-retry.md worker-report-retry.md` as what it writes.
- [x] 3.3 `tools/loop/shared.tsv`: `empty_answer_prep` (`:48`) and `empty_answer_phase` (`:47`) declared `child.sh` →
      `run.sh`; `retry_max` (`:170`) and `retry_spent_child_start` (`:171`) declared `run.sh` → `child.sh`, because
      the bodies read the entry's own column-0 values; `child.sh` added to the readers of `change_answered` (`:24`)
      and `outside_write_decides` (`:139`), which the bodies call.
- [x] 3.4 Verify: `driver#everyEngineScriptIsInTheTable`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSourceOrderIsDeclared`, `driver#theSharedNamesAreDeclared`, `driver#aNameAssignedTwiceIsRefused`,
      `driver#anUndeclaredReadIsRefused`, `driver#aCallToALaterFilesFunctionFails` and
      `driver#noEngineFileExceedsItsBound` green (`evidence/cases-targeted.log`).
- [x] 3.5 `tools/loop/tests/loop-mutations.sh:1316`: `970.1`'s file becomes `tools/loop/child.sh`, because the guard
      line its expression mutates moved there. Verify: `bash tools/loop/tests/loop-mutations.sh --only 970.1` is red
      on the mutation and green on the restore (`evidence/mutation-970.1.log`), and
      `bash tools/loop/tests/loop-mutations.sh --check` reports every selected record applying to the file it names
      (`evidence/mutations-check.log`, exit 0).

## 4. Not this unit

- [x] 4.1 Left alone, as the work package's "Not this unit" states: `run#theEmptyAnswerArmIsTheChildsOwnBody` and its
      entry in `tests/cases/run-8.sh`'s case list, `tests/fixtures/pi`'s `*retry*` role, `tests/loop-case-index.sh`,
      the `agent-issue-loop` scenario and mutation `1228.1` are #1233's. No record is written under `1232.1` — the
      name a run wrote on 2026-12-05 and measured red twice for one case.

## 5. Evidence and the gate

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-empty-answer-arm-is-the-childs-own-body --root .`
      reports no `FAIL` from the change root, before the gate (`evidence/evidence-check.log`).
- [x] 5.2 The change is archived with the evidence it cites (`openspec archive --yes`), so the tree the gate measures
      and the tree a round reads are one.
- [x] 5.3 `./tools/loop/gate.sh` runs once, after the archive, and its `LOOP-GATE:` line is quoted in the report.
