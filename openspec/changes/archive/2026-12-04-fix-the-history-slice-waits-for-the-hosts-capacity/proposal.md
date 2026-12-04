# Fix: the search history's awaited slice is the one the host's capacity builds

- LOOP-ROUTE: guidelines/BuildTests.md §6e

## Why

**Observed.** Issue #1157: `com.naviveylin.auto.SearchHistoryScreenTest.thePageRowOpensTheNextSliceOfTheHistory`
failed on main — reported by `tools/sensors/conditions/broken-main.sh`, occurrence 1, baseline success. The class is
green on an idle host and red on a loaded one, which is the shape of a case that stops waiting too early.

**The mechanism, in one sentence.** `awaitLoaded` (`auto/src/test/java/com/naviveylin/auto/SearchHistoryScreenTest.kt:138`)
returned the first template that was not the loading row, and `SearchHistoryScreen` publishes its entries and the host's
row capacity from two separate `Dispatchers.Default` hops (`auto/src/main/java/com/naviveylin/auto/SearchHistoryScreen.kt:54-58`
and `:68-76`), so when the store's hop won the race the awaited template was built from the Car App Library's default 6
rows: `query-1 … query-6` with `More (5)`. The case then tapped `More (3)` — a row the host's own capacity builds and the
default-bound template never shows — and the tap found no row.

**The red test.** `SearchHistoryScreenTest.theLoadedSliceIsTheHostsCapacitySlice`
(`auto/src/test/java/com/naviveylin/auto/SearchHistoryScreenTest.kt:213`), red on the base commit
`a4fbd7e91aacfe94e7540246c060c000baf101c9` with the base's proxy wait in place: `the slice the case waits on is the
host's, not the library's default expected:<[query-1 … query-8, More (3)]> but was:<[query-1 … query-6, More (5)]>`,
`tests=1 failures=1 errors=0`, `evidence/red-on-head.log` / `evidence/red-on-head.xml`.

**The single fix.** The wait names the slice the case asserts: `SearchHistoryScreenTest.kt:149` awaited
`expectedSlice(page)` (`:162`) — the entries the host's capacity cuts off the page, with the page row counting what
remains — instead of the loading row's disappearance. No production line changes: the screen's default-bound first paint
is legitimate (spec `car-list-row-limit` — A host that cannot be asked uses the library's default), and the case, not the
screen, was reading a proxy of the state it asserts.

## What Changes

- `auto/src/test/java/com/naviveylin/auto/SearchHistoryScreenTest.kt` — `awaitLoaded` awaits the slice the case asserts
  (`expectedSlice(page)`) instead of the loading row's disappearance, and one new case,
  `theLoadedSliceIsTheHostsCapacitySlice`, holds the host's answer behind a latch and asserts the awaited slice is the
  host's.
- `openspec/specs/unit-test-suite-runtime/spec.md` — one sentence and one scenario added to "A module's failure set is
  independent of host load and concurrency": a case awaits the slice its assertion reads, not a proxy of it.

## What this change does not do

It does not gate the screen's publication on the host's answer. That would make the history's first paint wait on a
binder call (`CarListCapacityReader.read`) with no bound, which is the wedge the car guidelines refuse (spec
`car-list-row-limit` — a bounded default already keeps every item reachable), and it would widen the change to
`AddressBookScreen` and `DiagnosticsScreen`, whose cases await their rows already.

It does not touch the production file, so the tally the gate measures is a test-source tally: the case set of the
module is what moved.

**Surface.** `tools/look.sh 'awaitLoaded'` — 5 matches in one file: the helper's declaration (`:138`) and its four
call sites (`:186`, `:200`, `:208`, `:251`). surface: 1 case added, 3 call sites rewritten, 0 fixtures realigned —
`tools/look.sh 'awaitLoaded'`.
