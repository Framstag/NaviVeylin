# Tasks — the item's continuation is `child.sh`'s two bodies

- LOOP-ROUTE: guidelines/Backlog.md §7a

## 1. The bodies

- [x] 1.1 `tools/loop/child.sh`: `continuation_prep` beside `worker_phase` — the run's deadline refused when it has
      passed, `leftover_patch`, the reading that names the step (`worker-continuation` / `worker-checkpoint`),
      `worktree.sh continue-item` with `continuation-resume.log`, the patch's file/hunk/path counts, and the
      `worker-continuation.md` render with the entry's own placeholder pairs. It sets `continuation_continue` and prints
      the three `progress note` verdicts a chain that does not continue leaves.
- [x] 1.2 `tools/loop/child.sh`: `continuation_phase` — the `progress item` site, `run_child` into
      `worker-continuation-report.md`, `worker_report`/`worker_exit`/`worker_prompt`, the ceiling reading of issue #956
      and the `step A --name "$continuation_step"` record. `1` where the arm broke the chain, `0` where the loop went on.
- [x] 1.3 Verify: `bash -n tools/loop/child.sh`, and the bodies' text against the region they replace — the deleted
      region's statements against the bodies', comments and indentation aside, differ only by the two headers, the two
      closing braces and the `break`s the bodies return (`evidence/arm-vs-region.log`).

## 2. The entry keeps its loop and its sites

- [x] 2.1 `tools/loop/run.sh`: `run.sh:1005-1080` of the base becomes the loop the entry keeps (`run.sh:1006-1020`) —
      the `while` on `worker_exit`/`child_ended_by_context_bound`, the cap on `continuations_done` — with
      `continuation_prep` and `continuation_phase || break` inside it and the `progress item` site still printed by the
      entry. The names the outcome arms read are left set by the bodies.
- [x] 2.2 Verify: `bash -n tools/loop/run.sh`, `driver#theSourceOrderIsDeclared` green — the item sites are still the
      fourth and fifth in the entry — and the run it enters still finishes: `run#theContinuationArmIsTheChildsOwnBody`
      (`evidence/case-continuation-arm.log`).

## 3. The declarations

- [x] 3.1 `tools/loop/layout.tsv`: `continuation_prep` and `continuation_phase` added to `child.sh`'s `owns`, its note
      naming the arm, the `note` kind its bodies print, and the bound 984 → 1293 (the 1033 lines plus the quarter).
      `tests/cases/run-8.sh`'s bound follows the case it gained, 1068 → 1393.
- [x] 3.2 `tools/loop/phases.tsv`: the `item` row at order 5 keeps `child.sh`; its `reads` and `writes` already name
      exactly what the bodies read and write, so the row moves no line.
- [x] 3.3 `tools/loop/shared.tsv`: `continuation_prep`/`continuation_phase` declared `child.sh` → `run.sh`,
      `continuation_listing` declared `run.sh` → `child.sh`, `progress` gains `child.sh` and `deadline_epoch` moves its
      reader from `run.sh` to `child.sh`.
- [x] 3.4 Verify: `driver#everyEngineScriptIsInTheTable`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSourceOrderIsDeclared`, `driver#theSharedNamesAreDeclared`, `driver#aNameAssignedTwiceIsRefused`,
      `driver#anUndeclaredReadIsRefused`, `driver#aCallToALaterFilesFunctionFails` and
      `driver#noEngineFileExceedsItsBound` green (`evidence/cases-driver.log`).
- [x] 3.5 `tools/loop/tests/loop-mutations.sh`: record `1227.1` — `continuation_prep` renamed, so the row names a body
      the file no longer defines — and record `278.2`'s file and pattern follow the checkpoint step's line into
      `child.sh`. Verify: `bash tools/loop/tests/loop-mutations.sh --check` (`evidence/mutations-check.log`) and both
      records' own red/green passes (`evidence/mutation-1227.1.log`, `evidence/mutation-278.2.log`).

## 4. The case

- [x] 4.1 `tools/loop/tests/cases/run-8.sh#theContinuationArmIsTheChildsOwnBody`, dispatched from
      `tools/loop/tests/loop-case-index.sh`: it enters the run at the arm with the suite's stub child held past the
      checkpoint, and reads the continuation's report, the `worker-checkpoint` step, the one continuation child started,
      and the declarations that keep the bodies where their row says they are. Red on the base — the bodies are not
      there.
- [x] 4.2 Verify: the case green on the change (`evidence/case-continuation-arm.log`), red on the base
      (`evidence/red-on-head.log`: the attempt's patch, reason and prompt are a function of the file its row names,
      `expected '1', got '0'`), and the name it stands on noticed rather than promised
      (`evidence/mutation-1227.1.log`).

## 5. The pointers

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-continuation-is-a-named-arm --root .` — C5 on
      every `path:line` this change cites, C6 on `LOOP-ROUTE: guidelines/Backlog.md §7a`
      (`evidence/evidence-check.log`).

## 6. The record

- [x] 6.1 `specs/agent-issue-loop/spec.md`: the `phases.tsv` requirement MODIFIED, carrying the continuation arm as a
      fifth scenario with its case named. The capability `agent-issue-loop` is already classified in
      `tools/feature-list/specs.json` (`build-tooling`, not user-visible), so this change owes no new row there; the
      requirement keeps its heading, and so its id.
- [x] 6.2 Archive: `openspec archive fix-the-continuation-is-a-named-arm --yes`, and the gate run once over the
      archived tree.
