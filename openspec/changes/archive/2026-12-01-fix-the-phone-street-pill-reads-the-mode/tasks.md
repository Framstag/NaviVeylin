# Tasks — #37, the phone street pill reads the mode

## 1. The rule (`app/src/main/java/com/naviveylin/ui/map/StreetNamePill.kt`)

- [x] 1.1 `streetPillAtTop(mode: MapMode, anchor: VehicleAnchorPosition): Boolean` is the one answer to "does
      the row rule apply", and it is `mode != MapMode.BROWSE && anchor.fy == 0.9`; its doc comment names
      `current-road-info` (row rule) and `map-modes:70` (BROWSE applies no anchor preset).
      Verification: `FreeDrivingStreetPillComposeTest#browseKeepsPillAtBottomForBottomRowAnchor` and
      `#pillMovesToTopForWholeBottomRow`.
- [x] 1.2 `FreeDrivingStreetPill` takes `mode: MapMode` as a required parameter (between `roadText` and
      `anchor`) and derives `atTop` from the rule; no default, so a new call site has to state its mode.
      Verification: the class compiles with exactly one production call site
      (`ctx_grep 'FreeDrivingStreetPill('` → the band and the two test helpers).
- [x] 1.3 `MapCanvasScreenChromeBand.kt:343` passes `mode = viewModel.mode` to the pill.
      Verification: the same focused class plus `./gradlew :app:compileMobileDebugKotlin`.

## 2. The inset follows the placement (`app/src/main/java/com/naviveylin/ui/map/MapCanvasScreen.kt`)

- [x] 2.1 `pillAtTop` at `:1039` is `streetPillAtTop(viewModel.mode, state.activeFollowAnchor)` rather than a
      second reading of `fy == 0.9`, so the inset and the placement cannot disagree.
      Verification: the file's only `fy == 0.9` is gone (`tools/look.sh 'fy == 0.9'` → the phone's matches are
      the rule function only) and the gate's compile step passes.

## 3. Cases (`app/src/test/java/com/naviveylin/ui/map/FreeDrivingStreetPillComposeTest.kt`)

- [x] 3.1 `setContent` gains `mode: MapMode = MapMode.FREE_DRIVE`, forwarded to the pill; the six existing
      cases keep their names and their assertions.
      Verification: `tests="7" failures="0"` for the class, green XML copied into `evidence/`.
- [x] 3.2 the red case `browseKeepsPillAtBottomForBottomRowAnchor`: BROWSE with a bottom-center preset keeps
      `bounds.bottom >= 450.dp` and the pill horizontally centred.
      Verification: mutation red (`mode != MapMode.BROWSE` → `true`) gives `tests="7" failures="1"` naming
      that case; restored, `failures="0"`. Both XMLs in `evidence/`.

## 4. The documents the delta owes

- [x] 4.1 `specs/current-road-info/spec.md` in this change: the requirement narrowed to the driving modes,
      the browse scenario added, every scenario naming one case.
      Verification: `openspec validate fix-the-phone-street-pill-reads-the-mode --strict`.
- [x] 4.2 `guidelines/UIPhoneMap.md §7` (the archived §-to-issue table carries no row for it) gains the rule
      bullet: BROWSE applies no vehicle anchor preset to any map overlay, the street pill's row rule included,
      and the inset follows the placement. The section's own heading is `## 7.`, which is what the route resolves
      against.
      Verification: `tools/look.sh '^## ' --path guidelines/UIPhoneMap.md` still lists §7 — no row in the archived
      §-table — and the bullet is inside it.
- [x] 4.3 the measure block and the two XMLs land in this change's `evidence/` and in the item's evidence
      directory before the gate: `evidence/measure.log`,
      `evidence/red-mutation-FreeDrivingStreetPillComposeTest.xml`,
      `evidence/green-FreeDrivingStreetPillComposeTest.xml`. `tools/feature-list/specs.json` already carries the
      delta's capability (`current-road-info` → area `routing`) and the delta introduces no requirement id, so
      no row is added.
      Verification: `bash tools/loop/evidence-check.sh openspec/changes/fix-the-phone-street-pill-reads-the-mode --root .`
      reports no finding.
- [x] 4.4 the change is archived (`openspec archive --yes`) before the gate runs; nothing outside the
      change's `evidence/` is written after it.
      Verification: `openspec list` no longer names the change and `openspec/changes/archive/<date>-fix-the-phone-street-pill-reads-the-mode/` exists.
