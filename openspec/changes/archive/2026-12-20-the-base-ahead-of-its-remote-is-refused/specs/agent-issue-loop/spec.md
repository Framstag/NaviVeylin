# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A base ahead of its remote base branch is refused before the pre-screen

When the base branch the run will land on carries a commit its remote-tracking base branch does not have, the
run SHALL refuse before the pre-screen is paid for, print the unpublished commits and `git push origin <base>`,
and record the refusal in the run's stop reason, so no item is worked on a base a later reset would drop.

#### Scenario: The base ahead of its remote is refused

- **WHEN** the base branch carries a commit the remote's base branch does not have and a run starts
- **THEN** the run is refused at exit 5 before the pre-screen, prints the unpublished commits and
  `git push origin <base>`, records the refusal in the run's stop reason, and starts no item
- **Case**: `run#theBaseAheadOfItsRemoteIsRefused`
