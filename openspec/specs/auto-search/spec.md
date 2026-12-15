# Auto Search (auto-search)

## Purpose

Lets drivers search for locations on the Android Auto car screen using `SearchTemplate`, backed by the existing `OSMScoutClient.searchLocations()` backend, so they can find destinations without touching the phone.

## Requirements

### Requirement: SearchTemplate displayed on car screen
The system SHALL display a `SearchTemplate` on the Android Auto screen when the user is not actively navigating and selects the search option.

#### Scenario: SearchTemplate shown
- **WHEN** user selects search from the car screen
- **THEN** a `SearchTemplate` is displayed with a text input field

#### Scenario: SearchTemplate hidden on navigation start
- **WHEN** user starts navigation from a search result
- **THEN** the `SearchTemplate` is replaced by the `NavigationTemplate`

### Requirement: Search-as-you-type with debounce

The system SHALL perform location search as the user types, with a debounce of no more than 500ms after the user stops typing. A query shorter than the minimum length (2 characters, spec: `search-request-lifecycle`) SHALL NOT trigger a search. An empty query SHALL NOT trigger a search; it SHALL show the empty-query suggestions (mode rows and recent searches, see `auto-search-suggestions`) instead of search results.

#### Scenario: Search results update on input

- **WHEN** user types a query in the search field
- **THEN** search results update automatically after a brief debounce period
- **Case**: `none` — no case pins this sentence; the nearest behaviour case is `auto: SearchScreenTest.typingReplacesSuggestionsWithResults`, which asserts the rows and not the refresh.

#### Scenario: Empty query shows no results

- **WHEN** the search field is empty
- **THEN** no search runs
- **AND** the empty-query suggestions (mode rows and recent searches) SHALL be shown instead of search results
- **Case**: `auto: SearchScreenTest.emptyQueryShowsModeRowsAndHistory`

#### Scenario: A one-character query runs nothing

- **WHEN** the driver has typed one character in the search field
- **THEN** no search SHALL run
- **AND** no results SHALL be shown
- **Case**: `auto: SearchScreenTest.oneCharacterQueryRunsNothingOnTheCar`

#### Scenario: A template served while the search is in flight carries the typed query

- **WHEN** the driver has typed a query of at least 2 characters and the search for it is in flight
- **THEN** every template the car search screen serves during that search SHALL carry the query the driver typed as the text in its search field
- **AND** the field SHALL NOT be served empty while the typed text is still what the next search is built from
- **Case**: `auto: SearchScreenTest.searchingTemplateCarriesTheQueryTheDriverTyped`

#### Scenario: A template served while the search is in flight carries a row

- **WHEN** the car search screen serves a template during a search that is in flight
- **THEN** the template SHALL carry at least one row — the previous results, the empty-query suggestions, or a row that reports the search is running
- **AND** the search field SHALL NOT be served as the screen's only content
- **Case**: `auto: SearchScreenTest.searchingTemplateCarriesARow`

#### Scenario: Typing continues across a search in flight

- **WHEN** the driver types a second character while the search for the first character is in flight
- **THEN** the search that follows SHALL be issued for the text as typed, both characters together
- **AND** the driver SHALL NOT have to retype the earlier characters
- **Case**: `none` — this is the driver-visible outcome the two template cases serve; it is measured on the car by `tasks.md` 5.1 (the input display survives the refresh), because a unit case cannot see a host's input session.

### Requirement: Search results displayed as list
The system SHALL display search results as a scrollable list in the `SearchTemplate`, showing location name, address/description, the distance from the reference point, and the perfect-match marking for results that are perfect matches. Ordering, marking and the distance reference SHALL be identical to the phone search dialog (spec: search-result-ranking), with one platform constraint: a car `Row` provides a single image slot (already used by the favorite heart) and at most two text lines, so the perfect-match marking is glyph-only on the car and carries no accessible text; the distance is shown as text.

#### Scenario: Results list shown
- **WHEN** search results are available
- **THEN** they are displayed as a scrollable list with location name, description and distance

#### Scenario: Perfect match marked on the car
- **WHEN** a displayed result is a perfect match for the query
- **THEN** its row SHALL carry the perfect-match glyph
- **AND** a row that is also a favorite SHALL show both facts

#### Scenario: Car uses the same reference rule as the phone
- **WHEN** the car surface has a GPS fix
- **THEN** the distances and the ordering SHALL be computed from the fix
- **AND** when no fix has been received, the current car map viewport center SHALL be used as the fallback reference

#### Scenario: No results state
- **WHEN** search returns no results
- **THEN** the screen shows a "No results found" message

### Requirement: Search result limit

