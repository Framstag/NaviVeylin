# Run — `fix-car-menu-row-capacity` (issue #1112)

Worktree `.pi/worktrees/impl1049`, base `main` at `0bf54e29` (the #1111 menu of six entries).
Exclusion named on every gate run: `-PjvmTestsOnly` (no native build in this worktree).

## Green

| command | result |
|---|---|
| `:auto:testDebugUnitTest -PjvmTestsOnly --no-build-cache` | BUILD SUCCESSFUL, 1m 45s |
| `:architecture:test -PforceTests --no-build-cache` | BUILD SUCCESSFUL, 10s — `rows=43 files=897 exemptions=0 rules=10` |
| `openspec validate fix-car-menu-row-capacity --strict` | Change 'fix-car-menu-row-capacity' is valid |

Logs: `green.log`; the restore hashes are `restore.sha256` and agree with `pre-mutation.sha256` for all
four mutated sources.

## Falsification (four mutations, each restored byte-for-byte)

| # | mutation | red assertion | restore sha256 |
|---|---|---|---|
| A | `MapScreen` builds the menu at `CarListCapacityReader.LIBRARY_DEFAULT` instead of `rowCapacity` | `MapScreenTest.theMapScreenAsksItsHostForTheMenuCapacity`: `expected:<[Free driving, All favorites, Search for POIs, More (3)]> but was:<[Free driving, All favorites, Search for POIs, Search history, Diagnostics, About]>` | `6b2dd830…` |
| B | `MapTemplateFactory` never adds the page row (`if (page.hasFurtherPage)` → `if (false)`) | `theMenuFitsTheHostsCapacity`: `expected:<[... More (3)]> but was:<[Free driving, All favorites, Search for POIs]>`; `theDegradedNoticeIsADisabledFirstRow`: `expected:<6> but was:<5>` | `b3921c4b…` |
| C | `MapMenuMapper.page` spends the whole capacity on entries (no page-row slot reserved) | `theMenuFitsTheHostsCapacity`: `expected:<[... More (3)]> but was:<[... Search history, More (2)]>`; `theNoticeTravelsWithThePages`; `MenuPageScreenTest` page cases | `fae3a0d7…` |
| D | `MenuPageScreen` drops the degradation when slicing | `theDegradedPageKeepsTheSameSequence`: `expected:<[Search for POIs, Search history, Diagnostics, More (1)]> but was:<[Search history, Diagnostics, About]>`; `theDegradedLastPageEndsOnTheEntryBehindTheNotice`: `expected:<[About]> but was:<[]>` | `aa0cfab2…` |

Each mutation ran `:auto:testDebugUnitTest -PjvmTestsOnly --no-build-cache` on the affected classes; each
source was restored from a copy taken before the mutation and re-hashed against `pre-mutation.sha256`
before the next mutation. Logs: `falsification-red-A.log` … `falsification-red-D.log`.

## What the change touched

- new `auto/…/MapMenuMapper.kt`, `MenuEntryAction.kt`, `MenuPageScreen.kt` (+ their tests);
- `MapScreen.kt` — `rowCapacity` field, `readRowCapacity()` in `onStart`, menu built from
  `MapMenuMapper.page` with `onEntry`/`onNextPage`;
- `MapTemplateFactory.kt` — `buildMenuContent(page, onEntry, onNextPage, title)` and `entryRow`;
- `StructureReportTest.kt` — classified-file figure 891 → 897;
- specs delta `car-list-row-limit`, archived with this change.

No structure row, no baseline entry, no package move; `FEATURES.md` not regenerated (generated per
release, and no capability is added).