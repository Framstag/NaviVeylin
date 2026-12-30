# Tasks — A landing claim is read against the remote base branch

## 1. Red test and fix

- [x] 1.1 Add `close#aLandingClaimTheRemoteDoesNotCarryIsRefused` in
  `tools/issues/tests/issue-tooling-cases.sh` (the fixture points `refs/remotes/origin/main` at the base, refuses
  a commit only local `main` carries, then points the remote-tracking ref at that commit and closes) and extend
  `labels#closeRefusesACommitTheBaseDoesNotCarry` in `tools/loop/tests/cases/labels.sh` with the local-only
  refusal; record the red-on-HEAD run XML (`evidence/red-on-HEAD.xml`, `tests=2 failures=2 errors=0`,
  2026-12-30T22:10:12Z). Verification:
  `bash tools/issues/tests/issue-tooling-selftest.sh --case close#aLandingClaimTheRemoteDoesNotCarryIsRefused`
  and `bash tools/loop/tests/loop-selftest.sh --case labels#closeRefusesACommitTheBaseDoesNotCarry` both fail on
  HEAD with `expected '3', got '0'`; logs `evidence/red-issues.log`, `evidence/red-loop.log`.
- [x] 1.2 Implement the single fix: `tools/issues/close.sh` resolves
  `refs/remotes/origin/${base_branch}^{commit}`; `tools/loop/lib.sh` `loop_landed_on_base` resolves
  `refs/remotes/origin/${base_ref}^{commit}`; `tools/loop/labels.sh` names `origin/<base>` in the refusal.
  Verification: both named cases plus `close#refusesAClosureTheBaseDoesNotCarry` PASS in
  `evidence/green-cases.log`.
- [x] 1.3 Realign bookkeeping: raise `lib.sh` (1 632 → 1 634) and `tests/cases/labels.sh` (323 → 337) bounds in
  `tools/loop/layout.tsv` with `tools/gen-layout-table.sh`, add mutations A1.7 and 99.2, and realign stale
  mutation 892.1 to `layout.tsv`'s current `run.sh` bound. The 22 tracked paths `check-gate-coverage.sh`
  reported unnamed are already allowlisted on this base, so `tools/gate-coverage-allow.txt` owes no row.
  Verification: `bash tools/loop/tests/loop-mutations.sh --check` (625 cases PASS), `bash
  tools/check-gate-coverage.sh` and A1.7 / 99.2 each go RED then GREEN in `evidence/mutations-1816.log` and
  `evidence/structural-checks.log`.
- [x] 1.4 Update the owning guideline `guidelines/Backlog.md` §4 invariant I19 to state the remote-tracking ref,
  the new case and both mutations. Verification: `bash tools/check-rule-routes.sh`.

## 2. Specs, evidence and archive

- [x] 2.1 Update both capability deltas (`issue-backlog`, `agent-issue-loop`) so each scenario names its case;
  no capability id is introduced, so `tools/feature-list/specs.json` needs no new row.
- [x] 2.2 Run the deterministic checks from the gate plan and `bash tools/loop/evidence-check.sh <change> --root .`;
  logs in `evidence/structural-checks.log` and `evidence/evidence-check.log`.
- [x] 2.3 No compiled file changed, so no Gradle build is owed; the structural checks and the single gate run are
  the verification.
- [x] 2.4 Archive the change with `openspec archive --yes` before the gate runs.