The system SHALL obtain more candidates from the search backend than it displays (at least twice the displayed maximum). The car search template SHALL display at most 20 results, as the best-ranked prefix of that candidate set under the tier rule (spec: search-result-ranking). A car POI category result list SHALL take both numbers from the connected host: it SHALL present at most the row capacity the host reports for a list (spec: `car-list-row-limit`), and its POI walk SHALL be asked for at least twice that capacity, so the rows past the page stay reachable through its page row without a further search.

#### Scenario: Results capped at 20

- **WHEN** a search query matches more than 20 locations
- **THEN** only the 20 best-ranked results are displayed

#### Scenario: Perfect match beyond the backend's own ordering reaches the list

- **WHEN** the backend's own ordering places a perfect match outside the first 20 candidates
- **THEN** that perfect match SHALL still be displayed in the 20-row list

#### Scenario: The POI walk is asked for twice the rows the host shows

- **WHEN** the car POI results screen searches a category and the connected host reports a row capacity
- **THEN** the POI walk SHALL be asked for at least twice that capacity
- **Case**: `auto: PoiResultsScreenTest.thePoiSearchAsksForTwiceTheHostsCapacity`

### Requirement: Search result selection triggers destination picker
The system SHALL allow the user to select a search result, which opens the details screen for that location (the destination picker flow); navigation starts only from the details screen's "Navigate here" action.

#### Scenario: Select search result
- **WHEN** user taps a search result
- **THEN** the system opens the details screen with that location as the target

#### Scenario: Navigation starts from details screen
- **WHEN** user taps "Navigate here" on the details screen
- **THEN** the system starts navigation to the selected location

### Requirement: Favorite hits in search results
The AA search template SHALL include favorites matching the query in its results, listed above native results regardless of match tier, marked with a heart icon, deduplicated against identical native results (see favorite-search), and marked with the perfect-match glyph as well when the result is a perfect match.

#### Scenario: Favorite hit on top
- **WHEN** the user types a query matching a favorite
- **THEN** the favorite SHALL appear above native results, marked with a heart icon

#### Scenario: Identical native result suppressed
- **WHEN** a native result has the same coordinates as a favorite hit
- **THEN** only the favorite hit SHALL be shown

#### Scenario: Native result that is a favorite and a perfect match
- **WHEN** a native result matches a favorite and is a perfect match for the query
- **THEN** its row SHALL show the favorite glyph and the perfect-match glyph together

### Requirement: Full formatted address resolution on car screen
When the driver types a full formatted address (street with house number, postal code, and city in one query, e.g. "Erbstollenstraße 10, 58454 Witten") in the car search template, the system SHALL resolve it using the same structured search used on the phone: the postal code inside the query SHALL NOT cause an empty result, and structured street/address matches SHALL rank above free-text matches. Free-text POI matches SHALL remain available for queries that do not tokenize like an address.

#### Scenario: Full address with postal code resolves on car screen
- **WHEN** the driver types "Erbstollenstraße 10, 58454 Witten" in the car search template
- **AND** the map's location index contains house number 10 on that street
- **THEN** the results SHALL contain the house-level entry for the address
- **AND** it SHALL be ranked above any street-, region-, or free-text result for the same query

#### Scenario: Postal code inside query does not block
- **WHEN** the driver types an address with the postal code between the house number and the city (e.g. "Erbstollenstraße 10 58454 Witten")
- **THEN** the search SHALL return the matching structured result(s)
- **AND** the result SHALL NOT be empty solely because of the extra postal-code tokens

#### Scenario: Free-text noise does not outrank structured match
- **WHEN** the driver types a query that matches a structured street or address
- **AND** free-text matches exist for the same query
- **THEN** the structured street/address match SHALL appear above the free-text matches

#### Scenario: Free-text still available for non-address queries
- **WHEN** the driver types a query that does not tokenize like an address (e.g. "cafe central")
- **THEN** free-text POI matches SHALL continue to be returned as before

### Requirement: Transliterated name matching parity with phone search

The car search template SHALL match transliterated name spellings exactly as the phone search does, because both use the same location search backend. No platform constraint forces a deviation: there SHALL be no car-specific difference in which names a query matches. A query spelling a sharp-s street with `ss` SHALL return the same results in the car template as on the phone, with the same labels and region hierarchy.

#### Scenario: ss-spelled query finds sharp-s street in the car

- **WHEN** the driver types a street name spelled with `ss` (e.g. "Erbstollenstrasse") in the car search template
- **AND** the map's location index contains that street spelled with `ß` (e.g. "Erbstollenstraße")
- **THEN** the car results list SHALL include that street
- **AND** the result SHALL show the same label and region hierarchy as the phone search shows for the same query

#### Scenario: Car and phone result sets agree

- **WHEN** the same transliterated query is issued on the phone and in the car search template against the same map database
- **THEN** the matching entries SHALL be the same on both screens
- **AND** no car-specific result filtering SHALL remove transliterated matches

#### Scenario: Fully qualified address in the car resolves

