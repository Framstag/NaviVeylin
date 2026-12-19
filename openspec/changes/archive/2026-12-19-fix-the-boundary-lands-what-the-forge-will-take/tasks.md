# Tasks — the item boundary lands what the forge will take

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aBoundaryLandsWhatTheForgeWillTake`: the first item opens and closes its request while a standing request
      is `MERGEABLE`; the item boundary lands the standing request, records `pr-merged` with `landing=forge`, and the
      run starts the next item.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aBoundaryLandsWhatTheForgeWillTake'` fails on the
      base with `the boundary asked the forge to land the standing request: 'pr merge 42' not found` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests="1" failures="1"`,
      `2026-12-19T15:40:19Z`).

## 2. The boundary re-read and landing

- [x] 2.1 `tools/loop/close-arm.sh` — `boundary_land_requests` re-reads the open requests and their
      `mergeable`/`checks` state; `forge_merge_recorded` records a merge the base already carries; a `MERGEABLE`
      request with passing checks is landed through `forge_merge_landing`, which advances the base and records
      `pr-merged` with `landing=forge`. `tools/loop/run.sh` calls `boundary_land_requests` at the item boundary before
      the tick.
      Verify: the new case passes — `evidence/after-change.log`, `evidence/after-change.xml`
      (`XML tests="1" failures="0"`).

## 3. Layout, guideline and falsification

- [x] 3.1 `tools/loop/shared.tsv` and `tools/loop/layout.tsv` — the shared name `boundary_land_requests` declared,
      the `loop_forge_reading` readers reconciled with `close-arm.sh`, and bounds raised for `close-arm.sh`, `run.sh`,
      `tests/cases/run-9.sh` and `tests/loop-case-index.sh`.
      Verify: `driver#everyEngineScriptIsInTheTable`, `driver#noEngineFileExceedsItsBound`,
      `driver#theSharedNamesAreDeclared`, `driver#anOwnedFunctionIsInItsOwnersFile` pass.
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7d — the boundary's second reading, its landing/recording and the
      guard/mutation are stated.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh` and `tools/loop/evidence-check.sh` pass.
- [x] 3.3 Revert-check: mutation `1491.1` drops the boundary call, `run#aBoundaryLandsWhatTheForgeWillTake` fails, the
      file is restored and the case is green again — `evidence/mutation-1491-1.log`.

## 4. Checks before the gate

- [x] 4.1 `tools/check-change-readiness.sh`, `openspec validate fix-the-boundary-lands-what-the-forge-will-take --strict`,
      `tools/check-openspec-hygiene.sh` and `tools/loop/evidence-check.sh` pass on the archived change.
