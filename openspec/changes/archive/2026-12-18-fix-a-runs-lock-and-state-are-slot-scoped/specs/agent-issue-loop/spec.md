# agent-issue-loop — deltas

## MODIFIED Requirements

### Requirement: One run at a time holds the repository

One run at a time SHALL hold a **slot** of a repository (`LOOP_SLOTS` slots, slot 1 by default): the lock that
keeps one run per slot SHALL be taken before the run writes anything, a run that finds a live lock in its own slot
SHALL be refused without writing state, branch or label, and a lock whose owner is no longer running SHALL be taken
over and announced. A run's state and its kept runs SHALL be the slot's own.

#### Scenario: A second run is refused before it writes anything

- **WHEN** a run is started while another run holds the lock
- **THEN** the second run is refused with a message that names the lock and its owner, it writes no state, no
  branch and no label, and the live run's state is the one left in place — the run that was refused never
  replaced the record of the run that is working
- **Case**: `state#aRefusedRunLeavesTheLiveStateAlone`

#### Scenario: A lock left by a run that is gone is taken over

- **WHEN** a run finds a lock whose owner is no longer running
- **THEN** it takes the lock over, says so in one line naming the process that is gone, and starts — a run
  that was killed leaves no tombstone that refuses every run after it
- **Case**: `state#aDeadOwnersLockIsTakenOver`

#### Scenario: A second slot's run is not refused by the first's lock

- **WHEN** a run holds slot 1's lock and a second run starts in slot 2
- **THEN** the second run takes slot 2's own lock and keeps its own state beside slot 1's instead of replacing it
- **AND** a second run in slot 1 is still refused with the exit and the message a person relies on
- **Case**: `state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`
