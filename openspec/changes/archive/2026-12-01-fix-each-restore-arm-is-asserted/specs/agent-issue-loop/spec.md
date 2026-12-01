## ADDED Requirements

### Requirement: The restore names what it could not take back

A round that takes the project tree's difference back SHALL name the paths its checkout put back under
`LOOP-OUTSIDE-WRITE-RESTORED:`, a path it left standing because the caller had already changed it under
`LOOP-OUTSIDE-WRITE-NOT-OURS:`, and what the tree still reads as a difference under `LOOP-OUTSIDE-WRITE-KEPT:`,
reporting that remainder rather than assuming the tree clean. Its paths SHALL come from the round's own kept patch
where there is one, so a path no status reading carries is taken back too.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back and a path only its kept patch names, and
  the round that follows reads a path the caller had already changed in its own start reading
- **THEN** the first round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it and takes the
  patch's path back naming it under `LOOP-OUTSIDE-WRITE-RESTORED:`, and the round that follows names the caller's path
  under `LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it standing
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`
