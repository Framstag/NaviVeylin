<!-- reconstructed: 2026-12-18 from issue #1467, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The sensor tick reports a row it could not measure: the report is ungated, and no selector can spend a row's first exercise

## Why

- **Observed** ✗: 14 of the last 60 Sensors runs failed (23 %), every one at `Report the rows` with exit 10, and the report named the same sixteen rows: `ci-red-rate`, `document-size`, `entry-document-size`, `flake-rate`, `hotspot`, `libosmscout-lag`, `loop-spend`, `normative-purity`, `package-blob`, `package-extent`, `package-flat`, `pr-age`, `pr-open-count`, `routed-section-size`, `stale-branch`

- **Evidence** ⊨: `gh run view 50331858088 --log-failed` on the 2026-12-18T15:54:45Z run prints `stale row=…` sixteen times and ends `##[error]Process completed with exit code 10`; `stale-branch` has never been measured although its row landed with #1429 hours earlier. Each of the sixteen is declared in `tools/sensors/sensors.json`, named in the workflow's `--rows` lists (`sensors.yml:202`, `:217`

- **Mechanism 1 — the rows are skipped, the report is not** ⊨: the four row steps carry `if: steps.record.outputs.ready == 'true'` (`sensors.yml:197`, `:212`, `:229`, `:238`) and the report carries `if: always()` (`:252`), so a commit with no build artifact — docs-only, still building, red — skips every row and still runs the report that counts them stale. Those ticks are red by construction.

- **Mechanism 2 — the documented repair cannot run** ⊨: `tools/sensors/run.sh:30` has a scheduled tick *report* a row with no measurement rather than spend it (#667); only a `workflow_dispatch` with `apply=true` records a first measurement. Every step passes `--due --since`, and a dispatch's `since` is the previous tick's `createdAt` (`sensors.yml:145`), so it measures the one or two rows due in t

- **The change**: `openspec/changes/a-sensor-row-is-spent-before-it-is-reported-stale/` — `LOOP-CHANGE-READY: ok`, two requirements, the gate at `sensors.yml:252`, `run.sh --unmeasured`, the dispatch-only step, and the two cases `workflow#theReportIsGatedOnTheRecord` and `run#unmeasuredSelectsTheRowsWithNoRecord`.
<!-- fingerprint: d6043b9f1b1991a19d350ab825f445cdfd615159a11676a42740735d0f7d6280 -->
<!-- tier: b -->
<!-- change: a-sensor-row-is-spent-before-it-is-reported-stale -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

Applied: `tools/sensors/run.sh` gains `--unmeasured`, selecting the rows with no measurement on record whatever
their cadence; `.github/workflows/sensors.yml` adds a dispatch-only step running it, gated on
`steps.record.outputs.ready == 'true'`, and gates `Report the rows` on the same record; `guidelines/BacklogTooling.md`
§9 states the rule. The two cases `run#unmeasuredSelectsTheRowsWithNoRecord` and
`workflow#theReportIsGatedOnTheRecord` fail before the change (XML `tests=1 failures=1`, evidence/
`red-run-unmeasured.xml` and `red-report-gate.xml`) and pass with it (sensor-selftest `tests=118 failures=0`,
evidence/green-sensor-selftest.xml); mutations 11.1 and 11.2 redden each case and restore green
(evidence/mutations.log).

LOOP-ROUTE: guidelines/BacklogTooling.md §9

surface: 2 cases added, 0 rewritten, 0 fixtures realigned, 2 mutations added, 1 engine selector, 1 workflow step,
1 report gate, 1 guideline paragraph — `tools/look.sh 'first exercise|Report the rows|--unmeasured|report is gated'
--path tools/sensors --files` (26 matches in 3 files) and `--path .github/workflows --files` (6 matches in 1 file).
