# Design

LOOP-ROUTE: guidelines/UI.md §1

## Root cause

`MapUpdatesSection.kt:57` places the title, count and both actions in one unweighted `Row`, so at
phone width the title is compressed to a narrow column and wraps to two lines while the buttons share
the same line. At the boundary below, `MapUpdatesSection.kt:56` (vertical padding 8 dp),
`MapUpdatesSection.kt:132` (divider top padding 8 dp), `MapUpdatesSection.kt:162` (row vertical
padding 4 dp) and `BasemapSection.kt:50`/`BasemapSection.kt:52` (8 dp + 4 dp vertical padding) stack
30 dp of vertical space around a single compact update row, producing the observed 37 dp gap before
the `World Basemap` title.

## Fix

- Rework `MapUpdatesSection`'s header into two `Row`s: the first holds the title and optional count,
  the second holds the optional `Update all` action and the check action. Both action labels use
  `maxLines = 1` so a phone-width check control keeps one line.
- Compact the stack: the updates `Column` keeps only its top 8 dp padding, `UpdateRow` uses
  `padding(vertical = 2.dp)`, `HorizontalDivider` uses `padding(top = 2.dp)`, `BasemapSection`'s
  `Column` uses `padding(top = 4.dp, bottom = 8.dp)`, and its header `Row` drops its vertical padding.
- Keep the existing labels, actions, test tags and behavior; add no string resources.

## Blast radius

Only the phone map-manager screen's updates and basemap sections and their Compose tests. No
ViewModel, state, persistence, resource or native change. Other sections in `MapManagerScreen`
keep their order and their own padding; only the gap at the updates/basemap boundary shrinks.

## Alternatives eliminated

- **Shrink text or remove actions from the header** — would change labels or remove the required
  one-action-updates-all and check controls; the parity rule keeps the labels.
- **Overflow menu for the actions** — adds a click-through and hides the check control the section
  exists to keep reachable; the two-line header keeps both actions on screen.
- **Only reduce the updates section padding** — the basemap section's own top padding still left the
  gap above 16 dp; compacting both sides of the boundary is needed.

## Rollback

Restore the single header `Row` and the previous padding values in `MapUpdatesSection.kt` and
`BasemapSection.kt`; the added test cases are the only other changes.
