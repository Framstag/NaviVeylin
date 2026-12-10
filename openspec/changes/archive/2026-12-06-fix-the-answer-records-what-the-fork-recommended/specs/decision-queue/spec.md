## ADDED Requirements

### Requirement: The answer records what the fork's own recommendation would have answered

An answer SHALL carry, in the comment that records it, what the fork's own recommendation would have answered beside
the outcome the person performed, and SHALL carry both halves even when no recommendation was recorded (`fired: no`,
`would-have-answered: none`). The recommendation SHALL be read from the escalation comment that poses the fork, on a
`<!-- recommend: <outcome> -->` line naming one of the four outcomes an answer performs, or stated by
`--recommended <outcome>`, which SHALL win over the marker because the sheet in the answerer's hand is the later
reading of the same recommendation. A value outside the four outcomes SHALL be a usage error that writes nothing.
Nothing SHALL read the lines back: no label, status, queue listing or work package SHALL change because of a shadow
line, and an answer written in the tracker's own UI carries none and falls out of the sample.

#### Scenario: A fork that recorded its recommendation is answered

- **WHEN** the escalation comment carries `<!-- recommend: device -->` and the person answers `--park`
- **THEN** the answer comment carries `Shadow-would-have-fired: yes`, `Shadow-would-have-answered: device` and
  `Shadow-answered: park`, and no state changes because of those lines
- **Case**: `answer#theForkRecommendationIsReadFromItsEscalation`

#### Scenario: A stated recommendation outranks the marker

- **WHEN** the escalation carries a marker and the answer also states `--recommended <another outcome>`
- **THEN** the comment names the stated outcome, and the person's own outcome stands beside it
- **Case**: `answer#theStatedRecommendationWinsOverTheMarker`

#### Scenario: An answer with no recommendation still records the sample

- **WHEN** the person answers a fork whose escalation carries no marker and states none
- **THEN** the comment carries `Shadow-would-have-fired: no`, `Shadow-would-have-answered: none` and
  `Shadow-answered: <the outcome performed>`
- **Case**: `answer#aShadowWithNoStatedOutcomeRecordsNoFiring`

#### Scenario: A recommendation outside the four outcomes is refused

- **WHEN** `--recommended` names anything but continue, device, park or retire
- **THEN** the verb stops as a usage error, names the four outcomes it takes, and writes nothing
- **Case**: `answer#aShadowOutcomeOutsideTheFourIsRefused`
