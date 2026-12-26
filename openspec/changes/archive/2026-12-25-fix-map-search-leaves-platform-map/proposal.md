# Proposal — the map-search surface leaves com.naviveylin.platform.map for its own declared package

## Why

Item #1663 reports that the phone search surface lives inside `com.naviveylin.platform.map`: the dialog,
its result rows and the candidate picker are Compose UI for one question — what the person searched for and
what came back — while the package is named for the map and measures 20 production files after the map-state
and map-overlay splits (items #1661, #1664), against the `ROW_EXTENT_CEILING` of 15. The five files are Android/Compose-bound, so
their declared kind is `platform`.

The five files are `SearchDialog.kt`, `SearchDialogPoiResults.kt`, `SearchRowIcon.kt`,
`SearchRowResolvers.kt` and `CandidatePickerSheet.kt`. The red case is
`architecture/src/test/kotlin/com/naviveylin/architecture/MapSearchSplitTest.kt#mapSearchHalfLeavesPlatformMapForItsOwnDeclaredPackage`:
on HEAD it fails because `com.naviveylin.searchsurface` is undeclared and the five files still sit in
`com.naviveylin.platform.map` (`evidence/red-MapSearchSplitTest.xml`, `tests="1" failures="1"`).

## What Changes

- Move the five production files from `app/src/main/java/com/naviveylin/platform/map/` to
  `app/src/main/java/com/naviveylin/searchsurface/`, and change their `package` declaration to
  `com.naviveylin.searchsurface`.
- Declare `app  com.naviveylin.searchsurface  platform  -  concept,port,feature/map,feature/search` in
  `architecture/structure.tsv` beside the remaining `com.naviveylin.platform.map` row, and record the
  migration in the comment block. The row set goes 62 → 63 — one row split into two, not a row added.
- Rewrite imports and fully qualified references in every caller: the remaining `platform.map` source
  (`MapCanvasScreenModalBands.kt`), `ui.route.RoutePanelSearch`, and the `:app` unit tests that stay in
  their source packages. `SearchDialogPoiResults.kt` imports `MiniMap` and `verifiedAreaFit` from the
  remaining `platform.map` row it still needs.
- Add `architecture/src/test/kotlin/com/naviveylin/architecture/MapSearchSplitTest.kt` asserting the new row
  and the five files' package, update `StructureReportTest`'s declaration row figure 62 → 63, and update
  `MapStateSplitTest`'s and `MapOverlaySplitTest`'s remaining `platform.map` counts 20 → 15.

No behaviour changes: the move keeps every class, function and signature, and no manifest, resource, Gradle
or native-boundary file changes. `com.naviveylin.platform.map` falls from 20 to 15 production files — at the
15-file ceiling, so its stale row-extent grant is deleted from `architecture/baseline.tsv`; the new
`com.naviveylin.searchsurface` row holds 5 files, under the ceiling, with no exemption. No spec delta is written and `skip_specs: true` is set in
`.openspec.yaml`, because the change merges nothing into a shipped capability's contract. No guideline body
changes: `guidelines/Structure.md` §3 forbids a document enumerating a package, so the declaration row is the
only machine-readable copy and `guidelines/UIPhone.md` §6a can point at the declared row.

## Impact

- Declaration: `architecture/structure.tsv` (one new row and its comment).
- Baseline: `architecture/baseline.tsv` (the stale `platform.map` row-extent grant deleted).
- Moved sources: `app/src/main/java/com/naviveylin/searchsurface/*.kt` (five files).
- Import updates: `app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenModalBands.kt`,
  `app/src/main/java/com/naviveylin/ui/route/RoutePanelSearch.kt`, and thirteen `:app` unit-test files in
  `com.naviveylin.platform.map`.
- Architecture tests: new `MapSearchSplitTest.kt`; `StructureReportTest.kt`, `MapStateSplitTest.kt` and
  `MapOverlaySplitTest.kt` updated for the new row count, the exemption count and the remaining extent.
- Routing repair: `tools/doc-routes.json` routes the `Backlog.md` §3 open-container rule the base added
  without a glob.

LOOP-ROUTE: guidelines/Structure.md §5
