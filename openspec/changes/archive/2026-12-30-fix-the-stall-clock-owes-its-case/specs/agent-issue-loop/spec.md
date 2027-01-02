# Spec Delta — agent-issue-loop

## ADDED Requirements

### Requirement: The stall clock reads progress, not stream traffic

A child that changes nothing in the worktree for the recorded stall bound SHALL be ended, whatever its stream says.

#### Scenario: A sleep-shaped call does not refresh the stall clock

- **WHEN** a child's events are calls that write its stream and change nothing
- **THEN** the guard ends it at the bound, and a child that changes the worktree keeps running
- **Case**: `child#ASleepDoesNotRefreshTheStallClock`
