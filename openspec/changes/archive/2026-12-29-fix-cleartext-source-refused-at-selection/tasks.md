# Tasks — a cleartext repository URL is refused at source selection when the build refuses cleartext

Item #1795. Owning capabilities: `map-source-selection` (*An unencrypted repository source is marked
as such*, *Selecting a cleartext repository source respects the active build's transport policy*).

LOOP-ROUTE: guidelines/Design.md §3

## 1. Red case before the fix

- [x] 1.1 Add `MapManagerSourceSwitchPlanTest#aCleartextRepositorySourceTheBuildRefusesIsNotActivated`
  and `#aCleartextRepositorySourceTheBuildPermitsIsActivated` (with the offline fetcher's policy
  lambda in `MapManagerViewModelTestFactory.kt`), then run the class on the unfixed selection path.
  Verify: the refusing-build case fails because the pending switch is planned and the installed map
  would be deleted —
  `evidence/red-TEST-MapManagerSourceSwitchPlanTest.xml` (`tests="10" failures="1"`,
  `2026-12-29T14:34:49.799Z`).

## 2. The policy seam and selection check

- [x] 2.1 `core/src/main/java/com/naviveylin/core/mapsource/port/RepositoryFetcher.kt:40` — add
  `fun isCleartextPermitted(host: String): Boolean = false`.
  Verify: the `:core` unit suite compiles and its fetcher doubles inherit `false`.
- [x] 2.2 `app/src/main/java/com/naviveylin/data/HttpUrlFetcher.kt:56` — override
  `isCleartextPermitted` to delegate to the existing `cleartextPermitted` lambda.
  Verify: `HttpUrlFetcherTest` passes all eight cases.
- [x] 2.3 `app/src/main/java/com/naviveylin/mapsource/MapSourceRegistry.kt:112` — add
  `cleartextRefused(baseUrl)` normalising the URL and asking the fetcher's policy for an `http` URL's
  host; a non-`http` or host-less URL returns `false`.
  Verify: `MapSourceRegistryTest` passes all six cases.
- [x] 2.4 `app/src/main/java/com/naviveylin/platform/mapmanager/MapManagerViewModel.kt:677` — before
  `switcher.plan`, refuse a repository source whose policy check returns true, set `error` from
  `source_switch_cleartext_blocked` with the normalised URL, and return without switching.
  Verify: both new cases in `MapManagerSourceSwitchPlanTest` pass and the other map-manager cases
  remain green.
- [x] 2.5 `app/src/main/res/values/strings.xml:288` and
  `app/src/main/res/values-de/strings.xml:257` — add `source_switch_cleartext_blocked`.
  Verify: `checkHardcodedStrings` and the resource compile pass.

## 3. Verification

- [x] 3.1 Focused suites green with the fix restored and forced:
  `evidence/TEST-com.naviveylin.platform.mapmanager.MapManagerSourceSwitchPlanTest.xml`
  (`tests="11" failures="0"`), `evidence/TEST-com.naviveylin.data.HttpUrlFetcherTest.xml`
  (`tests="8" failures="0"`), `evidence/TEST-com.naviveylin.data.MapSourceRegistryTest.xml`
  (`tests="6" failures="0"`),
  `evidence/TEST-com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest.xml`
  (`tests="11" failures="0"`),
  `evidence/TEST-com.naviveylin.platform.mapmanager.MapManagerSourceSwitchResetTest.xml`
  (`tests="2" failures="0"`), and `evidence/green-TEST-MapManagerSourceSwitchPlanTest.xml`
  (`tests="11" failures="0"`).
- [x] 3.2 Revert-check: remove the policy check from `selectSource`, run the class, confirm the two
  new cases fail (`evidence/mutation-TEST-MapManagerSourceSwitchPlanTest.xml`,
  `tests="11" failures="2"`, `2026-12-29T14:43:16.603Z`), then restore the check and re-run green
  (`evidence/green-TEST-MapManagerSourceSwitchPlanTest.xml`).
- [x] 3.3 Run the project gate once and record its `LOOP-GATE:` line in the worker report.
  Verify: gate log complete with a tally.
