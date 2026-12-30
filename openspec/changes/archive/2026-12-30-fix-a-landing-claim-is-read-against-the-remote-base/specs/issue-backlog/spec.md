# issue-backlog — deltas

## MODIFIED Requirements

### Requirement: A closure's evidence is a claim about the base branch

The tooling SHALL refuse a completed closure whose stated evidence is a commit the base branch's remote-tracking
ref (`refs/remotes/origin/<base>`) does not carry, and SHALL report the base branch and the landing the item
still needs instead of closing it; a commit only the local base branch carries SHALL NOT satisfy the claim.

#### Scenario: A closure naming a commit the base does not carry is refused

- **WHEN** a completed closure names the commit its claim rests on (`--landed`) and `git merge-base --is-ancestor`
  does not find that commit on the remote-tracking ref of the base branch the profile names
- **THEN** the call exits 3 with the reason `not-on-base`, naming the ref, the base branch and the landing step the
  item needs, and nothing is written: no comment, no state, no close
- **AND** the same call naming a commit the base carries writes the closure, and a closure naming no commit is
  unchanged — the refusal is the claim, not the path
- **Case**: `close#refusesAClosureTheBaseDoesNotCarry`

#### Scenario: A closure naming a commit only the local base branch carries is refused

- **WHEN** local `main` carries a commit that `origin/main` never received and a completed closure names that
  commit with `--landed`
- **THEN** the call exits 3 with the reason `not-on-base` naming the commit and the base branch, and nothing is
  written
- **AND** the same call naming a commit `origin/main` carries closes the item even while local `main` holds an
  unpublished commit
- **Case**: `close#aLandingClaimTheRemoteDoesNotCarryIsRefused`
