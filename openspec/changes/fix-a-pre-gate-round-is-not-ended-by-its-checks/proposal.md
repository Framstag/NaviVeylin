# Proposal — a pre-gate round is not ended by its checks

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7b

## Why

**Root cause.** `tools/loop/child.sh:58-60` (`child_checks_bound`) resolves only the global
`LOOP_CHILD_CHECKS_MAX`, and `tools/loop/child.sh:305` applies that one number to every role, so the round before
the gate — whose prompt (`tools/loop/prompts/pre-gate-review.md:8-10`) forbids running the gate, a suite or a case —
is ended by a bound written for change children: a round that records 41 checks is cut at 40 even though its verdict
was the work it was there to do.

**Evidence, verified against the tree (issue #990).** `tools/loop/child.sh:58-60` passes the empty role to
`loop_core bounds`, and `tools/loop/child.sh:305` calls `child_checks_bound` with no role, so the profile's
`LOOP_CHILD_CHECKS_MAX=40` (`tools/loop/loop.conf:1088`) ends a `reviewer-pre-gate` child at its 41st counted check.
The red case `run#aPreGateRoundIsNotEndedByItsChecks` fails on base `220f852b7f8ea8d55a06ba5c840f15f0edeb7872`:
its first assertion sees no `reviewer-pre-gate:0` in the header, and its run records the item `cut` with
`LOOP-TIMEOUT: the child reached the recorded check bound of 40 checks (LOOP_CHILD_CHECKS_MAX) after 41 check(s)`
— XML `tests="1" failures="1"` (`2026-12-20T03:46:51Z`), `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` owns the child bounds, requirement
"The checks a child runs by hand are bounded while it runs"; `guidelines/Backlog.recipes.md` section 7b "What an item
costs, and the bounds on it" carries the paragraph this change adds.

**Surface counted before the plan.**
surface: 1 case added, 1 index arm added, 6 engine/profile files edited, 1 guideline paragraph,
1 mutation added — `tools/look.sh 'LOOP_CHILD_CHECKS_MAX|child_checks_bound'` (51 matches in 25 files; the current
engine and test files are `child.sh`, `loop.conf`, `run.sh`, `events.tsv`, `layout.tsv`, `evidence.sh`,
`loop-mutations.sh`, `loop-cases.sh`, `cases/run-6.sh`, `cases/prescreen.sh`, `cases/run-9.sh`, `shared.tsv`,
`core/Bounds.java`, `prompts/worker-gate.md`, `guidelines/Backlog.recipes.md` and the spec).

## What changes

- `tools/loop/child.sh` — `child_checks_bound` takes a role, reads that role's
  `LOOP_CHILD_CHECKS_MAX_<ROLE>` key where `tools/loop/core/Bounds.java` reports it fired and otherwise inherits the
  shared `LOOP_CHILD_CHECKS_MAX`; `run_child` passes its role and the `LOOP-TIMEOUT` line names the key that fired.
- `tools/loop/loop.conf` — records `LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE=0`, beside the check bound it qualifies.
- `tools/loop/run.sh` and `tools/loop/events.tsv` — the run header prints `child-check-bounds=` naming every role's
  effective check bound, beside `child-checks-max=` for the shared one.
- `tools/loop/tests/cases/run-9.sh`, `tools/loop/tests/loop-case-index.sh` — the red case
  `run#aPreGateRoundIsNotEndedByItsChecks`.
- `tools/loop/tests/loop-mutations.sh` — mutation `990.1` drops the per-role branch and makes that case fail.
- `guidelines/Backlog.recipes.md` section 7b — the per-role check bound paragraph.

## Impact and rollback

Additive: a project that records no `LOOP_CHILD_CHECKS_MAX_<ROLE>` key keeps the shared bound for every role, and
this project records `0` only for `reviewer-pre-gate`, whose prompt already forbids checks. The rollback is deleting
the role key and the per-role branch; no Android module, native bridge or capability outside `tools/loop/` changes.
