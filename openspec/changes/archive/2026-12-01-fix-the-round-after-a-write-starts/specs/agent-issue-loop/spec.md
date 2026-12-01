## MODIFIED Requirements

### Requirement: Each item is worked by a fresh process, reviewed by a different one

An item SHALL be worked by an agent process that starts fresh, given a prepared package describing the
item as data, and SHALL then be reviewed by a second, fresh process that is not the one that wrote the
change.

#### Scenario: The item arrives as a prepared package

- **WHEN** an agent process is started for an item
- **THEN** it receives a prepared package — the item's claim and evidence, the specification passage and
  the acceptance condition — and the item's own text is passed only inside a delimited data field
- **Case**: `prompt#inlineInjectionCannotReachTheInstructionPosition`

#### Scenario: A process runs where the project's own policy applies

- **WHEN** an agent process is started for an item
- **THEN** it is started in the project and told by path which tree it changes, so the project's own
  policy governs the process, and the package it is handed, the evidence directory it writes and the tree
  it changes all lie inside the boundary the process may reach
- **Case**: `run#childStartsInTheProjectRoot`

#### Scenario: A process that writes outside its tree is caught

- **WHEN** an agent process changes the project's own tree while an item is in flight
- **THEN** the run records one line naming what changed — the differing status entries and any process whose
  working directory is inside the project and outside the worktree — and none of that write is committed into
  the item's change, because the worktree is the only tree a phase may write. An entry whose path no child of the
  run could have written — an editor's temporary, a build directory, per `LOOP_WRITE_IGNORE` — is not one of them:
  the comparison leaves it out, so a window nobody closed is not a write this requirement reports
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`, `run#mergesOverADifferenceItCannotPlace`,
  `run#anEditorSwapFileIsNotAChildsWrite`

#### Scenario: A difference the run cannot attribute does not decide the item

- **WHEN** a difference is recorded and the run was not started with `--strict-outside-write yes`
- **THEN** the item keeps the outcome its own work earned, because the comparison measures a tree the run, a
  peer session and every landing also write, and two readings of it are not evidence about one child — and the
  landing step that merges the item's branch is handed that same recorded reading: a difference it can place
  nowhere is recorded with the paths and merged over, while one the run placed in its own process tree is refused;
  a difference the run *can* place in the child's own tree does decide, and that placement is the attribution this
  requirement states. The round that made that difference SHALL take every path it names back before the round ends, so the tree the next round reads is the one it was handed; it SHALL leave a path the caller had already changed where it stands and name that path, and SHALL name what it took back under `LOOP-OUTSIDE-WRITE-RESTORED:`. The landing step reads that difference from the item's own record and not from the live tree, so a path the round took back is still named where the item lands.
- **Case**: `run#aPeerWriteWhileAChildStandsDoesNotDecideTheItem`, `run#mergesOverADifferenceItCannotPlace`,
  `worktree#theLandingDecidesByTheReadingItIsHanded`, `worktree#theRefusalNamesThePathsTheRecordCarries`

#### Scenario: A difference is attributed while the writer is alive

- **WHEN** the project's own tree changes while a child runs
- **THEN** the run reads the difference from the heartbeat ticking beside that child and places it — it marks the
  processes of this child's own process tree, its process group or its descendants, whose working directory is
  inside the project and outside the worktree *and* which came out of the worktree — because a writer is gone by the
  time the child's transcript is written, and a difference nobody can place is not evidence about the child
- **Case**: `run#aWriterTheRunCanPlaceBlocksTheItem`

#### Scenario: A host that cannot read the child's tree refuses the run

- **WHEN** the run starts on a host where the command the placement reading calls (`pgrep`) is not on `PATH`
- **THEN** it refuses with a usage error that names the missing command and the reading it serves, before any
  worktree, branch or child exists, because the reading's calls swallow their stderr and a failure to read would
  otherwise record every difference and place none while the run reported success
- **Case**: `run#aHostWithoutThePlacementReadingIsRefused`

#### Scenario: The run's own child chain is not a writer

- **WHEN** a difference in the project's own tree is read while the child is alive and only the child's own shells —
  which the run starts in the project and which stand there for the whole item — are processes of that child's tree
  standing in the project
