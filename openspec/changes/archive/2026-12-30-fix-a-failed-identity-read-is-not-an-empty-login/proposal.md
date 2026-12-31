# Proposal — a failed identity read is not an empty login

- LOOP-ROUTE: guidelines/Backlog.md §4

## Why

**Root cause.** `issues_login` (`tools/issues/lib.sh:216`) answers every failure of the identity read whose status
is not `ISSUES_EXIT_UNREACHABLE` (75) with `return 0` and an **empty** login. The policy core can read an empty
login in one way only — `Decision.refuse("author-not-allowlisted", "(no authenticated login)")`
(`tools/issues/core/Policy.java:54`) — so a `gh` failure the retry seam does not retry becomes a refusal that names
a person who never acted.

**Evidence, verified against the tree (issue #1822).** The seam classifies a failure before the caller sees it
(`tools/issues/lib.sh:97`): a failure the transport caused is retried and, once the retries are spent, reported as
`tracker-unreachable` with status 75 (`tools/issues/lib.sh:118`); a failure the tracker itself produced is passed
straight through with its own status, because `ISSUES_GH_TRANSIENT_RE` (`tools/issues/lib.sh:73`) names the
transport's failures and a 403 abuse refusal is deliberately not among them. So an abuse refusal reaches
`issues_login` as status 1 — and `issues_login` turns it into an empty successful login, which is what the item's
slot saw: `author-not-allowlisted: (no authenticated login)` while `gh api rate_limit` still read 5000/5000.

The red case `issues#AFailedIdentityReadIsNotAnEmptyLogin` fails on base
`97006929bf4951c015de511a526d25a32386f572` (the base this round measures; the red proof was re-taken after the
rebase onto it, and `tools/issues/` is byte-identical to the base the change was written against): the stub `gh` is
told to refuse `api user` with a non-transient error
(`tools/issues/tests/fixtures/gh:88`), and the preflight answers `decision=refuse`,
`reason=author-not-allowlisted` and exit 3 where the case expects the unreachable status 75 and no verdict —
XML `tests="1" failures="1"` (`2026-12-30T22:44:32Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the rule, requirement
"An identity that could not be read is not a refusal" (line 1530) and its scenario "An unreachable tracker is not a
policy refusal" (line 1541); `guidelines/Backlog.md` §4 "The invariants" carries invariant I17 (line 177), whose
*held by* column already names `issues_login` and the status `75`.

**Surface counted before the plan.**
surface: 1 site over 4 files against the worker's turn bound — `tools/look.sh 'issues_login' --path tools`
(8 matches in 4 files: `tools/issues/lib.sh` 3, `tools/issues/policy.sh` 2, `tools/sensors/guard.sh` 1,
`tools/issues/tests/issue-tooling-cases.sh` 2) and `tools/look.sh 'issues_login' --path guidelines` (1 match in
1 file, `guidelines/Backlog.md`).
Of those, the change edits one production function (`tools/issues/lib.sh:216`), one case file, one harness
declaration (`tools/case-harnesses.json`), one guideline paragraph and one spec delta; the two other callers
(`tools/issues/policy.sh:51`, `tools/issues/lib.sh:421`) already branch on 75 and are not edited.

**What this change does.** One production hunk: the identity read answers the unreachable status for every failure
of that read, so no failure is an empty successful login. The callers keep the shape they have.

## What Changes

- `tools/issues/lib.sh` — `issues_login` answers `ISSUES_EXIT_UNREACHABLE` for every non-zero status of the
  identity read, the transport's or the tracker's own.
- `tools/issues/tests/issue-tooling-cases.sh` — the case `issues#AFailedIdentityReadIsNotAnEmptyLogin`: a stubbed
  `gh` exiting 1 on `api user` yields `tracker-unreachable` and no policy refusal, while an allowlisted login
  still yields `allow`.
- `tools/case-harnesses.json` — the `issues-core` row claims the group `issues`, the prefix the new case carries
  (`tools/check-case-names.sh` refuses a row that emits a name in a group it did not claim).
- `guidelines/Backlog.md` §4 — invariant I17 states that *any* failure of a tracker read yields no verdict, not
  only a transport failure.
- `openspec/specs/agent-issue-loop/spec.md` — the requirement that owns the rule is modified and gains the
  scenario the new case names.

## Alternatives rejected

- A distinct new exit status for "no verdict": the profile's exit-code contract is fixed
  (`0 2 3 4 75`, `lib#exitCodeConstants`), and both callers already branch on 75.
- Making an abuse refusal transient: the retry seam separates "the transport's failure" from "the tracker's
  answer" on purpose, and `lib#doesNotRetryAnAuthoritativeFailure` guards it.
- Fixing `policy.sh` alone: `issues_preflight` (`tools/issues/lib.sh:421`) is the write path's own gate and reads
  the login the same way; the distinction is lost in the read, so the read is where it is recovered.
