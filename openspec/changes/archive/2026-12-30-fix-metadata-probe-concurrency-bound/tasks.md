# Tasks

LOOP-ROUTE: guidelines/Design.md §4

## 1. Red cases on HEAD

- [x] 1.1 Add `MapUpdateCheckTest.concurrentInstalledRegionComparesStayWithinTheBound`: five installed
  regions use a fake fetcher that records concurrent metadata reads; assert the peak is four. Run
  `./gradlew :core:testDebugUnitTest --tests "com.naviveylin.core.mapsource.MapUpdateCheckTest" -PforceTests --no-build-cache`.
  Record the XML tally, case name, and timestamp in `evidence/red-core-MapUpdateCheckTest.xml`.
- [x] 1.2 Add `MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`: expand a directory with
  five leaves and assert the fake fetcher's peak concurrent metadata reads is four. Run
  `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest" -PforceTests --no-build-cache`.
  Record the XML tally, case name, and timestamp in `evidence/red-app-MapManagerRepositoryTreeTest.xml`.

## 2. Production fix

- [x] 2.1 Add the shared four-permit `MetadataProbeLimiter` in `:core` and expose it through the repository
  source construction path.
- [x] 2.2 Apply the limiter to `MapUpdateChecker` metadata reads and compare installed regional maps
  concurrently, retaining input order in the returned items.
- [x] 2.3 Apply the same limiter to `RepositorySource.metadataOf`, so `MapManagerViewModel` leaf probes share
  the bound without changing the ViewModel's launch/state behavior.
- [x] 2.4 Make `MapSourceRegistry` own one shared limiter and pass it to `MapUpdates` and every
  `RepositorySource`; direct constructors keep isolated default limiters for tests.

## 3. Verification

- [x] 3.1 Run the two red cases again and record green XMLs under `evidence/`.
- [x] 3.2 Run the affected core and app suites with `-PforceTests --no-build-cache`, retaining their XMLs and
  `evidence/suites-core.log` / `evidence/suites-app.log`.
- [x] 3.3 Revert-check: raise the shared permit count from four to five; both named cases fail at their
  concurrency assertion (`expected:<4> but was:<5>`). Restore four; both cases pass again. Record the mutation
  and both tallies in `evidence/revert-check.md`.
- [x] 3.4 Run the gate-plan structural checks selected for the changed paths and retain their output. The gate
  runs once after this change is archived, as the continuation's rendered gate section requires.
