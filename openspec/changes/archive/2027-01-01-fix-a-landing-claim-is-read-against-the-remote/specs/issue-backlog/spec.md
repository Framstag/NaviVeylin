# issue-backlog — deltas

## MODIFIED Requirements

### Requirement: A closure's evidence is a claim about the base branch

The tooling SHALL refuse a completed closure whose stated evidence is a commit the base's remote-tracking branch does
not carry, reading the claim against `origin/<baseBranch>` where this tree carries that ref and against the local
branch only where it carries none, and SHALL report the base branch and what landing the item still needs instead of
closing it.

#### Scenario: A closure naming a commit the base does not carry is refused

- **WHEN** a completed closure names the commit its claim rests on (`--landed`) and `git merge-base --is-ancestor`
  does not find that commit on the base branch the profile names
- **THEN** the call exits 3 with the reason `not-on-base`, naming the ref, the base branch and the landing step the
  item needs, and nothing is written: no comment, no state, no close
- **AND** the same call naming a commit the base carries writes the closure, and a closure naming no commit is
  unchanged — the refusal is the claim, not the path
- **Case**: `close#refusesAClosureTheBaseDoesNotCarry`

#### Scenario: A closure naming a commit only the local base carries is refused

- **WHEN** a completed closure names a commit the base's remote-tracking branch does not carry while the local base
  branch does — the landing `adopt-item` makes and no push publishes
- **THEN** the call exits 3 with the reason `not-on-base`, naming the ref, `origin/<baseBranch>` and the publish or
  landing the item still needs, and nothing is written: no comment, no state, no close
- **AND** the same call naming a commit the remote carries writes the closure
- **Case**: `close#aLandingClaimTheRemoteDoesNotCarryIsRefused`
