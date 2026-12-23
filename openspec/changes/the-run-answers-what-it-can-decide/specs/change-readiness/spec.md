## ADDED Requirements

### Requirement: A question the sheet's own arithmetic settles MUST be answered by the run

Before the decision cap is read, the run MUST hand each candidate decision's last comment to the sheet checker, and MUST
answer through `tools/issues/answer.sh --recommended` where the score block names a winner inside the profile's
`decisionScores.autoAnswer` bracket, carrying the checker's `row:` lines in the record. The cap MUST count what is left
after the pass.

#### Scenario: theChangeLands

- **WHEN** an open decision carries a score block whose winner clears `decisionScores.autoAnswer`
- **THEN** the run answers it with the recommended transition before the cap is counted
- **AND** a sheet with no block, no recommendation, or a winner the profile does not enable stays its owner's question
- **Case**: `readiness#theChangeLands`
