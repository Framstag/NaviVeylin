## ADDED Requirements

### Requirement: A rebase marks the branch's gate evidence stale

The run SHALL record that the gate's evidence for a rebased branch no longer describes the tree the base receives,
and SHALL NOT land it on that evidence; CI on the new head is the validation the repair owes.

#### Scenario: The record says which evidence the repair invalidated

- **WHEN** the boundary rebases a branch whose gate record exists
- **THEN** the record carries the gate evidence as stale beside the rebase
- **AND** the landing does not read the old verdict
- **Case**: `run#aRebaseMarksTheGateEvidenceStale`
