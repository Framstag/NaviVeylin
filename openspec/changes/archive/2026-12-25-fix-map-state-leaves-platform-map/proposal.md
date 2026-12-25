# Proposal — the map-state half leaves com.naviveylin.platform.map for its own declared package

## Why

Item #1661 reports that `com.naviveylin.platform.map` holds 44 production files against the
`ROW_EXTENT_CEILING` of 15 (`tools/sensors/metrics/package-cohesion.sh`), and 38 of the 44 are one connected
component — cohesion 0.864 against a bound of 0.85. One package holds the map's render surface, its state
holder and its overlays, and nothing separates them.

The ten files that hold the screen's state are `MapCanvasUiState.kt`, `MapCanvasViewModel.kt` and its eight
parts (`MapCanvasViewModelCamera.kt`, `MapCanvasViewModelFollow.kt`, `MapCanvasViewModelFollowWiring.kt`,
`MapCanvasViewModelMapInit.kt`, `MapCanvasViewModelPoi.kt`, `MapCanvasViewModelRoute.kt`,
`MapCanvasViewModelSearch.kt`, `MapCanvasViewModelSettings.kt`). They answer one question — what the screen
shows right now — and everything else in `platform.map` reads them rather than the other way round, which is
what makes them separable first. They are Android-bound (`androidx.lifecycle.ViewModel`, Compose state and
libosmscout types), so their declared kind is `platform`.

The red case is
`architecture/src/test/kotlin/com/naviveylin/architecture/MapStateSplitTest.kt#mapStateHalfLeavesPlatformMapForItsOwnDeclaredPackage`:
on HEAD it fails because `com.naviveylin.mapstate` is undeclared and the ten files still sit in
`com.naviveylin.platform.map` (`evidence/red-MapStateSplitTest.xml`, `tests="1" failures="1"`).

## What Changes

- Move the ten production files from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/mapstate/`, and change their `package` declaration to
  `com.naviveylin.mapstate`.
- Declare `app  com.naviveylin.mapstate  platform  -  concept,port` in `architecture/structure.tsv` beside the
  remaining `com.naviveylin.platform.map` row, and record the migration in the comment block. The row set
  goes 59 → 60 — one row split into two, not a row added.
- Rewrite imports and fully qualified references in every caller: the remaining `platform.map` sources, the
  `:app` unit tests that stay in their source packages, the `:app` DI and support tests, and the comments that
  name the moved class. The moved sources import the remaining `platform.map` declarations they still need.
- Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapStateSplitTest.kt` asserting the new row
  and the ten files' package, and update `StructureReportTest`'s declaration row figure 59 → 60 and
  `SonarComplexityTest`'s two moved file paths.

No behaviour changes: the move keeps every class, function and signature, and no manifest, resource, Gradle
or native-boundary file changes. `com.naviveylin.platform.map` falls from 44 to 34 production files and keeps
its row-extent grant because it is still over the 15-file ceiling; the new `com.naviveylin.mapstate` row holds
10 files, under the ceiling, with no exemption. No spec delta is written and `skip_specs: true` is set in
`.openspec.yaml`, because the change merges nothing into a shipped capability's contract.

## Impact

- Declaration: `architecture/structure.tsv` (one new row and its comment).
- Moved sources: `app/src/main/java/com/naviveylin/mapstate/*.kt` (ten files).
- Import updates: `app/src/main/java/com/naviveylin/platform/map/`, `app/src/main/java/com/naviveylin/feature/share/SharedLocationHandler.kt`,
  and the `:app` unit tests under `app/src/test/java/com/naviveylin/platform/map/`,
  `app/src/test/java/com/naviveylin/ui/settings/`, `app/src/test/java/com/naviveylin/di/`,
  `app/src/test/java/com/naviveylin/ui/route/` and `app/src/test/java/com/naviveylin/test/`.
- Tests: `architecture/src/test/kotlin/com/naviveylin/architecture/MapStateSplitTest.kt` added,
  `StructureReportTest.kt` and `SonarComplexityTest.kt` updated.
- Rollback: revert the one commit; the declaration, moved files and imports move together.
