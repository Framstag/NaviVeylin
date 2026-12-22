## MODIFIED Requirements

### Requirement: The restore names what it could not take back

A round restoring the project tree's difference back SHALL name paths put back under `LOOP-OUTSIDE-WRITE-RESTORED:`,
paths left because the caller had changed them under `LOOP-OUTSIDE-WRITE-NOT-OURS:`, and any remainder under
`LOOP-OUTSIDE-WRITE-KEPT:`, naming an arm only when its condition holds. Its paths SHALL come from the kept patch
where there is one and the project-tree readings otherwise, and SHALL NOT take back a gitignored change record those
readings already held before the round.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back and a path only its kept patch names, and
  the round that follows reads a path the caller had already changed in its own start reading
- **THEN** the first round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it, takes the
  patch's path back and names it under `LOOP-OUTSIDE-WRITE-RESTORED:` without naming the unrestored path there, and
  the round that follows names the caller's path under `LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it standing
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`

#### Scenario: A pre-existing ignored change record is spared while the round's own write is taken back

- **WHEN** the project tree holds a gitignored change record before a round runs, and the round writes a path of its
  own while the kept patch walks the ignored record directory
- **THEN** the kept patch names the pre-existing record too, the restore leaves that record and its content where
  they stand, and the round's own project-tree write is still taken back
- **Case**: `run#aPreExistingIgnoredChangeIsSparedByTheRestore`
