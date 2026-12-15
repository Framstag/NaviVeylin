# Tasks — fix-the-seven-complex-functions-are-split

The delta adds one requirement to `architecture-test-suite` — "The maintainability budget is measured per function"
— and every task below verifies against it. The rule itself is the item's: `kotlin:S3776` at the item's fingerprint
`1272308f81126999821b24b18885a88ed96c02e63053fb26a9f3ffbea3e5b263`, measured by
`tools/sensors/metrics/sonar-maintainability.sh`.

## 1. Before the split — the number the delta must move

- [x] 1.1 Verify the item's table against the tree: the seven functions above are the ones the item's recorded
  decision names, and each is above its allowance by the tree's own counter. Written into the case's failure
  message and cited in `proposal.md`. Parent: `architecture-test-suite` — "The maintainability budget is measured per
  function".
- [x] 1.2 Take the red run with the rule's own measurement:
  `./gradlew :architecture:test --tests 'com.naviveylin.architecture.SonarComplexityTest' -PforceTests
  --no-build-cache` on base `1126ac3c` → `tests="1" failures="1" errors="0"`, timestamp `2026-12-13T18:32:39Z`,
  reporting `77 / 70 / 45 / 25 / 23 / 18 / 17` against `45 / 45 / 45 / 15 / 15 / 15 / 15`, with `RoutePanel` at 45
  here and 48 in the analysis — the tree's counter runs lower than the analyzer for that one
  (`evidence/red-on-head-1126ac3c.xml`). Parent: the same requirement — the case fails while a named function is over
  its allowance.

## 2. The split

- [x] 2.1 `MapCanvasScreenContent.kt`: the lifecycle observer, the re-center action, the mode toggle and the
  orientation toggle move to `mapCanvasLifecycleObserver`, `recenterForCurrentMode`, `toggleModeForCurrentMode` and
  `toggleOrientationForMode`. Verification: `:app:compileMobileDebugKotlin` and the case's
  `MapCanvasScreenContent` line under 45.
- [x] 2.2 `MapCanvasMapBand.kt`: the scroll-wheel gesture moves to `handleScrollZoom`, which the pointer modifier
  still calls with the event it took. Verification: compile plus the case's `MapCanvasMapBandContent` line under 45.
- [x] 2.3 `RoutePanel.kt`: the card's footer moves to `RouteCardFooter`; the `StoppedActions` modifier and the
  `bodyActions(true)` call are the ones that stood there. Verification: compile plus the case's `RoutePanel` line at
  or under 45.
- [x] 2.4 `MapRendererRenderPath.kt`: the tile fetch-or-render and the tile draw move to `cachedOrRenderedTile` and
  `drawTile`; the rotation about the frame centre and the tile log line are unchanged. Verification: compile plus
  `TileCacheRenderTest`, `MapRendererRotatedRenderTest` and the case's `renderFromTiles` line under 15.
- [x] 2.5 `MapCanvasViewModelFollowWiring.kt`: the marker position and the follow gate move to `markerPosition` and
  `rendersFollowTick`; the appear-dwell tick moves to `completeDwellTickIfDue`. Verification: compile plus
  `MapCanvasViewModelFollowModeTest` and the two allowance lines under 15.
- [x] 2.6 `MapCanvasViewModelRoute.kt`: the four min/max branches of `segmentScreenBox` become `minOf`/`maxOf`.
  Verification: compile plus the case's `segmentScreenBox` line under 15.

## 3. The budget as a shipped requirement

- [x] 3.1 Add the requirement to `specs/architecture-test-suite/spec.md`, with one scenario whose **Case** is the
  case that measures it.
- [x] 3.2 Run the case green on the change: `tests="1" failures="0" errors="0"`, timestamp `2026-12-13T21:28:43Z`
  (`evidence/green-complexity-1126ac3c.xml`), every function is at or under its allowance. Re-taken after review
  round 1's finding narrowed the requirement and the class note; the case's assertions are unchanged.
- [x] 3.3 Run the focused suites the split touches — `:app:testMobileDebugUnitTest --tests '*MapCanvasViewModel*'
  --tests '*MapRenderer*' --tests '*RoutePanel*' --tests '*TileCache*' -PforceTests --no-build-cache` — green.

## 4. The gate

- [x] 4.1 Hand the completed change to the project's gate, which is run once for the item (`./tools/loop/gate.sh`); its
  `LOOP-GATE:` line is the gate's own and the mobile and automotive compiles and the full unit suite are the gate's,
  not a second copy of them. Review round 1 found the shipped requirement overstated what the case proves; the
  tree the continuation left after that fix is gated again, and its `LOOP-GATE:` line is the item's.
