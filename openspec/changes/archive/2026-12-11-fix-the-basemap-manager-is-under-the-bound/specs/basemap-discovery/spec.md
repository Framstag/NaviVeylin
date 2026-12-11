## ADDED Requirements

### Requirement: The manager's file is within the source-size bound

The basemap manager's file SHALL hold at most the number of lines the `source-size` row's bound allows — the bound
declared for that row in `tools/sensors/sensors.json`, whose unit is lines per tracked file.

#### Scenario: The manager's file is measured against the row's bound

- **WHEN** the `source-size` row's `threshold` is read from `tools/sensors/sensors.json` and
  `BasemapManager.java` is counted in lines
- **THEN** that count is at most that threshold
- **Case**: `BasemapManagerSourceSizeTest.basemapManagerFileIsWithinTheSourceSizeRowsBound`
