# Spec Delta — map-updates

## ADDED Requirements

### Requirement: The updates section stays compact on a phone

The updates section header SHALL place its title and update count above its action controls, SHALL
keep each action control on one line, and SHALL keep the actions inside the section, so that one
listed update leaves no large blank band before the basemap section.

#### Scenario: A single update keeps the header actions on one line

- **WHEN** the updates section lists one updatable item on a 411 dp phone
- **THEN** the title and count sit above `Update all` and `Check for updates`
- **AND** the check control is no taller than `Update all` and stays inside the section
- **Case**: `MapUpdatesSectionTest#aSingleUpdateHeaderKeepsItsActionsOnOneLine`

#### Scenario: One update leaves no blank band before the basemap section

- **WHEN** the map manager screen shows one updatable item on a phone
- **THEN** the gap between the update row and the `World Basemap` title is at most 16 dp
- **Case**: `MapManagerScreenOrderingTest#aSingleUpdateLeavesNoBlankBandBeforeTheBasemapSection`
