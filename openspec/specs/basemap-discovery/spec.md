# Basemap Discovery

## Purpose

Detect whether the map provider hosts a world basemap at the well-known basemap path, even though it is not listed in the standard map JSON listing.

## Requirements

### Requirement: Probe basemap availability
The system SHALL probe the active map source's basemap location when the user opens the map manager screen or triggers an explicit refresh, and SHALL report whether a basemap is available. The probe SHALL be specific to the active source: an archive listing for the built-in provider, the basemap availability manifest for a repository source.

#### Scenario: Basemap available on server

- **WHEN** user opens the map manager screen while the built-in provider is active
- **THEN** the system probes `{provider.uri}/basemap/` for basemap archives
- **THEN** if a tar.gz archive exists, the system reports the basemap as available
- **THEN** the system reports the latest archive name, size, and date

#### Scenario: Basemap available on a repository source

- **WHEN** user opens the map manager screen while a repository source is active
- **THEN** the system probes the repository's basemap availability manifest
- **THEN** the system reports the basemap as available when the manifest lists a version this client can read
- **THEN** the system reports that version and the change time the manifest gives for it

#### Scenario: Basemap unavailable on server

- **WHEN** the probe receives HTTP 404, a connection error, or an unparseable listing
- **THEN** the system reports the basemap as unavailable
- **THEN** the system SHALL NOT show an error to the user (basemap is optional)
- **THEN** the system logs the probe URL and failure reason for debugging

#### Scenario: Probe follows the source, not the stale one

- **WHEN** the user switches the active source
- **THEN** the next probe addresses the newly active source
- **AND** a result from the previously active source is not reported as the new source's basemap state

### Requirement: Report basemap version for updates
The system SHALL determine the installed basemap version and the server version so the UI can indicate whether an update is available, for every source whose listing publishes a version comparable with the installed basemap. A repository source publishes one per basemap version in its availability manifest, compared with the installed basemap's version and change time. A source that publishes no comparable version SHALL report that no update state exists instead of an update.

#### Scenario: Update available

- **WHEN** an installed basemap version is older than the server version
- **THEN** the system reports that an update is available

#### Scenario: No basemap installed

- **WHEN** no basemap directory exists locally
- **THEN** the system reports the basemap as available for initial download

#### Scenario: Up to date

- **WHEN** the installed basemap version matches the server version
- **THEN** the system reports that no update is available

#### Scenario: A repository source compares its manifest

- **WHEN** a repository source is active and its availability manifest names the installed basemap's version with a change time newer than the installed basemap's metadata
- **THEN** the system reports that an update is available for the basemap
- **AND** the comparison uses the version the client reads, not a newer version it cannot read

#### Scenario: Source publishes no comparable version

- **WHEN** the active source's listing publishes no version comparable with the installed basemap
- **THEN** the system reports no update state for the basemap
- **AND** issues no request whose only purpose is comparing the installed basemap with that source

### Requirement: The listing's size column is read in linear time

The system SHALL read a basemap archive listing's size column with a forward scan whose work is bounded by the length
of the column, and SHALL NOT read it with an expression that backtracks over a column naming no unit: a size column of
`n` digits SHALL cost one pass over `n` characters, not one backtracking step per digit at every start position inside
the run.

#### Scenario: A table listing's size cell names no unit

- **WHEN** a table listing row's size cell holds 80 000 digits and names no `K`, `M` or `G`
- **THEN** the listing parses in under 2 seconds and that archive's size is reported as `0` bytes
- **Case**: `BasemapManagerTest.testTableListingSizeCellWithoutUnitIsReadLinearly`

#### Scenario: The size a listing states is still read as before

- **WHEN** a table listing states `769K`, ` 39M` or `2.4M` in its size cell
- **THEN** the sizes reported are `787456`, `40894464` and `2516582` bytes respectively
- **Case**: `BasemapManagerTest.testParseDirectoryListingSizes`

### Requirement: The manager's file is within the source-size bound

The basemap manager's file SHALL hold at most the number of lines the `source-size` row's bound allows — the bound
declared for that row in `tools/sensors/sensors.json`, whose unit is lines per tracked file.

#### Scenario: The manager's file is measured against the row's bound

- **WHEN** the `source-size` row's `threshold` is read from `tools/sensors/sensors.json` and
  `BasemapManager.java` is counted in lines
- **THEN** that count is at most that threshold
- **Case**: `BasemapManagerSourceSizeTest.basemapManagerFileIsWithinTheSourceSizeRowsBound`
