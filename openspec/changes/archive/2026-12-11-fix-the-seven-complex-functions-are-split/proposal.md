# Proposal — fix-the-seven-complex-functions-are-split

## Why

`kotlin:S3776` (cognitive complexity) holds seven findings at HIGH on the analysis of 2026-12-11T10:27:34Z,
revision `785bba2d` — item #1205, class `improvement`, and the improvement is a non-defect: the rule's row in
`tools/sensors/sensors.json` closes the item when the rule reports no finding at the item's fingerprint, so the
seven functions must come under the allowance the analysis names for each of them:

| file | function | analysis | allowance |
|---|---|---|---|
| `app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt` | `MapCanvasScreenContent` | 60 | 45 |
| `app/src/main/java/com/naviveylin/platform/map/MapCanvasMapBand.kt` | `MapCanvasMapBandContent` | 50 | 45 |
| `app/src/main/java/com/naviveylin/ui/route/RoutePanel.kt` | `RoutePanel` | 48 | 45 |
| `app/src/main/java/com/naviveylin/platform/map/MapRendererRenderPath.kt` | `renderFromTiles` | 24 | 15 |
| `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelFollowWiring.kt` | `wireFollowMode` | 19 | 15 |
| `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelFollowWiring.kt` | `wireFixQuality` | 16 | 15 |
| `app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelRoute.kt` | `segmentScreenBox` | 17 | 15 |

The item's original text ("50 open findings", over 35 files) is stale: commit `00160cf6` ("refactor: the six sonar
maintainability rules are cleared", 2026-12-10 — `git show --stat 00160cf6`) split those files, and the analysis above
is what survives it. The item's recorded decision (`decision: A — work all seven`) states this table
and forbids re-deriving it, so this change takes the seven numbers as given and re-verifies only that the tree still
holds them.

**Root cause (one).** Each of the seven functions is one body carrying every step of its topic, so the constructs the
rule counts — branches, loops, `when` entries, logical sequences and their nesting — accumulate in a single function
instead of sitting in a helper per step. The functions already *have* those steps; they are just not extracted.

**Red case — the tree's own measurement of the rule, and the number it reports at HEAD.** The analyzer's record
leaves the repository, so the tree carries the rule's budget as an architecture case:
`SonarComplexityTest#theSevenReportedFunctionsAreUnderTheirAllowance` counts, per named function, the constructs
`kotlin:S3776` counts, by brace depth. It is the tree's own budget and not the analyzer's number — the analyzer counts
constructs the counter does not, and `RoutePanel` below measures 45 here against the analysis's 48 — so a green case
does not by itself clear the analyzer's finding. On base `1126ac3c` with the production tree untouched, it fails
(`evidence/red-on-head-1126ac3c.xml`, `tests="1" failures="1" errors="0"`, timestamp `2026-12-13T18:32:39Z`) reporting:

```
MapCanvasScreenContent   = 77 > 45
MapCanvasMapBandContent  = 70 > 45
renderFromTiles          = 25 > 15
wireFollowMode           = 23 > 15
wireFixQuality           = 18 > 15
segmentScreenBox         = 17 > 15
RoutePanel               = 45 (at its allowance, analysis 48)
```

**Green case — the same case on this change** (`evidence/green-complexity-1126ac3c.xml`, `tests="1" failures="0"
errors="0"`, timestamp `2026-12-13T21:28:43Z`): every function is at or under its allowance.

LOOP-ROUTE: guidelines/Design.md §12

surface: 1 case added, 0 rewritten, 7 functions split — `tools/look.sh
'MapCanvasScreenContent|MapCanvasMapBandContent|RoutePanel\(|renderFromTiles|wireFollowMode|wireFixQuality|segmentScreenBox'
--files` finds the seven declarations and their call sites in 53 files; the helpers this change adds are `private`
and named by no case, and `tools/look.sh '<helper name>' --files` finds each one only in its own file.

## What changes

Seven extractions and one simplification, each moving steps that already exist and changing no signature:

- `MapCanvasScreenContent` — the lifecycle observer (`mapCanvasLifecycleObserver`), the re-center action, the mode
  toggle and the orientation toggle leave the composable for four private helpers on `MapCanvasViewModel`.
- `MapCanvasMapBandContent` — the scroll-wheel gesture (`handleScrollZoom`) leaves the pointer modifier for a private
  helper; the modifier still takes the event, the helper still decides.
- `RoutePanel` — the card's footer (`RouteCardFooter`) leaves the docked branch for a private composable.
- `renderFromTiles` — the tile fetch-or-render (`cachedOrRenderedTile`) and the tile draw (`drawTile`) leave the loop.
- `wireFollowMode` — the marker's position (`markerPosition`) and the follow gate (`rendersFollowTick`) leave the
  collector.
- `wireFixQuality` — the appear-dwell tick (`completeDwellTickIfDue`) leaves the loop.
- `segmentScreenBox` — the four hand-rolled min/max branches become `minOf`/`maxOf`, which is the same box.

Two seams the decision names are kept byte for byte in behaviour: frame emission (the draw order, the rotation about
the viewport centre and the tile log line are the ones that stood there) and the follow wiring's observation seam
(the same collectors, the same order, the same published values).

## Impact

No requirement is removed and no public API moves. The delta adds one requirement to `architecture-test-suite`: the
maintainability budget is measured per function, and the case that measures it is the red case above. The blast
radius is the seven files plus the new case; `:app:compileMobileDebugKotlin`, `:app:testMobileDebugUnitTest` for the
map, renderer and route-panel classes, and `:architecture:test` were run on this change.
