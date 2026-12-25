# Proposal — the map-source domain leaves com.naviveylin.data for its own declared package

## Why

Item #1656 reports that the map-source mechanism lives inside `com.naviveylin.data`, a declared row of 30
production files whose package name names no domain, so the answer to "where does the app decide which map it
shows" is a package named after nothing. The package-extent sensor measured `com.naviveylin.data` at 30
production files over the 15-file ceiling (issue #1626, grant `row app com.naviveylin.data row-extent
data-package-split` in `architecture/baseline.tsv`), and the package-blob sensor measured the row as one
connected component of 1.000 (issue #1636).

The nine files that carry the map-source mechanism are `MapSourceRegistry.kt`, `MapSourceSwitcher.kt`,
`MapSourceSwitchUseCase.kt`, `MapStorageManager.kt`, `MapUpdates.kt`, `StoredMapUpdate.kt`,
`MapDataRegistrar.kt`, `BasemapRegistrar.kt` and `BasemapDataFormat.kt`. They answer the availability, the
choice, the storage, the update and the registration of one thing, and they are bound to Android and
libosmscout (`android.content.Context`, `android.util.Log`, `com.framstag.libosmscout.client` and
`com.naviveylin.core.runtime`), so the platform kind is the one their imports permit.

## What Changes

- Move the nine production files from `com.naviveylin.data` to `com.naviveylin.mapsource`, and declare
  `app  com.naviveylin.mapsource  platform  -  concept,port` in `architecture/structure.tsv` beside the
  remaining `com.naviveylin.data` row. The row set goes 58 → 59 — one row split into two.
- Rewrite imports in every caller: the DI module, `NaviVeylinApp`, the map-manager platform package, the
  remaining `com.naviveylin.data` files (`SettingsStorage`, `StartMapResolver`) and the unit tests that
  reference the moved declarations.
- Add `architecture/src/test/kotlin/com/naviveylin/architecture/DataMapsourceSplitTest.kt` asserting the new
  row and the nine files' package, and update `StructureReportTest`'s row count 58 → 59.
- `MapSourceSettings.kt` stays in `com.naviveylin.data` with the settings child, so the two children keep
  the file boundary and share only the port vocabulary rather than moving one file between them.

No behaviour changes: the move keeps every class, function and signature, and no manifest, resource, Gradle
or native-boundary file changes. No spec delta is written and `skip_specs: true` is set in `.openspec.yaml`,
because the change merges nothing into a shipped capability's contract.

## Impact

- Declaration: `architecture/structure.tsv` (one new row and its comment).
- Moved sources: `app/src/main/java/com/naviveylin/mapsource/*.kt` (nine files); import updates in
  `app/src/main/java/com/naviveylin/data/`, `app/src/main/java/com/naviveylin/di/MapDownloadModule.kt`,
  `app/src/main/java/com/naviveylin/NaviVeylinApp.kt`,
  `app/src/main/java/com/naviveylin/platform/mapmanager/`, and their `:app` test sources.
- Test: `architecture/src/test/kotlin/com/naviveylin/architecture/DataMapsourceSplitTest.kt` added and
  `StructureReportTest.kt`'s row figure updated.
- Rollback: revert the one commit; the declaration, moved files and imports move together.
