# Spec Delta

## MODIFIED Requirements

### Requirement: The all-favorites mode lists groups first

The car's all-favorites mode SHALL present one row per group, in the stored group order, and selecting a group row SHALL show that group's favorites in the stored favorite order. While at least one favorite is starred, the starred level's entry SHALL lead the sequence, partitionable with the groups. Groups holding no favorites SHALL NOT be listed on the car.

#### Scenario: Group rows follow the stored group order

- **WHEN** the all-favorites mode opens
- **THEN** each group SHALL be one row, in the stored group order, showing the group name and its favorite count
- **AND** a group reorder received while the list is open SHALL reorder the rows in place

#### Scenario: A group row opens that group's favorites

- **WHEN** the driver selects a group row
- **THEN** that group's favorites SHALL be listed in the stored favorite order
- **AND** selecting a favorite SHALL keep starting the destination-picker flow
- **AND** back navigation SHALL return to the group level

#### Scenario: A group holding no favorites is not listed

- **WHEN** a group holds no favorites
- **THEN** the car's group level SHALL NOT list it
- **AND** the phone's group grid SHALL keep listing it

#### Scenario: Groups stay read-only

- **WHEN** the group level is displayed
- **THEN** it SHALL offer no drag, move, rename or color action for a group

#### Scenario: The starred entry leads the group level

- **WHEN** at least one favorite is starred
- **THEN** the group level SHALL carry one leading row titled with the starred level's wording, showing its count under the group row's wording
- **AND** selecting it SHALL open the starred level
- **AND** the row SHALL be the first of the level's ordered sequence, so the host's capacity partitions it with the groups rather than losing it past the first page
- **AND** no car menu row SHALL carry it, so the menu spends a row on no second entry point

#### Scenario: No starred entry while nothing is starred

- **WHEN** no favorite is starred
- **THEN** the group level SHALL carry no starred row