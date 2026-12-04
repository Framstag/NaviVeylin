# Tasks — the search history's awaited slice is the one the host's capacity builds

- LOOP-ROUTE: guidelines/BuildTests.md §6e

## 1. The wait names its state

- [x] 1.1 `SearchHistoryScreenTest.kt:138` — make `awaitLoaded` a suspend `TestScope` helper that pumps until the
      published template is the slice it awaits, and fails past its turn bound by naming that slice and the titles it
      saw.
- [x] 1.2 `:162` — `expectedSlice(page)`: the stored entries from `page × capacity`, cut at the capacity, plus the page row
      that counts what the page did not show.
- [x] 1.3 `:208` — the pushed page's call passes `page = 1`, so the page case awaits its own slice and not the first one.
- [x] 1.4 Verify: `./gradlew :auto:testDebugUnitTest --tests
      "com.naviveylin.auto.SearchHistoryScreenTest" -PforceTests --no-build-cache` — `tests=3 failures=0 errors=0`,
      `evidence/cases-after.xml`.

## 2. The case that holds the host's answer

- [x] 2.1 `:213` — `theLoadedSliceIsTheHostsCapacitySlice`: the host's answer is held behind a `CountDownLatch`, the case
      pumps until the screen publishes the default-bound template and asserts it, then releases the answer and asserts
      the awaited slice is the host's.
- [x] 2.2 Verify red on the base commit `a4fbd7e91aacfe94e7540246c060c000baf101c9` with the base's proxy wait in place:
      `theLoadedSliceIsTheHostsCapacitySlice` `FAILED` — `expected:<[… query-8, More (3)]> but was:<[… query-6, More
      (5)]>`, `tests=1 failures=1 errors=0`, `evidence/red-on-head.xml`; restored and green again (`evidence/cases-after.xml`).

## 3. The change's own evidence, then the gate

- [x] 3.1 Copy the logs into `evidence/`, confirm `tools/feature-list/specs.json` names the capability
      (`unit-test-suite-runtime`), and run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-the-history-slice-waits-for-the-hosts-capacity --root .` —
      fix what it reports (`evidence/evidence-check.log`).
- [x] 3.2 Archive the change with the delta it merges (`openspec archive --yes`), then run the gate **once**:
      `./tools/loop/gate.sh` — the tree it measures is the tree this change left.
