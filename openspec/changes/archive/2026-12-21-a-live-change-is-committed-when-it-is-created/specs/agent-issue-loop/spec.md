## ADDED Requirements

### Requirement: A live change is committed with the item that planned it

The run SHALL commit an item's change directory on the item's branch, in the same commit that first carries the item's
work. `.gitignore` SHALL NOT ignore `openspec/changes/*/`; the archive stays tracked. The change's `.openspec.yaml`
SHALL carry `x-issue: <N>` with the item's number at creation. After that first commit carries the change, the run
SHALL remove the item's source copy in the project tree and SHALL name the deletion in the run's record.

#### Scenario: The first commit carries the change

- **WHEN** a run starts an item whose change exists only in the project tree
- **THEN** the item's branch carries that change directory after its first commit
- **AND** the change's `.openspec.yaml` names the item's number
- **AND** the source copy in the project tree is removed after that commit, and the deletion is named in the run's
  record
- **Case**: `run#aCreatedChangeIsCommittedWithTheItem`
