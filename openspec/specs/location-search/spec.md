# Location Search

## Purpose

Allow users to search for locations, addresses, and points of interest via free-text query against the offline libosmscout database. Results are displayed in a draggable bottom-sheet overlay; selecting a result centers the map and renders a marker.

## Requirements

### Requirement: Search button on map screen
The map screen SHALL display a search button overlay positioned at the top-left area (below status bar padding). Pressing the button SHALL open the unified search dialog in Places mode.

#### Scenario: Search button visible
- **WHEN** the map screen is displayed
- **THEN** a search button (magnifying glass icon) SHALL be visible in the top-left corner

#### Scenario: Search button opens unified dialog
- **WHEN** user taps the search button
- **THEN** the unified search dialog SHALL open in Places mode with the search input auto-focused

### Requirement: Auto-focused search input
When the search panel opens, the text input field SHALL receive focus automatically and the keyboard SHALL appear.

#### Scenario: Input auto-focus on panel open
- **WHEN** the search panel opens
- **THEN** the text input field SHALL have focus and the soft keyboard SHALL be shown

### Requirement: Suggestions-while-type

As the user types, the system SHALL query libosmscout's location search and display matching results below the input. Queries SHALL be debounced by 300ms from the last keystroke. The search SHALL request a candidate set larger than the number of results displayed (at least twice the displayed maximum), and the displayed list SHALL be the best-ranked prefix of that candidate set, ordered by match tier and distance (spec: search-result-ranking).

#### Scenario: Results appear while typing
- **WHEN** user types "Dort" in the search field
- **AND** the debounce interval of 300ms has elapsed
- **THEN** the system SHALL call `OSMScoutClient.searchLocations("Dort", <candidate count>)`
- **AND** the candidate count SHALL be at least twice the number of results displayed (at least 40 when 20 results are displayed)
- **AND** matching results SHALL appear in a list below the input

#### Scenario: Ranked order applied to displayed results
- **WHEN** the search returns candidates that include a perfect match for the query
- **THEN** the perfect match SHALL be displayed before the close matches
- **AND** at most 20 results SHALL be displayed

#### Scenario: Empty query clears results
- **WHEN** the search field is empty
- **THEN** the results list SHALL be hidden

#### Scenario: Loading indicator during search
- **WHEN** a search query is in progress
- **THEN** a loading indicator SHALL be shown in the results area

#### Scenario: No results state
- **WHEN** the search returns zero results
- **THEN** the system SHALL display "No results found" in the results area

### Requirement: Clear text button
The search input SHALL have a clear (X) button that removes all text from the field.

#### Scenario: Clear button visible when text present
- **WHEN** the search field contains text
- **THEN** a clear button SHALL be visible at the end of the input field

#### Scenario: Clear button removes text
- **WHEN** user taps the clear button
- **THEN** the search field SHALL be emptied
- **AND** the results list SHALL be hidden
- **AND** the input SHALL retain focus

### Requirement: Result item display

Each search result item SHALL display the location label and its region/admin hierarchy. When multiple results share the same label, each item SHALL additionally show distinguishing fields (`objectTypeDescription`, `postalArea`, region tail) to help users differentiate, and SHALL fall back to `objectTypeName` only when the entry carries no description in the device language and none in English. A result that is a perfect match for the query SHALL carry the perfect-match marking (spec: search-result-ranking), which SHALL be combinable with the favorite marking.

#### Scenario: Result shows label and region
- **WHEN** search results are displayed
- **THEN** each result SHALL show the location name (`label`) and the region hierarchy (`adminRegionHierarchy` or `region` array joined)
- **Case**: `core: ResultRowTextTest.Result shows label and region`

#### Scenario: Duplicate results show disambiguation fields
- **WHEN** search results are displayed
- **AND** two or more results share the same `label`
- **THEN** each result in the duplicate group SHALL additionally show the object type's description (`objectTypeDescription`), `postalArea`, and the most specific `region` component
- **AND** these fields SHALL be formatted as a single detail line (e.g., "restaurant · 44139 · Dortmund")
- **Case**: `core: ResultRowTextTest.aDuplicateRowNamesTheTypeByItsDescription`

#### Scenario: A type without a description keeps its technical name
- **WHEN** a result in a duplicate group carries an `objectTypeName` and no `objectTypeDescription`
- **THEN** the detail line SHALL show the technical name in that position, not an empty part
- **Case**: `core: ResultRowTextTest.aDuplicateRowFallsBackToTheTypeName`

