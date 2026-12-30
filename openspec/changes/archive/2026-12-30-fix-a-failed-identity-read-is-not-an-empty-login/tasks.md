# Tasks — a failed identity read is not an empty login

Reference: `proposal.md` for the evidence and the surface count, `design.md` for the single fix, and
`guidelines/Backlog.md` §4 "The invariants" for the paragraph that owns the rule.

## 1. The red case, before the fix

- [x] 1.1 `tools/issues/tests/issue-tooling-cases.sh` — add `issues#AFailedIdentityReadIsNotAnEmptyLogin`:
      the stub `gh` refuses `api user` with a failure the retry seam does not retry, so the identity read
      returns a status of its own; the preflight must answer `tracker-unreachable` with decision `unknown` and
      exit 75 and must not report `author-not-allowlisted`; the same read with a login the tracker names must
      still answer `allow`.
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'issues#AFailedIdentityReadIsNotAnEmptyLogin'`
      fails on base `3f78540236ce953c8e6256b18b7938b44a5ee88f` with exit 3 and
      `reason=author-not-allowlisted` — `evidence/red-on-HEAD.log`, `evidence/red-on-HEAD.xml`
      (XML `tests="1" failures="1"`, `2026-12-30T15:43:40Z`).

## 2. The identity read answers the unreachable status

- [x] 2.1 `tools/issues/lib.sh` — `issues_login` answers `ISSUES_EXIT_UNREACHABLE` for **every** non-zero status
      of the identity read, so a failure the seam passes straight through is no longer an empty successful login;
      a successful read keeps its two outcomes (the login, or an empty string with status 0 — the tracker's
      answer that names no identity).
      Verify: `bash tools/issues/tests/issue-tooling-selftest.sh --case 'issues#AFailedIdentityReadIsNotAnEmptyLogin'`
      passes, and `policy#preflightReportsAnUnreachableTracker`, `policy#preflightRefusesUnknownLogin`,
      `update#reportsAnUnreachableTrackerInsteadOfARefusal` and `lib#exitCodeConstants` still pass.

## 3. The harness declares the case's group

- [x] 3.1 `tools/case-harnesses.json` — the `issues-core` row claims the group `issues`, the prefix the new case
      carries; a row that emits a name in a group it did not claim is refused
      (`tools/check-case-names.sh:228`).
      Verify: `bash tools/check-case-names.sh` resolves `issues#AFailedIdentityReadIsNotAnEmptyLogin` and refuses
      nothing.

## 4. The rule the guideline states

- [x] 4.1 `guidelines/Backlog.md` §4 "The invariants" — invariant I17 states that *any* failure of a tracker read
      yields no verdict, not only a transport failure.
      Verify: `tools/look.sh 'issues_login' --path guidelines` names I17, and `bash tools/check-doc-routes.sh`
      refuses nothing.

## 5. The spec delta, the evidence and the archive

- [x] 5.1 `specs/agent-issue-loop/spec.md` — modify the requirement "An identity that could not be read is not a
      refusal" so a read that *failed* carries the status of its own, and add the scenario the new case names.
      Verify: `bash tools/check-openspec-hygiene.sh` refuses nothing, and `bash tools/loop/evidence-check.sh
      openspec/changes/fix-a-failed-identity-read-is-not-an-empty-login --root .` refuses nothing.
- [x] 5.2 `evidence/` — the red XML and log, and the gate's own XML and log copied in as they are produced.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-failed-identity-read-is-not-an-empty-login
      --root .` finds every quoted tally in an XML under this directory.
