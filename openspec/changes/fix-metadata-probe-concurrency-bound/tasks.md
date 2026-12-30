# Tasks

LOOP-ROUTE: guidelines/Design.md §4

## 1. Red cases on HEAD

- [ ] 1.1 Add `MapUpdateCheckerTest.concurrentInstalledRegionComparesStayWithinTheBound`: five installed
  regions use a fake fetcher that records concurrent metadata reads; assert the peak is four. Run
  `./gradlew :core:testDebugUnitTest --tests "com.naviveylin.core.mapsource.MapUpdateCheckerTest" -PforceTests --no-build-cache`.
  Record the XML tally, case name, and timestamp in `evidence/red-core-MapUpdateCheckerTest.xml`.
- [ ] 1.2 Add `MapManagerRepositoryTreeTest.concurrentLeafProbesStayWithinTheBound`: expand a directory with
  five leaves and assert the fake fetcher's peak concurrent metadata reads is four. Run
  `./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.platform.mapmanager.MapManagerRepositoryTreeTest" -PforceTests --no-build-cache`.
  Record the XML tally, case name, and timestamp in `evidence/red-app-MapManagerRepositoryTreeTest.xml`.

## 2. Production fix

- [ ] 2.1 Add the shared four-permit `MetadataProbeLimiter` in `:core` and expose it through the repository
  source construction path.
- [ ] 2.2 Apply the limiter to `MapUpdateChecker` metadata reads and compare installed regional maps
  concurrently, retaining input order in the returned items.
- [ ] 2.3 Apply the same limiter to `RepositorySource.metadataOf`, so `MapManagerViewModel` leaf probes share
  the bound without changing the ViewModel's launch/state behavior.
- [ ] 2.4 Inject one singleton limiter into `MapUpdates` and `MapSourceRegistry`; update test factories and
  direct constructors without creating separate production limiters.

## 3. Verification

- [ ] 3.1 Run the two red cases again and record green XMLs under `evidence/`.
- [ ] 3.2 Run the affected core and app suites with `-PforceTests --no-build-cache`, retaining their XMLs.
- [ ] 3.3 Run the gate-plan structural checks selected for the changed paths, then run `./tools/loop/gate.sh`
  once and retain its output and the change's evidence files.
