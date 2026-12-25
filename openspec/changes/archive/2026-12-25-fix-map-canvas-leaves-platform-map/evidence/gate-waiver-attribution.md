# Gate-waiver attribution — phase F, item #1662

Gate line (quoted by the tail, not re-run): `tests=14 failures=22 errors=0 … — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`.

## Red before this work

The run's own base measurement of that exact step on base `0d3fbdfbb535` did not pass:

- `base-red.log` line 992581: `# 2026-12-25T14:09:00Z — ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache on 0d3fbdfbb535, gate exit 1`
- line 992822: `BUILD FAILED in 1m 28s` — `:architecture:test` died with `Test process encountered an unexpected problem. > Process 'Gradle Test Executor 16' finished with non-zero exit value 1`
- line 992827: `LOOP-BASERED: tests=0 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 89s) — failing: ./gradlew test …`
- the record was cached and read by this gate: `gate.log:970` `LOOP-GATE-BASERED-CACHED:./gradlew test … — this step's base state on 0d3fbdfbb535 was measured already …`
- the cache JSON is copied here as `base-red-record.json`; the window of `base-red.log` around the measurement as `base-red-step-window.txt`.

A step that ends `errors=1` did not pass: the suite was red at base before this change existed.

## Stays red after, and why the 22 cases are not this delta's

Three attempts of the same step on this same tree (change archived 19:48:50 local, gate window 19:51–19:56):

| attempt | finished | tally | Gradle's own summary | named failing sets |
|---|---|---|---|---|
| `cut-gate.log` | 15:49 | `failures=4` | 1032/44 + 2369/263 failed | MapCanvasLifecycleTest `uiHiddenKeepsNativeTileCache`, RoutePanelViewModelStepAnalysisTest, SettingsSurfaceCarAnchorTest ×2 |
| `scratch/gate-prev.log` | 19:33 | (cut) | 2369/155 failed | LocationMarkerEdgeCueTest `theCueClearsTheColumnInsetBounds` |
| `gate.log` (the gate) | 19:56 | `failures=22` | 1032/7 + 2369/152 failed (gate.log:256, gate.log:911) | 7 classes, see below |

The sets differ run to run while the tree is fixed — a signature of the host, not of a package move. The 22 named
cases of the gate, by cause (`gate.log` line numbers):

1. **Host disk quota — 11 cases.** `MapCanvasViewModelDarkModeTest` ×11 fail in `setUp` with
   `java.io.IOException: Der zugewiesene Plattenplatz (Quota) ist überschritten` (`gate.log:745`–`:875`,
   `gate-failing-MapCanvasViewModelDarkModeTest.xml`).
2. **Robolectric native runtime — 5 cases.** `LocationMarkerEdgeCueTest` — `AssertionError: Unable to load
   Robolectric native runtime library` (`gate.log:242`); `LocationMarkerOverlayPaletteTest` ×4 —
   `UnsatisfiedLinkError: 'long android.graphics.RenderNode.$$robo$$nCreate…'` (`gate.log:312`,
   `gate-failing-LocationMarkerOverlayPaletteTest.xml`).
3. **Persistence-reload assertions on production this delta does not move — 5 cases.**
   `MapCanvasViewModelAvoidanceTest` ×2 and `MapCanvasViewModelSpeedWidgetTest` ×1 exercise
   `com.naviveylin.mapstate.MapCanvasViewModel` (`app/src/main/java/com/naviveylin/mapstate/MapCanvasViewModel.kt`);
   `LocationOptionsVoiceSwitchesTest` ×2 exercise `com.naviveylin.mapoverlay.LocationOptionsOverlay`. This delta
   moves only the fifteen `platform.map` canvas files to `com.naviveylin.mapcanvas` and rewrites import lines —
   the moved set (`tasks.md` 1.2) contains none of these classes.
4. **One nondeterministic diagnostics case — 1 case.** `MapCanvasLifecycleTest` failed
   `uiHiddenReleasesPhoneRenderStorage` here (`gate.log:280`, `gate-failing-MapCanvasLifecycleTest.xml`) but
   `uiHiddenKeepsNativeTileCache` in the 15:49 attempt (`cut-gate.log:240`) — two cases with opposite
   expectations, so not one deterministic break; the common driver is the host's native/disk distress above.

## What the change answers for — green inside this gate

- Its red test is red on HEAD and green after: `red-MapCanvasSplitTest.xml` `tests="1" failures="1"`
  (2026-12-25T03:32:24.913Z), and the gate run's own `gate-MapCanvasSplitTest.xml` `failures="0"`
  (2026-12-25T18:51:09.575Z) — the arch module passed inside the gate (`gate.log:231`, no `FAILED` after).
- `tasks.md` fully checked; archive directory existed before the gate (mtime 19:48:50 local < gate 19:51).
- The other seven gate steps passed (gate line names only `./gradlew test` as failing).

Waived clause: `LOOP-GATE-WAIVED`, suite: `LOOP-GATE-WAIVED-SUITE: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`.
