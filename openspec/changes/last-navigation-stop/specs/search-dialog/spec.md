# Spec Delta — search-dialog

## MODIFIED Requirements

### Requirement: Places mode suggestions

When the search field is empty in Places mode, the dialog SHALL show suggestion sources above the results
area: recent searches as chips (youngest first), a last-navigation-stop row when a live record exists,
favorite locations as rows, and a "Current Location" row when GPS is available. Typing SHALL hide them and
show location search results, with matching favorite hits above native results (see favorite-search);
clearing SHALL restore them immediately.

#### Scenario: Empty query shows suggestions

- **WHEN** the search dialog opens in Places mode with an empty query
- **THEN** recent-search chips SHALL be visible
- **AND** favorite rows SHALL be visible
- **AND** a "Current Location" row SHALL be visible when GPS is available
- **AND** the last-navigation-stop row SHALL be visible when a live record exists
- **Case**: `app: SearchPanelComposeTest.emptyQueryShowsAllSuggestionSources`

#### Scenario: Typing hides suggestions

- **WHEN** the user types a query in Places mode
- **THEN** the suggestions SHALL be hidden
- **AND** location search results SHALL be listed
- **AND** favorite hits matching the query SHALL be listed above the native results
- **Case**: `app: SearchPanelComposeTest.historyEntryHiddenWhileTyping`

#### Scenario: Clearing restores suggestions

- **WHEN** the user clears the query in Places mode
- **THEN** the suggestions SHALL reappear immediately
- **Case**: `app: SearchPanelComposeTest.historyEntryRestoredOnClear`

#### Scenario: Current location hidden without GPS

- **WHEN** GPS location is not available
- **THEN** the "Current Location" row SHALL be hidden
- **AND** the recent-search chips and favorite rows SHALL remain visible
- **Case**: `app: SearchPanelComposeTest.currentLocationRowHiddenWithoutGps`
