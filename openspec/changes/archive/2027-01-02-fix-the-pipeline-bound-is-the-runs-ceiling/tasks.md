# Tasks — the pipeline's bound is the ceiling the run declares

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the evidence
eliminated, `openspec/specs/backlog-sensors/spec.md`'s new requirement for what the delta must hold,
`guidelines/BacklogTooling.recipes.md` §10 for the rule the guideline gains. No compiled file is touched, so this
change owes the structural checks rather than a build.

## 1. The red case (before any production code)

- [x] 1.1 `tools/sensors/tests/sensor-cases.sh` — the case `sensors#thePipelineBoundIsTheRunsCeiling`: it writes a
      profile whose `LOOP_MAX_IN_FLIGHT` is 5, then 7, then a non-number, and drives `tools/pr-open-count.sh` with
      `SENSORS_THRESHOLD=200` (the registry's field, deliberately far above the reading) over six open requests.
      Verify: fails on HEAD — `bash tools/sensors/tests/sensor-selftest.sh --case
      sensors#thePipelineBoundIsTheRunsCeiling` reports `tests=1 failures=1`, the reader absent
      (`evidence/red-ceiling.log`, `evidence/red-ceiling.xml`).
- [x] 1.2 `tools/sensors/tests/sensor-cases.sh` — the same-case-list entry and dispatch line, and the existing
      `sensors#thePipelineConditionsReadTheForge` now reads each row's declared command from the registry instead of
      asserting one script for all three rows. Verify: fails on HEAD —
      `expected 'tools/pr-open-count.sh', got 'tools/sensors/conditions/pipeline.sh'`
      (`evidence/red-forge.log`, `evidence/red-forge.xml`).

## 2. The reader

- [x] 2.1 `tools/pr-open-count.sh` (new) — reads `LOOP_MAX_IN_FLIGHT` from `${LOOP_CONF:-tools/loop/loop.conf}` in a
      subshell, refuses a value that is not a number as the engine's error outcome
      (`no-numeric-ceiling`, fields `{"scope":"pipeline"}`), and otherwise runs
      `tools/sensors/conditions/pipeline.sh` with `SENSORS_THRESHOLD` set to the ceiling. It lives outside
      `tools/issues`, `tools/sensors` and `tools/loop`. Verify: `bash -n tools/pr-open-count.sh`, and the case of
      task 1.1 passes.

## 3. The registry row and the finding's bound

- [x] 3.1 `tools/sensors/sensors.json` — the `pr-open-count` row: `cmd` is `tools/pr-open-count.sh`, `threshold` is
      `0` (the numeric field the engine requires, never compared), and the comment states where the bound is read.
      Verify: `jq -c '.rows[]|select(.id=="pr-open-count")' tools/sensors/sensors.json` shows the new command, and
      `sensors#thePipelineConditionsReadTheForge` passes.
- [x] 3.2 `tools/sensors/lib.sh` — `sensors_emit` takes an optional eighth argument and emits `bound` only when it
      is given, so no other row's finding changes. Verify: `sensors_emit` with and without the argument prints the
      finding with and without the key (the case of task 1.1 asserts `"bound":"5"` and `"bound":"7"`).
- [x] 3.3 `tools/sensors/conditions/pipeline.sh` — `emit_clear_or_violation` hands the threshold it compared to
      `sensors_emit`, so all three pipeline rows' findings name their bound. Verify: the case of task 1.1.
- [x] 3.4 `tools/sensors/run.sh` — `sensors_issue_body` prints the finding's `bound` when it carries one and the
      row's field otherwise, so the item a reading files names the ceiling. Verify: the three-row case and the
      whole self-test stay green; the line is `jq -r '.bound // empty'` with the row's field as the fallback.

## 4. The rule in the guideline

- [x] 4.1 `guidelines/BacklogTooling.recipes.md` §10 — one paragraph after the engine/project table: a bound the
      run declares is read through the project's command rather than copied into the registry, the reader is
      `tools/pr-open-count.sh`, and a ceiling that cannot be read is an error. Verify:
      `bash tools/check-doc-routes.sh` and `tools/look.sh 'One quantity is declared once'` resolve the file.

## 5. Falsification — one mutation

- [x] 5.1 Revert-check the reader's hand-over: in `tools/pr-open-count.sh` delete the line
      `export SENSORS_THRESHOLD="$ceiling"` (one mutation), so the engine falls back to the `SENSORS_THRESHOLD` the
      case passed in (200). Verify: `bash tools/sensors/tests/sensor-selftest.sh --case
      sensors#thePipelineBoundIsTheRunsCeiling` fails on `'\"verdict\":\"violation\"'` — six against 200 reads
      clear — and passes again once the line is restored (`evidence/revert-check.log`,
      `evidence/revert-check.xml`).

## 6. The structural checks this delta owes

- [x] 6.1 `bash -n` on every touched shell file, `bash tools/check-portability.sh` (the reader introduces no
      project value into an engine), `bash tools/check-case-names.sh` (the new case resolves through
      `tools/case-harnesses.json`'s `sensors` row) and `bash tools/check-openspec-hygiene.sh`.
- [x] 6.2 `bash tools/sensors/tests/sensor-selftest.sh` — the whole suite, 124 cases, green
      (`evidence/sensor-selftest.log`, `evidence/sensor-selftest.xml`).
