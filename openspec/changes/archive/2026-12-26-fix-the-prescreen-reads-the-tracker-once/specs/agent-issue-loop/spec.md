## ADDED Requirements

### Requirement: The pre-screen reads the tracker once per run

The pre-screen SHALL build one snapshot of the tracker's issues with a single `gh issue list` carrying the fields
its candidate decisions read, and SHALL answer a candidate read from it: a round asks the tracker once, not once per
candidate. A comment read, an item the snapshot lacks and a snapshot that cannot be built SHALL each go to the
tracker, and a snapshot that cannot be built SHALL be no error — the screen then reads every candidate on its own.

#### Scenario: One read answers the whole candidate set

- **WHEN** a pre-screen reads a tracker holding more than one candidate
- **THEN** one `gh issue list` covers the backlog, the per-candidate `gh issue view` calls fall below the number the
  per-item path makes, and no candidate's decision is read on its own
- **Case**: `prescreen#theSnapshotAnswersWhatTheTrackerWould`

#### Scenario: The snapshot moves the call and not the answer

- **WHEN** one tracker is screened with the snapshot and again with its read refused
- **THEN** the two queues are byte-identical — the same items, verdicts, reasons, ranks and fields — and the refused
  snapshot is not an error
- **Case**: `prescreen#theSnapshotAnswersWhatTheTrackerWould`
