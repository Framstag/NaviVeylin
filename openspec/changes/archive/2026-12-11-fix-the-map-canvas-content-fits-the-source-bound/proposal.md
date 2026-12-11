# Proposal — the map canvas content file fits the source bound again

## Why

`app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt` is 1100 lines and the `source-size` row's
bound is 1000 (greater-than), so the row reports one condition against this path (item #1303). Measured on the run's
base `64bdddf3`, not re-derived:

```
$ bash tools/sensors/run.sh --only source-size
source-size: lines=1100 path=app/src/main/java/com/naviveylin/platform/map/MapCanvasScreenContent.kt
source-size: fingerprint=438e43a8b2aa71928b417c848367495bf652c3fbde562c774daf7b2b7db7e208 verdict=violation measurement=1100 issue=1303 action=annotated (still open)
```

**Root cause.** The file carries both the whole body of `MapCanvasScreenContent` (`MapCanvasScreenContent.kt:73`,
855 lines to its closing brace at `:927`) and the two holders that body builds and passes around — `MapDisplayStates`
(`:930`) and `MapDisplayActions` (`:951`, whose actions run to `:1100`) — so every action added to the display surface
lengthens the composable's own file.

**Red test.** `MapCanvasContentSizeTest#theContentFileStaysUnderTheSourceBound` and
`MapCanvasContentSizeTest#theDisplayActionsLiveInTheirOwnFile`, both failing on HEAD: the content file measures 1100
against the registry's 1000, and `MapDisplayActions` is declared in the content file instead of in one of its own.
The XML of that run is `evidence/red.xml` — `tests="2" failures="2" errors="0"`.

**Owning capability.** `map-canvas-screen` — the requirement added below is the shape the screen's content is
declared in.

**Owning guideline section.** `guidelines/Structure.md` §6 "What the suite cannot prove": cohesion and bulk are the
sensor rows' subject, not the suite's, and "a change that splits one quotes its row's figure before and after". This
change does exactly that and owes no edit to the section — it obeys the section's rule instead.

LOOP-ROUTE: guidelines/Structure.md §6

**Surface, counted before the plan was fixed.** `tools/look.sh 'source-size'` names the rule's own text and symbol in
`tools/sensors/metrics/source-size.sh` (2), the row in `tools/sensors/sensors.json`, the cases in
`tools/sensors/tests/sensor-cases.sh` (17) and the mutations in `tools/sensors/tests/sensor-mutations.sh` (2) — none of
which this change touches, because the row already reports the condition correctly. On the other side,
`ctx_grep 'MapCanvasScreenContent|MapDisplayActions|MapDisplayStates'` over `app/src` names one existing case that
reads that file's text: `MapMenuBackOrderComposeTest#the menu band is declared after the chrome band and before the
modal band` (it indexes the three band `zIndex` calls, which stay where they are).

## What Changes

- New file `app/src/main/java/com/naviveylin/platform/map/MapCanvasDisplayActions.kt` holding `MapDisplayStates` and
  `MapDisplayActions` as `internal` classes, with their own imports.
- `MapCanvasScreenContent.kt` keeps the composable and loses those two declarations (lines 928–1100): 1100 → 927
  lines.
- New host case `app/src/test/java/com/naviveylin/platform/map/MapCanvasContentSizeTest.kt` — two cases, the bound
  read from `tools/sensors/sensors.json` rather than repeated.

## Estimate

`surface: 2 app cases added, 1 pinned figure realigned, 0 fixtures realigned, 0 shell suites touched — tools/look.sh 'source-size'`,
against one production file split in two and one test file added. The pinned figure is
`StructureReportTest#greenRunPrintsFigures`, which holds the tree's own `files=` and `extent=` counts and is the one
case the two new source files move — the red run found it before the gate did.
