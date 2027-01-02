# Proposal — the suite records the phases each case's run reached

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**The missing capability (an improvement, not a defect).** A run already reports every boundary it crosses as a
`progress <phase>` event in the run's own event file (`tools/loop/events.tsv:147`, the `progress` row), but nothing
turns those lines into a per-case record of the phases a case's run reached. `run_loop`
(`tools/loop/tests/loop-cases.sh:396`) starts `run.sh` and returns only its exit status, and `start_case`
(`tools/loop/tests/loop-selftest.sh:988`) exports no case name and no trace path, so the phases each case's run
crossed are thrown away. Item #1778 names exactly this; the prototype is branch `hand/1167` commit `5cf4a4ad2`,
measured 222/222 green on 2026-12-14.

**The red test.** `driver#thePhasesACaseReachedAreRecorded` (`tools/loop/tests/cases/driver.sh:989`) starts a run whose
engine reports two `progress` boundaries (`gate` twice, `prescreen` once) and refuses with exit 2, then asserts the
trace table holds one `gate` row and one `prescreen` row under the case's own name, that the refused run still returns
2, and that a missing trace table is "no trace" — no rows and no failure. On the base commit
`83a710725a8c7f36cf4eaab910411ad031b48721` it fails, because the run's phases are not recorded and the trace table
holds no row: `tests="1" failures="1"` (`2027-01-02T17:45:35Z`), `evidence/red-on-HEAD.xml` and
`evidence/red-on-HEAD.log`.

**The single fix.** Hand each case its name and a trace path in `start_case`, and record in `run_loop` every phase the
run reported in its event file, deduplicated, preserving the run's exit status. The new requirement is "The suite
records the phases each case's run reached" in `openspec/specs/agent-issue-loop/spec.md`; the owning guideline section
is `guidelines/Backlog.recipes.md` section 7c, which owns the gate's suite and the `# files:` declaration a case's selection
reads.

## What Changes

- `tools/loop/tests/loop-selftest.sh` — `start_case` exports `LOOP_CASE_NAME` and `LOOP_CASE_PHASES`, and
  `phases_file` puts the trace table beside `selftest-costs.tsv`.
- `tools/loop/tests/loop-cases.sh` — `loop_case_record_phases` records the phases the run reported; `run_loop` calls
  it and preserves the run's exit status.
- `tools/loop/tests/cases/driver.sh` and `tools/loop/tests/loop-case-index.sh` — the case
  `driver#thePhasesACaseReachedAreRecorded`, its list row and its dispatch arm.
- `tools/loop/layout.tsv` — the `tests/cases/driver.sh` and `tests/loop-cases.sh` bounds raised.
- `openspec/specs/agent-issue-loop/spec.md` — the added requirement "The suite records the phases each case's run
  reached".

## Blast radius

Test sources only. `tools/loop/tests/loop-cases.sh` (`loop_case_record_phases`, `run_loop`),
`tools/loop/tests/loop-selftest.sh` (`start_case`'s export and `phases_file`), `tools/loop/tests/cases/driver.sh` and
`tools/loop/tests/loop-case-index.sh` (the new case, its list row and its dispatch arm), and the raised
`tests/cases/driver.sh` and `tests/loop-cases.sh` bounds in `tools/loop/layout.tsv:45` and `:74`. No engine code, no
compiled file, no app spec.

**Surface, counted.** `tools/loop/measure.sh` prints `5 paths, 77 insertions, 3 deletions`
(`LOOP-MEASURE base=83a710725a8c7f36cf4eaab910411ad031b48721 paths=5 insertions=77 deletions=3`); one case added,
none rewritten, and the declared set grows to `797` cases (`LOOP-MEASURE-SUITE cases=797`).

**Rollback.** Revert the five paths: `run_loop` returns to its one-line form, `start_case` stops exporting the two
variables, `phases_file` goes, the case and its index arm go, and the two layout bounds return to `3045` and `4150`.
