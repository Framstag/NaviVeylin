# Delta — agent-issue-loop

## ADDED Requirements

### Requirement: A reshape request is named beside the decisions

The run's report SHALL name the items a hold asks a person to reshape on a line of its own, printed beside the line
that names the decisions (#1067): `reshape requests:` followed by `#<n>`, or `none` when it holds none. That line SHALL
state a request and not a question — it SHALL write no label, SHALL add no item to the decisions line, and SHALL leave
every verdict, count and cap figure as it stood.

#### Scenario: A reshape request is listed with the hold a later pre-screen recorded

- **WHEN** the run's state records an item whose skip verdict is one of the profile's shaping verdicts and which
  carries no decision label, or an exclusion whose verdict is the profile's held verdict and whose evidence names the
  profile's shaping agent
- **THEN** the report prints those items on a `reshape requests:` line beside the decisions line, and the decisions line
  keeps naming only the items that carry a decision label
- **Case**: `report#aReshapeHoldIsNamedBesideTheDecisions`

#### Scenario: The pre-screen records the label that makes a hold a request

- **WHEN** the pre-screen meets an eligible item on hold and the tracker carries the profile's shaping label beside it
- **THEN** the excluded item's evidence names that label, and a hold carrying no such label — a person's own park —
  keeps the evidence it had, so the report can tell the two apart without reading the tracker
- **Case**: `prescreen#aHoldForReshapingNamesItsShapingLabel`
