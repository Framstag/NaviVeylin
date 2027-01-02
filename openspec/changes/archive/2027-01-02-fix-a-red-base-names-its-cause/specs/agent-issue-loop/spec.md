## ADDED Requirements

### Requirement: A red base names the cause it read

When the base's own CI answers a red conclusion, the run SHALL record the cause beside the reading. When the profile
names a cause command (`LOOP_BASE_CI_CAUSE_CMD`), the run SHALL read that command's first line and carry it in the
`base-ci-red` event and in the stop reason, so a red reading whose cause is one failing test is distinguishable in the
run's own output from one whose cause is a build failure. When no cause command is named, the refusal SHALL be
unchanged.

#### Scenario: A red base names the cause it read

- **WHEN** the base's CI command answers `failure` and the profile names a cause command answering
  `Build Debug APK / Run unit tests`
- **THEN** the run stops at exit 3, its refusal names the reading `failure` beside the cause it read, and the
  `base-ci-red` event carries both; with no cause command named the refusal names the reading alone
- **Case**: `run#aRedBaseNamesTheCauseItRead`
