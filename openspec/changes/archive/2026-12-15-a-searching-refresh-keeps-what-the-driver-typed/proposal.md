# Proposal

LOOP-ROUTE: guidelines/UICar.md §6b

## Why

On a real car through Android Auto projection, the driver types two characters in the car search
template and the field resets (the second character is taken on its own, or the results area
collapses) — the same shape another car app reported as "the wait circle appears, the keyboard loses
focus, and the second letter restarts the search" (comaps #5895).

The car search template rebuilds three times for a two-character query, and the middle one is built
with neither the driver's text nor a single row. Three facts in the tree, all read today:

- `SearchScreen.kt:177-179` — `setInitialSearchText` is set only when `initialQuery != null &&
  lastQuery.isBlank()`. `RootScreen.kt:140` builds `SearchScreen()` with no `initialQuery`, so a
  search opened from the root **never** carries the field's text; the text lives only in the host.
- `SearchScreen.kt:152-163, 381` — `lastQuery` is written only by `Cleared` (`""`) and `Completed`
  (`state.query`), so while a search is in flight it holds the **previous** completed query — `""` on
  the session's first search. `SearchGateState.Searching` is a `data object`
  (`SearchGate.kt:23`), so the gate cannot name the in-flight query either.
- `SearchScreen.kt:184-185` — the `Searching` branch sets `setLoading(true)` and no item list at all.

The search itself starts at exactly two characters (`SearchGate.MIN_QUERY_LENGTH = 2`,
`SearchGate.kt:149`), which is why the symptom appears at the second character and not before: every
earlier rebuild still carries the suggestion list.

**Root-cause status — proven on the car (2026-12-14).** The three facts above are read in the
tree, and the capture that separates the candidate mechanisms exists: the item's `adb logcat`
timeline (issue #1357) shows the projecting host releasing its input display 52 ms after the
template that carried `setLoading(true)` and no rows, holds no `TEMPLATE` "template build failed"
line (M3 absent) and no crash, native crash, ANR or tombstone for the app (M4 excluded) — M1/M2,
recorded under "Measured on the car" in `design.md`. The red state is those facts plus the two
cases `tasks.md` names, which fail on HEAD.

**One fix, in two parts.** Whether the in-flight refresh carries the typed text and whether it keeps
a row both follow from the measured mechanism and land in the same build
(`SearchScreen.buildTemplate`), so `design.md` D1 and D2 record one change over one screen: the
shared gate's `Searching` state stays query-free, and the in-flight rebuild keeps the list it was
already serving instead of a bare loading flag.

## What Changes

- The car search screen carries the text the driver typed in every template it builds, including the
  rebuild that runs while the search is in flight, instead of leaving the field text host-only. The
  text is remembered at the one place that sees it (`SearchCallbackImpl.onSearchTextChanged`) — the
  gate's `Searching` state stays query-free, so the three phone consumers of
  `SearchGateState` are untouched.
- A rebuild that happens while a search is in flight keeps a list the driver can see (the previous
  list, or the empty-query suggestions, or the loading row — the design decides which) so the search
  box is never served alone.
- Two cases that fail on HEAD before the change: the searching template carries the typed query, and
  a searching template carries a list.
- **Additive**, no API or persistence change. Scope: **Android Auto only** (`auto` module, car
  search screen); the phone search dialog owns its field in Compose and cannot show this class of
  reset, so no phone behaviour changes.
- **Rollback**: revert the one screen file (and its test) — the requirement added here is a
  scenario on an existing behaviour, so nothing else depends on it.

surface: one car screen's template build and the cases around it —
`grep -c 'SearchTemplate.Builder' auto/src/main/java/com/naviveylin/auto/search/SearchScreen.kt` (1 build),
`grep -c '@Test' auto/src/test/java/com/naviveylin/auto/search/SearchScreenTest.kt` (18 cases before
this change, 20 after the two it adds — measured 2026-12-15),
`grep -c 'SearchGateState.Searching' auto/src/test/java/com/naviveylin/auto/search/SearchScreenTest.kt`
(0 cases touch the searching template today, which is why the defect reached a driver).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `auto-search`: the "Search-as-you-type with debounce" requirement gains the rule that a refresh
  built while a search is in flight carries the driver's typed query and keeps a row, because a
  host-restored field and a list-less loading template are what resets the driver's input.

## Impact

- `auto/src/main/java/com/naviveylin/auto/search/SearchScreen.kt` — `buildTemplate`,
  `SearchCallbackImpl`, the `lastQuery`/`lastResults` fields.
- `auto/src/test/java/com/naviveylin/auto/search/SearchScreenTest.kt` — the two red cases and their
  green twins.
- Unchanged on purpose: `core/src/main/java/com/naviveylin/core/search/SearchGate.kt` and its three
  phone consumers (`RoutePanelViewModel.kt:257`, `MapCanvasViewModelSearch.kt:944`,
  `MapCanvasViewModelPoi.kt:117`). Carrying the query from the screen is cheaper than widening the
  shared sealed state for four readers, and no other surface needs the in-flight query.
- No JNI or native change; no submodule patch.
- Guidelines: `guidelines/UICar.md` §6b "Android Auto search surface (SearchTemplate)" carries the
  rules this change states (the keyboard rule and the typing rule sit beside the new one).
- Device verification needs the owner's car (AA projection): the phone runs the app, so `adb logcat`
  from the phone is the evidence path; the AAOS AVD cannot show a projection host's field behaviour.
