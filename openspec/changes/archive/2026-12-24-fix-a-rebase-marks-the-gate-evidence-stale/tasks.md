# Tasks — a rebase marks the branch's gate evidence stale

Reference: `proposal.md` for the evidence, `design.md` for the single fix and the alternatives the tree eliminated,
and `guidelines/Backlog.recipes.md` section 7d for the paragraph that gains the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` — `run#aRebaseMarksTheGateEvidenceStale`: a rebased green branch and a
      rebased red branch each carry `evidence/gate-evidence-stale.md` naming the evidence the rebase invalidated, and
      `branch-state` reads `archived-not-green` rather than the old verdict for both.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aRebaseMarksTheGateEvidenceStale'` fails on the base
      with `the rebase wrote no record on the branch` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (`XML tests=1 failures=1`).
- [x] 1.2 `tools/loop/tests/cases/run-9.sh` (`loop_shell_cases`) and `tools/loop/tests/loop-case-index.sh` — one row
      and one arm for the case.
      Verify: `bash tools/loop/tests/loop-selftest.sh --list` names it.

## 2. The stale evidence record and the landing's reading

- [x] 2.1 `tools/loop/worktree.sh` — `mark_rebased_evidence_stale` writes and commits
      `evidence/gate-evidence-stale.md` for each archived change the rebased branch added; `carried_evidence_stale`
      makes `carried_verification` and `carried_gate_red` refuse the old verdict.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aRebaseMarksTheGateEvidenceStale'` passes —
      `evidence/after-change.log`.
- [x] 2.2 `tools/loop/worktree.sh`, `tools/loop/tests/loop-mutations.sh` — one mutation record `1482.1` removes the
      stale-record call so the named case must fail on the missing record.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only '1482.1'` reports `red-when-mutated: 1 · not-noticed: 0 ·
      restore-failures: 0` and restores the file — `evidence/mutation-1482-1.log`.
- [x] 2.3 `tools/loop/layout.tsv` — `worktree.sh` bound and owners raised for the two helpers, `tests/cases/run-9.sh`
      and `tests/loop-case-index.sh` bounds raised for the case row and arm, and `tests/cases/run-7.sh`'s existing
      bound restated at its current 1 139 lines.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#noEngineFileExceedsItsBound'` and
      `driver#everyEngineFileHasOneOwner` pass — `evidence/engine-bound.log`.

## 3. The guideline and the delta

- [x] 3.1 `guidelines/Backlog.recipes.md` section 7d — the adoption paragraph states that a rebase invalidates the
      gate evidence, the record it writes, and that the landing reads no old verdict.
      Verify: `bash tools/check-doc-routes.sh` and `bash tools/check-rule-routes.sh` pass — `evidence/check-doc-routes.log`,
      `evidence/check-rule-routes.log`.
- [x] 3.2 `openspec/changes/fix-a-rebase-marks-the-gate-evidence-stale/specs/agent-issue-loop/spec.md` — one ADDED
      requirement "A rebase marks the branch's gate evidence stale" with its scenario and case.
      Verify: `bash tools/check-openspec-hygiene.sh` passes — `evidence/check-openspec-hygiene.log`, and
      `openspec validate fix-a-rebase-marks-the-gate-evidence-stale --strict` passes.

## 4. The change's own checks, archive and gate

- [x] 4.1 `bash tools/loop/evidence-check.sh openspec/changes/fix-a-rebase-marks-the-gate-evidence-stale --root .`,
      `bash tools/check-todo-references.sh`, `bash tools/check-case-names.sh` and `bash tools/check-portability.sh`
      pass before the archive, and the change's delta is classified.
      Verify: their logs under `evidence/`.
- [x] 4.2 The change archived with the delta it merges (`openspec archive --yes`), the archive being the completion
      owed before the gate.
      Verify: the change directory is under `openspec/changes/archive/` with a date prefix, and the main spec carries
      the added requirement.
      Done 2026-12-24: archived to `openspec/changes/archive/2026-12-24-fix-a-rebase-marks-the-gate-evidence-stale/`,
      the requirement merged into `openspec/specs/agent-issue-loop/spec.md`.
- [x] 4.3 The project's gate, once, from the change root: `./tools/loop/gate.sh`.
      Verify: a `LOOP-GATE:` line with `failures=0 errors=0`, quoted in the report.
      Done 2026-12-24: the gate named nothing owed at HEAD (the change's code is already on the base), so the gate
      for the paths this change touches was taken as the engine's own suite — `loop-selftest.sh --tier fast`,
      317 of 317 cases passed in 458.05 s (JDK 21, offline).
