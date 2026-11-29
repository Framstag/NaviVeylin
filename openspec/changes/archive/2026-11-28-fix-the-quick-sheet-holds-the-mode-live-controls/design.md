# Design — one state object, one mode-live group

## Root cause

`LocationOptionsSheetContent` was written as "the list of settings the map has", so every setting the map
persists became a row, and the sheet grew with the settings file instead of with the mode's live state. The
shape of the code made that the cheap thing to do: the sheet's parameter list was a second copy of the
overlay's 34 parameters (`LocationOptionsOverlay.kt`, the overlay's own list and `:208` for the content), so adding a
row was copying a line in two places and a third at each of the three call sites
(`MapCanvasScreenChromeBand.kt:152`, `:263`, `:408`).

## The single fix

One immutable state object, `QuickSheetState` (`LocationOptionsOverlay.kt:53`), carrying exactly what the
sheet's remaining controls read and write — `mode`, `freeFormNorthUp` + writer, `navNorthUp` + writer,
`autoZoomEnabled` + writer. The sheet content takes that object and the callback that opens the settings
surface (`LocationOptionsSheetContent`, `:128`) and renders three things: the mode header, the mode-live
group, the entry row (`:237`). Because the object names only mode-live state, a setting cannot come back into
the sheet without widening the object — the copy of the parameter list is gone, and with it the place where
the eleventh row used to be cheap.

The three call sites build the object from the state they already read; the eleven deleted rows have their
editors on the settings surface already (`MapTopic.kt:62`, `:76`, `:88`, `:102`, `:121`, `:133`, `:145`;
`HintsTopic.kt` for the announcement rows).

## Blast radius

- `app/src/main/java/com/naviveylin/ui/map/LocationOptionsOverlay.kt` — the sheet and the object.
- `app/src/main/java/com/naviveylin/ui/map/MapCanvasScreenChromeBand.kt` — three call sites, arguments only.
- `app/src/test/java/com/naviveylin/ui/map/LocationOptionsSheetTest.kt` — new, three cases.
- `app/src/test/java/com/naviveylin/ui/map/LocationOptionsOverlayComposeTest.kt` — twelve cases deleted, four
  mode cases kept.
- `app/src/test/java/com/naviveylin/ui/settings/SettingsSurfaceTest.kt` — one case builds the overlay, now
  through the state object.
- `architecture/src/test/kotlin/com/naviveylin/architecture/StructureReportTest.kt` — the pinned file figure,
  866 → 867 for the one new source file.
- `guidelines/UI.md:159`, `openspec/specs/settings-surface/spec.md:8` — the sentence and the `Case:` lines.

No production file outside `ui/map` changes; car, data, routing and the map engine are untouched.

## What the evidence eliminated

- **Keep the parameters and filter the rows by mode.** Rejected: the filter is a second place that decides
  what the sheet holds, and the first eleven-row regression is one `if` away; the parameter list would stay
  written twice.
- **Move the rows to the surface in this change.** Rejected: they are there (`MapTopic.kt`), and re-writing
  them would be a second editor for one setting.
- **Leave the dark-mode row in the sheet, since §9 names the sheet.** Rejected: the spec's "no other setting
  control" is the requirement, and the surface carries the row; the guideline sentence is the thing that was
  stale, so it moves with the row.

## Rollback

Revert the commit: the sheet's rows, the parameter list and the twelve deleted cases come back together, and
nothing else in the tree depends on the state object.

## Decisions left open

None. The mode-live set is the spec's own list; the entry row and its callback were already there.
