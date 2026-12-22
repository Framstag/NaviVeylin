## ADDED Requirements

### Requirement: A branch the rebase pass fetched is not a previous attempt

The rebase pass SHALL record whether its fetch created a local branch ref, SHALL remove a ref it created after the
push or the conflict, and SHALL leave a branch that existed before the pass unchanged.

#### Scenario: The fetched branch leaves no local ref and the item starts

- **WHEN** a boundary pass rebases a standing request whose branch exists only on the remote
- **THEN** the boundary leaves no local ref for that branch
- **AND** the item whose branch was fetched starts on its own branch
- **Case**: `run#theBranchTheRebaseFetchedIsNotAPreviousAttempt`

#### Scenario: A branch the run started is kept

- **WHEN** a boundary pass rebases a standing request whose branch already exists locally
- **THEN** the local branch remains after the rebase
- **Case**: `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked`
