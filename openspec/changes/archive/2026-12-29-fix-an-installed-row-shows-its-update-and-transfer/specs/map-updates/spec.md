# Spec Delta — map-updates

## ADDED Requirements

### Requirement: An installed map row reflects its available update and transfer

The map manager screen SHALL join the installed map tree rows with the update list and the update transfers by directory name: an installed row with an available update SHALL show the map's localized display name and an update badge carrying the download size, and an installed row with a running transfer SHALL show its live percent and a cancel action. A running transfer SHALL also name its localized map in Active Downloads and state its percent in the updates row.

#### Scenario: An installed row with an update shows its localized name and badge

- **WHEN** an installed map has an available update
- **THEN** its installed tree row shows the localized display name
- **AND** it shows an update badge carrying the download size
- **Case**: `MapManagerInstalledUpdateRowTest#installedRowShowsLocalizedNameAndUpdateBadge`

#### Scenario: An installed row with a transfer shows progress and cancels

- **WHEN** an update transfer for an installed map is running
- **THEN** the installed tree row shows the live percent
- **AND** it offers a cancel action that cancels that map's update
- **Case**: `MapManagerInstalledUpdateRowTest#installedRowShowsLiveProgressAndCancels`

#### Scenario: An active update download names the localized map

- **WHEN** an update transfer runs
- **THEN** the Active Downloads row names the map by its localized display name
- **AND** it does not label the row with the directory name
- **Case**: `MapManagerInstalledUpdateRowTest#activeDownloadNamesTheLocalizedMapName`

#### Scenario: The updates row states the transfer percent

- **WHEN** an update transfer runs
- **THEN** the updates-section row states its percent
- **Case**: `MapManagerInstalledUpdateRowTest#updatesSectionShowsTransferPercent`
