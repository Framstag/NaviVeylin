# Design — the suite records the phases each case's run reached

## Root cause

The suite has the fact and throws it away. A run reports every boundary it crosses with a `progress <phase>` event
(`tools/loop/events.tsv:147`) into its own event file, and the driver's `run_loop`
(`tools/loop/tests/loop-cases.sh:396`) starts that run but keeps only its exit status; `start_case`
(`tools/loop/tests/loop-selftest.sh:988`) hands the case neither its name nor a place to record what its run did. So
after 797 declared cases (`tools/loop/tests/loop-selftest.sh --list`) nothing can say which engine files a case's run
actually reached.

## The single fix

1. `loop_case_record_phases` (`tools/loop/tests/loop-cases.sh:399`) reads the run's event file
   (`$p/.pi/issue-loop/run-events.jsonl`, or `$LOOP_RUN_EVENTS`), takes every `"phase":"<name>"` of a
   `"kind":"progress"` line, deduplicates against the table and appends `<case>\t<phase>` to the trace table named by
   `$LOOP_CASE_PHASES`. A missing trace path or event file answers "no trace" and returns 0.
2. `run_loop` (`tools/loop/tests/loop-cases.sh:417`) calls it after the run and keeps the run's own status
   (`return "$rc"`), so a refused run still exits 2.
3. `start_case` exports `LOOP_CASE_NAME` and `LOOP_CASE_PHASES` to the case
   (`tools/loop/tests/loop-selftest.sh:1029`), and `phases_file`
   (`tools/loop/tests/loop-selftest.sh:1382`) puts the table beside `selftest-costs.tsv`, where a gate step in a fresh
   worktree reads its own state.

## Blast radius

Test sources only: `tools/loop/tests/loop-cases.sh`, `tools/loop/tests/loop-selftest.sh`,
`tools/loop/tests/cases/driver.sh`, `tools/loop/tests/loop-case-index.sh`, and the raised `tests/cases/driver.sh` and
`tests/loop-cases.sh` bounds in `tools/loop/layout.tsv:45` and `:74`. No engine code, no compiled file, no spec that
the app ships.

## Rollback

Revert the five paths: `run_loop` returns to its one-line form, `start_case` stops exporting the two variables,
`phases_file` is removed, the case and its index arm go, and the two layout bounds return to `3045` and `4150`.

## Alternatives eliminated

- **Reading the phases from the helper a case called rather than from the run's own event file** was eliminated: the
  engine already writes the boundaries it crossed (`events.tsv`'s `progress` row), and a guess from the call site is
  exactly the coarse set the item says must be replaced by what the run reported.
- **A trace table per case** was eliminated: the trace is one table beside `selftest-costs.tsv`, keyed by the case
  name, so the reader that follows (the declaration-check child) reads one file rather than a directory.
