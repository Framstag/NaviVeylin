# Proposal — the car map menu takes its capacity from the host

## Why

The map menu is the one car list that never asked the host how many rows it displays. `MapScreen`'s
content slot is built by `MapTemplateFactory.buildMenuContent` from a fixed row list and the host
silently ignores the rows over its limit (the Car App Library's own `ListTemplate` contract). Every
other car list has read that limit since `car-list-row-limit` landed and pages the remainder behind a
page row, so the menu is the last list where a row can vanish with no signal — and it is the list every
driver starts from (issue #1112).

The measured correction stands: the one recorded host answer is 100 rows at car API level 8
(`guidelines/UICar.md`), and no menu has been observed truncated. This closes the gap between the menu
and the rule the rest of the app already follows, not a truncation a device run reported.

## What changes

- **One pure sequence.** `MapMenuMapper` declares the menu's entries in presentation order and returns
  them as an ordered list. The degraded notice is an **entry of that sequence**, not a row the template
  adds.
- **The capacity is the screen's own read.** `MapScreen` asks `CarListCapacityReader` once per started
  period on `backgroundDispatcher` and holds the answer in a field; the template builder never queries
  the host and the first menu is bounded by the library's default.
- **The slice is the suite's arithmetic.** `MapMenuMapper.page` returns `FavoritesScreenMapper.page`'s
  answer, with the page row's slot reserved **inside** the capacity, so the menu's pages split like every
  other list's and no row past the host's limit is sent.
- **The overflow has a destination.** The menu's final row opens `MenuPageScreen` — the next page of the
  same sequence, degradation forwarded — through the same `menuEntryAction` dispatcher the menu uses;
  the host's back gesture returns to the menu.
- `StructureReportTest`'s classified-file figure moves with the six new files (891 → 897).

## What does not change

- The six destinations, their wording, order and what each opens — #1111's menu is the sequence this
  change slices.
- Every other car list's capacity read and page row: untouched.
- The structure declaration: no row added, no package moved, no baseline entry changed.

## Red cases this change owes

- `auto: MapScreenTest.theMapScreenAsksItsHostForTheMenuCapacity` — a host reporting four rows gets the
  first three entries plus the page row for the rest, and the screen asked the host itself.
- `auto: MapScreenTest.theCapacityReadStaysOffTheBuildPath` — a template build queries nothing.
- `auto: MapTemplateFactoryTest.theMenuFitsTheHostsCapacity` — the slice and the page row's count follow
  the capacity; a capacity that holds the sequence carries no page row; a larger host shows more.
- `auto: MapTemplateFactoryTest.theDegradedNoticeIsADisabledFirstRow` — the notice leads, carries no
  click, and spends one of the capacity's rows.
- `auto: MapMenuMapperTest.thePagesPartitionTheSequenceOfEntries` — capacities 1..8 present each entry
  exactly once across the pages.
- `auto: MenuPageScreenTest.thePageRowCarriesTheMenusNextEntries` — page 1 begins with the first entry
  page 0 did not show; the last page carries no further row.
- `auto: MenuPageScreenTest.thePageCarriesTheHostsCapacity` — the page slices at its own read.
- `auto: MenuPageScreenTest.theDegradedPageKeepsTheSameSequence` — the notice is counted, so nothing is
  skipped or repeated.
- `auto: MenuPageScreenTest.thePageReturnsToTheMenuOnBack` — the page registers the host's back callback.
- `auto: MenuEntryActionTest.everyDestinationOpensItsScreen` — each entry's tap pushes exactly its screen,
  from the menu and from a page alike; the notice pushes nothing.