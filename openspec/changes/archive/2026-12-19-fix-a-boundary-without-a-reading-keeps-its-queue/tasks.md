# Tasks — a boundary whose reading cannot be taken keeps its queue

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aBoundaryWithoutAReadingKeepsItsQueue`: the start pre-screen reads the tracker, the first item is worked,
      and the item boundary's pre-screen fails before listing; the run records `.run.prescreen.failed` true with the
      exit status, keeps the queue, and stops with a reason naming the pre-screen at the item boundary rather than
      `queue empty`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aBoundaryWithoutAReadingKeepsItsQueue'` fails on
      the base with `the boundary reading's failure is recorded on the run: expected 'true', got 'false'` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-19T08:17:33Z`).

## 2. The record and the boundary arm

- [x] 2.1 `tools/loop/state-run.sh` — `cmd_prescreen_failed` / `state.sh prescreen-failed <status>` (dispatched by
      the `tools/loop/state.sh` verb table) writes `.run.prescreen = {failed: true, status: <n>, at: …}` and touches no
      other field, so `.queue` is preserved.
      Verify: the new case reads `.run.prescreen.failed true`, `.run.prescreen.status 2`, and the held queue intact.
- [x] 2.2 `tools/loop/prescreen-arm.sh` — `pre_screen_boundary` treats 0 and `LOOP_STOP` as taken readings and, on
      any other status, records the failure, stops the run naming the pre-screen at the item boundary and its exit
      status, and returns non-zero; `tools/loop/run.sh` calls it at the boundary instead of discarding the status
      with `|| true`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aBoundaryWithoutAReadingKeepsItsQueue'` passes —
      `evidence/after-change.log`, `evidence/after-change.xml` (`XML tests=1 failures=0`).
- [x] 2.3 `tools/loop/tests/loop-mutations.sh` — record 1472.1 removes the failure record; the named case must fail.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1472.1` red then green (`RED 1472.1`, restore green) —
      `evidence/mutation-1472-1.log`.
- [x] 2.4 `tools/loop/shared.tsv` — add the `pre_screen_boundary` row (assigned by `prescreen-arm.sh`, read by
      `run.sh`) and add `prescreen-arm.sh` to the `LOOP_STOP` reader set, as the recorded decision on #1472 requires.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#theSharedNamesAreDeclared' --case 'driver#anUndeclaredReadIsRefused'`
      passes.

## 3. Layout, guideline and classification

- [x] 3.1 `tools/loop/layout.tsv` — bounds and owned functions updated for `prescreen-arm.sh`, `state.sh`,
      `state-run.sh`, `tests/cases/run-9.sh` and `tests/loop-case-index.sh`.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#anOwnedFunctionIsInItsOwnersFile`,
      `driver#everyEngineScriptIsInTheTable` all pass (`evidence/driver-checks.log`).
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7d — one paragraph states that a boundary pre-screen that fails
      records the failure and keeps the queue, with the measured base mechanism, the case and mutation 1472.1.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass; `tools/loop/evidence-check.sh`
      reports the route resolved.

## 4. Checks before the gate

- [x] 4.1 `tools/check-change-readiness.sh`, `openspec validate --strict`, `tools/check-doc-routes.sh`,
      `tools/check-rule-routes.sh`, `tools/check-openspec-hygiene.sh`, and `tools/loop/evidence-check.sh` pass on the
      archived change (`evidence/structural-checks.log`, `evidence/evidence-check.log`).
