# Proposal

LOOP-ROUTE: guidelines/UI.md §1

## Why

`MapUpdatesSection.kt:57` builds the section header as one unweighted `Row` holding the title, the
update count, `Update all` and `Check for updates`. On a 411 dp phone the title is squeezed to 8 dp
and wraps onto two lines (`title=DpRect(left=0.0.dp, top=16.0.dp, right=8.0.dp, bottom=52.0.dp)`),
while the two actions sit on the same line and overflow it
(`updateAll=DpRect(left=43.0.dp, top=8.0.dp, right=101.0.dp, bottom=60.0.dp)`). Below the header,
`MapUpdatesSection.kt:56` and `MapUpdatesSection.kt:132`, `UpdateRow` at
`MapUpdatesSection.kt:162`, and `BasemapSection.kt:50`/`BasemapSection.kt:52` stack 8 dp + 4 dp +
8 dp + 1 dp + 8 dp + 4 dp of vertical padding around the single update row, leaving a 37 dp gap
between the row and the `World Basemap` title.

Root cause in one sentence: the header puts all four header children into a single unweighted `Row`,
and the updates/basemap boundary stacks unrelated vertical paddings and a divider around a single
compact row.

Evidence — red tests on HEAD:
- `MapUpdatesSectionTest#aSingleUpdateHeaderKeepsItsActionsOnOneLine` fails 1 of 1 —
  XML `tests="1" failures="1" errors="0" timestamp="2026-12-29T15:46:59.704Z"`
  (`evidence/red-TEST-MapUpdatesSectionTest.xml`, also copied to the item's evidence directory):
  `title/count sits above update-all: title=… bottom=52.0.dp updateAll=… top=8.0.dp`.
- `MapManagerScreenOrderingTest#aSingleUpdateLeavesNoBlankBandBeforeTheBasemapSection` fails 1 of 1 —
  XML `tests="1" failures="1" errors="0" timestamp="2026-12-29T15:46:59.676Z"`
  (`evidence/red-TEST-MapManagerScreenOrderingTest.xml`, also copied to the item's evidence
  directory): `one update leaves no blank band before the basemap section: … gap=37.0dp`.

**Surface, counted before the plan was fixed:** `LOOK: 34 matches in 10 files —
tools/look.sh 'map-updates-section|update-all|check-for-updates|update-row-|world_basemap'`.

## What Changes

- Split the updates-section header into two rows: title and count on the first row, the `Update all`
  and `Check for updates` actions on the second row, each action text constrained to one line.
- Compact the section's vertical padding: drop the updates section's bottom padding, reduce the
  update row's vertical padding and the divider's top padding, and tighten the basemap section's
  top padding and header row so one update row sits close to the basemap section.
- Add the two geometry cases above to the affected Compose test classes.

Affected files:
`app/src/main/java/com/naviveylin/platform/mapmanager/MapUpdatesSection.kt`,
`app/src/main/java/com/naviveylin/platform/mapmanager/BasemapSection.kt`,
`app/src/test/java/com/naviveylin/platform/mapmanager/MapUpdatesSectionTest.kt`, and
`app/src/test/java/com/naviveylin/platform/mapmanager/MapManagerScreenOrderingTest.kt`.

This is a presentation-only layout change with no persisted state, schema, string-resource or
native/JNI change. Rollback: restore the previous single header row and padding values.

## Impact

- Capability delta: `map-updates` — new requirement "The updates section stays compact on a phone".
- Guideline: `guidelines/UI.md` §1 owns the phone-only map-manager deviation recorded in
  `guidelines/UI.why.md` §1; this change keeps the same labels and only tightens the phone layout,
  so it owes no guideline text edit.
