# Design — the car map menu takes its capacity from the host

Issue #1112, epic #996. Sibling change `fix-car-menu-six-rows` (#1111) leaves the menu as a six-entry
constant list; this change slices whatever that list holds.

## D1 — The screen reads the capacity, the template builder never does

`MapScreen` and `MenuPageScreen` each own a `rowCapacity` field initialised to
`CarListCapacityReader.LIBRARY_DEFAULT`, read the host once per started period in `onStart` on
`backgroundDispatcher`, and `invalidate()` when the answer differs from the field (spec:
`car-list-row-limit` — Capacity is re-read per screen; guidelines/UICar.md: the query is a binder call
with no main-thread check, and a template build must not do it).

**Why the field starts at the library default, not at 0 or at a measurement.** The first
`onGetTemplate()` can arrive before the read returns. Starting at the library's floor means the first
menu is bounded (six rows) and a host that never answers shows a correctly sized page of the sequence
instead of an unbounded list or an empty one. Six is a fallback, never a belief: a host that answers
100 gets 100.

**Rejected:** passing the capacity into `onGetTemplate()`. `Vector` is consumed by the library, not by
the app, so a screen cannot carry an argument into its own next build; the field plus `invalidate()` is
the only seam.

## D2 — The page is a screen, not a template's own second list

Tapping the page row pushes `MenuPageScreen` through `armScreenPush`, carrying `page` (the page index),
`mapUnavailable` and the dispatcher the menu used. This is the library's own idiom (`ScreenManager`
push/pop is the only back stack) and the pattern every other car list already uses
(`FavoritesScreen` + `FavoritesPageScreen`, `AddressBookScreen`, `SearchHistoryScreen`,
`DiagnosticsScreen`).

**Rejected:** a `PaneTemplate` or a second `ListTemplate` inside the same screen. The host draws one
list per template, and a pane's rows are not actionable (guidelines/UICar.md §"pane rows are not
actionable"), so neither can present the remainder.

## D3 — The sequence is pure, and the slicing arithmetic is the suite's only copy

`MapMenuMapper.menuEntries(mapUnavailable)` returns the ordered `List<MenuEntry>`; the degraded notice is
the first element of that list, not a row the template prepends. `MapMenuMapper.page(entries, capacity,
page)` delegates to `FavoritesScreenMapper.page`, so the menu's pages split exactly like every other car
list's — one implementation, one set of edge cases (capacity below 1, a page index past the end).

**The page row is inside the capacity.** The host ignores rows over the limit with no signal, so a page
row appended *after* a full slice is precisely the row that gets dropped — the remainder its existence
announces would be unreachable. The menu therefore slices at `capacity - 1` when the sequence does not
fit (one slot reserved for the page row) and at the whole capacity when it does. This is a deliberate
departure from the sibling lists, which slice at the full capacity and add the page row beyond it; that
divergence is theirs to repair and this change does not touch it. A capacity of 1 with a remainder
leaves one entry per page (the page row then exceeds the limit, unavoidably) rather than a traversal that
cannot terminate.

## D4 — The page carries the state the menu had

`MenuPageScreen` receives `mapUnavailable`, so the degraded notice keeps its position in the sequence
across pages. A page built from a healthy menu would otherwise drop the notice and shift every later
entry by one — the same entry appearing on two pages while the tail vanishes. Because the notice is an
entry, the count in each page row counts it too.

## D5 — One dispatcher for every row

`menuEntryAction(entry, carContext, scope, navigationViewModel, resolvedDark)` returns the tap for one
entry, and both the menu and its pages call it, so a row opens the same screen whichever page showed it.
Every push leaves through `armScreenPush` (spec: `car-host-fault-isolation` — No fault escapes into the
host path). The notice's action is the empty lambda; its row is `enabled` false as well, so a tap does
nothing twice over.

## D6 — Nothing else moves

No structure row, no baseline entry, no package move: the new files sit in `com.naviveylin.auto` beside the
screens they belong to. `StructureReportTest`'s classified-file figure moves 891 → 897 with the six
new files (`MapMenuMapper.kt`, `MenuEntryAction.kt`, `MenuPageScreen.kt`, and the three test classes the
project walk also counts).