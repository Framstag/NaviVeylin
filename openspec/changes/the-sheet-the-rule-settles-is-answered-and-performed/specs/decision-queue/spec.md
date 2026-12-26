## ADDED Requirements

### Requirement: A settled sheet is answered once, and the answer is performed

Where the rule fires for an enabled outcome, the run SHALL perform the transition that outcome names — `park`, or
`retire` carrying the arithmetic's rows as the closure's evidence — rather than recording the recommendation alone,
and a `park` SHALL leave the item open with its decision label, so a person still sees it. The escalation the rule
reads SHALL be written by the child that raises it, carrying the block the arithmetic is read from.

#### Scenario: The fired outcome is performed, not only recorded

- **WHEN** the sheet's arithmetic fires for `park` and the run answers it
- **THEN** the answer comment carries the outcome marker `answer.sh` writes for a park, and no write removes the
  item's decision label
- **Case**: `run#aSheetTheArithmeticSettlesIsAnswered`

#### Scenario: A settled escalation is not answered a second time

- **WHEN** the run is started again over the same item, whose last comment is the answer the rule just wrote
- **THEN** no further answer is written and the item is not closed
- **Case**: `run#aSheetTheArithmeticSettlesIsAnswered`

#### Scenario: The escalation the rule reads is written by the child that raises it

- **WHEN** a child raises a `LOOP-DECISION` whose `LOOP-RECOMMENDS` names `park` or `retire`
- **THEN** the sheet it writes carries the `<!-- decision-scores -->` block with the table the checker reads, so
  the rule has an input rather than a gap
- **Case**: `run#aSheetTheArithmeticSettlesIsAnswered`