- **THEN** the difference is recorded and the item keeps the outcome its own work earned, because a run that marked
  its own child chain would decide every difference in the project's tree, which is the verdict no measurement of
  that tree supports
- **Case**: `run#aPeerWriteWhileAChildStandsDoesNotDecideTheItem`

#### Scenario: A shell the child forks in the project is found and not placed

- **WHEN** a shell the child forked stands in the project — the tree `run_child` starts every child in — and never
  `cd`s into the worktree, so no ancestor of it worked there, and it writes the project's own tree while the child
  is alive
- **THEN** the difference is recorded with the path that changed, the reading taken while the child was alive names
  that shell among the processes standing in the project and places no process of that tree, and the item keeps the
  outcome its own work earned, because the narrow rule is the deliberate trade that keeps a peer's write from
  deciding an item whose work was never touched The round that made that difference SHALL take every path it names back before the round ends, so the tree the next round reads is the one it was handed; it SHALL leave a path the caller had already changed where it stands and name that path, and SHALL name what it took back under `LOOP-OUTSIDE-WRITE-RESTORED:`.
- **Case**: `run#theWorkersOwnShellWriteIsRecordedAndNotPlaced`, `run#childWriteOutsideTheWorktreeIsNoted`

#### Scenario: `--strict-outside-write yes` makes the difference decide the item

- **WHEN** a worker's difference is recorded and the run was started with `--strict-outside-write yes`
- **THEN** the item is recorded as blocked with that reason and none of that write is committed into the
  item's change
- **Case**: `run#strictOutsideWriteBlocksTheItem`

#### Scenario: The round after a write starts

- **WHEN** one item's round wrote a difference into the project's own tree, took every path it named back, and the item
  landed with the run still holding a second item
- **THEN** the second item's round starts and the run's transcript carries no `project-dirty` line, because the
  start-time refusal reads the tree the first round handed back and a difference already taken back is no refusal;
  both items close on the work their own children did, and the first item's record names the path its round took back
  under `LOOP-OUTSIDE-WRITE-RESTORED:`
- **Case**: `run#theRoundAfterAWriteStarts`

#### Scenario: The reviewer is not the writer

- **WHEN** a review is run
- **THEN** it is a separate process from the one that produced the work
- **Case**: none — the separation is structural: `run_child` is invoked once for the worker and once for the
  reviewer (`tools/loop/run.sh:1543`, `:1710`), and no harness can tell a second process from a stub that claims
  to be one; what a case can pin, `run#announcesAndRecordsTheReviewRound` pins

#### Scenario: A reviewer that writes is discarded

- **WHEN** the working tree changed while the reviewer ran and the run was started with `--strict-outside-write yes`
- **THEN** that review round is discarded with a reason, because a reviewer that wrote cannot have been
  the reviewer
- **Case**: `run#strictOutsideWriteDiscardsTheReviewRound`

#### Scenario: Review rounds are bounded, and a corrective refusal earns one more

- **WHEN** a change fails its review round and the budget (`--max-review-rounds`, default
  `LOOP_MAX_REVIEW_ROUNDS_DEFAULT`) is spent
- **THEN** the item is recorded as needing a decision and no further round is attempted — unless the
  reviewer's report states that every finding is subtractive (`LOOP-CORRECTIONS-ONLY: yes`), in which case
  one more round is run and only its failure blocks the item
- **Case**: `run#reviewBudgetIsARecordedValue`, `run#aCorrectiveRefusalEarnsOneMoreRound`

#### Scenario: A refused review travels with the branch

- **WHEN** a review round ends `FAIL`
- **THEN** the run commits the verdict into the change's own evidence directory on the item's branch, and
  a later run refuses to adopt that branch — a finished-looking branch whose change and verification are
  otherwise green cannot be merged on a decision the reviewer denied
- **Case**: `run#recordsAFailedReviewOnTheBranch`, `worktree#refusesABranchWhoseReviewFailed`

#### Scenario: An escalation names the decision

- **WHEN** the run escalates an item after a failed review
- **THEN** the comment it posts carries the reviewer's `LOOP-DECISION` — the question, the options and the
  recommendation — so the owner decides from the tracker rather than reconstructing the question
- **Case**: `run#escalationCarriesTheDecision`

