## MODIFIED Requirements

### Requirement: The restore names what it could not take back

A round that takes the project tree's difference back SHALL name the paths its checkout put back under
`LOOP-OUTSIDE-WRITE-RESTORED:`, a path it left standing because the caller had already changed it under
`LOOP-OUTSIDE-WRITE-NOT-OURS:`, and what the tree still reads as a difference under `LOOP-OUTSIDE-WRITE-KEPT:`,
reporting that remainder rather than assuming the tree clean. It SHALL name a path under an arm only when that arm's
own condition holds: `LOOP-OUTSIDE-WRITE-RESTORED:` carries a path only when the round's own restore of it
succeeded, so a path whose checkout exited non-zero — a path under a directory the round made read-only, say — is
named by the `LOOP-OUTSIDE-WRITE-KEPT:` reading alone. Its paths SHALL come from the round's own kept patch
where there is one, so a path no status reading carries is taken back too.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back and a path only its kept patch names, and
  the round that follows reads a path the caller had already changed in its own start reading
- **THEN** the first round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it, takes the
  patch's path back and names it under `LOOP-OUTSIDE-WRITE-RESTORED:` without naming the unrestored path there, and
  the round that follows names the caller's path under `LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it standing
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`
