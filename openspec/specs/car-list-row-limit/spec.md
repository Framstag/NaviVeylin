# car-list-row-limit Specification

## Purpose
Keeps every row of a car list reachable: a car screen never presents more rows than the connected host will display, and the items beyond that capacity stay reachable through a further page. Car hosts impose this ceiling (a phone screen has no equivalent limit), so the capability is car-only by platform constraint.

## Requirements

### Requirement: A car list never presents more rows than the host displays

A car list screen SHALL present at most as many rows as the connected host displays for that content type, and SHALL take that capacity from the host rather than from a fixed constant. A host that cannot be asked SHALL fall back to the Car App Library's own default capacity instead of an unbounded list.

#### Scenario: The list fits the host's capacity

- **WHEN** a car list holds more items than the host's reported capacity
- **THEN** the template SHALL carry at most that many rows
- **AND** no item SHALL be dropped without the next page offering it
- **Case**: `auto: FavoritesScreenTest.thePageRowOpensTheNextSlice`

#### Scenario: The capacity follows the host

- **WHEN** the host reports a capacity larger than the library's default
- **THEN** the screen SHALL present up to the host's capacity
- **Case**: `auto: FavoritesScreenTest.aLargerHostCapacityShowsMoreRows`

#### Scenario: A host that cannot be asked uses the library's default

- **WHEN** the connected host does not support the capacity query
- **THEN** the screen SHALL use the Car App Library's default capacity for a list rather than presenting an unbounded list
- **Case**: `auto: FavoritesScreenTest.anUnanswerableHostFallsBackToTheLibraryDefault`

#### Scenario: Capacity is re-read per screen

- **WHEN** two car list screens are shown in the same session
- **THEN** each SHALL use the capacity the host reports for its own content type and moment, rather than a value cached from the first
- **Case**: `auto: FavoritesScreenTest.eachScreenReadsTheCapacityForItself`

#### Scenario: The address book list fits the host's capacity

- **WHEN** the address book holds more contacts with a postal address than the host's reported capacity
- **THEN** its template SHALL carry at most that many contact rows
- **AND** the remaining contacts SHALL be reachable through its page row
- **Case**: `auto: AddressBookScreenTest.theAddressBookListFitsTheHostsCapacity`

#### Scenario: The search history list fits the host's capacity

- **WHEN** the car search history holds more stored searches than the host's reported capacity
- **THEN** its template SHALL carry at most that many entry rows, and both the row slice and the count in its page row SHALL follow the capacity the host reports rather than the Car App Library's default
- **AND** the remaining searches SHALL be reachable through its page row
- **Case**: `auto: SearchHistoryScreenTest.theSearchHistoryListFitsTheHostsCapacity`

#### Scenario: The diagnostics list fits the host's capacity

- **WHEN** the car diagnostics screen's recent-entries window holds more entries than the host's reported capacity
- **THEN** its template SHALL present at most that many window entries — the capacity is the host's answer, not the screen's own window bound and not the Car App Library's default — with the disclosure row opening the list and the entries the page does not show counted in its page row
- **AND** it SHALL be a car list rather than a pane, because a pane's rows are not actionable and cannot offer the rest of the window
- **Case**: `auto: DiagnosticsScreenTest.theDiagnosticsListFitsTheHostsCapacity`

#### Scenario: The POI results list fits the host's capacity

- **WHEN** a car POI search returns more rows than the host's reported capacity
- **THEN** the POI results list SHALL carry at most that many result rows, and both the row slice and the count in its page row SHALL follow the capacity the host reports rather than the Car App Library's default
- **Case**: `auto: PoiResultsScreenTest.thePoiResultsListFitsTheHostsCapacity`

#### Scenario: The map menu fits the host's capacity

- **WHEN** the car map menu holds more entries than the host's reported capacity
- **THEN** its content list SHALL carry at most that many rows — the page row counted inside the capacity, because a row past the limit is the row the host drops — and both the slice and the count in its page row SHALL follow the host's answer rather than the Car App Library's default
- **AND** the entries the page does not show SHALL be reachable through its page row
- **Case**: `auto: MapScreenTest.theMapScreenAsksItsHostForTheMenuCapacity`

### Requirement: Items beyond the capacity stay reachable

A car list whose items exceed the host's capacity SHALL offer the remaining items through a clickable final row that opens the next page in the same order, so every item can be reached while driving, and the way back to the previous page SHALL exist.

#### Scenario: The final row opens the next page

- **WHEN** the list's items exceed the capacity
- **THEN** its final row SHALL open the next page
- **AND** that page SHALL begin with the first item the previous page did not show
- **Case**: `auto: FavoritesScreenTest.thePageRowOpensTheNextSlice`

#### Scenario: Every item is reachable exactly once

- **WHEN** the driver follows the page rows to the end of the list
- **THEN** every item SHALL have been presented, each on exactly one page
- **Case**: `auto: FavoritesScreenMapperTest.thePagesPartitionTheSequence`

#### Scenario: The last page offers no further row

- **WHEN** the shown page holds the list's last items
- **THEN** no page row SHALL be presented
- **Case**: `auto: FavoritesScreenMapperTest.theLastPageCarriesNoPageRow`

#### Scenario: Back navigation returns to the previous page

- **WHEN** the driver is on a page opened by a page row
- **THEN** the host's back navigation SHALL return to the page that opened it
- **Case**: `auto: MenuPageScreenTest.thePageReturnsToTheMenuOnBack`

#### Scenario: The address-book page continues the list the driver was shown

- **WHEN** the driver taps the address book's page row while a search text filters the contacts
- **THEN** the page SHALL continue that same filtered list — it SHALL begin with the first matching contact the previous page did not show and SHALL NOT present a contact the search text excluded
- **Case**: `auto: AddressBookScreenTest.thePageRowCarriesTheSearchTextToTheNextPage`

#### Scenario: The search-history page continues the stored history

- **WHEN** the driver taps the car search history's page row
- **THEN** the page it opens SHALL carry the next stored searches in the same order, beginning with the first entry the previous page did not show and reaching the oldest one
- **Case**: `auto: SearchHistoryScreenTest.thePageRowOpensTheNextSliceOfTheHistory`

#### Scenario: The diagnostics page continues the recent-entries window

- **WHEN** the driver taps the car diagnostics screen's page row
- **THEN** the page it opens SHALL present the next capacity-many entries of the same newest-first window, and its own page row SHALL count what remains after them rather than dropping it
- **Case**: `auto: DiagnosticsScreenTest.thePageRowOpensTheNextSliceOfTheWindow`

#### Scenario: The POI results page continues the searched rows

- **WHEN** the driver taps the car POI results list's page row
- **THEN** the page it opens SHALL carry the next fetched result rows in the same order, beginning with the first row the previous page did not show
- **AND** it SHALL present rows the search already fetched, without a second native walk
- **Case**: `auto: PoiResultsScreenTest.thePageRowCarriesTheAlreadyFetchedRows`

#### Scenario: The map menu's page continues its entries

- **WHEN** the driver taps the car map menu's page row
- **THEN** the page it opens SHALL carry the next entries of the same sequence in the same order, beginning with the first entry the menu did not show, and SHALL slice at the capacity it reads for itself
- **Case**: `auto: MenuPageScreenTest.thePageRowCarriesTheMenusNextEntries`

#### Scenario: The map menu's pages keep a cited entry

- **WHEN** the map has degraded and the menu carries its notice
- **THEN** the notice SHALL count as an entry of the sequence on every page, so no entry is skipped or repeated and the sequence's tail is still reached
- **Case**: `auto: MenuPageScreenTest.theDegradedPageKeepsTheSameSequence`