- **WHEN** the driver types a full formatted address whose street is spelled with `ss` (e.g. "Erbstollenstrasse 10, 58454 Witten") in the car search template
- **THEN** the structured search SHALL resolve it as on the phone
- **AND** the results SHALL include the matching street or house-level entry

### Requirement: Search scoped by the car position's admin region

The car search SHALL resolve the admin region containing the car's current position and pass it as the default admin region of the location search, so a query naming a location without its region qualifier resolves in the car as it does on the phone (spec: `location-search` — Search scoped by current admin region). A failed resolution SHALL leave the search unconstrained instead of failing it, and a handle no longer in use SHALL be released.

#### Scenario: POI named without its region resolves on the car
- **WHEN** the car has a usable position fix inside a known admin region
- **AND** the driver types a query that names a POI without the city or region (e.g. "Hilpert Theater")
- **AND** the map's location index contains that POI
- **THEN** the results list SHALL include that POI
- **AND** the result SHALL show the same label and region hierarchy as the phone search shows for the same query and position

#### Scenario: Fully qualified query stays resolvable
- **WHEN** the driver types a query carrying an explicit region or postal code that lies outside the current admin region
- **THEN** the search SHALL still match it, as on the phone
- **AND** the current admin region SHALL NOT suppress the match

#### Scenario: Resolution failure leaves the search unconstrained
- **WHEN** the region lookup for the current position fails (no region at that position, or the lookup errors)
- **THEN** the search SHALL run without a default admin region
- **AND** the results list SHALL be shown as before this change

### Requirement: Car region scope follows the car's movement

The car search SHALL apply the same region-usability, reuse and movement rule as the phone: a fix must be accurate enough to scope with, the resolved region SHALL be reused while the car has not moved significantly, and it SHALL be re-resolved once the car has moved beyond the movement threshold. Without a usable fix the search SHALL run unconstrained, exactly as before this change.

#### Scenario: Region reused while the car stays in place
- **WHEN** the car has already resolved a region
- **AND** the car has not moved significantly since that resolution
- **THEN** subsequent car queries SHALL be scoped with the region already resolved
- **AND** no new region lookup SHALL be required for them

#### Scenario: Region re-resolved after significant movement
- **WHEN** the car's position has moved beyond the movement threshold since the last resolution
- **THEN** the region containing the new position SHALL be resolved
- **AND** that region SHALL scope the next query

#### Scenario: No usable fix runs the search unconstrained
- **WHEN** the car has no position fix, or the last fix is not accurate enough
- **THEN** the car search SHALL run without a default admin region
- **AND** the search SHALL return the results it returned before this change

#### Scenario: Region released when the fix becomes unusable
- **WHEN** a previously resolved region exists
- **AND** the latest fix is missing or not accurate enough
- **THEN** the resolved region SHALL be released
- **AND** the next query SHALL be unscoped

### Requirement: Car and phone region scoping parity

Region scoping on the car SHALL behave exactly as the phone's for the same position and query: there SHALL be no car-specific difference in which locations a query matches. One platform deviation is mandated: the car SHALL NOT display the name of the resolved scope region, because a car `SearchTemplate` offers no free-text label row above the input (spec: `location-search` — Search scope region name shown in search panel remains phone-only).

#### Scenario: Same query matches the same locations on both surfaces
- **WHEN** the phone and the car both have a usable fix inside the same admin region
- **AND** the same query is issued on both surfaces against the same map database
- **THEN** the locations matched by the search SHALL be the same on both
- **AND** no car-specific filtering SHALL drop a match the phone returns

#### Scenario: Car template shows no scope-region label
- **WHEN** the car has resolved an admin region
- **THEN** the car search template SHALL NOT render a scope-region name row
- **AND** the phone search panel SHALL keep showing it

### Requirement: The car search screen stops its own search when it leaves its started period

When the car search screen stops being started, the screen SHALL abandon its running search
(spec: `search-request-lifecycle`) and SHALL make no host-facing call for its result
(spec: `auto/screen-observation` — a stopped screen performs no host work).

#### Scenario: Leaving the search screen abandons its search

- **WHEN** the search screen is left while a search is running
- **THEN** that search SHALL be aborted at its next abort check
- **AND** no template refresh SHALL be requested for its result

#### Scenario: No results arrive for a screen that is gone

- **WHEN** a search of a screen that has been left completes
- **THEN** no host call SHALL be made for it

### Requirement: A car POI result list can be narrowed by name

The car POI results screen SHALL offer a filter row above its results that opens a search-template screen prefilled with the current term. Submitting SHALL apply the term to that same results screen and return to it, so the back stack does not grow per refinement. The header SHALL carry the active term. A POI walk under a filter SHALL be asked for the candidate cap, which SHALL be at least twice the row capacity the host reports (spec: `car-list-row-limit`).

