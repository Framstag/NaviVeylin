# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: The loop's closure is refused when the base does not carry the commit

The loop's `close` verdict SHALL refuse a closure whose commit the base's remote-tracking branch does not carry,
reading the claim against `origin/<baseBranch>` where this tree carries that ref and against the local branch only
where it carries none, and SHALL write nothing when it does, so that `status/fixed-by` and "the fix is in the base
branch" are one claim on the loop's own path rather than two claims a refused call can leave disagreeing.

#### Scenario: A closure on a commit the base does not carry writes nothing

- **WHEN** the loop's `close` verdict is handed the commit the landing made (`--landed`) and the base branch the
  profile names does not carry that commit
- **THEN** the call exits 3 with the reason `not-on-base`, naming the commit and the base branch, and writes nothing:
  no `status/fixed-by`, no comment, no close, so the item is not left settled on a fix the tree does not have
- **AND** the same verdict handed a commit the base carries records the settled state and closes the item
- **Case**: `labels#closeRefusesACommitTheBaseDoesNotCarry`

#### Scenario: A closure on a commit only the local base carries writes nothing

- **WHEN** the loop's `close` verdict is handed a commit the base's remote-tracking branch does not carry while the
  local base branch does — the landing the run's own merge made and nothing pushed
- **THEN** the call exits 3 with the reason `not-on-base`, naming the commit and `origin/<baseBranch>`, and writes
  nothing: no `status/fixed-by`, no comment, no close
- **AND** the same verdict handed a commit the remote carries records the settled state and closes the item
- **Case**: `labels#aCommitOnlyTheLocalBaseCarriesIsRefused`
