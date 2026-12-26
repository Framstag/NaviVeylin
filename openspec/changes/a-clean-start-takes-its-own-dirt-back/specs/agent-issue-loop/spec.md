## MODIFIED Requirements

### Requirement: The restore names what it could not take back

A round that takes the project tree's difference back SHALL name the paths its checkout put back under
`LOOP-OUTSIDE-WRITE-RESTORED:`, a path it left standing because the caller had already changed it under
`LOOP-OUTSIDE-WRITE-NOT-OURS:`, and what the tree still reads as a difference under `LOOP-OUTSIDE-WRITE-KEPT:`,
reporting that remainder rather than assuming the tree clean. It SHALL name a path under an arm only when that arm's
own condition holds: `LOOP-OUTSIDE-WRITE-RESTORED:` carries a path only when the round's own restore of it
succeeded, so a path whose checkout exited non-zero — a path under a directory the round made read-only, say — is
named by the `LOOP-OUTSIDE-WRITE-KEPT:` reading alone. Its paths SHALL come from the project tree's own readings
(`project_state` before and after the round), the only evidence of a write there; the round's kept patch SHALL
remain the record of what the round left and SHALL NOT decide what is removed, so a path only the patch names is
left where it stands. A path the run's own start found clean SHALL be taken back by every round that meets it,
because no writer of that path is the caller's, and such a path the round cannot put back SHALL be named under
`LOOP-OUTSIDE-WRITE-KEPT:` as this run's remainder; only a path the run's own start found dirty SHALL be named
`LOOP-OUTSIDE-WRITE-NOT-OURS:`.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back and a path only its kept patch names
- **THEN** the first round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it, leaves
  the patch-only path standing without naming it under `LOOP-OUTSIDE-WRITE-RESTORED:`, and names the reading's path
  under `LOOP-OUTSIDE-WRITE-RESTORED:`
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`

#### Scenario: The restore reads its paths from the project tree's readings

- **WHEN** the project tree's before and after readings differ on one path while the round's kept patch names a
  different path
- **THEN** the restore takes back the reading's path and names it under `LOOP-OUTSIDE-WRITE-RESTORED:`, and leaves
  the patch-only path standing without naming it as restored
- **Case**: `run#theRestoreReadsTheProjectTreeNotThePatch`

#### Scenario: A path clean at the run's start is taken back even by a later round

- **WHEN** a path is clean when the run starts, a round leaves it dirty, and the round that follows meets it in its
  own start reading while the run's start reading found the tree clean
- **THEN** the round that follows takes the path back as this run's own, and a path it cannot put back is named under
  `LOOP-OUTSIDE-WRITE-KEPT:`, while a path the run's own start found dirty is named
  `LOOP-OUTSIDE-WRITE-NOT-OURS:` and left standing
- **Case**: `leftovers#aCleanStartTakesItsOwnLeftoverDirtBack`
