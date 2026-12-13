## ADDED Requirements

### Requirement: A label is a projection of the record, reconciled at start and at every transition

The loop SHALL write an item's state to the run's record before it writes the tracker's label, and SHALL
derive the label from the record rather than read the label as the state. A label that disagrees with the
record SHALL be repaired through the issue tooling's own write path, at run start and on every transition,
and reconciliation SHALL touch only the labels the loop writes as state.

#### Scenario: A label the record does not imply is withdrawn at run start

- **WHEN** a run starts and the record it replaced names an item as in flight while the new run has
  adopted nothing, and the tracker still carries the in-progress label on that item
- **THEN** reconciliation removes the in-progress label through `update.sh`, and the label no longer claims
  a step whose work is not on the branch
- **Case**: `labels#reconcileWithdrawsAStaleInFlightLabel`

#### Scenario: A label the record implies is restored

- **WHEN** the record names an item as in flight and the tracker does not carry the in-progress label
- **THEN** reconciliation adds the label through `update.sh`, so the state the record holds and the state
  the tracker shows agree again
- **Case**: `labels#reconcileRestoresALabelTheRecordRequires`

#### Scenario: Reconciliation touches only the labels the loop writes as state

- **WHEN** an item carries a label outside the set the loop writes as state — a priority, an area, a class,
  the authorisation or the shaping label — and the record implies nothing about it
- **THEN** reconciliation leaves that label in place, and its one write names only the labels the record
  implies and the state labels it withdraws
- **Case**: `labels#reconcileLeavesTheOtherLabelsAlone`
