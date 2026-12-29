# Spec Delta — map-source-selection

## ADDED Requirements

### Requirement: A source switch replaces the previous source's listing and update state

A map-source switch SHALL discard the previous source's listing, repository metadata and update state and
SHALL cover the newly active source: after the switch the screen SHALL list only entries belonging to the
new source and its installed maps, and the previous source's update report and failed attempt SHALL no
longer be shown. A switch to a repository source SHALL run a fresh update check against that source without
probing the previous source.

#### Scenario: A switch to a repository replaces the provider listing

- **WHEN** the built-in provider's listing is shown and the user switches to a repository source
- **THEN** no entry of the previous source remains in the available entries
- **AND** the new repository's leaves are listed
- **Case**: `MapManagerSourceSwitchResetTest#switchToRepositoryClearsProviderListing`

#### Scenario: A switch clears the previous source's update state and checks the new source

- **WHEN** the previous repository source left an update report and a failed attempt and the user switches
  to another repository source
- **THEN** the previous source's failed attempt and report are cleared
- **AND** a fresh update check runs against the new source
- **AND** the previous source is not probed again
- **Case**: `MapManagerSourceSwitchResetTest#switchToRepositoryResetsUpdateStateAndChecksNewSource`
