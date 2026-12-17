## ADDED Requirements

### Requirement: An instruction names what the manoeuvre passes

A route instruction SHALL carry the object the manoeuvre passes, resolved from the route's own geometry, and every
surface SHALL render that field. A manoeuvre that passes nothing SHALL carry no clause rather than an empty one.

#### Scenario: A turn that passes a named place

- **WHEN** a manoeuvre's geometry passes an object with a name
- **THEN** the instruction carries that name
- **AND** the phone's line and the car's hint render it
- **Case**: `app: GuidancePlaceHintTest#aTurnNamesThePlaceItPasses`

#### Scenario: A turn that passes nothing

- **WHEN** the manoeuvre passes no named object
- **THEN** the instruction carries no clause for it
- **AND** the surfaces render the manoeuvre alone
- **Case**: `app: GuidancePlaceHintTest#aTurnPassingNothingCarriesNoClause`
