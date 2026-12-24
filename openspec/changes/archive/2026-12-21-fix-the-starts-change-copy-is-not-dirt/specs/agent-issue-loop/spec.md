## ADDED Requirements

### Requirement: The change copy a start places is not dirt

When a start names a change with `--change`, the dirty-tree guard in `start-item` SHALL read the worktree without the
paths under `$LOOP_CHANGE_SOURCE_DIR/<change>` — the copy `copy_named_change` places there — and SHALL refuse on every
other uncommitted path, naming only those paths. A retry of the same item SHALL therefore start on the tree its own
first start made rather than refusing it as dirt.

#### Scenario: The item's own change copy is not dirt

- **WHEN** an item's first start copied its named change into the worktree and the same item is started again with the
  same change
- **THEN** the second start succeeds on the tree the first made, and a path written beside the copy still refuses the
  start with exit 5, naming that path and none under the copied change
- **Case**: `run#theItemsOwnChangeCopyIsNotDirt`
