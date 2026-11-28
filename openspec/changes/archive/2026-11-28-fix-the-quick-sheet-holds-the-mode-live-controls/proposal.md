# Fix: the quick sheet holds only the mode's live controls, from one state object

## Why

The quick sheet is the map's gear button. The shipped spec bounds it to the current mode's live controls and
the entry row (`openspec/specs/settings-surface/spec.md:8`: auto-zoom and orientation in FREE_DRIVE and
NAVIGATION, orientation only in BROWSE, the settings entry row in every state, "no other setting control").
The tree does not: `LocationOptionsSheetContent` rendered every persisted setting of the map — keep screen on,
lane hints, the voice and GPS-announcement switches, the overspeed slider, the long-press slider, dark mode, the
ambient-sensitivity choice, render mode, map style and the POI-symbol switch — 5 switches and 2 sliders in
FREE_DRIVE, so a driver scrolls past fourteen rows to reach auto-zoom. Measured in the base copy of the file
(`/tmp/overlay-base.kt`, not retained): `grep -c 'Switch('` → 5, `grep -c 'Slider('` → 2; the change's sheet
carries 1 switch.

- **root cause** — the sheet enumerated the settings it knew instead of the controls the mode reads on every
  frame, and the parameter list that carried them was written twice: once as the overlay's 34 parameters
  (`LocationOptionsOverlay.kt`), once as the sheet content's copy (`LocationOptionsOverlay.kt:208` in the base
  tree), then passed by name from three call sites in `MapCanvasScreenChromeBand.kt:152`, `:263`, `:408`.
- **red case** — `LocationOptionsSheetTest#browseShowsOrientationOnly` fails once the production guard is
  mutated (`val driving = true`, i.e. BROWSE renders the driving group): XML `tests="3" failures="1"`,
  2026-11-28T20:35:29Z, `evidence/red-mutation-LocationOptionsSheetTest.xml`; restored, the same three cases
  pass (`tests="3" failures="0"`, `evidence/green-LocationOptionsSheetTest.xml`). On the base commit the class
  cannot compile: the `QuickSheetState` it names does not exist there — which is why the falsification is a
  mutation of the guard rather than a run against the base file.
- **owning requirement** — `settings-surface`, "The quick sheet holds only the current mode's live controls"
  (`openspec/specs/settings-surface/spec.md:8`), whose three scenarios carried `Case: none` and now name the
  cases that prove them.
- **owning guideline** — `guidelines/UI.md` §9 (`guidelines/UI.md:159`), which said the three-state dark-mode
  preference lives "in the on-map settings sheet"; it lives on the settings surface now.

LOOP-ROUTE: guidelines/UI.md §9

## What changes

- `LocationOptionsOverlay` takes one `QuickSheetState` (`LocationOptionsOverlay.kt:53`) — mode, the two
  orientation writers, auto-zoom and its writer — plus the existing `onOpenSettings` callback.
- `LocationOptionsSheetContent` (`:128`) renders the mode header, the mode-live group and the entry row
  (`:237`) and nothing else; the eleven moved rows are deleted, and they already live on the settings surface
  (`app/src/main/java/com/naviveylin/ui/settings/specs/MapTopic.kt:62` map-style, `:76` poi-symbols, `:88`
  dark-mode, `:102` ambient-sensitivity, `:121` render-mode, `:133` keep-screen-on, `:145`
  long-press-timeout; `HintsTopic.kt` carries the announcement rows), so no setting loses its editor.
- The three call sites pass the state object instead of 34 arguments.
- New `LocationOptionsSheetTest` — `#theSheetHoldsOnlyAutoZoomOrientationAndTheEntryRow` (`:43`),
  `#browseShowsOrientationOnly` (`:63`), `#nothingElseLeaksIntoTheSheet` (`:77`).
- `LocationOptionsOverlayComposeTest` keeps its four mode cases (`:43`, `:55`, `:67`, `:76`) and loses the
  twelve that asserted rows now on the surface.
- `guidelines/UI.md:159` names the surface as the dark-mode editor.

**Not touched** — `app/src/test/java/com/naviveylin/ui/map/LocationOptionsVoiceSwitchesTest.kt` stays as it is:
its two cases prove `AppSettings` persistence, not the sheet's rows.

## Impact

Phone UI only; no data, routing or car code. `SettingsSurfaceTest#theSheetRowClosesTheSheetAndOpensTheSurface`
built the overlay with the old named arguments and moves to the state object — the row it tests is unchanged.
The architecture report's file figure (`StructureReportTest.kt:27`) is bumped by the one new test file.
