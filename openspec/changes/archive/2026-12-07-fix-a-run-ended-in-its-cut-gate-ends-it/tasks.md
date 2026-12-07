@@ -0,0 +1,43 @@
# Tasks — a run ended inside its cut gate ends that gate and records the bound

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## 1. The case, red first

- [x] 1.1 `run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound` in `tools/loop/tests/cases/run-8.sh`: the run reaches
      its cut gate (a stub that writes its own pid and stands), the case signals the run's own pid — read from
      `run.ownerPid` in the record the run wrote, not the subshell the case started — gives it the harness's grace and
      the untrappable kill, and then asserts the gate is gone, no `LOOP-GATE:` line was printed, `.run.stop` names
      `SIGTERM`, `.items[0].cutGate.result` is `bound`, and `.items[0].cutGate.log` names `cut-gate.log`.
- [x] 1.2 Its row in `loop_shell_cases`, its dispatch arm in `tools/loop/tests/loop-case-index.sh`, and its `# files:`
      declaration, which the driver's own first case reads.
- [x] 1.3 Verify red on the base: that case with the base commit's `tools/loop/run.sh` and `tools/loop/leftovers.sh` in
      the engine — `FAIL`, *the gate the run started was still running after the run that started it had gone*,
      `evidence/red-on-head.log`.

## 2. The run's handle on the gate

- [x] 2.1 `tools/loop/leftovers.sh`: start the cut gate under `set -m` in the background, keep its pid in
      `cut_gate_pid`, wait for it, and take the status from `wait` as the arm did from the subshell.
- [x] 2.2 `tools/loop/run.sh`: declare `cut_gate_pid` beside `$active_child` and end it in `on_exit` with
      `loop_end_group`, before the item is written.
- [x] 2.3 `tools/loop/run.sh`: the interrupted arm composes `--cut-gate "$cut_gate_log" --cut-gate-result bound` when a
      gate was running, so the record carries the bound and the log rather than a null.
- [x] 2.4 Verify: `bash -n tools/loop/run.sh tools/loop/leftovers.sh`, and the case green — `evidence/cases-1.log`.

## 3. The mutation record

- [x] 3.1 `1266.1` in `tools/loop/tests/loop-mutations.sh`: the one call that ends the group, so the named case reds.
- [x] 3.2 Verify: `bash tools/loop/tests/loop-mutations.sh --only 1266.1` — `RED … [28452 ms]`, restored green,
      `evidence/mutation-1266.1.log`.

## 4. The guideline, the change's own evidence, then the gate

- [x] 4.1 `guidelines/Backlog.recipes.md` section 7b carries the paragraph the diff owes: the gate is the run's own job in a
      group of its own, `on_exit` ends it, the item records `bound` beside the log, and the case and the record that
      pin it.
- [x] 4.2 Copy the logs into `evidence/`, confirm `tools/feature-list/specs.json` already names the capability
      (`agent-issue-loop` — no new id this change, so no classification row), run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-a-run-ended-in-its-cut-gate-ends-it --root .` and fix what
      it reports.
- [ ] 4.3 Run the project's gate once, on the archived change, and quote its tally in the report.
# ignored files under openspec/changes (the unarchived changes of this project):
--- /dev/null
