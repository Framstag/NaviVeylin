# Design — a failed identity read is not an empty login

- LOOP-ROUTE: guidelines/Backlog.md §4

## Root cause

`issues_login` (`tools/issues/lib.sh:216`) has three outcomes, and two of them are the same empty string: a login
(the tracker answered), an empty string with status 0 (the tracker answered and names no identity — a refusal), and
`ISSUES_EXIT_UNREACHABLE` (the tracker did not answer at all). The seam answers 75 only for a *transport* failure
that outlasts its retries (`tools/issues/lib.sh:118`); every other failure of the identity read reaches
`issues_login` with the CLI's own status, and the function's last line answers `return 0` — an empty successful
login. The policy core reads an empty login as `author-not-allowlisted` (`tools/issues/core/Policy.java:54`), so
the failure of a read becomes a verdict about a person.

## The single fix

`issues_login` answers `ISSUES_EXIT_UNREACHABLE` for **every** non-zero status of the identity read — the
transport's failure, the tracker's own answer the retry seam passes straight through, and the 75 the seam already
answers. A successful read keeps its two outcomes: the login the tracker named, or an empty string with status 0,
which is the tracker's answer that names no identity and stays a refusal.

The callers are not changed and need no change: `tools/issues/policy.sh:51` already answers `tracker-unreachable`
with decision `unknown` and exit 75 when the read fails, and `issues_preflight` (`tools/issues/lib.sh:421`) already
exits 75 with the same reason. `tools/sensors/guard.sh:149` reaches the read only after its own preflight has
already reported the outage, and it prints "(unknown login)" and makes no verdict.

## Blast radius and rollback

Only the issue tooling's identity read changes, plus the case that proves it, the harness declaration the case's
group needs, one guideline paragraph and one spec delta. No compiled file changes except `Policy.java`, which does
not change at all. Rollback is the one hunk: restoring `return 0` for a non-zero status restores today's
behaviour, and the case turns red again.

The case is the falsifier: `issues#AFailedIdentityReadIsNotAnEmptyLogin` drives the stub `gh` with
`GH_STUB_READ_FAIL="api user"` (a non-transient refusal, status 1) and asserts exit 75, decision `unknown` and
reason `tracker-unreachable` with no `author-not-allowlisted` in the output, then asserts that the same read with
the fixture's allowlisted login still answers `allow`. Reverting the hunk turns its first assertion red.

## Alternatives eliminated

- **A second unreachable status.** The exit-code contract is `0 2 3 4 75` (`lib#exitCodeConstants`); a new code
  would need a branch in every caller and a new profile key for a distinction 75 already carries.
- **Retrying an abuse refusal.** `ISSUES_GH_TRANSIENT_RE` (`tools/issues/lib.sh:73`) names the transport's
  failures only; a 403 is the tracker's answer, and `lib#doesNotRetryAnAuthoritativeFailure` is the case that
  keeps it that way.
- **A refusal with a new reason code.** An identity that could not be read is not a verdict about anybody; the
  requirement that owns this says so, and a new reason would still be a verdict where no verdict exists.
- **Fixing the two callers instead of the read.** `issues_login` is the only place the distinction is lost, and the
  third caller (`tools/sensors/guard.sh:149`) would keep folding it.
