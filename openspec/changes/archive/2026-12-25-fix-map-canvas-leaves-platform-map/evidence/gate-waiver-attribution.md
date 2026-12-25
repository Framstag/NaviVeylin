# Gate-waiver attribution — phase F, item #1662

Gate line (quoted by the tail, not re-run): `tests=67 failures=27 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly
--no-build-cache 322s, … ) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — base-red:
tools/check-rule-routes.sh:1, tools/tests/check-rule-routes-selftest.sh:1` (this gate: run=2913051, base
`30ff5662573d97e77adebefe09caac69284d2d12`, tree `head=6595731433b5f4a2b6130f5085b3377eeebe6485`; log copied here as
`gate4-gate.log`, tally as `gate4-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml`). The two
`check-rule-routes` steps were subtracted by the gate itself as base-red and are not charged here. The one step
charged is the Gradle suite below.

## Red before this work

The run's own base measurement of that exact step on base `30ff5662573d` did not pass: 20 failing cases on the clean
base, recorded in the cache the gate itself read (`gate4-gate.log:1138`
`LOOP-GATE-BASERED-CACHED:./gradlew test … read from …-_gradlew_test…-30ff5662….json`), copied here as
`base-red-record-30ff5662.json` (cases: `StructureDeclarationTest` ×7, `StructureHookTest` ×2, `StructureReportTest`,
`StructureScopeTest` ×4, `GateSuiteListTest`, `DataMapsourceSplitTest`, `DataSearchAddressSplitTest`,
`MapOverlaySplitTest`, `MapsourceSplitTest`, `MapStateSplitTest`). The suite was red on the base before this change
existed, and it is red again after it.

## The same fixed tree failed three gates today, with a different set each time

`LOOP-GATE-BASE 30ff566` / `head=6595731` is identical in every log — the bytes the delta contributes cannot change
between runs, yet the failures do:

| gate | finished (local) | gate tally | Gradle's own summary | signature in its log |
|---|---|---|---|---|
| earlier gate (files `gate-*`, `gate-failing-*`, copied 20:06) | 19:56 | `failures=22` | 1032/7 + 2369/152 | disk-quota `IOException` ×11 in `MapCanvasViewModelDarkModeTest.setUp` |
| `cut-gate.log` (run=1601187) | 21:16 | (log kept) | 1032/37 + 2369/260 | `java.lang.AssertionError: Unable to load Robolectric native runtime library` (`cut-gate.log:232`) |
| **this gate** (run=2913051) | 22:07 | `failures=27` | 1032/7 + 2369/155 | disk-quota `IOException` ×13 (`gate4-gate.log:261, :295, :824–:954`) |

## The 27 named cases of this gate, by cause (`gate4-gate.log` line numbers)

1. **Host disk quota — 11 named cases directly, 13 quota messages in all.** `MapCanvasViewModelDarkModeTest` ×11
   fail in `setUp` with `java.io.IOException: Der zugewiesene Plattenplatz (Quota) ist überschritten`
   (`:823`–`:954`, evidence `gate4-failing-…MapCanvasViewModelDarkModeTest.xml`); the same exception is the
   `Caused by:` under `LocationMarkerEdgeCueTest` (`:261`) and `CompassNeedleStrokeTest` (`:295`), and it also sits
   in the untouched package's `gate4-failing-…mapmanager.MapManagerSourceLabelTest.xml`.
2. **Robolectric native runtime — 4 named cases.** `LocationMarkerOverlayPaletteTest` ×4 —
   `UnsatisfiedLinkError: 'long android.graphics.RenderNode.$$robo$$nCreate…'` (`:391` …,
   evidence `gate4-failing-…LocationMarkerOverlayPaletteTest.xml`); the 21:16 gate failed a class of this same
   suite at runner setup with `Unable to load Robolectric native runtime library` (`cut-gate.log:232`).
3. **Persistence read-back assertions whose write the quota swallowed — 8 named cases.**
   `MapCanvasViewModelLongPressTimeoutTest` ×2 (`expected:<900> but was:<500>`, `expected:<250> but was:<500>`),
   `MapCanvasViewModelSpeedWidgetTest` (`expected:<12> but was:<5>` — *survives reload*),
   `MapCanvasViewModelNavEndRestoreTest`, `MapCanvasViewModelAvoidanceTest` ×2, `LocationOptionsVoiceSwitchesTest`
   ×2 — every message is a configured value read back as its default, i.e. the settings-file write never landed.
   Their subjects are `com.naviveylin.mapstate.MapCanvasViewModel` and `com.naviveylin.mapoverlay.LocationOptionsOverlay`;
   neither is in the moved set (`tasks.md` 1.2), and an import rewrite cannot change a persisted value at runtime.
4. **One nondeterministic diagnostics case — 1 named case.** `MapCanvasLifecycleTest.uiHiddenReleasesPhoneRenderStorage`
   asserts on `DiagnosticsLog.readEntries()` of a log **file** (test line 170) — the same file writes the quota
   breaks — and the 21:16 gate on this identical tree failed the *opposite* method of the same class
   (`uiHiddenKeepsNativeTileCache`, `cut-gate.log:231`): not one deterministic break.
5. The remaining named cases (`LocationMarkerEdgeCueTest` ×2, `CompassNeedleStrokeTest`) carry the quota exception
   above; `EdgeCue` also flips between gates (`theCueClearsTheColumnInsetBounds` failed the 19:56 gate,
   `theCueSitsOnTheEdgeTowardTheVehicle` this one).

Gradle's per-class failing set (item dir `gate4-failing-*.xml`, ~30 classes) additionally spans packages this diff
never edits: `platform.mapmanager`, `ui.settings`, `ui.route`, `ui.navigation` — production the base itself carries.

## What the change answers for — green inside this gate

- Its red test is red on HEAD and green after: `red-MapCanvasSplitTest.xml` `tests="1" failures="1"`
  (2026-12-25T03:32:24.913Z) and `green-MapCanvasSplitTest.xml` `tests="1" failures="0"`; in **this** gate the
  architecture suite ran clean (`gate4-gate.log:228 > Task :architecture:test`, no `com.naviveylin.architecture`
  class among the gate's failures — no `gate4-failing-com.naviveylin.architecture*` exists).
- `./gradlew :app:assembleMobileDebug --no-build-cache` green in this gate; every shell step green except the two
  the gate itself subtracted as base-red.
- `tasks.md` fully checked (1.1–2.4 `[x]`), archived before the gate (2.4: "Done before the gate").

Waived clause: `LOOP-GATE-WAIVED`, suite: `LOOP-GATE-WAIVED-SUITE: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache`.
