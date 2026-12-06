# Tasks — the car map menu carries six rows

## 1. The menu loses the starred row

- [x] 1.1 `MapTemplateFactory.buildMenuContent` drops the starred row and its `onStarredFavorites`
  parameter, and `MapScreen` drops the wiring. Case:
  `MapTemplateFactoryTest.theMenuCarriesSixRowsWithNoStarredEntry` (rewrites
  `menuHasSevenClickableRowsInOrder`), six rows, every one clickable, none the starred wording; the
  degraded state's row count re-based 8 → 7. Evidence: `:auto:testDebugUnitTest` green.

## 2. The group level carries the starred entry

- [x] 2.1 `LevelRow.Starred`, the prepend in `levelRows()` while the stored starred order is non-empty,
  the `rowFor` branch and `starredRow`. Cases:
  `FavoritesScreenTest.theGroupLevelCarriesTheStarredEntryFirst` (title, count wording, clickable),
  `FavoritesScreenTest.noStarredEntryWhileNothingIsStarred`,
  `FavoritesScreenTest.theStarredEntryOpensTheStarredLevel` (the tap pushes the starred level and its
  header), `FavoritesScreenTest.theStarredEntryIsPartitionedWithTheGroups` (capacity 1: entry on page 0,
  groups behind the page row). Evidence: same green run.

## 3. Falsification

- [x] 3.1 Re-add the starred row to the menu → red `expected:<6> but was:<7>`; restore byte-for-byte
  (`falsification-restore.sha256`), green. Evidence: `evidence/falsification-red-A.log`.
- [x] 3.2 Drop the prepend from `levelRows()` → red `expected:<[Starred favorites, Group1, Group2]>
  but was:<[Group1, Group2]>` and `expected:<[Starred favorites, More (2)]> but
  was:<[Group1, More (1)]>`; restore byte-for-byte, green. Evidence:
  `evidence/falsification-red-B.log`.

## 4. The specs

- [x] 4.1 `auto-map-layout` — "Content box acts as the app menu" names six entries and loses the starred
  clause, every other scenario carried verbatim; `auto-favorites` — "The all-favorites mode lists groups
  first" gains the leading starred entry and `Scenario: The starred entry leads the group level`, every
  other scenario carried verbatim. Evidence: this change's `specs/` deltas.

## 5. The gate

- [x] 5.1 `:auto:testDebugUnitTest -PjvmTestsOnly --no-build-cache` → BUILD SUCCESSFUL in 1m 29s; `:architecture:test -PforceTests --no-build-cache` → BUILD SUCCESSFUL in 8s (the structure is untouched: no row, no baseline entry, no file moved); `openspec archive fix-car-menu-six-rows` merged both deltas (`auto-favorites` ~1, `auto-map-layout` ~1) and `openspec validate --specs` reports 193 passed, 0 failed. Exclusion: `FEATURES.md` not regenerated — its `auto-map-layout#Content box acts as the app menu` prose names no menu row, so the requirement's row list changing does not move it, and the catalogue is generated per release by `.pi/skills/feature-list`.