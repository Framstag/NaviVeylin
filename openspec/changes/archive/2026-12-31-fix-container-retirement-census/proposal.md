# Retire a container whose every sub-issue is closed — proposal

## Why

Four open epics had every child closed on 2026-12-30 (#1014, #122, #1454, #1475) and no path could close them:
`close.sh` refuses every container with `missing-eligibility-label`, because the opt-in authorises unattended
**work** and a container is never work (`tools/loop/prescreen.sh:781`). Writing the label to make the gate pass
would be the misuse the reserved label exists to prevent.

- **Root cause** — the opt-in gate asks "was work authorised?" and the container rule answers "there is no work";
  the tooling has no third answer, so a container falls between them (`tools/issues/core/Policy.java:85`).
- **Red test** — `close#AContainerWhoseChildrenAreClosedIsClosedByTheRun` fails on HEAD with `tests=1 failures=1`
  (2026-12-30T21:29:19Z). Evidence: `evidence/red-HEAD.log`.
- **Owning requirement** — `openspec/specs/issue-backlog/spec.md`.
- **Owning guideline section** — `guidelines/Backlog.md`.

LOOP-ROUTE: guidelines/Backlog.md §3

## What changes

`tools/issues/close.sh` grows two arms of one path — `close.sh <issue> --retire-container` and
`close.sh --retire-containers` — and one case in `tools/issues/tests/issue-tooling-cases.sh` proves them. The
delta adds one requirement and amends one
in `specs/issue-backlog/spec.md`. No compiled file is touched, so the structural check that stands in for a build
is the issue tooling's own self-test: `tests=229 failures=0` (2026-12-31T04:31:03Z), the whole suite with the new
case in it (`evidence/tools_issue-tooling-selftest.sh.xml`).

## The scope

One item, one change, one file of production code. The refusal that matters stays where it was: an ordinary item
without the opt-in is still refused with `missing-eligibility-label`, and the exemption reaches the container's
own retirement and nothing else.
