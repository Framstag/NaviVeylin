# Tasks — growth is a sensor's finding, not a suite refusal

Spec: `agent-issue-loop` (delta `specs/agent-issue-loop/spec.md`). Gate: `tools/loop/tests/loop-selftest.sh`
(driver group while iterating, the full suite once) and `tools/sensors/tests/sensor-selftest.sh`. No Gradle build and
no device check are owed (`guidelines/Build.md` §2, the scope block).

## 1. Measure the readers and the record

- [ ] 1.1 Record every reader of the `bound` column (`grep -rn 'noEngineFileExceedsItsBound\|layout.tsv.*bound' tools/`)
  and the bound's mutation-record id in the change's evidence. Satisfies `Engine file growth is measured by the
  sensors, not a bound table`.
- [ ] 1.2 `tools/loop/tests/cases/driver.sh` — replace the bound case with `driver#noEngineFileBoundIsChecked`,
  `driver#theInventoryStillNamesEveryScript` and `driver#theRetiredBoundLeavesNoMutationRecord`.
  Verify: `bash tools/loop/tests/loop-selftest.sh --group driver` green.

## 2. Remove the bound and its record

- [ ] 2.1 `tools/loop/tests/loop-mutations.sh` — remove the bound's record and its label; the harness's `--check`
  reports no stale record. Revert-check: temporarily lengthen an engine script past the old bound, confirm the loop
  suite stays green, restore; rerun the driver group green.
  Verify: `bash tools/loop/tests/loop-mutations.sh --check` clean.
- [ ] 2.2 `tools/loop/layout.tsv` — remove the `bound` and `note` columns (and the derived cells if the sibling
  change has not already), leaving the file inventory.
  Verify: `driver#theInventoryStillNamesEveryScript`, `driver#everyEngineScriptIsInTheTable`.
- [ ] 2.3 `tools/sensors/tests/sensor-cases.sh` — case `hotspot#sourceSizeFilesTheGrownEngineFile`: a fixture engine
  file past the threshold yields a finding naming the path and its measure.
  Verify: `bash tools/sensors/tests/sensor-selftest.sh` green.
- [ ] 2.4 `guidelines/Backlog.md` §7 and `guidelines/BuildGate.md` §2a — the paragraphs that describe the bound now
  name the sensors as growth owners.
  Verify: `bash tools/check-doc-routes.sh`.

## 3. Close the change

- [ ] 3.1 Run the full loop suite once; record the tally and the driver-group time before/after in the change's
  evidence; name the exclusions (Gradle build and device check not owed).
  Verify: `bash tools/loop/tests/loop-selftest.sh` green.
