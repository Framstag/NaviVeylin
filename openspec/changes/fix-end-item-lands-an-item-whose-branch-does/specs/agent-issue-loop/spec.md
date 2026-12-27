# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: An item whose branch lacks its change is not landed

When `end-item` commits an item's work, it SHALL refuse a branch that carries neither the live change
`<family>/<change>` the item names nor its archived twin `<family>/archive/*-<change>/` (`<family>` is the profile's
`LOOP_CHANGE_SOURCE_DIR`), exiting non-zero with `LOOP-CHANGE-MISSING`, and the run SHALL record the item blocked
without opening a request or closing it.

#### Scenario: An item whose change the branch lacks is not landed

- **WHEN** an item's work is finished and its branch carries neither the named change directory nor an archived copy
  of it
- **THEN** `end-item` exits non-zero with `LOOP-CHANGE-MISSING` naming `<family>/<change>`, the run records the item
  blocked, and no request is opened and the item is not closed
- **Case**: `run#anItemWhoseChangeTheBranchLacksIsNotLanded`
