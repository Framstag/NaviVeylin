# Design — fix-the-seven-complex-functions-are-split

## Root cause

`kotlin:S3776` counts, per function, every branch, loop, `when` entry and logical sequence, each with its nesting
level. The seven functions the analysis names are each one body that carries every step of their topic: the map
screen's lifecycle, its mode actions and its overlay layout; the map band's gesture seams; the route card's card and
footer; the render path's fetch-render-draw; the follow wiring's per-fix decisions; the fix-quality loop's dwell
tick; and the segment box's corner projection. The steps exist as steps, but they are inline, so their constructs
are summed in one function instead of being counted in a helper of their own.

## The fix

Seven mechanical extractions and one simplification, all inside the same file as the function they leave:

| function | leaves as | the helper's own count |
|---|---|---|
| `MapCanvasScreenContent` | `mapCanvasLifecycleObserver`, `recenterForCurrentMode`, `toggleModeForCurrentMode`, `toggleOrientationForMode` | each small; the `when` bodies land at nesting 0 |
| `MapCanvasMapBandContent` | `handleScrollZoom` | four decisions at nesting 0 |
| `RoutePanel` | `RouteCardFooter` | one branch and one `else` |
| `renderFromTiles` | `cachedOrRenderedTile`, `drawTile` | fetch: two branches; draw: two `if (rotated)` |
| `wireFollowMode` | `markerPosition`, `rendersFollowTick` | position: two branches; gate: none |
| `wireFixQuality` | `completeDwellTickIfDue` | one branch, two logical operators |
| `segmentScreenBox` | — the four min/max branches become `minOf`/`maxOf` | — |

The extractions preserve evaluation order: each helper is called where its block stood, takes the values the block
read, and returns the value the block set. Three seams are deliberately left where they are, because a mis-ordered
move changes a frame and no unit test names it (the item's decision says the same):

- **Frame emission.** `drawTile` is called after `ensureActive()` and after the tile is in hand, and the draw order —
  `canvas.save()`, rotate about the viewport centre, `geoToScreen`, `drawBitmap`, `restore` — is the order that
  stood in the loop. The rotation is still about `(width / 2, height / 2)` of the frame, not about a tile corner.
- **The follow wiring's observation seam.** `wireFollowMode` still subscribes to `locationService.location` in the
  same collector, and `nonFollowTick`/`followTick` are still called in the same order with the same arguments; only
  the two value derivations moved into pure helpers.
- **The route card's bounds.** `RouteCardFooter` takes the same `modifier` the `StoppedActions` call carried and is
  composed at the same point in the same `Column`; `bodyActions(true)` is still called from the `else` branch.

## Blast radius

Seven production files and one new test file. No signature of any composable, ViewModel entry point or renderer
method changes; the helpers are `private` to their file. The `MapRendererRenderPath` extraction keeps the renderer's
`Bitmap`/`Canvas` usage identical, including the cached bitmap being drawn, not copied.

## Alternatives the evidence eliminated

- **Re-price the rule's allowances in the case.** The analysis is the owner's record and the item's decision names
  the numbers; a budget written to fit the tree would measure nothing.
- **Only extract from the three largest functions.** The four small findings are over their own allowance (24, 19,
  16, 17 against 15) and the item's row closes on the rule at its fingerprint, not on the total.
- **Suppress the rule or baseline the findings.** The row has no baseline (`Baseline: none recorded`) and the six
  sibling rules of `00160cf6` were cleared by refactor, not suppression.
- **A detekt/ktlint complexity gate instead of the Sonar record.** No host step measures Kotlin cognitive
  complexity (`tools/look.sh 'detekt|ktlint|CognitiveComplexity' --files` finds none), so a second analyzer would
  disagree with the only number the item is measured by.

## Rollback

Revert the change directory and the eight files it touches; no data, migration or configuration is involved, and the
helpers are private, so a revert cannot leave a dangling reference outside those files.

## Verification

- `architecture:test --tests SonarComplexityTest` red on the base (`evidence/red-on-head-1126ac3c.xml`) and green on
  this change (`evidence/green-complexity-1126ac3c.xml`).
- `:app:compileMobileDebugKotlin` and the focused map/renderer/route-panel unit tests on this change.
- The gate (`./tools/loop/gate.sh`) runs the mobile and automotive compiles and the full unit suite.
