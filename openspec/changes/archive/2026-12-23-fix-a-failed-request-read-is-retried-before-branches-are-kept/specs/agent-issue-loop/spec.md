## MODIFIED Requirements

### Requirement: The run's end sweeps the branches it made

When a run ends it SHALL remove every branch the loop names whose patches the base holds, unless a worktree holds it or the last review round refused it (a later non-repeat does not count). It SHALL sweep the remote against the fetched `origin/<base branch>`, retry a failed read of the open pull requests within its recorded bound, keep and name an open pull request's remote head, keep every remote ref naming the count when the read still fails, and print what it removed and what it kept.

#### Scenario: A refusal a later round repaired does not keep a landed branch

- **WHEN** the base carries a branch's work, and the branch's archived change carries a round-1 refusal beside the
  pass of round 2
- **THEN** the sweep removes the branch and prints it as removed, and does not keep it or name it a branch the
  reviewer refused, because the answer that counts is the round's last one
- **Case**: `worktree#aRepairedRefusalDoesNotKeepALandedBranch`

#### Scenario: A landed branch no longer outlives the run that made it

- **WHEN** a run ends and one of its own `loop-*` branches, or an earlier `fix/issue-*` branch, carries no patch the
  base does not have
- **THEN** the run removes that branch, keeps and names a branch that still carries work, a branch a worktree
  holds, and a branch whose archived change's last round carries a reviewer's refusal, and prints the number it
  removed
- **Case**: `run#theEndSweepsTheLandedBranchesItMade`

#### Scenario: A landed head is swept on the remote, never a pull request's

- **WHEN** a run ends and a branch the loop published carries no patch the fetched `origin/<base branch>` lacks
- **THEN** the run removes that remote ref at the tip the remote publishes, keeps and names a ref that is the head
  of an open pull request, and keeps every remote ref when the open pull requests cannot be read
- **Case**: `run#theRemoteSweepKeepsAnOpenPullRequest`

#### Scenario: The base the sweep judges against is the published one

- **WHEN** a branch landed on the base after the run recorded the commit it started on
- **THEN** the sweep compares against the fetched `origin/<base branch>` and removes that branch, so a branch
  landed during or after the run is not kept as work the base does not have
- **Case**: `run#theSweepComparesAgainstTheFetchedBase`

#### Scenario: A failed request read is retried before branches are kept

- **WHEN** a run's end sweeps a landed remote branch and the first read of the open pull requests fails while the next answers, or every retry fails
- **THEN** the sweep retries the read, removes the landed branch when the read answers, keeps the head of an open pull request, and when the read still fails keeps every remote ref and names the number kept in one line
- **Case**: `worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept`
