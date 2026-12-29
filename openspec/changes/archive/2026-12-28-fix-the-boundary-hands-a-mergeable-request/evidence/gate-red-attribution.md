# Gate red attribution — item #1491 (phase F)

The project's gate ran once for this change. Its log is `gate.log` in this directory (the run's copy); its last
line is the `LOOP-GATE:` line the run carries. Four tallies in that line are not green: the three steps in its
`failing:` tail and its one `base-red:` step. Every file and every case that fails sits outside the change's own
paths, and each step was measured red in a clean base tree — a tree carrying none of this item's work — before this
change was applied. The change itself is archived as `2026-12-28-fix-the-boundary-hands-a-mergeable-request`, tasks
complete.

The change's six paths (its own `LOOP-MEASURE-PATH` lines): `guidelines/Backlog.recipes.md`,
`openspec/changes/fix-the-boundary-hands-a-mergeable-request/`, `tools/loop/close-arm.sh`,
`tools/loop/layout.tsv`, `tools/loop/tests/cases/land.sh`, `tools/loop/tests/loop-mutations.sh`.

## Waived — `bash tools/check-gate-coverage.sh` (its XML: errors="1")

- Red now: `gate.log` carries `LOOP-GATE-COVERAGE: tracked=18997 named=18798 allowlisted=180 unnamed=19` and its 19
  `LOOP-GATE-COVERAGE-UNNAMED:` lines name dot-output files plus `tools/check-device-attached.sh`,
  `tools/check-gate-coverage.sh`, `tools/gate-coverage-allow.txt`, `tools/gen-layout-table.sh` — no change path among
  them. This gate could not re-measure the clean base: `LOOP-GATE-BASERED-UNMEASURED:bash tools/check-gate-coverage.sh
  — no clean tree at 740b33df5dab to measure it in, so its red stays with the item`.
- Red before: `cut-gate.log` (this item's earlier, cut run) carries `LOOP-GATE-BASERED:bash tools/check-gate-coverage.sh:1`,
  measured red in a clean tree at `08a26117a3a70e92d9c57bee72f216e49685fec3`, and
  `bash_tools_check-gate-coverage.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json` here records that base's red with
  `LOOP-GATE-COVERAGE-UNNAMED: .one-case.out` already unnamed there. The run's base-red-cache carries this step red
  at 13 distinct base commits.

## Waived — `tools/loop/tests/loop-mutations-selftest.sh` (2 of 52)

- Red now: `gate.log` carries `FAIL an unnoticed mutation exits non-zero: expected [1] got [0]`,
  `FAIL and it says the case did not notice: expected [did not notice the mutation] in [loop-mutations: scratch …]`,
  `RESTORE-FAILED probe-stays-green  report#headerAndTableShape stayed red after the restore` and
  `loop-mutations-selftest: 2 of 52 cases failed — the mutation harness does not hold its own guards`. The red case
  is `report#headerAndTableShape`, a report-group case on no change path, and it stayed red after the harness
  restored its own copy — red in the tree independent of any mutation.
- Red before: `tools_loop_tests_loop-mutations-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json` here
  records the same two failing cases in a clean tree at `08a26117a3a70e92d9c57bee72f216e49685fec3` — a tree where
  the change's edit to `tools/loop/tests/loop-mutations.sh` does not exist — and `cut-gate.log` carries
  `LOOP-GATE-BASERED:tools/loop/tests/loop-mutations-selftest.sh:1`. The run's base-red-cache carries this step red
  at 14 distinct base commits. The change only adds mutation record 1491.1 to the harness file, and the gate itself
  ran `bash tools/loop/tests/loop-mutations.sh --check` green.

## Waived — `tools/tests/check-portability-selftest.sh` (2 of 31)

- Red now: `gate.log` carries `FAIL foreign#toolchainRunsEndToEnd`,
  `FAIL foreign#emptyGateCommandStillRunsThePhases` and `check-portability-selftest: 2 of 31 cases failed`.
- Red before: `tools_tests_check-portability-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json` here
  records both cases red in a clean tree at `08a26117a3a70e92d9c57bee72f216e49685fec3` (beside
  `porting#everyCommandInTheRecipeRuns`, which passes now), and `cut-gate.log` carries
  `LOOP-GATE-BASERED:tools/tests/check-portability-selftest.sh:2`. The run's base-red-cache carries this step red
  at 22 distinct base commits. The foreign cases run in a synthetic project that carried none of this change's edits
  when they were measured red.

## Base-red, measured by the gate itself (not waived)

`gate.log` carries `LOOP-GATE-BASERED:tools/loop/tests/loop-selftest.sh --from-git 740b33df5daba402d44e4b189b267380427fd78e
--tier fast:1`, read from a clean-tree measurement of the run's own base — the gate line already attributes this
step to the base.

## The red test this change answers

`red-on-base.xml` here: `leftovers#aCleanRequestIsLanded`, `tests="1" failures="1"`,
`timestamp="2026-12-28T11:52:18Z"` — failing on the base without the change. `green-on-change.xml` carries the same
case green with the change, and `mutation-1491.1.log` carries the mutation that restores the old filter and goes red
again.

## What was copied here

- the gate's own tally XMLs — all 27 `*.xml` under the gate's `app/build/test-results/loop-gate/`, one per gate step
- `gate.log` — the gate's own log, ending in the `LOOP-GATE:` line
- `cut-gate.log` — the earlier cut run's gate log, carrying the clean-base measurements at
  `08a26117a3a70e92d9c57bee72f216e49685fec3`
- `bash_tools_check-gate-coverage.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json`,
  `tools_loop_tests_loop-mutations-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json` and
  `tools_tests_check-portability-selftest.sh-08a26117a3a70e92d9c57bee72f216e49685fec3.json` — the clean-base case
  records from the run's base-red-cache

Every file above is also copied into the item's evidence directory, `.pi/issue-loop/items/1491`.
