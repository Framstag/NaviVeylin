## ADDED Requirements

### Requirement: A base-carried change is not overwritten from the working tree

A copy-in of a named change SHALL refuse when the worktree's `HEAD` already carries `HEAD:<change path>`, naming both
the base's copy and the working tree's source path, and a restore over a live copy SHALL refuse naming both the live
copy and the archived directory.

#### Scenario: The copy-in refuses a change the base already carries

- **WHEN** the named change directory is already committed at `HEAD` in the worktree the run cut from the base
- **THEN** the copy-in exits non-zero with a refusal saying `refusing to replace` and naming `HEAD:openspec/changes/<name>` and the working tree's copy path
- **Case**: `run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree`

#### Scenario: The restore refusal names both copies

- **WHEN** `loop_change_restore` is asked to move an archived change back while the live directory already exists
- **THEN** it exits 1 and its refusal names both the live copy and the archived copy it would move
- **Case**: `run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree`

### Requirement: A change that owes no item refuses its item

When an item names a change whose `.openspec.yaml` declares `x-issue: none`, the pre-screen SHALL refuse the item as
`change-not-ready` with a `LOOP-CHANGE-READY: refused change-unreadable=` line naming `x-issue: none`, and SHALL start
no child.

#### Scenario: A change declaring x-issue none refuses its item

- **WHEN** a tier-B item names a change whose `.openspec.yaml` declares `x-issue: none` and the artifact check accepts it
- **THEN** the pre-screen exits with an empty queue, records the item `change-not-ready`, quotes a `LOOP-CHANGE-READY: refused change-unreadable=` line containing `x-issue: none`, and names the change directory as its evidence
- **Case**: `changes#aChangeWithNoIssueIsAccepted`
