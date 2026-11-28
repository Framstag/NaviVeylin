# Tasks — the quick sheet shrinks to its mode's live controls

## 1. One state object and the mode-live group

- [x] 1.1 Add `QuickSheetState` (`LocationOptionsOverlay.kt:53`) — mode, the two orientation writers,
      auto-zoom and its writer — and give `LocationOptionsOverlay` (`:73`) that object plus `onOpenSettings`;
      verify `:app:compileMobileDebugKotlin` builds.
- [x] 1.2 Reduce `LocationOptionsSheetContent` (`:128`) to the mode header, the mode-live group and the entry
      row (`:237`); delete the eleven moved rows and the four parameters they needed; verify
      `LocationOptionsSheetTest#theSheetHoldsOnlyAutoZoomOrientationAndTheEntryRow` (`:43`) and
      `#browseShowsOrientationOnly` (`:63`).
- [x] 1.3 Prove the group is mode-gated: mutate the guard to `val driving = true` and confirm
      `#browseShowsOrientationOnly` fails (`tests="3" failures="1"`,
      `evidence/red-mutation-LocationOptionsSheetTest.xml`), then restore and confirm
      `tests="3" failures="0"` (`evidence/green-LocationOptionsSheetTest.xml`).
- [x] 1.4 Assert nothing else leaks: `#nothingElseLeaksIntoTheSheet` (`:77`) enumerates the sheet's controls
      in NAVIGATION and finds one switch and no label of a surface row.

## 2. The call sites and the cases that moved

- [x] 2.1 Pass the state object from the three call sites (`MapCanvasScreenChromeBand.kt:152`, `:263`, `:408`);
      verify `:app:testMobileDebugUnitTest --tests '*LocationOptionsOverlayComposeTest'` builds and passes.
- [x] 2.2 Delete the twelve moved cases from `LocationOptionsOverlayComposeTest` and keep its four mode cases
      (`:43`, `:55`, `:67`, `:76`); verify the class passes.
- [x] 2.3 Move `SettingsSurfaceTest#theSheetRowClosesTheSheetAndOpensTheSurface` onto the state object — the
      entry row it proves is unchanged — and verify the class compiles and the case passes.
- [x] 2.4 Bump the architecture report's pinned file figure (`StructureReportTest.kt:27`, 866 → 867) for the
      one new test file and verify `:architecture:test` passes.

## 3. The documents the change makes stale

- [x] 3.1 `guidelines/UI.md:159` names the settings surface (Karte topic, `dark-mode` row) as the dark-mode
      editor and says the quick sheet carries neither row; verify `tools/check-doc-routes.sh` reports no
      unpriced row.
- [x] 3.2 Replace the three `Case: none` lines of `openspec/specs/settings-surface/spec.md:8` with the cases
      that prove them (delta `specs/settings-surface/spec.md`); verify `tools/loop/evidence-check.sh` passes C1–C6.
