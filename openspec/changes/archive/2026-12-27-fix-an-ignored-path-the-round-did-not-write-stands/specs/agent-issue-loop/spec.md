# agent-issue-loop — deltas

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
left where it stands. A path the project ignores (`git check-ignore`) SHALL be left standing too, because the
readings never carry an ignored path: one the restore is handed is the operator's, not a write the round made, while
a gitignored write the round did make is carried by its kept patch (#1099) and named by that record.

#### Scenario: A restore reports each of its three arms

- **WHEN** a round's difference names a path its checkout cannot put back and a path only its kept patch names, and
  the round that follows reads a path the caller had already changed in its own start reading
- **THEN** the first round names the unrestored remainder under `LOOP-OUTSIDE-WRITE-KEPT:` and reports it, leaves
  the patch-only path standing without naming it under `LOOP-OUTSIDE-WRITE-RESTORED:`, names the reading's path
  under `LOOP-OUTSIDE-WRITE-RESTORED:`, and the round that follows names the caller's path under
  `LOOP-OUTSIDE-WRITE-NOT-OURS:` and leaves it standing
- **Case**: `run#childWriteOutsideTheWorktreeIsNoted`

#### Scenario: The restore reads its paths from the project tree's readings

- **WHEN** the project tree's before and after readings differ on one path while the round's kept patch names a
  different path
- **THEN** the restore takes back the reading's path and names it under `LOOP-OUTSIDE-WRITE-RESTORED:`, and leaves
  the patch-only path standing without naming it as restored
- **Case**: `run#theRestoreReadsTheProjectTreeNotThePatch`

#### Scenario: A gitignored path the round did not write stands

- **WHEN** the project tree's after reading names a path the project ignores and the round's kept patch does not
  create it
- **THEN** the restore leaves that path standing and does not name it under `LOOP-OUTSIDE-WRITE-RESTORED:`
- **Case**: `run#anIgnoredPathTheRoundDidNotWriteStands`
