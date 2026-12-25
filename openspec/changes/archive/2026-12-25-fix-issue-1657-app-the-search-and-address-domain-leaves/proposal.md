# Proposal — the search-and-address domain leaves com.naviveylin.data for its own declared package

LOOP-ROUTE: guidelines/Structure.md §5

## Why

Item #1657 reports that `com.naviveylin.data` holds more production files than the ceiling of 15 and that
the search-and-address mechanism is six of them. On base commit `1971db544336930312ff5961561b7ed06f79e9f0`
the package holds 21 production files, and the six search-and-address files are
`AddressBookRationaleStore.kt`, `AddressBookResolver.kt`, `AddressParser.kt`, `ContactsRepository.kt`,
`SearchHistoryRepository.kt` and `StructuredAddressSearch.kt`. All six sit in the unnamed
`app  com.naviveylin.data  platform  -  concept,port` row in `architecture/structure.tsv`, while
`architecture/baseline.tsv` still carries the row-extent grant
`row app com.naviveylin.data row-extent data-package-split`.

The six files are Android- and libosmscout-bound domain logic, so their kind is `platform`. They get their
own non-mirror-named platform package, `com.naviveylin.searchaddress`, beside the existing legacy platform
rows; its feature column is `-` like `com.naviveylin.data`, and it makes no mirror claim. Moving the six
files leaves `com.naviveylin.data` at 15 production files, at the ceiling, and lets the baseline grant be
removed.

**Red test:** `architecture/src/test/kotlin/com/naviveylin/architecture/DataSearchAddressSplitTest.kt`
(`searchAddressDomainLeavesDataForItsOwnDeclaredPackage`) fails on HEAD because the row is undeclared and
the six files sit in `com.naviveylin.data` — `evidence/red-DataSearchAddressSplitTest.xml`
(tests="1" failures="1"). After the move it passes — `evidence/green-DataSearchAddressSplitTest.xml`
(tests="1" failures="0").

**Owning capability and guideline:** `package-structure` (shipped spec); the migration pattern is
`guidelines/Structure.md` section 5 "Migrating one feature". Adding the package is one declaration row,
section 3 "Adding a package".

**Surface count (Phase A step 5):** `tools/look.sh 'com.naviveylin\.data' --path app/src/main/java` lists 21
production files, of which 6 are the search-and-address domain to move.

## What Changes

**Type:** Additive — files move package; no behaviour or API surface changes. No spec delta is written and
`skip_specs: true` is set in `.openspec.yaml`.

**Affected files:**
- `architecture/structure.tsv` — add the `com.naviveylin.searchaddress` platform row and record the split.
- `architecture/baseline.tsv` — remove the `com.naviveylin.data` row-extent grant.
- Six main source files move `data/ -> searchaddress/`; five test source files move `data/ -> searchaddress/`.
- Import and reference updates in `di/AddressBookModule.kt`, `di/AppModule.kt`, `di/AutoServiceModule.kt`,
  `mapstate/MapCanvasViewModel.kt`, `mapstate/MapCanvasViewModelSearch.kt`,
  `platform/addressbook/AddressBookSheet.kt`, `platform/map/MapCanvasScreenModalBands.kt`,
  `platform/map/MapCanvasScreenContent.kt`, `platform/map/SearchDialog.kt`,
  `ui/route/RoutePanelViewModel.kt` and the `:app` unit tests that name the moved declarations, including
  `test/SearchHistoryDispatcherRuleTest.kt` comment reference.
- `architecture/src/test/kotlin/com/naviveylin/architecture/DataSearchAddressSplitTest.kt` — new architecture
  case; `StructureReportTest.kt` — row count 60 → 61 and exemptions 8 → 7.

**Rollback:** revert the one commit; the declaration, baseline, moved files, imports and tests move together.

**Surfaces:** Phone, Auto (the addressbook feature is shared).
