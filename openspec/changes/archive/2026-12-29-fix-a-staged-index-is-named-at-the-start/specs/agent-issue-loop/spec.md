## MODIFIED Requirements

### Requirement: The base a run records is the base branch's commit

A run SHALL record the base branch's commit as the base every item descends from, never the tree's checked-out
commit. `LOOP_BASE_REF` SHALL be a key of the project's own configuration, `main` when it names none, written so
an inherited value wins over it. A run whose project tree is on any other branch, or on a detached HEAD, SHALL be
refused before the pre-screen, and so SHALL a run whose project tree carries uncommitted work — a modified, staged or
untracked path git does not ignore — because the landing step merges into that tree and both of its merges refuse
dirt there. A run whose project tree's index disagrees with HEAD SHALL be refused before the pre-screen under the
event `refuse-tree-with-staged-changes`, printing the count of staged paths and at most the first three of them,
because the run stages only inside its worktrees, so a staged difference at the start is never its own. A stop on a
base that no longer matches SHALL name the two commits and SHALL make no claim about when the base moved.

#### Scenario: A checkout off the base branch is refused before the pre-screen

- **WHEN** a run starts and the project tree is checked out on a branch other than the base branch, or on a
  detached HEAD
- **THEN** it is refused with the branch the tree is on, the base branch and the command that switches to it, and
  the pre-screen is not run, so no item is worked on a tree the landing step cannot merge into
- **Case**: `run#aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen`

#### Scenario: A project tree carrying uncommitted work is refused before the pre-screen

- **WHEN** a run starts and the project tree it would merge the item into carries one uncommitted file
- **THEN** it is refused before the pre-screen is run, before any item is started and before any previous attempt's
  branch is adopted, the path it found is printed and is the stop reason the run records — so the printed report names
  it too — and nothing is discarded: the refusal states that the run cannot tell its own leftover from an edit its
  owner made while no run was live, which is why the kept worktree's `--reset-worktree` repair is not offered here
- **THEN** the work the tree carried is written to the quarantine as a patch — an untracked file copied whole beside
  it, the paths recorded — and the paths are then restored, so the run goes on to start an item instead of ending on
  work it did not write (#1581)
- **Case**: `run#aDirtyProjectTreeIsKeptAsAPatchAndTheRunGoesOn`

#### Scenario: A staged index that disagrees with HEAD is named at the start

- **WHEN** a run starts and the project tree's index disagrees with HEAD, as with one staged deletion
- **THEN** it is refused before the pre-screen is run under `refuse-tree-with-staged-changes`, printing the count of
  staged paths and at most the first three of them, the stop reason records the refusal, no item is started, and a
  clean tree still starts
- **Case**: `run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart`

#### Scenario: A checkout on another branch is not a moved base

- **WHEN** the project tree is checked out on a branch other than the base branch, whose commit is not the base
  branch's commit, and an item starts
- **THEN** the base the run recorded is the base branch's commit, the worktree is cut from it, and the item starts
  instead of being refused as a stale base
- **Case**: `state#recordsTheBaseBranchNotTheCheckout`

#### Scenario: A stale base names both commits and nothing it cannot know

- **WHEN** an item starts and the base branch has moved past the commit the run recorded
- **THEN** the item is refused, the recorded reason names the base branch's commit and the run's recorded base,
  and it states nothing about when the base moved
- **Case**: `run#staleBaseStopsTheRunWithItsReason`

#### Scenario: The base branch is the project's to name

- **WHEN** a project whose base branch is not `main` records it, and an unrelated reader of the engine is
  inspected
- **THEN** the branch is read from that project's `loop.conf` key, no engine file names a branch, and the base the
  run records is that branch's commit
- **Case**: `state#baseBranchIsAConfigurationKey`

#### Scenario: An inherited base branch wins over the recorded one

- **WHEN** a run starts with `LOOP_BASE_REF` set in its environment, and the configuration records another branch
- **THEN** the base the run records is the inherited branch's commit, because the configuration is sourced after
  the environment and fills only what the environment left unset
- **Case**: `state#baseBranchIsAConfigurationKey`
