# Tasks — A conflicting standing request is rebased at the item boundary before the ceiling is read

Reference: `proposal.md` for the evidence and surface count, `design.md` for the single fix, and
`guidelines/Backlog.recipes.md` section 7d for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `run#aConflictingStandingRequestIsRebasedAtTheBoundary`: an item lands and moves the base, the boundary lists
      the owner's open requests, offers the `CONFLICTING` standing request to the rebase before the ceiling is read,
      and the standing branch is rebased onto the moved base exactly once.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'run#aConflictingStandingRequestIsRebasedAtTheBoundary'`
      fails on base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872` with `the boundary offered the conflicting standing
      request to the rebase: expected 'rebased', got ''` — `evidence/red-on-HEAD.log`,
      `evidence/red-on-HEAD.xml` (`XML tests=1 failures=1`, `2026-12-19T20:24:39Z`).
- [x] 1.2 `tools/loop/tests/cases/prescreen.sh` and `tools/loop/tests/loop-case-index.sh` — add
      `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked`: the boundary pass offers the conflicting standing
      branch to the rebase before the pre-screen reads branch-state, the item is queued as work and no
      `agent/needs-decision` label is written; a dry run leaves the branch unrebased and writes nothing.

## 2. The offer and its call sites

- [x] 2.1 `tools/loop/leftovers.sh` — add `rebase_conflicting_requests`, reading the owner's login and the owner's
      open requests from the forge, filtering `CONFLICTING`, deriving the issue from the branch, skipping a branch
      that already carries the base, and offering each one to `rebase_onto_base`; guard the conflict report write on a
      report path existing.
      Verify: `run#aConflictingStandingRequestIsRebasedAtTheBoundary` and
      `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` pass — `evidence/after-change.log` and
      `evidence/prescreen-case.log`.
- [x] 2.2 `tools/loop/worktree.sh` — `cmd_rebase_onto` checks out the named branch in the worktree before replaying
      and restores the previous head after a current, rebased or conflicting outcome.
      Verify: the same cases pass and `run#aRebaseMarksTheGateEvidenceStale` keeps passing.
- [x] 2.3 `tools/loop/run.sh` — call `rebase_conflicting_requests` before `poll.sh` and `loop_state tick`, skipped
      on `--dry-run`.
      Verify: `run#aConflictingStandingRequestIsRebasedAtTheBoundary` passes.
- [x] 2.4 `tools/loop/prescreen.sh` — source `leftovers.sh` and call `rebase_conflicting_requests >&2` before the
      candidate list when `write=1`, per the recorded #1483 decision.
      Verify: `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` passes.
- [x] 2.5 `tools/loop/tests/loop-mutations.sh` — record mutation `1497.1` removing the `rebase_onto_base` offer; the
      named case must fail, the file restore, and the case pass again.
      Verify: `bash tools/loop/tests/loop-mutations.sh --only 1497.1` — `RED 1497.1`, restore green
      (`evidence/mutation-1497-1.log`).

## 3. Layout, shared names, guideline and classification

- [x] 3.1 `tools/loop/shared.tsv` — add `rebase_conflicting_requests` assigned by `leftovers.sh` and read by
      `prescreen.sh` and `run.sh`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case 'driver#theSharedNamesAreDeclared' --case
      'driver#anUndeclaredReadIsRefused'` passes.
- [x] 3.2 `tools/loop/layout.tsv` — bounds, owners and notes updated for `leftovers.sh`, `worktree.sh`,
      `prescreen.sh`, `run.sh`, `tests/cases/run-9.sh`, `tests/cases/prescreen.sh` and
      `tests/loop-case-index.sh`.
      Verify: `driver#noEngineFileExceedsItsBound`, `driver#anOwnedFunctionIsInItsOwnersFile` and
      `driver#everyEngineScriptIsInTheTable` pass.
- [x] 3.3 `guidelines/Backlog.recipes.md` section 7d — one paragraph states the boundary offer before the ceiling is
      read, the pre-screen pass, the idempotence and the dry-run skip.
      Verify: `tools/check-doc-routes.sh` and `tools/check-rule-routes.sh` pass.
- [x] 3.4 `tools/feature-list/specs.json` — the only delta capability is `agent-issue-loop`, already classified
      (`"agent-issue-loop": { "area": "build-tooling", "userVisible": false, "surfaces": [] }`), so no new
      classification row is owed.
      Verify: `bash tools/gen-feature-list.sh --check-classification` passes.
- [x] 3.5 `tools/loop/tests/cases/run-9.sh` and `tools/loop/tests/cases/prescreen.sh` — the change is complete,
      `bash tools/loop/evidence-check.sh openspec/changes/a-standing-request-is-rebased-at-the-boundary --root .`
      reports the route resolved, and `openspec validate a-standing-request-is-rebased-at-the-boundary --strict`
      passes before the gate runs.
