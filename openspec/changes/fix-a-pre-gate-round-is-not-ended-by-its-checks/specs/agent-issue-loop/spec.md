# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: The checks a child runs by hand are bounded while it runs

A child's hand-run checks SHALL be counted while it runs, from the lines its stream has gained, and SHALL end it at
the check bound that applies to its role: the role-specific `LOOP_CHILD_CHECKS_MAX_<ROLE>` key where the profile
records one, and otherwise the shared `LOOP_CHILD_CHECKS_MAX`. No key, or `0`, SHALL bound nothing. The
`LOOP-TIMEOUT` line SHALL name the key that fired and the count that reached it, and the run header SHALL print a
`child-check-bounds=` token naming every role's effective check bound in the order `agent-roles=` names the roles. A
counted call is one that **runs** a program the gate's own checks start, narrowed to one case, less the gate's own
run; a call that only names such a path, a `--plan` call, and a call that runs one of those programs whole SHALL NOT
count.

#### Scenario: A child past the recorded check bound is ended

- **WHEN** a child's stream gains four tool calls — two that only read the gate's own file and two that run programs
  the gate's map names — while `LOOP_CHILD_CHECKS_MAX` records 2 and the wall clock and the turn bound keep their
  recorded defaults
- **THEN** the run ends the child, the run's header names `child-checks-max=2`, the child's transcript carries
  `LOOP-TIMEOUT: the child reached the recorded check bound of 2 checks (LOOP_CHILD_CHECKS_MAX) after 2 check(s)`, and
  the item is recorded `cut` with `bound` as its stop reason, as every bound the run enforces ends one
- **Case**: `run#childPastItsCheckBoundIsCut`

#### Scenario: A call that only names a check's path is not a check

- **WHEN** that child's stream holds `sed -n 1,60p tools/loop/gate.sh` and `git show HEAD:tools/loop/gate.sh` beside
  the two checks it ran
- **THEN** the transcript's count reads `2 check(s)` and not `4`, so reading the gate's own file neither pays the
  gate's clock nor ends the child
- **Case**: `run#childPastItsCheckBoundIsCut`

#### Scenario: A pre-gate round runs past the shared check bound

- **WHEN** the profile records `LOOP_CHILD_CHECKS_MAX=40` and `LOOP_CHILD_CHECKS_MAX_REVIEWER_PRE_GATE=0`, the round
  before the gate's stream gains 41 calls a child would run one of the gate's own programs with, and its answer is
  `VERDICT: PASS`
- **THEN** the run's header's `child-check-bounds=` token names `worker:40,worker-gate:40,worker-tail:40,worker-rework:40,reviewer:40,reviewer-pre-gate:0`,
  the run does not end the round at the check bound and starts no restart, its answer is recorded ok as `no blocking
  finding`, the gate child is started, and the item is not recorded `cut`
- **Case**: `run#aPreGateRoundIsNotEndedByItsChecks`
