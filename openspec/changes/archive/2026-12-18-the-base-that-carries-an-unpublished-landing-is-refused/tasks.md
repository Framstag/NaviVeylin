# Tasks — a base that carries an unpublished landing is refused

- [x] 1.1 Add the reading to the run's pre-flight: `git rev-list origin/<base>..<base>` non-empty stops the run before
      the first item, names the commits and prints the publish command (spec: `agent-issue-loop` — "A base ahead of
      its remote is refused before the first item").
      Verify: `run#theBaseAheadOfItsRemoteIsRefused` passes; mutation 1441.1 (delete the comparison) fails it —
      `evidence/revert-check-run-preflight.log`.
- [x] 1.2 Keep it offline: read the remote-tracking ref, take no fetch, and let a repository with no remote answer as
      it does today.
      Verify: `loop_base_unpublished_commits` returns empty when `origin/<base>` does not resolve; the case's second
      scenario runs a base level with its remote — `evidence/revert-check-run-preflight.log`.
- [x] 1.3 Write `LOOP-STOP` in the shape the design names, and record no item for the refusal.
      Verify: the case asserts exit 5, the `base-unpublished` record event, no queue and no item —
      `evidence/revert-check-run-preflight.log`.
- [x] 1.4 Add `run#theBaseAheadOfItsRemoteIsRefused` — red on the pre-flight before 1.1 — and its second scenario
      (a base level with its remote starts), declared in the group's `loop_shell_cases` and in
      `tools/loop/tests/loop-case-index.sh`.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case run#theBaseAheadOfItsRemoteIsRefused` passes —
      `evidence/revert-check-run-preflight.log`.
- [x] 1.5 Read `merged.sha` in `report.sh` against the same comparison and print `of which unpublished: <n>` beside
      `merged finished attempts`.
      Verify: `land#anUnpublishedLandingIsNamed` passes; mutation 1441.2 (print the count without the comparison)
      fails it — `evidence/revert-check-report-unpublished.log`.
- [x] 1.6 Add `land#anUnpublishedLandingIsNamed`, red before 1.5.
      Verify: `bash tools/loop/tests/loop-selftest.sh --case land#anUnpublishedLandingIsNamed` passes —
      `evidence/revert-check-report-unpublished.log`.
- [x] 1.7 Revert-check both: one mutation each (delete the comparison; print the count without the comparison), the
      named case fails, restore, forced green.
      Verify: `loop-mutations.sh --only 1441.1` — RED `run#theBaseAheadOfItsRemoteIsRefused`, `expected '5', got '0'`;
      green after restore. `loop-mutations.sh --only 1441.2` — RED `land#anUnpublishedLandingIsNamed`, the published
      landing counted unpublished; green after restore. Full transcripts: `evidence/revert-check-run-preflight.log`,
      `evidence/revert-check-report-unpublished.log`.
- [ ] 1.8 Run the gate on the changed set and record the verdict in the change's evidence.
