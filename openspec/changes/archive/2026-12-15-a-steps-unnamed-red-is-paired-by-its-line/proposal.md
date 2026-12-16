# Proposal — a step's unnamed red is paired by its line

## Why

**Root cause.** The gate's base-red subtraction pairs a step's red with the base's by case name only. Where a step
fails without naming a case — `tools/check-openspec-hygiene.sh` exits 1 over an open change, a suite dies before its
summary, a step overruns its bound — the step-level branch reads `now_count -eq 0` and an empty base record and cannot
tell "the same unnamed failure" from "a different unnamed failure", so it subtracts the item's red too
(`tools/loop/gate.sh`, `shared_cases` and the step-level arm of the subtraction).

**Evidence.** Item #1338, gate of 2026-12-15: the base exits 1 over one open change stating no item, the item's tree
exits 1 over a new one (a requirement body of 555 characters), the gate records `LOOP-BASERED-STEP:…|1`, subtracts the
step whole and reports `tests=66 failures=0`. The request then failed CI on the same step. The same shape hit #1321 on
2026-12-14.

**Red case.** `gate#aStepsUnnamedRedIsPairedByItsLine` — red on HEAD (`items/1391/red-on-head.log`), green with the fix
(`items/1391/green-unnamed-red.log`). It drives a stand-in suite that prints one line and exits 1, measures the base,
then fails the same step with a *different* line (must stay red, named `LOOP-GATE-BASERED-UNNAMED:<step>`) and with the
base's own line (must be subtracted and named).

## What Changes

- `tools/loop/gate.sh`: `first_error_line` reads the line a step failed on; `run.baseRedLine` is read beside
  `run.baseRed` by one loader (`base_red_load`), so a record read at one site and a line read at another cannot pair;
  the unnamed arm of the subtraction keeps the red unless the two lines are equal and non-empty, and names the refusal
  `LOOP-GATE-BASERED-UNNAMED:<step>`.
- `tools/loop/state.sh`: `base-red-step` writes the line beside the case names, and the cache keeps `cases` and
  `lines` apart, so a cache written before this change is not read as a record with lines.
- `guidelines/BuildEvidence.md` §4d states the pair a reader can take, and the refusal the gate names.
- `openspec/specs/agent-issue-loop/spec.md`: one requirement, "An unnamed red is paired by the line it failed on".
- `tools/loop/layout.tsv`: the four rows the delta moves, each with its reason.

Additive for the record (a run written before this change carries no `baseRedLine`; such a step keeps its red, which is
the safe direction) and breaking for nothing. The rollback is a revert of this change's files.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `agent-issue-loop`: a requirement is added — a step red on the base and red now for a *different* unnamed reason stays
  with the item. The shipped requirement "A step red on the run's base is subtracted from the item's tally and named"
  is unchanged; this one narrows what its unnamed arm may subtract.

## Impact

`tools/loop/gate.sh` (4 functions and the unnamed arm of the subtraction), `tools/loop/state.sh` (`base-red-step`, the
cache layout), `tools/loop/tests/cases/gate.sh` (one case, three assertions), `tools/loop/tests/loop-case-index.sh`
(one arm), `tools/loop/tests/loop-mutations.sh` (mutation `1391.1`), `guidelines/BuildEvidence.md` §4d,
`openspec/specs/agent-issue-loop/spec.md`, `tools/loop/layout.tsv`, and `AGENTS.md` — the routing row that states the
`BuildEvidence.md` section range, which this delta moves from 1.7–6.5 kB to 1.7–6.7 kB (`tools/check-doc-routes.sh`
measures it).

Not in scope: the gate's selection cost (that is #1399/#1398), and the base-red arm's treatment of a step that exists
only in the item's tree (that is #943's step, already answered).

surface: 1 requirement added, 1 scenario, 1 case with 3 assertions, 1 mutation record, 4 layout rows, 1 guideline
section, 1 routing-row figure — command: `grep -c 'LOOP-GATE-BASERED-UNNAMED' tools/loop/gate.sh` (0 on HEAD, 1
after) and `grep -c 'aStepsUnnamedRedIsPairedByItsLine' tools/loop/tests/cases/gate.sh` (0 on HEAD, 2 after).
