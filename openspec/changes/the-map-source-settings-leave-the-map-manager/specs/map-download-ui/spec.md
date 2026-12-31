# Spec Delta

## MODIFIED Requirements

### Requirement: Provider selection and refresh

The system SHALL show the active map source as read-only text on the Map Manager's provider row, with a
[Change] action that opens the map source editor and a [Refresh] action that fetches the available maps list
from the active source. Selecting a source, entering and testing its repository URL and confirming a source
switch SHALL happen in that editor.

#### Scenario: Select provider and refresh

- **WHEN** the user taps [Refresh] on the map manager
- **THEN** the system fetches the available maps list from the active provider
- **AND** updates the tree view
- **AND** the provider row names the active source
- **Case**: `MapManagerSourceRowTest#refreshFetchesFromTheActiveSource`

#### Scenario: Repository source exposes its base URL

- **WHEN** the user selects the repository source in the map source editor
- **THEN** the source editor shows the base URL in an editable field
- **AND** shows the test action next to it
- **AND** [Refresh] on the map manager fetches the region index from that URL
- **Case**: `MapSourceEditorTest#theRepositorySourceShowsItsUrlField`

#### Scenario: Test action reports its outcome in the row

- **WHEN** the user runs the test action for a base URL in the map source editor
- **THEN** the editor shows the outcome — success with the region and leaf counts, or the failure reason
- **AND** the outcome stays visible until the next test or source change
- **Case**: `MapSourceEditorTest#theTestActionReportsItsOutcome`

#### Scenario: Switching source asks before deleting

- **WHEN** the user picks a different source in the map source editor while maps or a basemap of the active source exist
- **THEN** a confirmation dialog naming the number of maps and their total size appears before anything is deleted
- **AND** the source changes only after the user confirms
- **Case**: `MapSourceEditorTest#switchingSourceAsksBeforeDeleting`

#### Scenario: URL field remembers the last value per source

- **WHEN** the user switches away from the repository source and back
- **THEN** the base URL field in the source editor shows the last URL entered for that source
- **AND** no request is issued by the act of switching back
- **Case**: `MapSourceEditorTest#theUrlFieldRemembersTheLastValue`

#### Scenario: The source row opens the source editor

- **WHEN** the user taps [Change] on the map manager's provider row
- **THEN** the map source editor opens
- **AND** the map manager is left unchanged until the user confirms a source switch
- **Case**: `MapManagerSourceRowTest#theChangeLinkOpensTheSourceEditor`
