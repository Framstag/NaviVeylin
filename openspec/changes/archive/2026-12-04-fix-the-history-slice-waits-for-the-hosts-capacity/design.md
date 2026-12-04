# Design — the search history's awaited slice is the one the host's capacity builds

- LOOP-ROUTE: guidelines/BuildTests.md §6e

## Root cause

One mechanism, two effects of one wait. `SearchHistoryScreen` starts two coroutines on the screen's own scope
(`auto/src/main/java/com/naviveylin/auto/SearchHistoryScreen.kt:54-58` and `:68-76`), each hopping to
`Dispatchers.Default`:

- the entries hop loads the shared store's searches and publishes them;
- the capacity hop asks the host through `CarListCapacityReader.read` and replaces `rowCapacity` (which starts at the
  library's default 6, `:50`) when the answer arrives.

The two land in either order. A template is therefore on offer that carries `query-1 … query-6` with `More (5)`. The case
helper `awaitLoaded` (`auto/src/test/java/com/naviveylin/auto/SearchHistoryScreenTest.kt:138`) stopped at the first
template whose row was not the loading row — a proxy for "the history is loaded" — so on a loaded host it returned that
default-bound template. `thePageRowOpensTheNextSliceOfTheHistory` (`:194`) then taps `more(3)`: a row built from 8 entries
and a capacity of 8, which the default-bound template does not carry, so `tapRow` fails with `no row titled More (3)`.

The same wait is what `theSearchHistoryListFitsTheHostsCapacity` (`:173`) and the pushed page's `awaitLoaded(next, page =
1)` (`:208`) read, so one mechanism explains the whole class's load sensitivity, and the failure the sensor recorded
(occurrence 1, baseline success) is the loaded-host ordering of the two hops.

## The single fix

The wait names the state each case asserts. `awaitLoaded` now awaits `expectedSlice(page)` (`:162`): the store's entries
cut at the host's capacity for that page, with the page row that counts what the page did not show. It pumps the test
scheduler until the published template is exactly that slice (`:149`) and, past a turn bound, fails by naming the slice
it waited for and the titles it saw — never by a silent `null`.

Nothing in the production file changes. The screen's first paint is allowed to be the library's default: the spec
requires a bounded list and a page row for what it does not show, and the default is that bound.

## Blast radius

- `auto/src/test/java/com/naviveylin/auto/SearchHistoryScreenTest.kt` — the helper and its four call sites, plus one new
  case. No production file, no fixture, no other test class.
- `AddressBookScreenTest`, `FavoritesScreenTest`, `DiagnosticsScreenTest` carry their own helpers and are untouched; a
  later flake of the same shape there is its own item.

## Rollback

Revert the test file. The tree's production code is unchanged, so the rollback cannot regress the app.

## Alternatives the evidence eliminated

- **Gate the screen's publication on the host's answer** (one coroutine awaiting both hops). It removes the default-bound
  first paint, but it makes the history's first paint wait on a binder call with no bound — the wedge the car
  guidelines' "a wait the driver can see" rules exist against — and `CarListCapacityReader.read`'s own contract is that a
  screen "that cannot learn its capacity still renders a bounded list" (`CarListCapacityReader.kt:48`). It also leaves
  `AddressBookScreen` and `DiagnosticsScreen` racing identically, so it explains one screen and not the mechanism.
- **Await the capacity query counter** (`capacityQueries > 0`). The counter records that the query was *issued*, not that
  the answer replaced the field; the template is still built from the default in that window.
- **A wall-clock wait** (`Thread.sleep`, a deadline loop). Refused by the module's `checkNoWallClockWaits` pre-build check
  (spec `unit-test-suite-runtime` — Wall-clock waits in test sources are refused by a build check).
