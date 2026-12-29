# Spec Delta — map-updates

## ADDED Requirements

### Requirement: The basemap overlay is not listed as an installed map

The map manager SHALL exclude the basemap directory from its regional installed-map list, its
stylesheet-shortfall report and its regional available entries. The basemap SHALL remain managed only by
the basemap section. A regional download or delete request naming the basemap SHALL do nothing.

#### Scenario: The basemap directory is not an installed regional map

- **WHEN** the native installed list contains the basemap directory beside a regional database
- **THEN** the map manager lists the regional database as installed and does not list the basemap
- **AND** the basemap carries no regional stylesheet shortfall and no synthetic regional row
- **AND** the regional database keeps its installed row and its own shortfall
- **Case**: `MapManagerBasemapExclusionTest#theBasemapDirectoryIsNotListedAsAnInstalledMap`

#### Scenario: A regional delete does not remove the basemap

- **WHEN** the map manager's regional delete is called for the basemap
- **THEN** the basemap directory stays in place
- **AND** no native delete is requested for it
- **Case**: `MapManagerBasemapExclusionTest#theRegionalDeleteActionDoesNotDeleteTheBasemap`

#### Scenario: A regional download does not download the basemap

- **WHEN** the map manager's regional download is called for the basemap
- **THEN** no download is started for it
- **AND** no regional download state is published
- **Case**: `MapManagerBasemapExclusionTest#theRegionalDownloadActionDoesNotDownloadTheBasemap`
