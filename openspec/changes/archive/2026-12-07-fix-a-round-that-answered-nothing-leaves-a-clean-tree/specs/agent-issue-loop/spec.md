## MODIFIED Requirements

### Requirement: The dirt a run ended itself does not stop it

A start refused because the worktree is not clean SHALL be retried instead of ending the run when the branch marker names an item **this run recorded** whose work this run wrote to `<item dir>/leftover-from-killed-run.patch`: that tree SHALL be discarded, the start retried once, and the run SHALL print and record which item's work it discarded and where the record is. A retry refused again SHALL stop the run with that refusal's own reason, and SHALL NOT replace the record the discard relied on. The same rule SHALL hold for the work of a round that answered nothing: before the run spends its recorded retry or stops on the silence, the work that round left in the kept worktree SHALL be written to the item's own patch — once, never replacing a record this run already wrote — and the kept worktree SHALL then be cleared with the one repair there is, so that the retried start meets a tree carrying none of the round's own work and a stop leaves the next start a tree it accepts; a repair that cannot make the tree clean SHALL name itself and end that arm there rather than retrying into the paths it printed.

#### Scenario: The item after the run's own ended child starts

- **WHEN** a run ends one of its items at the child cap, writes what that child left to the item's patch, records the
  item `blocked`, and the next item's start is refused because the worktree is still not clean
- **THEN** the run names the item whose work it discards and the patch that holds it, discards the tree, starts the
  next item on it, and ends with a tree the next start accepts — the stop it records is the count of items it spent,
  not the dirt
- **Case**: `run#theStartAfterTheRunsOwnEndedChildIsNotRefused`

#### Scenario: An item this run recorded blocked leaves its tree dirty

- **WHEN** a run records an item `blocked` — a refused `end-item` leaves its work staged, say — writes that work to
  the item's patch, and the next item's start is then refused because the worktree is not clean
- **THEN** the run discards that tree, records the discard as a step naming the patch, starts the next item, and the
  blocked item keeps the single record and the escalation its own arm wrote
- **Case**: `run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn`

#### Scenario: A round that answered nothing leaves a clean tree

- **WHEN** a run's change child exits 0 with an answer no line of which the run reads, twice, over work its own
  refused `pre-commit` hook could not commit
- **THEN** the round's work is written to the item's own patch, the kept worktree is cleared, no start is refused for
  the run's own dirt, and the run's stop names the silence rather than a tree the next start refuses
- **Case**: `run#aRoundThatAnsweredNothingTwiceLeavesACleanTree`

#### Scenario: The dirt another item left still stops the run

- **WHEN** an item's start is refused because the worktree carries the uncommitted work of an item this run did **not**
  record, so no record of this run's holds it
- **THEN** nothing is discarded, the item the branch marker names is recorded blocked with the leftovers and
  escalated, the stop reason names that item and the files it found, and the item that could not start keeps no
  record of its own
- **Case**: none — the branch marker always names the item the run is working, so no case can construct an owner this
  run has not recorded; the mutation set records the gap instead (`271.1`, `271.2`)

#### Scenario: A retry refused for a reason of its own

- **WHEN** the run discards the work its own ended child left and retries the start, and the retry is refused for
  something other than the dirt — the branch it would start on carries commits the base does not, say
- **THEN** the stop reason is that refusal's own, the dirt the run removed is not named, and the patch the discard
  relied on still holds the work it held
- **Case**: `run#aRetriedStartStopsWithItsOwnReason`