#### Scenario: The filter row sits above the results

- **WHEN** the car POI results screen shows results
- **THEN** a "Filter by name" row SHALL be its first row
- **AND** tapping that row SHALL open the filter screen
- **Case**: `auto: PoiResultsScreenTest.theFilterRowSitsAboveTheResults`

#### Scenario: The filter row is shown without a fix

- **WHEN** the car POI results screen has no GPS fix
- **THEN** the "Filter by name" row SHALL still be shown
- **AND** the screen SHALL state that a GPS signal is required instead of running the search
- **Case**: `auto: PoiResultsScreenSearchLifecycleTest.withoutAFixTheScreenExplainsInsteadOfSearching`

#### Scenario: The filter screen opens with the current term

- **WHEN** the driver taps the filter row while a term is active
- **THEN** the search-template screen SHALL open with that term prefilled
- **Case**: `auto: PoiFilterScreenTest.theScreenOpensWithTheCurrentTerm`

#### Scenario: Submitting applies the term and pops

- **WHEN** the driver submits a term
- **THEN** the submitted term SHALL be handed to the results screen
- **AND** the filter screen SHALL be popped, so the results screen is the one on top
- **Case**: `auto: PoiFilterScreenTest.submittingAppliesTheTermAndPops`

#### Scenario: An empty submit clears the filter

- **WHEN** the driver submits an empty field
- **THEN** an empty term SHALL be handed to the results screen
- **AND** the filter screen SHALL be popped, so the results screen is the one on top
- **Case**: `auto: PoiFilterScreenTest.anEmptySubmitClearsTheFilter`

#### Scenario: The header carries the active term

- **WHEN** a term is active on the results screen
- **THEN** its header title SHALL name the category and the term
- **Case**: `auto: PoiResultsScreenTest.theHeaderCarriesTheActiveTerm`

#### Scenario: A filtered walk asks for the candidate cap

- **WHEN** the results screen searches a category under a non-empty term
- **THEN** the POI walk SHALL be asked for the candidate cap rather than for twice the row capacity
- **Case**: `auto: PoiResultsScreenTest.aFilteredWalkAsksForTheCandidateCap`

#### Scenario: The pop goes through the guarded host call

- **WHEN** the filter screen pops itself after a submit
- **THEN** the pop SHALL be issued through the guarded host call, so a refusing host cannot fault the car path
- **Case**: `auto: PoiFilterScreenTest.thePopGoesThroughTheGuardedHostCall`

#### Scenario: A screen left without submitting changes nothing

- **WHEN** the driver leaves the filter screen without submitting
- **THEN** the term on the results screen SHALL stay as it was
- **Case**: `auto: PoiFilterScreenTest.leavingWithoutSubmittingChangesNothing`

#### Scenario: A term in effect narrows the list

- **WHEN** the results screen holds the candidates of a search and a term is in effect
- **THEN** it SHALL show only the candidates whose name, operator or brand matches the term
- **AND** their order SHALL be the order the walk returned
- **Case**: `auto: PoiResultsScreenTest.aTermInEffectNarrowsTheList`

#### Scenario: A submitted term runs the walk again under it

- **WHEN** the driver submits a term to the results screen
- **THEN** that screen SHALL run one more walk of its category
- **AND** that walk SHALL be asked for the candidate cap
- **Case**: `auto: PoiResultsScreenTest.aSubmittedTermRunsTheWalkAgainUnderIt`

### Requirement: A car POI row names its operator or brand

A car POI result row SHALL compose its title with the phone's POI row rule — the name with the brand (preferred) or operator in parentheses, the brand or operator alone when there is no name — through one composer shared by both variants, so a row that survived a name filter shows the attribute that matched. The row's single text line SHALL keep the object type and the distance.

#### Scenario: A row title carries the operator

- **WHEN** a car POI row's entry is named `Supermarkt` with operator `REWE`
- **THEN** the row title SHALL read `Supermarkt (REWE)`
- **Case**: `auto: PoiResultsScreenTest.aRowTitleCarriesTheOperator`

#### Scenario: An unnamed row shows the operator alone

- **WHEN** a car POI row's entry has no name and carries an operator
- **THEN** the row title SHALL be that operator
- **Case**: `auto: PoiResultsScreenTest.anUnnamedRowShowsTheOperatorAlone`

#### Scenario: Both variants compose the same title

- **WHEN** the same entry is rendered by the phone's POI row and the car's
- **THEN** both titles SHALL be the shared composer's answer
- **Case**: `core: PoiRowTextTest.bothVariantsComposeTheSameTitle`

#### Scenario: The text line keeps type and distance

- **WHEN** a car POI row is rendered
- **THEN** its text line SHALL carry the object type and the distance
- **Case**: `auto: PoiResultsScreenTest.theTextLineKeepsTypeAndDistance`
