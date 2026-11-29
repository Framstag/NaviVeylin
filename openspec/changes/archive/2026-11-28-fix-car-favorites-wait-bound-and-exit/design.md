# Design — the car favourites wait has a bound and an exit

LOOP-ROUTE: guidelines/UICar.md §3c

## Root cause

`loaded` is set by the first emission of the started period's observation and by nothing else
(`auto/src/main/java/com/naviveylin/auto/FavoritesScreen.kt:225`), and the template's loading branch is taken for
as long as `!loaded || !storeReady` (`FavoritesScreen.kt:292`). Two faults — one an observation that faults, which
the seam confines rather than reports (`CarScreenObservations.kt:119-121`), and one a store whose initialisation
never returns (`FavoritesScreenObservations.kt:96-110`) — both leave the gate open forever, are indistinguishable
from a slow store, and have no exit: the header carries the title and `Action.BACK` only
(`FavoritesScreen.kt:272-279`). The screen therefore has no state of its own for "the wait did not deliver".

## The one fix

Bound the wait where the period begins, and make the spent bound a third state with its own exit.

- `FAVORITES_WAIT_BOUND_MS = 8_000L` (`FavoritesScreen.kt:502`). One figure, stated in this change's own words
  and in `guidelines/UICar.md` §3c; no other section's figure is restated (the owner's recorded decision A on
  #994 — a §3c rule that repeated §3a's numbers turned the gate's doc-route steps red).
- `armTheWaitBound()` (`FavoritesScreen.kt:243-257`) launches a `delay` on the screen's own scope
  (`carScreenScope`, `CarHostGuards.kt:152-161`), which is the dispatcher the host already owns and the one the
  cases can advance. It is armed in `onStart` (`:164-166`), so every started period has its own bound, cancelled
  by the first state that arrives (`:226-228`) and by `onStop` (`:180`), so a stopped screen can never report
  itself unavailable.
- The template takes `storeUnavailable || waitExpired` to the existing unavailable row (`:288`): the state means
  the same thing to the driver as issue #995's state does, so it says the same thing on screen. The trip logs
  once per bound with the `SCREEN` tag and no coordinate (`:249-251`, `guidelines/Logging.md` §3).
- `refreshAction()` (`:489-492`) is the spent wait's exit: the header carries it beside back only while
  `waitExpired` (`:277`), so a healthy screen's header is unchanged.
- `restartTheFavoritesObservation()` (`:260-264`) stops the period's observation and starts it again, then arms a
  fresh bound. It is `internal` because the host's action cannot be clicked from a JVM test; the action's listener
  calls exactly this method, so the case drives the same call the host would.

## Blast radius

- One production file (`FavoritesScreen.kt`), one test file, one guideline section, one spec delta.
- The other screens that serve a loading row keep their behaviour: the two preference screens express the same
  gate through `SafeScreen`'s `contentLoaded` seam (`PreferencesScreen.kt:74`, `PreferencesTopicScreen.kt:55`),
  which owns its own bound, and the remaining pickers read their content synchronously. Issue #995's unavailable
  state keeps its template and gains no action, so its case is unchanged.
- No resource, manifest, Gradle, dependency or native change.

## Alternatives the evidence eliminated

- **Report the fault from the observation seam.** That is issue #995's fix and it is already in the tree; it
  cannot cover a store whose `init` never returns, because no fault is ever raised — the hop simply never
  returns. A bound is the only state that can be reached from "nothing at all happened".
- **A pushed wait notice, like `RouteCalculatingScreen`.** A pushed screen *is* the displayed template and the
  library has no overlay (`guidelines/UICar.md` §3c, first rule), so a push would take the favourites list away
  from a driver who is on it; the state here replaces one row of the same list instead.
- **Leave the wait alone and let the driver reopen the list.** The report itself is the counter-evidence: the
  driver reopened the all-favourites level of the same menu and saw rows, and the starred level stayed on the
  loading row — a state that is terminal for the period, not for the screen, has to be visible and exitable.
- **Reuse `SafeScreen`'s `contentLoaded` seam.** `FavoritesScreen` builds its own `ListTemplate` through
  `carListTemplate` and does not extend `SafeScreen`; adopting that base class to reuse a seam would move every
  row action and every push of this screen onto a different path — a second mechanism for one bound.
- **Bound the wait in `FavoritesScreenObservations`.** The observation does not know what the screen renders, and
  its seam (`carFaultHandler`) deliberately confines faults to a log; a deadline there would need a new callback
  type for one screen's use. The screen already owns `scope` and `invalidate()`.

## Rollback

Revert the single commit: the bound, the `waitExpired` branch, the header action and the two cases go together,
and the spec delta is merged only on archive, so an unarchived revert leaves the spec unchanged. Nothing outside
`FavoritesScreen.kt`, its test and `guidelines/UICar.md` §3c is touched.

## Verification

- `./gradlew :auto:testDebugUnitTest --tests '*FavoritesScreenTest*'` — `tests="40" skipped="0" failures="0"`,
  recorded as `evidence/green-on-change.xml`.
- Red on HEAD before any production change:
  `aWaitWithNoPublicationIsBoundedByTheUnavailableRow` failed with
  `expected:<[Favorites unavailable]> but was:<[Loading...]>` — `evidence/red-on-head.xml`.
- The revert-check's mutation: the unavailable branch narrowed back to `if (storeUnavailable)`, both cases fail
  (each for its own clause), the file restored byte for byte, both green again — `evidence/red-when-mutated.xml`
  and `evidence/green-on-change.xml`.
- `guidelines/UICar.md` §3c gains the rule the screen broke; the guideline's own check
  (`bash tools/check-doc-routes.sh`) resolves it.
