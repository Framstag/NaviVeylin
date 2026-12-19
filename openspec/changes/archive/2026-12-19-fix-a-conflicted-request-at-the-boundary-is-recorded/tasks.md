# Tasks — a conflicted request at the boundary is recorded

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aConflictedRequestAtTheBoundaryIsRecorded`: a standing request reads `CONFLICTING` at the item boundary and
      a mergeable request reads `MERGEABLE`; the boundary records the conflicting request's number, head branch and
      base, and leaves the mergeable request without such a record.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aConflictedRequestAtTheBoundaryIsRecorded'` fails on
      the base with `the boundary records the conflicting request's number: expected '42', got ''` —
      `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml` (`XML tests="1" failures="1"`, `2026-12-19T16:24:30Z`).

## 2. The boundary record

- [x] 2.1 `tools/loop/close-arm.sh` — `boundary_record_conflicted_requests` reads the open requests and emits
      `pr-conflicted` with the number, head branch, base and `mergeable` reading for each request that reads
      `CONFLICTING`, leaving a `MERGEABLE` request alone. `tools/loop/events.tsv` declares `pr-conflicted`;
      `tools/loop/run.sh` calls the pass at the item boundary after `pre_screen_boundary`.
      Verify: the new case passes — `evidence/after-change.log`, `evidence/after-change.xml`
      (`XML tests="1" failures="0"`, `2026-12-19T16:25:10Z`).

## 3. Layout, guideline and falsification

- [x] 3.1 `tools/loop/shared.tsv` and `tools/loop/layout.tsv` — the shared name
      `boundary_record_conflicted_requests` declared, and bounds raised for `close-arm.sh`, `run.sh`,
      `tests/cases/run-9.sh` and `tests/loop-case-index.sh`.
      Verify: `driver#everyEngineScriptIsInTheTable`, `driver#noEngineFileExceedsItsBound`,
      `driver#theSharedNamesAreDeclared`, `driver#anOwnedFunctionIsInItsOwnersFile` pass.
- [x] 3.2 `guidelines/Backlog.recipes.md` section 7d — the boundary's conflict record, its guard and its mutation are
      stated.
      Verify: `tools/check-doc-routes.sh`, `tools/check-rule-routes.sh` and `tools/loop/evidence-check.sh` pass.
- [x] 3.3 Revert-check: mutation `1493.1` drops the boundary call, `run#aConflictedRequestAtTheBoundaryIsRecorded`
      fails, the file is restored and the case is green again — `evidence/mutation-1493-1.log`.

## 4. Checks before the gate

- [x] 4.1 `tools/check-change-readiness.sh`, `openspec validate fix-a-conflicted-request-at-the-boundary-is-recorded
      --strict`, `tools/check-openspec-hygiene.sh` and `tools/loop/evidence-check.sh` pass on the archived change.
