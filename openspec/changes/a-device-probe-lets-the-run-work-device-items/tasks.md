# Tasks — the device probe

## 1. The engine asks before it refuses

- [x] 1.1 `tools/loop/prescreen.sh` — read `checks.deviceAttached` from the profile into `device_probe`, and add
      `device_probe_answers`, which resolves the path against `LOOP_ROOT`, runs it, keeps its first line in
      `device_probe_reason` and answers with its exit status.
      Verify: `bash -n tools/loop/prescreen.sh`.
- [x] 1.2 `tools/loop/prescreen.sh` — the device branch asks the probe before it writes the verdict, so an item the
      probe answers keeps the queued verdict and carries the probe's line as its evidence.
      Verify: `prescreen#aDeviceTheProjectAnswersIsWork`, `prescreen#aDeviceTheProbeRefusesStaysAVerdict`.
- [x] 1.3 `tools/loop/tests/cases/prescreen.sh` — narrow `prescreen#deviceItemIsAVerdictNotWork` to the no-probe
      project it always meant, and add the two cases above to `LOOP_SHELL_CASES`.
      Verify: the group run — `loop-selftest.sh --group prescreen` is 66 of 66.

## 2. The profile declares the probe

- [x] 2.1 `tools/tooling.json` — `checks.deviceAttached = "tools/check-device-attached.sh"`, and the `checks.comment`
      states that the exit status is the answer, that the probe is given `LOOP_SLOT`, and that an empty value keeps
      the previous rule.
      Verify: `jq -e '.checks.deviceAttached' tools/tooling.json`.
- [x] 2.2 `tools/check-device-attached.sh` — the project's probe: `NV_DEVICE_SLOTS` names the slots that may drive
      the device (default `2`), the serial comes from `adb devices`, and the line is
      `LOOP-DEVICE-ATTACHED: attached serial=<serial>` or `LOOP-DEVICE-ATTACHED: none — <why>`.
      Verify: run it with `LOOP_SLOT=1` (refused) and `LOOP_SLOT=2` (attached), measured 2026-12-24 against
      `emulator-5554`.

## 3. The worker knows what such an item's proof is

- [x] 3.1 `tools/loop/prompts/worker.md` — a paragraph after the verdict table: a `needs-device` verdict is never
      the worker's to overturn, an item the probe offered is the worker's, its proof is the device's screenshot and
      logcat, and the device is never wiped, rebooted or reinstalled.
      Verify: `run#theWorkerPromptFitsItsBudget` (25 829 of 32 500 bytes).

## 4. The falsification and the tables

- [x] 4.1 `tools/loop/tests/loop-mutations.sh` — record `1660.1` removes the probe from the device branch and must
      make `prescreen#aDeviceTheProjectAnswersIsWork` fail.
      Verify: the record applies (`mutation#everyDeclaredRecordApplies`) and the mutation run turns that case red.
- [x] 4.2 `tools/loop/layout.tsv` — raised for the three files that grew, by `tools/gen-layout-table.sh`.
      Verify: `driver#noEngineFileExceedsItsBound`.
- [x] 4.3 The change's own check: `bash tools/check-change-readiness.sh openspec/changes/a-device-probe-lets-the-run-work-device-items`
      prints `LOOP-CHANGE-READY: ok`.
