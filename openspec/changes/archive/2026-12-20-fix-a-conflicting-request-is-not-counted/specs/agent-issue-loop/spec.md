# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A conflicting request does not hold the in-flight ceiling

The run SHALL count against `LOOP_MAX_IN_FLIGHT` only the open pull requests the profile's `LOOP_OPEN_PRS_CMD`
reports that the forge has not recorded as conflicting. A request the forge records as `CONFLICTING` SHALL be
excluded from that count, and a request whose conflict state the forge has not computed yet (`UNKNOWN`) SHALL be
counted because an unknown state is not a conflict.

#### Scenario: A conflicting request does not count against the ceiling

- **WHEN** the forge lists one `CONFLICTING`, one `UNKNOWN` and one `MERGEABLE` open pull request and
  `LOOP_MAX_IN_FLIGHT` is 3
- **THEN** the tick counts 2 open pull requests, below the ceiling, and starts the first queued item
- **Case**: `run#aConflictedRequestIsNotCounted`

#### Scenario: A request the forge has not computed yet still counts

- **WHEN** the forge lists one `CONFLICTING` and one `UNKNOWN` open pull request and `LOOP_MAX_IN_FLIGHT` is 1
- **THEN** the tick counts the `UNKNOWN` request, stops at the ceiling of 1, and names the count it compared
- **Case**: `run#aConflictedRequestIsNotCounted`
