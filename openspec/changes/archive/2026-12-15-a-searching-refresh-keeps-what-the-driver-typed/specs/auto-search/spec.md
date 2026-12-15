## MODIFIED Requirements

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
