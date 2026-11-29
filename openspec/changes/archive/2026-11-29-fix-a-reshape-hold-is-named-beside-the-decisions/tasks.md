# Tasks — a reshape request is named beside the decisions

## 1. The red case, on the base

- [x] 1.1 Write `report#aReshapeHoldIsNamedBesideTheDecisions` (requirement "A reshape request is named beside the
      decisions", scenario "A reshape request is listed with the hold a later pre-screen recorded"): a state with a
      shaping skip, an exclusion whose evidence names the shaping label, a bare hold and an escalation; assert the
      `reshape requests:` line names the first two and the decisions line still names only the escalation.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case report#aReshapeHoldIsNamedBesideTheDecisions` fails on the
      base — `expected '#21 · #22', got ''` (`evidence/red-on-head.log`).
- [x] 1.2 Write `prescreen#aHoldForReshapingNamesItsShapingLabel` (scenario "The pre-screen records the label that
      makes a hold a request"): the `shaping` fixture yields a hold whose evidence names `agent/needs-shaping`, and the
      `held` fixture's evidence is unchanged.
      Verify: the same case fails on the base — `'agent/needs-shaping' not found in: status/on-hold`
      (`evidence/red-on-head.log`).

## 2. The line, and the label that earns it

- [x] 2.1 Print `reshape requests:` beside the decisions line in `tools/loop/report.sh`, reading the run's state and
      the profile's `shapingVerdicts`, `heldVerdict` and `shapingAgent` only.
      Verify: `report#aReshapeHoldIsNamedBesideTheDecisions` → `PASS` (`evidence/green-on-change.log`).
- [x] 2.2 Append the shaping label to a held item's evidence in `tools/loop/prescreen.sh`, and only when the tracker
      carries it.
      Verify: `prescreen#aHoldForReshapingNamesItsShapingLabel` → `PASS` (`evidence/green-on-change.log`), and
      `prescreen#aHoldWithNoDecisionIsNotADecision` still passes.
- [x] 2.3 Revert-check the line: delete the `printf` and the case must fail for the reason the red run names.
      Verify: `report#aReshapeHoldIsNamedBesideTheDecisions` → `FAIL expected '#21 · #22', got ''`
      (`evidence/revert-check.log`); restored, the same case → `PASS`.

## 3. Bounds, guideline and spec

- [x] 3.1 Move the two bound rows in `tools/loop/layout.tsv` (`prescreen.sh`, `report.sh`) with the reason beside each.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case driver#noEngineFileExceedsItsBound` → `PASS`.
- [x] 3.2 State the line in `guidelines/Backlog.recipes.md`, under the section that describes what the report leaves
      the owner.
      Verify: `bash tools/check-doc-routes.sh` → `OK`; the engine check below proves no project value was written into
      the recipe.
- [x] 3.3 `tools/check-portability.sh`: the line's title names no profile value.
      Verify: `bash tools/check-portability.sh` → `OK — 67 engines and 9 templates name no project value`
      (`evidence/portability.log`).
- [x] 3.4 Write the delta requirement and both scenarios, and validate the artifact set.
      Verify: `openspec validate fix-a-reshape-hold-is-named-beside-the-decisions --strict` → valid.

## 4. Gate, evidence, archive

- [x] 4.1 Run the gate over the engines: the suite from the base plus the shell checks.
      Verify: `bash tools/loop/tests/loop-selftest.sh --from-git <base>` and the checks listed in `evidence/gate.log`,
      with every failure named as base-red.
- [x] 4.2 Record the evidence and run the pointer check.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-reshape-hold-is-named-beside-the-decisions` →
      C1–C6 pass.
- [x] 4.3 Archive the change and close issue #1067 with the merged sha.
      Verify: `openspec archive` moves the directory, and `tools/issues/close.sh --landed` records the closure.
