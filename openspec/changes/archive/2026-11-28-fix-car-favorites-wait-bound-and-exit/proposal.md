# Fix: the car favourites wait has a bound and an exit

LOOP-ROUTE: guidelines/UICar.md §3c

## Why

Observed on the head unit on 2026-11-21 (owner): `Markierte Favoriten` showed only `Wird geladen...` and
stayed on it, while the all-favourites entry of the same menu listed rows. Both levels render through one
screen and one observation (`starredOnly` is the only difference), so the differing instance — one started
period whose first publication never arrived — carries the defect, not the mode.

**Root cause — nothing bounds the wait for the started period's first publication.** `loaded` is set only by
the first emission of the screen's observation (`auto/src/main/java/com/naviveylin/auto/FavoritesScreen.kt:225`,
inside `onFavorites`), and the loading row is served for as long as the gate is open
(`FavoritesScreen.kt:292`: `if (!loaded || !storeReady) loadingList()`). Nothing else can close that gate, and
nothing else can be shown while it is open:

1. **No bound.** No `delay`, `timeout` or deadline exists in the screen (`grep -n 'delay\|timeout' auto/src/main/java/com/naviveylin/auto/FavoritesScreen.kt`
   was empty before this change), so a period whose observation publishes nothing renders the loading row
   until the screen is left.
2. **Two different faults reach the same terminal state.** A fault in the observation seam is confined and
   only logged (`CarScreenObservations.kt:119-121`, the fault handler), and a store whose initialisation
   never returns (`FavoritesScreenObservations.kt:96-110` awaits `init` on the background hop before the
   first publication) both leave `loaded` false forever. They are indistinguishable from a slow store, and
   `guidelines/Logging.md` §3 keeps the log coordinate-free, so the driver gets no signal at all.
3. **No exit.** The template's header carries the title and `Action.BACK` and nothing else
   (`FavoritesScreen.kt:272-279`), so the only way out of the state is leaving the screen.

**Red test (fails on HEAD, passes after the fix).**
`FavoritesScreenTest.aWaitWithNoPublicationIsBoundedByTheUnavailableRow`
(`auto/src/test/java/com/naviveylin/auto/FavoritesScreenTest.kt:328`) drives a fake provider whose store never
becomes ready and whose `init` never returns (`:322-326`, `:1057-1075`), advances the test scheduler past any
bound the screen could arm, and asserts the unavailable row and the one `refresh` header action. On HEAD
(base `856269d9`) it failed for the right reason — `AssertionError: a wait that published nothing must not
outlive the loading row expected:<[Favorites unavailable]> but was:<[Loading...]>` — recorded as
`evidence/red-on-head.xml`.
`FavoritesScreenTest.theWaitsExitRestartsTheObservationInsideAFreshBound`
(`FavoritesScreenTest.kt:354`) drives the exit and asserts a second initialisation attempt and a fresh,
unspent bound; its mutation run is `evidence/red-when-mutated.xml`.

**Owning requirement.** `auto-favorites` — "The favourites list distinguishes a loading store from an empty
one" says when the loading row may appear and never says how long; this change ADDS the requirement that
bounds it, beside issue #995's "A store that cannot be observed is reported, not left loading".

**Owning guideline.** `guidelines/UICar.md` §3c ("Car wait notices (a wait the driver can see and leave)") owns
the rule the screen broke: a wait the driver can see must also be one he can leave. The section gains one rule
for a screen that waits for its own store, stating the bound this screen carries and naming the two screens
whose wait is already bounded by another seam.

**Surface** — counted before the plan was fixed, with the command the count came from
(`bash tools/look.sh 'loadingList'`): `4 matches in 3 files` — one production file
(`FavoritesScreen.kt`, 2 matches), the rest are archived kover reports of an earlier change. The rule's other
holders, read with the same pass: `FavoritesScreenTest.kt` (the gate's cases and the fake provider),
`guidelines/UICar.md` §3c, `openspec/specs/auto-favorites/spec.md`. The preference screens carry the same
`!loaded` gate but express it through `SafeScreen`'s `contentLoaded` seam (`PreferencesScreen.kt:74`,
`PreferencesTopicScreen.kt:55`), which bounds its own wait — they owe nothing here.

## What Changes

- `FavoritesScreen` bounds the started period's wait for its first publication
  (`FavoritesScreen.kt:243-257`, `FAVORITES_WAIT_BOUND_MS = 8_000L`, `:502`): a `delay` on the screen's own
  scope, armed where the period begins (`:164-166`), cancelled by the first state that arrives (`:226-228`)
  and by the period's end (`:180`).
- The spent bound is a third rendered state: the screen serves the existing unavailable row
  (`FavoritesScreen.kt:288`, `:455`) instead of the loading row, and logs the trip once, coordinate-free
  (`SCREEN` tag, flags only — `guidelines/Logging.md` §3).
- The spent state offers its own exit: one header end action titled `refresh`
  (`FavoritesScreen.kt:277`, `:489`) that stops the period's observation and starts it again under a fresh
  bound (`restartTheFavoritesObservation`, `:260-264`).
- `auto-favorites`: one requirement is ADDED — "A wait that publishes nothing is bounded and offers its own
  exit" — with three scenarios, each naming its case. Issue #995's requirement (the store that cannot be
  observed) is untouched: its state keeps its template and gains no action.
- `guidelines/UICar.md` §3c gains one rule, in this section's own words and figures. No §3a figure is restated
  (the owner's recorded decision A on #994).

## Impact

Affected modules and files:

- `:auto` — `auto/src/main/java/com/naviveylin/auto/FavoritesScreen.kt`: the bound, the state it introduces and
  the refresh action.
- Tests — `auto/src/test/java/com/naviveylin/auto/FavoritesScreenTest.kt`: two cases added
  (`aWaitWithNoPublicationIsBoundedByTheUnavailableRow`, `theWaitsExitRestartsTheObservationInsideAFreshBound`)
  and their fixtures in `FakeFavoritesProvider` (`blockInit`, `initAttempts`).
- `guidelines/UICar.md` §3c — one rule.
- `openspec/specs/auto-favorites/spec.md` — one ADDED requirement (merged on archive).
- No resource, manifest, Gradle or dependency change: `refresh` and `favorites_unavailable` already exist in
  both locales (`auto/src/main/res/values/strings.xml:87-90`,
  `auto/src/main/res/values-de/strings.xml:82-85`). No native/JNI change, no submodule patch.
