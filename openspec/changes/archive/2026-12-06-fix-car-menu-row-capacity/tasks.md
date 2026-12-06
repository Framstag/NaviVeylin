# Tasks — the car map menu takes its capacity from the host

## 1. The sequence and its slicing

- [x] 1.1 `MapMenuMapper` — `MenuEntry` (one title resource per destination, in presentation order),
  `menuEntries(mapUnavailable)` returning the ordered list with the degraded notice as its first
  element, and `page(entries, capacity, page)` slicing at the host's capacity with the page row's slot
  inside it (design D3). Cases: `MapMenuMapperTest.theEntriesAreTheMenusDestinationsInOrder`,
  `MapMenuMapperTest.theDegradedNoticeLeadsTheSequence`,
  `MapMenuMapperTest.thePagesPartitionTheSequenceOfEntries` (capacity 1..8, every entry on exactly one
  page, the last page carrying no further row), `MapMenuMapperTest.theNoticeTravelsWithThePages`.
  Evidence: `:auto:testDebugUnitTest` green.

## 2. The menu presents what the host displays

- [x] 2.1 `MapScreen` reads `CarListCapacityReader` once per started period on `backgroundDispatcher`
  into its own field (design D1) and builds the menu from `MapMenuMapper.page`; the template builder
  takes the page, never the host. Cases:
  `MapScreenTest.theMapScreenAsksItsHostForTheMenuCapacity` (a host that reports four rows → three
  entries plus the page row, and the screen asked the host itself),
  `MapScreenTest.theCapacityReadStaysOffTheBuildPath` (no capacity query while a template builds).
  Evidence: same green run.
- [x] 2.2 `MapTemplateFactory.buildMenuContent` renders one row per entry through `entryRow`, counts the
  remainder in the page row when `page.hasFurtherPage`, and adds no row at all on the last page.
  Cases: `MapTemplateFactoryTest.theMenuFitsTheHostsCapacity` (capacity 4 → four rows including the
  page row, 5 → five, 6 → no page row), `MapTemplateFactoryTest.theDegradedNoticeIsADisabledFirstRow`
  (the notice spends a capacity row and carries no click). Evidence: same green run.

## 3. The overflow has a destination

- [x] 3.1 `MenuPageScreen` — a pushed screen carrying `page`, `mapUnavailable` and the dispatcher; it
  reads its own capacity, slices the same sequence and registers the host's back callback (design D2).
  Cases: `MenuPageScreenTest.thePageRowCarriesTheMenusNextEntries`,
  `MenuPageScreenTest.thePageCarriesTheHostsCapacity` (a host reporting one row → one entry plus the
  page row for the other four), `MenuPageScreenTest.theDegradedPageKeepsTheSameSequence`,
  `MenuPageScreenTest.theDegradedLastPageEndsOnTheEntryBehindTheNotice`,
  `MenuPageScreenTest.thePageReturnsToTheMenuOnBack`. Evidence: same green run.
- [x] 3.2 `menuEntryAction` is the one dispatcher the menu's and its pages' rows both use, every push
  through `armScreenPush`, the notice's action a no-op (design D5). Evidence:
  `MapTemplateFactoryTest.menuEntriesOpenTheirScreens` through the shared dispatcher; same green run.

## 4. Falsification

- [x] 4.1 `MapScreen` ignores the host's answer (capacity → `LIBRARY_DEFAULT`) → red
  `expected:<[Free driving, All favorites, Search for POIs, More (3)]> but was:<[Free driving, All
  favorites, Search for POIs, Search history, Diagnostics, About]>`; restored, sha256
  `6b2dd830…` matches. Evidence: `evidence/falsification-red-A.log`.
- [x] 4.2 `MapTemplateFactory` drops the page row (`if (page.hasFurtherPage)` → `if (false)`) → red
  `expected:<[... More (3)]> but was:<[Free driving, All favorites, Search for POIs]>` and the
  degraded case `expected:<6> but was:<5>`; restored, sha256 `b3921c4b…` matches. Evidence:
  `evidence/falsification-red-B.log`.
- [x] 4.3 `MapMenuMapper.page` spends the whole capacity on entries (no slot reserved for the page row)
  → red `expected:<[... More (3)]> but was:<[... Search history, More (2)]>` — five rows on a host that
  displays four — plus `theNoticeTravelsWithThePages` and the degraded page cases; restored, sha256
  `fae3a0d7…` matches. Evidence: `evidence/falsification-red-C.log`.
- [x] 4.4 `MenuPageScreen` drops the degradation (notice not in the page's sequence) → red
  `expected:<[Search for POIs, Search history, Diagnostics, More (1)]> but was:<[Search history,
  Diagnostics, About]>` and `expected:<[About]> but was:<[]>`; restored, sha256 `aa0cfab2…` matches.
  Evidence: `evidence/falsification-red-D.log`.

## 5. The specs

- [x] 5.1 `car-list-row-limit` — "A car list never presents more rows than the host displays" gains
  `Scenario: The map menu fits the host's capacity`; "Items beyond the capacity stay reachable" gains
  `Scenario: The map menu's page continues its entries` and `Scenario: The map menu's pages keep a
  cited entry`, and its back-navigation scenario gains the page's case; every other scenario carried
  verbatim. Evidence: this change's `specs/car-list-row-limit/spec.md`,
  `openspec validate --strict` valid.

## 6. The gate

- [x] 6.1 `:auto:testDebugUnitTest -PjvmTestsOnly --no-build-cache` → BUILD SUCCESSFUL in 1m 45s;
  `:architecture:test -PforceTests --no-build-cache` → BUILD SUCCESSFUL in 9s (no row, no baseline
  entry, no package moved; the classified-file figure moves 891 → 896 with the five new files).
  Exclusion: `-PjvmTestsOnly` (no native build in this worktree); `FEATURES.md` not regenerated — it is
  produced per release by `.pi/skills/feature-list` and this change adds no capability, only a bound on
  an existing one.