# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: A queue write refuses an item the run holds in flight

A queue write SHALL drop from the new `.queue` every issue the run already holds in `.live` with a lock, as well as
every issue `.items` already records, so a boundary re-read never re-plans an item inside its own lifetime. For each
such in-flight issue not already recorded in `.items`, the write SHALL record the refusal as one line on stderr
naming the issue and the in-flight reason, because the pre-screen discards stdout.

#### Scenario: A boundary does not re-plan an item in flight

- **WHEN** a queue pass queues issues 21 and 22, the run starts 21 so its `.live[]` row carries a lock, and a later
  queue pass offers the same two issues again
- **THEN** the later write leaves `.queue` holding only issue 22, records one refusal line naming `#21` as held in
  flight on stderr, and leaves issue 21's `.live[]` row locked and in flight
- **Case**: `run#aBoundaryDoesNotReplanAnItemInFlight`
