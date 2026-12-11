# Spec Delta — map-canvas-screen

## ADDED Requirements

### Requirement: The map canvas content file holds one concern per file

The map canvas screen's content composable SHALL be declared in a file that stays within the `source-size` row's
bound, and the display-animation and pan state holders it builds SHALL be declared in a file of their own, so a new
display action does not lengthen the composable's file. The bound SHALL be read from `tools/sensors/sensors.json`.

#### Scenario: The content file stays within the source bound

- **WHEN** the case reads `MapCanvasScreenContent.kt` and the `source-size` row's threshold from
  `tools/sensors/sensors.json`
- **THEN** the file's line count is at or below that threshold, and a count past it fails naming the file, its line
  count and the bound
- **Case**: `MapCanvasContentSizeTest#theContentFileStaysUnderTheSourceBound`

#### Scenario: The display holders live in their own file

- **WHEN** the case reads `MapCanvasScreenContent.kt` and `MapCanvasDisplayActions.kt`
- **THEN** the content file declares neither `MapDisplayStates` nor `MapDisplayActions`, and the display file declares
  both
- **Case**: `MapCanvasContentSizeTest#theDisplayActionsLiveInTheirOwnFile`
