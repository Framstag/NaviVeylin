# Tasks

Parent spec: `auto-favorites` (ADDED — "A wait that publishes nothing is bounded and offers its own exit").
Every task names the case or command that verifies it; the scenario-to-case map is closed in 4.2.

## 1. Reproduce the defect (red on HEAD, before any production change)

- [x] 1.1 Add the red case to `auto/src/test/java/com/naviveylin/auto/FavoritesScreenTest.kt`: extend
  `FakeFavoritesProvider` with `blockInit` (an `init` that never returns, `:1057-1075`) and `initAttempts`, and
  add `aWaitWithNoPublicationIsBoundedByTheUnavailableRow` (`:328`) — a store that never publishes, the test
  scheduler advanced past any bound, the unavailable row asserted, and the loading row's absence. Verification:
  `./gradlew :auto:testDebugUnitTest --tests '*FavoritesScreenTest.aWaitWithNoPublicationIsBoundedByTheUnavailableRow' -PforceTests -PjvmTestsOnly --no-build-cache`
  MUST FAIL on HEAD. — **done**: `AssertionError: a wait that published nothing must not outlive the loading row
  expected:<[Favorites unavailable]> but was:<[Loading...]>`, XML `tests="1" skipped="0" failures="1" errors="0"`
  copied to `evidence/red-on-head.xml`. No production code touched in this task.

## 2. Bound the wait

- [x] 2.1 `FavoritesScreen.kt`: add `FAVORITES_WAIT_BOUND_MS = 8_000L` (`:502`) and `armTheWaitBound()`
  (`:243-257`), armed in `onStart` (`:164-166`), cancelled by `onFavorites` (`:226-228`) and by `onStop` (`:180`),
  logging the trip once with the `SCREEN` tag and no coordinate. Verification: the case of 1.1 trips the bound
  without any production-side hook — it advances the scheduler only.

## 3. The spent state and its exit

- [x] 3.1 `FavoritesScreen.kt`: take `storeUnavailable || waitExpired` to the existing unavailable row (`:288`)
  and add `refreshAction()` (`:489-492`) as the header's end action, carried only while `waitExpired` (`:277`).
  Verification: the case of 1.1 asserts the unavailable row and the one `refresh` action in the same template.
- [x] 3.2 `FavoritesScreen.kt`: `restartTheFavoritesObservation()` (`:260-264`) stops the period's observation,
  starts it again and arms a fresh bound; the action's listener calls it. Verification: 4.1.

## 4. Close the scenario-to-case map

- [x] 4.1 Add `theWaitsExitRestartsTheObservationInsideAFreshBound` (`FavoritesScreenTest.kt:354`): drive the exit
  from the spent state, assert a second initialisation attempt (`initAttempts`) and the loading row, then spend the
  fresh bound and assert the unavailable row again. Verification: the case passes with 3.1 and 3.2 in place.
- [x] 4.2 Map every `THEN` of the delta to a case: "show the unavailable row" and "SHALL NOT show the loading row"
  → `aWaitWithNoPublicationIsBoundedByTheUnavailableRow`; "exactly one end action, titled `refresh`" → same case;
  "the observation SHALL be started again" and "the loading row until the fresh bound is spent" →
  `theWaitsExitRestartsTheObservationInsideAFreshBound`. No scenario is left without a case.

## 5. Prove the cases can fail (revert-check)

- [x] 5.1 Mutate the invariant, not the symptom: narrow `if (storeUnavailable || waitExpired)` back to
  `if (storeUnavailable)` and run both cases. Verification: both MUST FAIL — `expected:<[Favorites unavailable]>
  but was:<[Loading...]>` for the first clause, the same shape for the exit's case — recorded as
  `evidence/red-when-mutated.xml` (`tests="2" skipped="0" failures="2"`). Restore the file byte for byte and
  re-run the focused suite: `tests="40" skipped="0" failures="0"`, copied to
  `evidence/green-on-change.xml` (2026-11-28T00:01:23Z). The mutation and the restore are the same two lines; the
  diff is empty after it.

## 6. Focused suite

- [x] 6.1 `./gradlew :auto:testDebugUnitTest --tests '*FavoritesScreenTest*' -PforceTests -PjvmTestsOnly --no-build-cache`
  after the restore. Verification: `tests="40" skipped="0" failures="0"` (2026-11-28T00:01:23Z), copied to
  `evidence/green-on-change.xml`.
  No other module's cases change, so no wider suite is owed.

## 7. The owning guideline

- [x] 7.1 `guidelines/UICar.md` §3c ("Car wait notices (a wait the driver can see and leave)") gains one rule: a
  screen that waits for its own store bounds that wait and offers its own exit, naming this screen and its figure,
  and naming the two preference screens whose wait `SafeScreen`'s `contentLoaded` seam already bounds. Verification:
  `bash tools/check-doc-routes.sh` resolves every reference the section and this change make, and the section
  states no other section's figures (the owner's decision A on #994).

## 8. Evidence, hygiene and the gate

- [x] 8.1 Copy each XML and log this change cites into `evidence/` and run
  `bash tools/loop/evidence-check.sh openspec/changes/fix-car-favorites-wait-bound-and-exit --root .`.
  Verification: the check reports no gap; every artifact a task names exists in `evidence/`.
- [x] 8.2 Run the project's gate once (`./tools/loop/gate.sh`) from the tree that carries 1–8 and archive the change
  with its delta (`openspec archive --yes`). Verification: the gate's tally and the archive's path, both in the
  worker's report; nothing outside the change's `evidence/` is written after the gate.
