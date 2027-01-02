# Tasks — the suite records the phases each case's run reached

Reference: `proposal.md` for the evidence and the surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7c for the gate's suite and the `# files:` declaration a case's selection
reads.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/driver.sh:989` and `tools/loop/tests/loop-case-index.sh:15` — add
      `driver#thePhasesACaseReachedAreRecorded`: a run whose engine reports `progress gate` twice and `progress
      prescreen` once and refuses with 2; the case asserts the trace holds `gate` and `prescreen` once each under the
      case's name, that the run still returns 2, and that a missing trace table is no rows and no failure.
      Verify: on base `83a710725a8c7f36cf4eaab910411ad031b48721` it FAILs with
      `each phase the run reported is recorded once, under the case's own name: expected 'driver#probe<TAB>gate;driver#probe<TAB>prescreen;', got ''`
      — `tests="1" failures="1"` (`2027-01-02T17:45:35Z`), `evidence/red-on-HEAD.xml`, `evidence/red-on-HEAD.log`.

## 2. The fix

- [x] 2.1 `tools/loop/tests/loop-cases.sh:399` — add `loop_case_record_phases`: read the run's event file
      (`$p/.pi/issue-loop/run-events.jsonl`), take every `"phase"` of a `"kind":"progress"` line, deduplicate, and
      append `<case>\t<phase>` to `$LOOP_CASE_PHASES`; a missing table or event file returns 0.
- [x] 2.2 `tools/loop/tests/loop-cases.sh:417` — `run_loop` captures the run's status, calls
      `loop_case_record_phases`, and returns the status unchanged (a refused run still exits 2).
- [x] 2.3 `tools/loop/tests/loop-selftest.sh:1029` — `start_case` exports `LOOP_CASE_NAME` and `LOOP_CASE_PHASES`, and
      `tools/loop/tests/loop-selftest.sh:1382` puts `phases_file` beside `selftest-costs.tsv`.
- [x] 2.4 `tools/loop/layout.tsv:45` and `:74` — raise the bounds of `tests/cases/driver.sh` (to 3078) and
      `tests/loop-cases.sh` (to 4179), with the reason beside each number.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#thePhasesACaseReachedAreRecorded` PASSes —
      `tests="1" failures="0"` (`2027-01-02T17:45:40Z`), `evidence/after-change.xml`, `evidence/after-change.log`.

## 3. Structure and the affected selection

- [x] 3.1 `bash tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach` PASSes (the plan's
      first line, the declaration this delta could narrow).
- [x] 3.2 `bash tools/check-gate-coverage.sh`, `bash tools/check-rule-routes.sh`, `bash tools/check-doc-routes.sh`,
      `bash tools/check-todo-references.sh` and `bash tools/check-case-names.sh` are green.
- [x] 3.3 The project's gate, run once, records the item's verdict; its `LOOP-GATE:` tally is quoted in the worker's
      report.
