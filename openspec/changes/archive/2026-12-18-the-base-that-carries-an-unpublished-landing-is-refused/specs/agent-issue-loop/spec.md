## ADDED Requirements

### Requirement: A base ahead of its remote is refused before the first item

A run SHALL refuse to start when the base branch carries commits its remote's base branch does not, naming the commits
and the command that publishes them, so a landing that was never published is repaired instead of being dropped by the
next reset. The run's report SHALL name a landing whose commit the remote does not carry, rather than counting it as
landed.

#### Scenario: A base carrying an unpublished landing stops the run

- **WHEN** the base branch is ahead of its remote's base branch when a run starts
- **THEN** the run stops before its first item, prints the commits it carries and the command that publishes them, and
  records no item
- **Case**: `run#theBaseAheadOfItsRemoteIsRefused`

#### Scenario: A base level with its remote starts as it always did

- **WHEN** the base branch and its remote's base branch name the same commit
- **THEN** the pre-flight passes and the run works its first item
- **Case**: `run#theBaseAheadOfItsRemoteIsRefused`

#### Scenario: The report names a landing the remote does not carry

- **WHEN** a run adopted a finished attempt and its landing commit is not on the remote's base branch
- **THEN** the report names that landing as unpublished beside the closure it produced, instead of counting it among
  the landings the base carries
- **Case**: `land#anUnpublishedLandingIsNamed`
