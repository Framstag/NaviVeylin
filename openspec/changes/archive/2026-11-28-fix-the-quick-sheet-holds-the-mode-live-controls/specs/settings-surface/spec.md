# settings-surface delta — the quick sheet's cases

## MODIFIED Requirements

### Requirement: The quick sheet holds only the current mode's live controls

The quick sheet SHALL contain auto-zoom and orientation in FREE_DRIVE and NAVIGATION, orientation only in BROWSE, and, in every map state, a last row that opens the settings surface. It SHALL contain no other setting control.

#### Scenario: Driving modes show the live controls

- **WHEN** the map state is FREE_DRIVE or NAVIGATION and the quick sheet is open
- **THEN** the sheet shows the auto-zoom switch and the orientation choice
- **AND** its last row opens the settings surface
- **Case**: `LocationOptionsSheetTest#theSheetHoldsOnlyAutoZoomOrientationAndTheEntryRow`

#### Scenario: Browse shows orientation only

- **WHEN** the map state is BROWSE and the quick sheet is open
- **THEN** the sheet shows the orientation choice and the entry row to the settings surface
- **AND** it shows no auto-zoom switch
- **Case**: `LocationOptionsSheetTest#browseShowsOrientationOnly`

#### Scenario: No other setting leaks into the sheet

- **WHEN** the quick sheet is enumerated for controls
- **THEN** every control it holds is either auto-zoom, orientation or the entry row
- **Case**: `LocationOptionsSheetTest#nothingElseLeaksIntoTheSheet`