#### Scenario: Perfect match is marked

- **WHEN** a displayed result is a perfect match for the query
- **THEN** its row SHALL carry the perfect-match marking
- **AND** a row that is also a favorite SHALL show the favorite marking as well, not instead
- **Case**: `app: SearchResultMarkingComposeTest.perfectMatchIsMarkedAndExposesTheFactToAccessibility`

#### Scenario: Result item is tappable
- **WHEN** user taps a result item
- **THEN** the search panel SHALL dismiss
- **AND** the map SHALL center on the selected location's coordinates
- **AND** a marker SHALL be rendered at the selected location
- **Case**: `app: MapCanvasViewModelFollowModeTest.searchResultSelectionDisablesFollowModeAndCenters`

### Requirement: Map centers on selected location
When a search result is selected, the map viewport SHALL move to center on the selected location's latitude/longitude.

#### Scenario: Viewport updates to selection
- **WHEN** user selects a search result with `lat=51.5136, lon=7.4653`
- **THEN** the map center SHALL update to `lat=51.5136, lon=7.4653`
- **AND** the map SHALL re-render at the current magnification

### Requirement: Marker at selected location
When a search result is selected, a marker SHALL be rendered on the map at the selected location.

#### Scenario: Marker rendered via renderWithRouteAndPois
- **WHEN** a search result is selected
- **THEN** the system SHALL call `renderWithRouteAndPois()` with `searchSelLat` and `searchSelLon` set to the selected coordinates
- **AND** a visible marker SHALL appear at that location on the map

#### Scenario: Marker persists on re-render
- **WHEN** the user pans or zooms the map after selecting a location
- **THEN** the marker SHALL remain visible at the selected coordinates during subsequent renders

#### Scenario: New search clears previous marker
- **WHEN** user opens the search panel and selects a new location
- **THEN** the previous marker SHALL be removed
- **AND** a new marker SHALL appear at the newly selected location

### Requirement: Search results reusable for route location picking
The search panel SHALL be reusable for picking start and destination locations in the route panel. When opened from the route panel, the search panel SHALL behave identically to the map screen search, but selecting a result SHALL set the chosen route field instead of centering the map and opening the details sheet.

#### Scenario: Search opens from route start field
- **WHEN** user taps the search icon on the route panel start field
- **THEN** the search panel SHALL open with the existing search-as-you-type behavior
- **AND** selecting a result SHALL set it as the route start location
- **AND** the search panel SHALL close

#### Scenario: Search opens from route destination field
- **WHEN** user taps the search icon on the route panel destination field
- **THEN** the search panel SHALL open with the existing search-as-you-type behavior
- **AND** selecting a result SHALL set it as the route destination location
- **AND** the search panel SHALL close

#### Scenario: Search panel dismiss without selection
- **WHEN** the search panel is open from the route panel
- **AND** user dismisses the search panel without selecting a result
- **THEN** the route field SHALL remain unchanged

### Requirement: Search resilient to inconsistent map data
The system SHALL NOT crash when a map's search index references objects that cannot be read from the map data (e.g., stale or mismatched index entries after a partial download or a dataset/version update). Entries whose object cannot be resolved SHALL be omitted from the results, the remaining entries SHALL be returned normally, and the app SHALL continue running.

#### Scenario: Unreadable result entry is skipped
- **WHEN** a search query returns an entry whose object cannot be read from the map database
- **THEN** the entry SHALL be omitted from the results
- **AND** the remaining results SHALL be returned normally

#### Scenario: No crash on corrupt index data
- **WHEN** a search query runs against a map whose search index references an object type outside the database's type configuration
- **THEN** the app SHALL NOT terminate or crash
- **AND** the search SHALL complete with whatever valid results are available

### Requirement: Follow mode deactivated on search result selection
When the user selects a search result while follow-location mode is active, the system SHALL deactivate follow mode before centering the map, so the selected location stays visible and is not overridden by subsequent GPS position updates.

#### Scenario: Follow mode off when result selected
- **WHEN** follow mode is active
- **AND** user selects a search result
- **THEN** follow mode SHALL be deactivated
- **AND** the map SHALL center on the selected location
- **AND** subsequent GPS position updates SHALL NOT re-center the map on the current position

