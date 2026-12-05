# Tasks — the item's worker is `child.sh`'s `worker_phase`

- LOOP-ROUTE: guidelines/Backlog.md §7a

## 1. The arm

- [x] 1.1 `tools/loop/child.sh`: `worker_phase` beside `child.sh:267`'s `run_child` — the item's `events_file` and
      `item_ledger`, the `WorkPackage` render to `work-package.md`, the two `render_prompt` calls with the same
      placeholder pairs, `worker_prompt_bound_check`, `run_child` into `worker-report.md`, `worker_exit` and the
      `loop_state step A --name worker` record. No `progress` site, no edge of the entry's.
- [x] 1.2 Verify: `bash -n tools/loop/child.sh`, and the arm's text against the region it replaces — the deleted
      region's statements against the arm's, comments and indentation aside, differ only by the function's header and
      its closing brace (`evidence/arm-vs-region.log`).

## 2. The entry keeps its site

- [x] 2.1 `tools/loop/run.sh`: `run.sh:980-1044` of the base becomes the one call at `run.sh:983`, with
      `progress item` still at `run.sh:979`. The names the arms below read are left set by the arm.
- [x] 2.2 Verify: `bash -n tools/loop/run.sh`, `driver#theSourceOrderIsDeclared` green — the item site is still the
      fourth in the entry — and the run it enters still finishes: `run#theWorkerArmIsTheChildsOwnBody`
      (`evidence/case-worker-arm.log`).

## 3. The declarations

- [x] 3.1 `tools/loop/layout.tsv`: `worker_phase` added to `child.sh`'s `owns`, its note naming the arm. The bound
      stays 984; the file stands at 941 lines.
- [x] 3.2 `tools/loop/phases.tsv`: the `item` row at order 4 keeps `child.sh`, its `reads` becomes
      `issue_json item_change item_dir state` and its `writes` `item_dir work-package.md worker-reference.md
      worker-prompt.md worker-report.md`.
- [x] 3.3 `tools/loop/shared.tsv`: `worker_phase` declared `child.sh` → `run.sh`; `change_readiness_of`'s entry read
      removed with its only caller; `child.sh` added to the callers of `loop_die` and `loop_state` and the readers of
      `measure_cmd` and `pre_gate`.
- [x] 3.4 Verify: `driver#everyEngineScriptIsInTheTable`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#theSourceOrderIsDeclared`, `driver#theSharedNamesAreDeclared`, `driver#aNameAssignedTwiceIsRefused`,
      `driver#anUndeclaredReadIsRefused`, `driver#aCallToALaterFilesFunctionFails` and
      `driver#noEngineFileExceedsItsBound` green (`evidence/cases-driver.log`).
- [x] 3.5 `tools/loop/tests/loop-mutations.sh`: 9.3's file becomes `tools/loop/child.sh`, because the `run_child` line
      its expression mutates moved there, and `1226.1` is added — `worker_phase` renamed, so the row names a body the
      file no longer defines. Verify: `bash tools/loop/tests/loop-mutations.sh --check`
      (`evidence/mutations-check.log`).

## 4. The case

- [x] 4.1 `tools/loop/tests/cases/run-8.sh#theWorkerArmIsTheChildsOwnBody`, dispatched from
      `tools/loop/tests/loop-case-index.sh`: it enters the run at the arm with the suite's stub child and reads the
      package, the reference, the prompt with no placeholder left, the report the child wrote, the `step A` record,
      and the four declarations that keep the body where its row says it is. Red on the base — the arm is not there.
- [x] 4.2 Verify: the case green on the change (`evidence/case-worker-arm.log`), red on the base
      (`evidence/red-on-head.log`: the arm's body is a function of the file its row names, `expected '1', got '0'`),
      and the name it stands on noticed rather than promised (`evidence/mutation-1226.1.log`: `worker_phase` renamed,
      the case red for that reason, the file restored byte for byte and green again).

## 5. The pointers

- [x] 5.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-worker-is-a-named-arm --root .` — C5 on every
      `path:line` this change cites, C6 on `LOOP-ROUTE: guidelines/Backlog.md §7a`
      (`evidence/evidence-check.log`).

## 6. The record

- [x] 6.1 `specs/agent-issue-loop/spec.md`: the `phases.tsv` requirement MODIFIED, carrying the worker arm as a fourth
      scenario with its case named. The capability `agent-issue-loop` is already classified in
      `tools/feature-list/specs.json` (`build-tooling`, not user-visible), so this change owes no new row there; the
      requirement keeps its heading, and so its id.
- [x] 6.2 Archive: `openspec archive fix-the-worker-is-a-named-arm --yes`, and the gate run once over the archived
      tree.
