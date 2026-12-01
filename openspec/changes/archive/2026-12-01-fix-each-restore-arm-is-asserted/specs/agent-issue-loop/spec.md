## ADDED Requirements

### Requirement: The restore names what it could not take back

A round that takes the project tree's difference back SHALL name the paths it took back under
`LOOP-OUTSIDE-WRITE-RESTORED:`, a path it left standing because the caller had already changed it under
`LOOP-OUTSIDE-WRITE-NOT-OURS:`, and what the tree still reads as a difference under `LOOP-OUTSIDE-WRITE-KEPT:`,
reporting that remainder rather than assuming the tree clean. Its paths SHALL come from the round's own kept patch
where there is one, so a path no status reading carries is taken back too.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back, a path the caller had already changed, and
  a path only the round's kept patch names
- **THEN** the round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it, names the caller's
  path under `LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it standing, and takes the patch's path back and names it
  under `LOOP-OUTSIDE-WRITE-RESTORED:`
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`