### Requirement: Convenience entries on empty query
When the search field is empty in Places mode, the search dialog SHALL show suggestion sources above the results area: recent searches as chips, favorite locations as rows, and a "Current Location" row (if GPS is available). Typing a query SHALL hide all suggestions and show location search results only; clearing the field SHALL restore them immediately.

#### Scenario: Empty query shows suggestions
- **WHEN** the search dialog opens in Places mode with an empty query
- **THEN** a "Current Location" row SHALL be visible (if GPS is available)
- **AND** favorite rows SHALL be visible
- **AND** recent-search chips SHALL be visible

#### Scenario: Typing hides suggestions
- **WHEN** the user types a query
- **THEN** the suggestion rows and chips SHALL be hidden
- **AND** only location search results SHALL be listed

#### Scenario: Clearing restores suggestions
- **WHEN** the user clears the query
- **THEN** the suggestion rows and chips SHALL reappear immediately

#### Scenario: Current location row hidden without GPS
- **WHEN** GPS location is not available
- **THEN** the "Current Location" row SHALL be hidden
- **AND** the favorite rows and recent-search chips SHALL remain visible

### Requirement: Search scoped by current admin region
When a usable GPS fix is available, the map screen search panel SHALL resolve the admin region containing the current position and pass it as the default admin region to the native search call. The search scope SHALL be the highest ancestor of the resolved region at or finer than the maximum region level cap (walking up the parent chain while each parent is at or finer than the cap), so addresses and POIs match when the user omits the region qualifier even if they lie in a neighboring subregion of the same scope (the scope's recursive search covers all its subregions in one pass). When the resolved region has no parent, or every ancestor is coarser than the cap, the scope SHALL be the resolved region alone. The cap SHALL default to level 5 (Regierungsbezirk/district on the OSM admin_level scale: 2=country, 4=state, 5=Regierungsbezirk, 6=county, 8=municipality), so a kreisfreie Stadt (level 6) and its surrounding towns share a scope. The search SHALL still match fully qualified queries regardless of the default region, including queries that carry a postal code. Without a usable GPS fix (no fix or poor accuracy), the search SHALL run unconstrained, exactly as before this change. The last known position SHALL remain valid for region scoping regardless of fix age; the region SHALL be re-resolved when a fresh fix shows movement beyond the movement threshold. Search initiated from the route panel SHALL remain unconstrained.

#### Scenario: Incomplete address matches with GPS fix
- **WHEN** the user has a usable GPS fix inside a known admin region
- **AND** the user types an address or POI name without the region qualifier (e.g. "Hauptstraße 12" while located in Dortmund)
- **THEN** the search results SHALL include matches from the current admin region

#### Scenario: Match in subregion of expanded scope
- **WHEN** the user has a usable GPS fix inside a known admin region
- **AND** the highest ancestor at or finer than the level cap exists
- **AND** the user types an address or POI name without the region qualifier
- **AND** a matching object exists in a subregion of the scope other than the current region (e.g. a neighboring town under the same county)
- **THEN** the search results SHALL include the match from that subregion

#### Scenario: Kreisfreie Stadt finds neighboring town
- **WHEN** the user has a usable GPS fix in a Stadtteil of a kreisfreie Stadt (e.g. Eving in Dortmund, level 6, whose parent is a Regierungsbezirk at level 5)
- **AND** the user types an address or POI name without the region qualifier
- **AND** a matching object exists in a town under a neighboring county of the same Regierungsbezirk (e.g. Bergkamen under Kreis Unna)
- **THEN** the search scope SHALL be the Regierungsbezirk (the highest ancestor at or finer than the cap)
- **AND** the search results SHALL include the match from that town

#### Scenario: Expansion bounded by region level cap
- **WHEN** every ancestor of the current admin region is coarser than the maximum region level cap (e.g. the parent is a state at level 4 or a country at level 2)
- **AND** the user types an address or POI name without the region qualifier
- **THEN** the search scope SHALL be limited to the current admin region
- **AND** matches from regions beyond the cap SHALL NOT be included

#### Scenario: Current region always in scope
- **WHEN** the search scope is expanded to the parent region
- **THEN** matches from the current admin region SHALL remain included

#### Scenario: Fully qualified query still matches
- **WHEN** the user types a fully qualified query (e.g. "Hauptstraße 12 Dortmund")
- **THEN** the results SHALL match as before, independent of the current admin region

#### Scenario: Fully qualified query with postal code still matches
- **WHEN** the user types a fully qualified query with a postal code (e.g. "Hauptstraße 12 58454 Witten")
- **THEN** the results SHALL include the matching street or address
- **AND** the result SHALL NOT be empty solely because of the postal-code tokens

#### Scenario: No GPS fix falls back to unconstrained search
- **WHEN** the user has no GPS fix or a fix with accuracy worse than the accuracy threshold
- **THEN** the search SHALL run without a default admin region
- **AND** the results SHALL be identical to the pre-change behavior

#### Scenario: Old fix still scopes the search
- **WHEN** the user has a fix with acceptable accuracy that is old (e.g. at home all day, last fix hours ago)
- **AND** the user types an address or POI name without the region qualifier
- **THEN** the search SHALL be scoped to the region containing the last known position
- **AND** the region SHALL be re-resolved when a fresh fix shows movement beyond the movement threshold

#### Scenario: Default region is fallback only
- **WHEN** the query contains an explicit admin region that differs from the current position's region
- **THEN** the explicit region in the query SHALL take precedence over the default region

### Requirement: Admin region follows user movement
The resolved admin region used for search SHALL track the user's position. Once resolved, the region SHALL be reused for subsequent queries without re-resolution. The system SHALL re-resolve when the position has moved beyond a movement threshold since the last resolution.

#### Scenario: Region re-resolved after significant movement
- **WHEN** the user has moved more than the movement threshold since the last admin region resolution
- **AND** a new search query is submitted
- **THEN** the system SHALL resolve the admin region at the new position and use it for that query

#### Scenario: No re-resolution on minor movement
- **WHEN** the user's position changes by less than the movement threshold since the last resolution
- **AND** a new search query is submitted
- **THEN** the system SHALL reuse the previously resolved admin region without re-resolving

#### Scenario: Stable region during a typing session
- **WHEN** the user is typing a query and results are refreshing per keystroke
- **THEN** the admin region SHALL remain constant for all queries of that session unless the position moved beyond the movement threshold

### Requirement: Search scope region name shown in search panel
When an admin region has been resolved for the current GPS position, the search dialog SHALL display the name of the search scope region above the search input: the parent region when the scope is expanded, else the resolved region itself. The displayed name SHALL follow the currently resolved region: it SHALL appear when resolution succeeds, update when the region is re-resolved after movement, and disappear when no usable GPS fix exists or resolution fails.

#### Scenario: Scope region name shown above search field
- **WHEN** an admin region is resolved for the current position
- **AND** the search scope is expanded to the parent region
- **THEN** the parent region's name SHALL be displayed above the search input field

#### Scenario: Resolved region name shown without expansion
- **WHEN** an admin region is resolved for the current position
- **AND** the search scope is the resolved region alone (no expansion)
- **THEN** the resolved region's name SHALL be displayed above the search input field

#### Scenario: No name without resolved region
- **WHEN** no usable GPS fix exists or region resolution failed
- **AND** the search dialog is open
- **THEN** no region name SHALL be displayed above the search input field

#### Scenario: Name follows re-resolution
- **WHEN** the user moves beyond the movement threshold
- **AND** a new admin region is resolved
- **THEN** the displayed name SHALL update to the newly resolved scope region's name

### Requirement: Free-text matches in search suggestions
The search panel SHALL surface free-text matches (e.g., POI or business names) in addition to structured location results, so queries that do not match an address or location name still find named places.

#### Scenario: POI found while typing
- **WHEN** the user types "cafe central" in the search field
- **AND** the debounce interval of 300ms has elapsed
- **THEN** the results list contains the POI "Café Central" found via free-text search

#### Scenario: Suggestions without text index unchanged
- **WHEN** the current map database has no text index
- **AND** the user types a query
- **THEN** the results list contains only structured location results
- **AND** the app continues to function normally

### Requirement: Result distance display

Each search result entry SHALL display the straight-line (haversine) distance from the last known GPS fix to the result location, or from the fallback reference when no fix has been received (the map center on the phone), in kilometers, right-aligned in a smaller font than the entry's primary label text. The same reference SHALL be used for the result ordering, so the displayed numbers never contradict the displayed order (spec: search-result-ranking).

#### Scenario: Distance shown for each result
- **WHEN** search results are displayed in the result list
- **THEN** each entry SHALL show the distance from the reference point to the result location in kilometers
- **AND** the distance SHALL be right-aligned within the entry
- **AND** the distance SHALL be rendered in a smaller font than the entry's primary label text

#### Scenario: Distance shown in route panel search
- **WHEN** search results are displayed in the route panel start or destination search
- **THEN** each entry SHALL show the distance from the same reference point, formatted and positioned identically to the map search panel

#### Scenario: Distance formatting
- **WHEN** a result is less than 10 km from the reference point
- **THEN** the distance SHALL be shown with one decimal place (e.g. "0.5 km")
- **AND** the unit "km" SHALL be included in the displayed value
- **AND** when a result is 10 km or farther, the distance SHALL be shown as whole kilometers (e.g. "12 km")

#### Scenario: Distance follows current map center
- **WHEN** a new GPS fix arrives, or the user pans or recenters the map while no fix exists
- **THEN** the displayed distances SHALL be computed against the current reference point at display time (the fix when one exists, else the map center)
- **AND** the displayed order SHALL be recomputed against the same reference point

#### Scenario: No distance without a reference point

- **WHEN** neither a GPS fix nor a map center is available
- **THEN** the entries SHALL NOT show a distance
- **AND** the entries SHALL still be displayed in tier and quality order

### Requirement: Full formatted address resolution
When the user types a full formatted address (street with house number, postal code, and city in one query, e.g. "Erbstollenstraße 10, 58454 Witten"), the system SHALL resolve it to the house-level location when the map's location index contains the address, and to the best available structured result (street or region) when it does not. The postal code inside the query SHALL NOT cause the search to return no results.

#### Scenario: Full address with postal code resolves
- **WHEN** the user types "Erbstollenstraße 10, 58454 Witten" in the search field
- **AND** the map's location index contains house number 10 on that street
- **THEN** the results SHALL contain the house-level entry for the address
- **AND** it SHALL be ranked above any street- or region-level result for the same query

#### Scenario: House number missing from index falls back to street
- **WHEN** the user types a full address whose house number is not in the map's location index, but whose street is
- **THEN** the search SHALL return the street-level result instead of reporting no results

#### Scenario: Postal code inside query does not block
- **WHEN** the user types an address with the postal code between the house number and the city (e.g. "Erbstollenstraße 10 58454 Witten")
- **THEN** the search SHALL return the matching structured result(s)
- **AND** the result SHALL NOT be empty solely because of the extra postal-code tokens

### Requirement: Structured matches above free-text for address queries

For queries that tokenize like an address (street/house number/postal code/city), structured location-index matches SHALL rank above free-text matches. Under the tier rule (spec: search-result-ranking) this follows from the classification: the structured street or address entry is a perfect match when every queried attribute matches, while a free-text object whose name merely contains a city token is a close match at best and can never be a perfect match, because free-text hits report no per-attribute match quality.

#### Scenario: Free-text noise does not outrank structured match
- **WHEN** the user types a query that matches a structured street or address
- **AND** free-text matches exist for the same query (e.g. a bus stop named after the city)
- **THEN** the structured street/address match SHALL appear above the free-text matches

#### Scenario: Free-text still available for non-address queries
- **WHEN** the user types a query that does not tokenize like an address (e.g. "cafe central")
- **THEN** free-text POI matches SHALL continue to be returned as before
- **AND** they SHALL be ordered as close matches by quality and distance

### Requirement: Transliteration-consistent name matching

Search SHALL match a query against location names modulo transliteration *and* letter case, in both directions: an index name spelled with the sharp s (`ß`) SHALL match a query spelling the same word with `ss`, and an index name spelled with `ss` SHALL match a query spelling it with `ß`. Diacritic folding SHALL keep working as before (`ü`→`u`, `ö`→`o`, `ä`→`a`, and the accented-letter equivalents). A query SHALL NOT return an empty result set when its only difference from an existing index name is the sharp-s spelling or the letter case.

#### Scenario: ss-spelled query finds sharp-s street

- **WHEN** the user types a street name spelled with `ss` (e.g. "Erbstollenstrasse")
- **AND** the map's location index contains that street spelled with `ß` (e.g. "Erbstollenstraße")
- **THEN** the search results SHALL include that street
- **AND** the result set SHALL NOT be empty

#### Scenario: sharp-s query finds sharp-s street

- **WHEN** the user types a street name spelled with `ß` (e.g. "Erbstollenstraße")
- **AND** the map's location index contains that street spelled with `ß`
- **THEN** the search results SHALL include that street

#### Scenario: sharp-s query finds ss-spelled index name

- **WHEN** the user types a street name spelled with `ß`
- **AND** the map's location index contains that street spelled with `ss` (e.g. transliterated map data)
- **THEN** the search results SHALL include that street

#### Scenario: Diacritic folding unchanged

- **WHEN** the user types a name without its diacritics (e.g. "Gunnemannshof")
- **AND** the map's location index contains that name with diacritics (e.g. "Günnemannshof")
- **THEN** the search results SHALL include that name

#### Scenario: Match is case-insensitive

- **WHEN** the user types a name in a different letter case than the index name (e.g. "ERBSTOLLENSTRASSE" or "erbstollenstrasse")
- **THEN** the search results SHALL include the matching index entry

#### Scenario: Partial prefix still matches

- **WHEN** the user types a prefix of a sharp-s street name that contains no sharp s (e.g. "Erbstollen")
- **THEN** the search results SHALL include the street whose name starts with that prefix

#### Scenario: Fully qualified address with ss-spelled street resolves

- **WHEN** the user types a full address whose street is spelled with `ss` (e.g. "Erbstollenstrasse 10 58454 Witten")
- **THEN** the search results SHALL include the matching street or house-level entry
- **AND** the results SHALL NOT consist only of administrative-region or postal-area entries

#### Scenario: Sharp-s spelling does not degrade unrelated results

- **WHEN** the user types a query that matches entries without any sharp-s spelling
- **THEN** the result set SHALL be the same as before transliteration consistency was introduced

### Requirement: A repeated query text still runs the search

A search request whose text equals the query text of the previously requested search SHALL still run and publish its results. Replaying the same query — from a recent-search chip, a route field, or a shared location that opens the search dialog with text — SHALL NOT leave the results area empty or hold results from an earlier query.

#### Scenario: Re-requesting the previous query text

- **WHEN** the user searched "Bochum" and selected a result
- **AND** a search is requested again for the text "Bochum"
- **THEN** the search SHALL run for "Bochum"
- **AND** its results SHALL be published to the results list

#### Scenario: Same text arriving from another entry point

- **WHEN** the previous search request was for the text "Bochum"
- **AND** a shared location opens the search dialog with the query text "Bochum"
- **THEN** the search SHALL run for "Bochum"
- **AND** its results SHALL be published to the results list

#### Scenario: Empty query after a committed search

- **WHEN** the user selected a search result, which empties the search box
- **THEN** a subsequent search request for any text SHALL run, whatever the previously requested text was

### Requirement: Search suggestions follow the newest query text

While a search for an earlier text is running, a request for newer text SHALL abort it, and the newer text's
results SHALL be the only ones displayed (spec: `search-request-lifecycle`). A query shorter than the minimum
length SHALL leave the results area empty instead of holding the previous query's results.

#### Scenario: Newer text stops the running search

- **WHEN** a search for "Dort" is running and the user types "Dortm"
- **THEN** the search for "Dort" SHALL be aborted at its next abort check
- **AND** the results area SHALL show only the results of the search for "Dortm"

#### Scenario: A superseded search never publishes

- **WHEN** a search for "Dort" completes after the search for "Dortm" has already published its results
- **THEN** the results of the search for "Dort" SHALL NOT be displayed

#### Scenario: A one-character query shows no results

- **WHEN** the user shortens the query to one character while a search is running
- **THEN** that search SHALL be aborted
- **AND** the results area SHALL be empty rather than holding the previous query's results

### Requirement: Search result row type artwork keeps its own colours

A search result row that has type artwork SHALL draw that artwork in the colours the active
stylesheet gives it; the phone surface SHALL NOT recolour the artwork with the primary colour.

#### Scenario: A result row keeps its type artwork's own colours

- **WHEN** a phone search result row displays type artwork carrying multiple colours
- **THEN** the row SHALL draw the artwork's pixels in those colours rather than a single primary
  colour
- **Case**: `app: SearchResultRowArtworkRasterTest.the row's leading slot keeps the type artwork's own colours`

#### Scenario: Multi-colour artwork keeps its colours through the conversion

- **WHEN** the type-artwork source returns an ARGB pixel buffer with multiple colours
- **THEN** the cached row bitmap SHALL carry those pixel colours unchanged
- **Case**: `core: SearchRowIconsTest.Multi-colour artwork keeps its colours through the conversion`
