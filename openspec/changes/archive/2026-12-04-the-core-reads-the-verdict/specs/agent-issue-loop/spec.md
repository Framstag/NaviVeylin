## ADDED Requirements

### Requirement: A child's report shape is one answer

The shape of a child's report SHALL be answered by the protocol's core as one JSON document carrying `bytes`,
`complete`, `verdict`, `gate`, `changeAnswered` and `lastLine`, from the file alone and the phase the caller names. A
report that carries no closing line SHALL answer `complete:false`, and a 0-byte report SHALL answer `complete:false`
with `lastLine` empty. The shell readers that ask this SHALL read that answer and SHALL NOT derive the shape again.

#### Scenario: A 0-byte report is not an answer

- **WHEN** a phase's report is 0 B and its child exited 0
- **THEN** the core answers `complete:false`, and every reader of that report reads the same answer
- **Case**: `core#theReportShapeIsOneAnswer`

#### Scenario: A verdict line is read where it stands

- **WHEN** a report carries `VERDICT: PASS` inside a fence a child wrote around it
- **THEN** the core answers `verdict:"PASS"`, because the fence is not a fact about the answer (#793)
- **Case**: `core#theReportShapeIsOneAnswer`
