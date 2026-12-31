# Spec Delta

## REMOVED Requirements

### Requirement: The pre-screen refuses only a fix stated to land in the submodule

**Reason**: The loop may now commit and push inside the configured submodule on its module branch and open
focused upstream pull requests, so a submodule fix is deliverable work like any other. Refusing it as
`needs-decision` parked #30 and #1824 though the run could carry both.

**Migration**: Nothing in the tree needs migrating. The pre-screen answers `eligible` for an item whose title or
body carries the marker line or names the module path; the requirement "A submodule fix is queued like any other
item" states the surviving behaviour.

## ADDED Requirements

### Requirement: A submodule fix is queued like any other item

The pre-screen SHALL NOT refuse an item because its fix is committed inside the configured submodule
(`LOOP_SUBMODULE_PATH`). Neither a line beginning `The fix lands in the submodule` nor a path naming the module
SHALL change the verdict; the item SHALL reach the queue through the same verdicts as any other item.

#### Scenario: A submodule fix reaches the queue

- **WHEN** an item's title or body carries a line beginning `The fix lands in the submodule` or names the module path
- **THEN** the pre-screen's verdict is `eligible` and the item reaches the queue
- **Case**: `prescreen#aSubmoduleFixIsQueuedWork`

### Requirement: The run commits and pushes a submodule fix on the module branch

The run SHALL commit the submodule work an item made inside the configured submodule on the configured module branch
with the run's commit identity, before the parent commit records the gitlink bump. Before publishing, it SHALL fetch
the module origin and, when the remote branch has moved, rebase the item's module commit onto it without
force-pushing; the parent gitlink SHALL name the pushed commit.

#### Scenario: A submodule change is committed on the module branch and pinned

- **WHEN** an item's tree changes files inside the configured submodule
- **THEN** the run commits them inside the submodule on the configured branch with the item's commit message, the parent commit records the gitlink bump pointing at that commit, and the branch is pushed so the module origin holds the pinned commit
- **Case**: `worktree#aSubmoduleChangeIsCommittedAndPinned`

#### Scenario: A module branch behind its remote is rebased and pushed fast-forward

- **WHEN** the module origin's branch has moved ahead of the commit the item started from
- **THEN** the item's module commit is rebased onto the remote tip without a force push, the branch is pushed fast-forward, and the parent gitlink names the rebased commit
- **Case**: `worktree#aSubmoduleCommitIsRebasedOntoTheRemoteBranch`

### Requirement: The run opens a focused upstream request for a submodule fix

For an item whose delivery carries commits in the submodule, the run SHALL cut a fresh branch from the configured
upstream base in the submodule, cherry-pick the item's module commits onto it, push it, open a pull request through
the forge, and record the request number in the item's record. It SHALL NOT ask the forge to merge that request.

#### Scenario: A focused request is opened from the upstream base and recorded

- **WHEN** an item that changed the submodule is delivered
- **THEN** a branch cut from the configured upstream base in the submodule carries the item's fix commits, a pull request is open against that base, and the item's record names the request number
- **Case**: `run#aSubmoduleFixOpensAFocusedUpstreamRequest`

#### Scenario: The module request is never merged

- **WHEN** the run has opened a request in the submodule
- **THEN** no forge merge is asked for that request, and the only merge the run asks is for the parent request it opened
- **Case**: `land#theSubmoduleRequestIsNeverMerged`

### Requirement: A refused submodule request leaves the parent landing standing

When the focused upstream request cannot be produced — a cherry-pick conflict onto the upstream base, a refused
branch push, or a forge refusal — the run SHALL still deliver and land the parent change on the pushed module commit
and SHALL record the refusal and its cause in the item's record.

#### Scenario: A refused module request still lands the parent

- **WHEN** the cherry-pick of the item's module fix onto the upstream base conflicts, or the branch push or forge create is refused
- **THEN** the parent change is landed with the gitlink pointing at the pushed module commit, and the item's record names the refusal and its cause
- **Case**: `run#aRefusedSubmoduleRequestStillLandsTheParent`

### Requirement: A submodule change is gated and reviewed as a change

A delta that changes the configured submodule SHALL owe the profile's compiled step, and the diff a review round
reads SHALL carry the submodule's own changes beside the gitlink change, with the gate record's tree identity
covering them, so a round grades the module change rather than a bare `Subproject commit` line.

#### Scenario: The review diff carries the module change

- **WHEN** a review round runs for an item that changed the submodule
- **THEN** the diff it reads carries the submodule's changes between the base pin and the item's module commit, and the gate record's tree identity covers them
- **Case**: `evidence#theReviewDiffCarriesASubmoduleChange`

#### Scenario: A submodule delta owes the compiled step

- **WHEN** an item's delta changes the submodule gitlink or files inside it
- **THEN** the gate owes the profile's compiled step
- **Case**: `gate#aSubmoduleDeltaOwesTheCompiledStep`
