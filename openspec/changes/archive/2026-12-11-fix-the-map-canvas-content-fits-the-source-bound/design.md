# Design — move the display holders out of the content file

## Root cause

`MapCanvasScreenContent.kt` holds two things that grow for different reasons: the screen's own composable body
(`:73`–`:927`) and the display-animation/pan holders that body builds once and then calls (`MapDisplayStates` `:930`,
`MapDisplayActions` `:951`–`:1100`). The actions side is where the file's growth comes from — every display rule added
to the surface appends a method there — and it has no need of the composable's scope: the two classes already take
what they use as constructor parameters (`viewModel`, `context`, `zoomAnim`, the holders, the canvas size). The file
therefore crossed the row's 1000-line bound while the composable's own body kept the same size.

## The single fix

Declare both classes in `MapCanvasDisplayActions.kt`, in the same package, as `internal` instead of `private` — Kotlin
has no package-private visibility (`guidelines/Structure.md` §6, "a package boundary is a test, never a compiler
error"), and `private` would put them out of the content file's reach. Nothing else moves: no line of either class
changes, no call site changes (`MapCanvasScreenContent.kt:403` and `:416` construct them exactly as before), and the
three band compositions the back-handler order depends on stay in the content file where
`MapMenuBackOrderComposeTest` reads them.

The imports the new file needs are the ones those two classes used from the content file's header:
`android.content.Context`, `android.util.Log`, `androidx.compose.runtime.MutableState`,
`androidx.compose.ui.geometry.Offset`, `androidx.compose.ui.graphics.ImageBitmap`, `androidx.compose.ui.unit.IntSize`,
`com.naviveylin.core.follow.ZoomAnimation`, `com.naviveylin.core.follow.ZoomWalk`,
`com.naviveylin.core.geometry.OverrunWindow` and `com.naviveylin.feature.map.PanWindowRules`. `MapCanvasViewModel`,
`zoomAnimationAnchor`, `MAP_CANVAS_SCREEN_TAG`, `PAN_RENDER_REQUEST_THROTTLE_MS` and `PAN_DIAGNOSTICS_ENABLED` are
`internal` members of the same package and need no import.

## Blast radius

- One file split in two, plus one test file added. `architecture/structure.tsv` is unchanged: the new file lands in
  the `com.naviveylin.platform.map` row the content file is already in, and that row's extent is a named baseline
  entry (`architecture/baseline.tsv:92`, `row app com.naviveylin.platform.map row-extent platform-map-split`), so the
  split neither adds a row nor changes the count a red run reports.
- No behaviour changes: the moved code is byte-identical apart from `private class` → `internal class`.
- The `source-size` row's figure for this path goes 1100 → 927; the row's other two conditions
  (`osmscout-client-java/.../BasemapManager.java` 1057, `auto/.../NavigationSession.kt` 1005) are not this item's and
  stay.

## Rollback

Revert the commit: the two files return to one, and the row's condition returns with it. Nothing else in the tree
depends on the file boundary — no case, no declaration row, no baseline entry names it.

## Alternatives the evidence eliminated

- **Do nothing.** The row stays red on this path, and the growth mechanism — an action appended to a holder that
  shares the composable's file — is untouched.
- **Split the composable's own body into smaller composables.** The body is 855 lines of locals and nested bands; the
  cut would have to move state holders across function boundaries and rewire the band composition order that
  `MapMenuBackOrderComposeTest` asserts. It is a second, unproven change, and the item needs 100 lines, not 855.
- **Raise the row's bound or exempt the path.** A bound raised to fit the file is not a bound; and an exemption would
  keep the growth the row exists to report.

## Proof

The red case is the source-shape case the delta names: `MapCanvasContentSizeTest` reads the file and the registry and
fails on HEAD (1100 against 1000; `MapDisplayActions` declared in the content file). The revert-check removes the
production half of the fix — the two classes move back — and the case fails again for the named reason.
