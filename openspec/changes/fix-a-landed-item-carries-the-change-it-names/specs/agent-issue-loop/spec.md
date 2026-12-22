# agent-issue-loop — deltas

## ADDED Requirements

### Requirement: An item is not landed on a branch that carries no copy of its change

`end-item` SHALL accept the change an item names as a live directory under the change family or as an archived copy
of it, and SHALL refuse a branch that carries neither with `LOOP-CHANGE-MISSING` naming the family and the change.
The refusal SHALL leave the branch at the head the item started at so the run records the item `blocked` with that
refusal as its reason and opens no change request.

#### Scenario: A branch that carries no copy of the change is not landed

- **WHEN** the run commits an item whose branch carries neither the live directory of the change the item names nor
  an archived copy of it
- **THEN** `end-item` refuses with `LOOP-CHANGE-MISSING` naming the change, the branch stands at the head the item
  started at, and the run records the item `blocked` with that refusal and opens no change request
- **Case**: `run#anItemWhoseChangeTheBranchLacksIsNotLanded`

#### Scenario: An archived twin of the change on the branch answers for it

- **WHEN** a branch carries the archived copy of the change the item names instead of its live directory
- **THEN** `end-item` accepts the branch and commits its work
- **Case**: `run#anItemWhoseChangeTheBranchLacksIsNotLanded`
