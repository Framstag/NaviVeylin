## ADDED Requirements

### Requirement: The queue's order leads with the priority band

The pre-screen's rank SHALL order workable items by the band the profile declares, SHALL use the category ladder and the
class order as the keys inside a band, and SHALL place an item carrying no band after the scored items at its ladder
position while recording that it carries none. The `agent/next-up` pin SHALL continue to lift an item above every band.

#### Scenario: A lower band is worked before a higher one

- **WHEN** two workable items carry bands `p1` and `p3` and the ladder would put the `p3` one first
- **THEN** the `p1` item ranks first
- **AND** its rank names the band it led with
- **Case**: `prescreen#aLowerBandIsWorkedBeforeAHigherOne`

#### Scenario: The ladder breaks a tie inside a band

- **WHEN** two workable items carry the same band and different categories
- **THEN** the ladder's leading category ranks first
- **AND** the class order breaks a tie inside one category
- **Case**: `prescreen#theLadderBreaksATieInsideABand`

#### Scenario: An unscored item waits behind the scored ones

- **WHEN** a workable item carries no band
- **THEN** it ranks after the scored items at its ladder position
- **AND** its record carries that it carries none
- **Case**: `prescreen#anUnscoredItemWaitsBehindTheScoredOnes`

#### Scenario: The pin still outranks the band

- **WHEN** an item carries `agent/next-up` and another carries a lower band
- **THEN** the pinned item ranks first
- **AND** no band moves it
- **Case**: `prescreen#thePinOutranksTheBand`
