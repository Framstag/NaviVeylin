# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: A blocked attempt's branch is kept under a name of the run's own, and its item is worked

An item whose branch carries commits the base does not have and adds no archived change of its own SHALL not be
recorded as awaiting a decision; nor SHALL one whose branch adds an archived change whose last round was answered by
a refusal and whose rework the run's own bound ended, because nothing on that branch states a question and no
reviewer graded the phase the bound cut. Its branch SHALL be renamed outside the `fix/issue-<N>-` prefix, so its
commits stay reachable and no later run reads it as an attempt, and the item SHALL be worked on a fresh branch — one
branch excepted: the one a bound the run enforces left, which `branch-state` reads as `interrupted` because the run
committed the tree its clock ended, SHALL NOT be renamed when the run's own start asks for it, and the item SHALL be
continued on that branch, with the work the bound stopped kept beside it as the cut's class `resumable`. A branch the
run cannot classify SHALL be the owner's, never work; and an item that carries a stated question of its own remains
its owner's whatever its branch holds.

#### Scenario: The rework-cut branch is queued as work

- **WHEN** an eligible item's branch carries an archived change, a green verification, and a round whose rework the
  run's own bound ended, and the item awaits no decision of its own
- **THEN** the pre-screen's verdict is not a decision, the item is queued as work with the branch as its evidence,
  and `branch-state` reads `rework-cut` rather than the refusal that round recorded
- **Case**: `prescreen#aReworkCutBranchIsWork`

#### Scenario: The branch whose rework the bound ended is set aside and its item worked

- **WHEN** an item starts and its branch carries an archived change whose last round was refused and whose rework
  the run's own bound ended
- **THEN** the branch is renamed under the run's leftover prefix with its commits still reachable there, and the
  item is worked on a fresh branch from the run's base with the set-aside printed instead of a refusal
- **Case**: `worktree#setsAsideAReworkCutBranchAndStartsFresh`

#### Scenario: The pre-screen queues the item and names the branch it will set aside

- **WHEN** an eligible item's branch carries commits the base does not have and adds no archived change of its
own — a change another item's commit added does not count
- **THEN** the verdict is not a decision, the item is queued as work, and the run's record names the branch as
  the evidence and the set-aside as the action
- **Case**: `prescreen#aBlockedAttemptBranchIsWork`

#### Scenario: The start keeps the commits and works the item

- **WHEN** an item starts and its branch is in that state, whether the branch was there before the run or
  appeared while the run was open
- **THEN** the branch is renamed under the run's leftover prefix, its commit is still reachable there, the item
  is worked on a fresh branch from the run's base, and the run prints the rename instead of refusing
- **Case**: `worktree#setsAsideABlockedAttemptAndStartsFresh`,
  `run#branchThatAppearsWhileTheRunIsOpenIsSetAside`

#### Scenario: The branch a bound left is continued by the run's own start

- **WHEN** a run starts an item whose branch `branch-state` reads as `interrupted`, because a bound ended the item in
  an earlier run and that run committed the tree its clock left
- **THEN** the start is handed that branch, the branch is not renamed under the leftover prefix, the tree is the
  branch's head, the work the kept patch holds is applied onto it, and the start's own line names the continued
  attempt
- **Case**: `run#aBoundEndedItemsBranchIsContinuedByTheNextStart`

#### Scenario: A start handed no attempt sets the interrupted branch aside

- **WHEN** the start of an item whose branch is `interrupted` is called with no attempt handed to it
- **THEN** the branch is renamed under the run's leftover prefix with its commits reachable there, and the item is
  worked on a fresh branch from the run's base, because the state alone continues no attempt
- **Case**: `run#aBoundEndedItemsBranchIsContinuedByTheNextStart`

#### Scenario: The item a bound ended records the class its branch decided

- **WHEN** a bound the run enforces ends the item's own child and the tree the child left was committed to the
  item's branch, so the branch is work rather than a loss
- **THEN** the item is recorded `cut` with `resumable` as its class, and the note says the successor continues on
  that branch
- **Case**: `run#aBoundEndedItemsBranchIsContinuedByTheNextStart`
