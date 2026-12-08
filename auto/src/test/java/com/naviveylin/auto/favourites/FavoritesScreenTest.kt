package com.naviveylin.auto.favourites

import android.content.Context
import android.os.Looper
import androidx.car.app.Screen
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.lifecycle.Lifecycle
import com.framstag.libosmscout.client.FavoriteLocation
import com.naviveylin.core.guidance.SurfaceOrigin
import dagger.hilt.EntryPoints
import io.mockk.every
import io.mockk.just
import io.mockk.mockk
import io.mockk.Runs
import io.mockk.verify
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.R

/**
 * Template tests for [FavoritesScreen] (spec: auto-favorites — favorites
 * appear without re-entering the screen; The all-favorites mode lists groups first; spec:
 * car-list-row-limit — A car list never presents more rows than the host displays).
 *
 * The screen collects the favorites flow reactively: it shows "Loading" until
 * the first emission, then renders the level (or the empty state) and updates in
 * place when the store finishes loading after the screen is already open. The
 * collect is cancelled when the screen is destroyed so collectors do not
 * accumulate across open/close cycles. The all-favorites mode renders the group level; a group's own
 * favorites are a second screen of the same class (`groupName`), and neither level sends more rows
 * than the host reports.
 *
 * The screen resolves its providers via `EntryPointAccessors`, which delegates
 * to `EntryPoints.get(applicationContext, ...)` — stub the real application
 * context and intercept the Java static delegate (the Kotlin object's
 * `@JvmStatic` method cannot be mocked reliably, see ki_processing_failures.log).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class FavoritesScreenTest : FavoritesScreenTestBase() {
    @Test
    fun theProductionDefaultResolvesTheFavoritesProviderOnABackgroundThread() =
        runTest(mainDispatcherRule.dispatcher) {
            // The thread the host drives its callbacks on is the one this case runs on.
            val hostThread = Thread.currentThread()
            val screen = newScreenWithProductionDefault()

            awaitAccessorThreads(expected = 3)
            val resolved = favoritesProvider.accessorThreads.toList()

            assertEquals(
                "the case must observe every source, otherwise the guard is vacuous: " +
                    resolved.map { it.first },
                setOf("favoriteLocations", "groupOrder", "starredOrder"),
                resolved.map { it.first }.toSet()
            )
            assertTrue(
                "the production default resolved the provider on the host thread for " +
                    resolved.filter { it.second === hostThread }.map { it.first },
                resolved.none { it.second === hostThread }
            )

            screen.dispatchLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        }

    @Test
    fun screenTitleIsTheFavoritesResource() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: i18n-l10n — All user-facing text is translatable: the title is a
        // resource, never an English literal in the screen.
        val screen = newScreen()
        val template = screen.onGetTemplate()

        assertEquals(
            carContext.getString(R.string.favorites),
            template.header!!.title.toString()
        )
    }

    @Test
    fun starredScreenTitleIsTheStarredFavoritesResource() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(starredOnly = true)
        val template = screen.onGetTemplate()

        assertEquals(
            carContext.getString(R.string.starred_favorites),
            template.header!!.title.toString()
        )
        assertEquals("Starred favorites", template.header!!.title.toString())
    }

    @Test
    fun groupScreenTitleIsTheGroupsName() = runTest(mainDispatcherRule.dispatcher) {
        // A group's own level names the group it shows, so the driver sees which group the rows
        // belong to after the level opened (spec: auto-favorites — A group row opens that group's
        // favorites).
        val screen = newScreen(groupName = "Cities")

        assertEquals("Cities", screen.onGetTemplate().header!!.title.toString())
    }

    @Test
    fun unnamedFavoriteRowUsesTheResource() = runTest(mainDispatcherRule.dispatcher) {
        // A favorite the store holds without a name shows the resource row title,
        // not an English literal built in the screen (spec: i18n-l10n — All
        // user-facing text is translatable).
        favoritesProvider.flow.value =
            mapOf("Favorites" to listOf(FavoriteLocation(null, 51.5136, 7.4653)))
        val screen = newScreen(groupName = "Favorites")
        advanceUntilIdle()
        val template = screen.onGetTemplate()

        val titles = singleTitles(template)
        assertTrue("row titles were $titles", titles.contains(carContext.getString(R.string.unnamed_favorite)))
    }

    @Test
    fun showsLoadingBeforeFirstEmission() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen()
        // The collect has not run yet (StandardTestDispatcher): the first
        // template is the loading row.
        assertEquals(listOf("Loading..."), singleTitles(screen.onGetTemplate()))
    }

    // --- The store's readiness (spec auto-favorites — The favourites list distinguishes a loading
    // store from an empty one; design D3) ---

    @Test
    fun unreadyStoreShowsTheLoadingRowOnly() = runTest(mainDispatcherRule.dispatcher) {
        // The store is constructed with an empty map, so "not initialised yet" and "initialised and
        // holds no favorites" are the same content: without the readiness signal this state would
        // render the empty message and tell the driver their favorites are gone.
        // (spec: auto-favorites — An uninitialised store is not reported as empty)
        favoritesProvider.ready.value = false
        val screen = newScreen()
        advanceUntilIdle()

        val titles = singleTitles(screen.onGetTemplate())
        assertEquals(listOf("Loading..."), titles)
        assertTrue(
            "an uninitialised store must not be reported as empty, got $titles",
            !titles.contains(carContext.getString(R.string.no_favorites_saved))
        )
    }

    // --- The wait's bound and its exit (spec auto-favorites — A wait that publishes nothing is
    // bounded and offers its own exit; issue #994; guidelines/UICar.md §3c) ---

    /**
     * A virtual advance past any bound the screen could arm. The bound is a `delay` on the screen's own
     * scope, so the test scheduler owns it; a minute is past every value a car wait notice may carry, and
     * the assertions name the row rather than the number, so a later bound under a minute still trips.
     */
    private val pastTheWaitBound = 60_000L

    /** The titles of the header's end actions, in the order the host renders them. */
    private fun endHeaderActionTitles(template: ListTemplate): List<String> =
        template.header?.endHeaderActions?.map { it.title.toString() } ?: emptyList()

    /**
     * The store the bound is asserted against: readiness false, so the period resolves it, and an
     * initialisation that never returns, so that resolution publishes nothing at all (issue #994).
     */
    private fun aStoreThatNeverPublishes() {
        favoritesProvider.ready.value = false
        favoritesProvider.blockInit = true
    }

    @Test
    fun aWaitWithNoPublicationIsBoundedByTheUnavailableRow() = runTest(mainDispatcherRule.dispatcher) {
        aStoreThatNeverPublishes()
        val screen = newScreen()
        // `runCurrent` and not `advanceUntilIdle`: the latter spends the bound this case is about.
        runCurrent()

        // Below the bound the loading row is the honest template: a slow store is not reported as gone.
        assertEquals(listOf("Loading..."), singleTitles(screen.onGetTemplate()))

        advanceTimeBy(pastTheWaitBound + 1)
        runCurrent()

        val template = screen.onGetTemplate()
        assertEquals(
            "a wait that published nothing must not outlive the loading row",
            listOf(carContext.getString(R.string.favorites_unavailable)),
            singleTitles(template)
        )
        assertEquals(
            "the wait's exit is one titled header action beside the back action",
            listOf(carContext.getString(R.string.refresh)),
            endHeaderActionTitles(template)
        )
    }

    @Test
    fun theWaitsExitRestartsTheObservationInsideAFreshBound() = runTest(mainDispatcherRule.dispatcher) {
        aStoreThatNeverPublishes()
        val screen = newScreen()
        advanceTimeBy(pastTheWaitBound + 1)
        runCurrent()
        assertEquals(
            "the exit is only offered once the bound is spent",
            listOf(carContext.getString(R.string.favorites_unavailable)),
            singleTitles(screen.onGetTemplate())
        )
        val attemptsBeforeTheExit = favoritesProvider.initAttempts

        // The host's action is not clickable from a test; the seam its listener calls is the same call.
        screen.restartTheFavoritesObservation()
        runCurrent()

        assertEquals(
            "the exit re-observes the store, so a second initialisation is attempted",
            attemptsBeforeTheExit + 1,
            favoritesProvider.initAttempts
        )
        assertEquals(
            "the restarted period is a fresh wait, so its bound starts unspent",
            listOf("Loading..."),
            singleTitles(screen.onGetTemplate())
        )

        advanceTimeBy(pastTheWaitBound + 1)
        runCurrent()
        assertEquals(
            "and the fresh bound is spent the same way, so the exit is not a one-off",
            listOf(carContext.getString(R.string.favorites_unavailable)),
            singleTitles(screen.onGetTemplate())
        )
    }

    @Test
    fun aReadyStoresPublishedStateIsShown() = runTest(mainDispatcherRule.dispatcher) {
        // The state the store already holds is what the screen renders once the observation has
        // published it: no loading row for a known state (spec: auto-favorites — A ready store's
        // published state is shown; the row may still cover the publication itself, which on device
        // was as long as the session's first render congested the main dispatcher, TODO.md §176).
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home"), fav("Work")))
        val screen = newScreen(groupName = "Favorites")
        advanceUntilIdle()

        val titles = singleTitles(screen.onGetTemplate())
        assertEquals(listOf("Home", "Work"), titles)
        assertTrue(
            "a ready store must not render a loading or empty row, got $titles",
            titles.none {
                it == carContext.getString(R.string.loading) ||
                    it == carContext.getString(R.string.no_favorites_saved)
            }
        )
    }

    @Test
    fun readyEmptyStoreShowsTheEmptyState() = runTest(mainDispatcherRule.dispatcher) {
        // Ready and genuinely empty: the empty message is the honest state, never the loading row.
        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(listOf("No favorites saved"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun anUnavailableStoreRendersTheUnavailableRow() = runTest(mainDispatcherRule.dispatcher) {
        // Issue #995 (spec `auto-favorites` — A store that cannot be observed is reported, not left
        // loading): both resolution attempts fault, so the observation ends with the failure state. The
        // loading row means "initialising" — a claim the screen must drop once no observation is left to
        // end it, because the screen would otherwise wait forever.
        favoritesProvider.failAccessors = true
        val screen = newScreen()
        advanceUntilIdle()

        val titles = singleTitles(screen.onGetTemplate())
        assertEquals(listOf(carContext.getString(R.string.favorites_unavailable)), titles)
        assertTrue(
            "an unavailable store must not keep a loading row, got $titles",
            !titles.contains(carContext.getString(R.string.loading))
        )
    }

    @Test
    fun readinessCompletesWhileOpenUpdatesInPlace() = runTest(mainDispatcherRule.dispatcher) {
        favoritesProvider.ready.value = false
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home")))
        val screen = newScreen(groupName = "Favorites")
        advanceUntilIdle()
        val unreadyTemplate = screen.onGetTemplate()
        assertEquals(
            "an uninitialised store shows the loading row even though its map already holds rows",
            listOf("Loading..."),
            singleTitles(unreadyTemplate)
        )

        // The store finishes initialising while the screen is open.
        favoritesProvider.ready.value = true
        advanceUntilIdle()

        assertEquals(listOf("Home"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun emptyStoreShowsNoFavoritesSaved() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen()
        advanceUntilIdle()
        assertEquals(listOf("No favorites saved"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun lateEmissionUpdatesListWithoutReentering() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(groupName = "Favorites")
        advanceUntilIdle() // collect runs, store still empty
        assertEquals(listOf("No favorites saved"), singleTitles(screen.onGetTemplate()))

        // The store finishes loading while the screen is already open.
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home"), fav("Work")))
        advanceUntilIdle()

        assertEquals(listOf("Home", "Work"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun scopeCancelledOnDestroy() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(groupName = "Favorites")
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home")))
        advanceUntilIdle()
        assertEquals(listOf("Home"), singleTitles(screen.onGetTemplate()))

        // Destroy the screen via the real lifecycle path: the observation must
        // stop. `newScreen()` already drove the registry to STARTED, so only the
        // down edge is left (dispatchLifecycleEvent runs synchronously on the
        // Robolectric main thread via ThreadUtils.runOnMain).
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        org.robolectric.Shadows.shadowOf(Looper.getMainLooper()).idle()

        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home"), fav("Work")))
        advanceUntilIdle()

        // Still the pre-destroy data: the cancelled collect did not re-render.
        assertEquals(listOf("Home"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun aStoppedScreenAppliesNothingAndTheStateArrivesOnStart() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto/screen-observation — A stopped screen performs no renderer or host work, and
        // Observations are re-established with the current state on start; auto-favorites — a group
        // reorder received while the list is stopped is applied on the next start.
        val screen = newScreen(groupName = "Favorites")
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home")))
        advanceUntilIdle()
        assertEquals(listOf("Home"), singleTitles(screen.onGetTemplate()))

        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_STOP)
        advanceUntilIdle()

        // The phone adds a favorite while the car list is stopped.
        favoritesProvider.flow.value = mapOf("Favorites" to listOf(fav("Home"), fav("Work")))
        advanceUntilIdle()

        assertEquals(
            "a stopped screen applies nothing (and invalidates nothing)",
            listOf("Home"),
            singleTitles(screen.onGetTemplate())
        )

        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_START)
        advanceUntilIdle()

        assertEquals(
            "the current state is applied on start",
            listOf("Home", "Work"),
            singleTitles(screen.onGetTemplate())
        )
    }

    @Test
    fun listFollowsTheStoredFavoriteOrder() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(groupName = "Cities")
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome"), fav("Berlin"), fav("Paris"))
        )
        advanceUntilIdle()

        assertEquals(listOf("Rome", "Berlin", "Paris"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun aReorderedStoreUpdatesTheListInPlace() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(groupName = "Cities")
        favoritesProvider.flow.value = mapOf("Cities" to listOf(fav("Berlin"), fav("Rome")))
        advanceUntilIdle()
        assertEquals(listOf("Berlin", "Rome"), singleTitles(screen.onGetTemplate()))

        // Same group, favorites reordered on the phone.
        favoritesProvider.flow.value = mapOf("Cities" to listOf(fav("Rome"), fav("Berlin")))
        advanceUntilIdle()

        assertEquals(listOf("Rome", "Berlin"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun rowsOfferNoReorderAffordanceAndSelectionStillNavigates() =
        runTest(mainDispatcherRule.dispatcher) {
            every { navigationViewModel.navigateTo(any(), any(), any(), any()) } just Runs
            val screen = newScreen(groupName = "Cities")
            favoritesProvider.flow.value = mapOf("Cities" to listOf(fav("Rome"), fav("Berlin")))
            advanceUntilIdle()

            val rows = rows(screen.onGetTemplate())
            assertTrue("car rows must not carry reorder actions", rows.all { it.actions.isEmpty() })

            // Selecting a row still starts the destination-picker flow.
            rows.first().onClickDelegate?.sendClick(mockk(relaxed = true))
            verify { navigationViewModel.navigateTo(51.5136, 7.4653, any(), SurfaceOrigin.CAR) }
        }

    // --- The all-favorites level: one row per group (spec auto-favorites — The all-favorites mode
    // lists groups first; design D1/D3) ---

    /**
     * Replaces `theAllFavoritesModeStillUsesGroupSections`, which asserted the flat sectioned list
     * the host truncated: the all-favorites mode now starts one level above it.
     */
    @Test
    fun theAllFavoritesModeStartsAtTheGroupLevel() = runTest(mainDispatcherRule.dispatcher) {
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Work" to listOf(fav("Office"))
        )
        favoritesProvider.order.value = listOf("Cities", "Work")
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate()
        assertEquals(listOf("Cities", "Work"), singleTitles(template))
        assertTrue(
            "the group level is one list of group rows, not one section per group",
            template.sectionedLists.isEmpty()
        )
    }

    @Test
    fun groupRowsFollowTheStoredGroupOrder() = runTest(mainDispatcherRule.dispatcher) {
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Work" to listOf(fav("Office")),
            "Home" to listOf(fav("Flat"))
        )
        favoritesProvider.order.value = listOf("Home", "Cities", "Work")
        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(listOf("Home", "Cities", "Work"), singleTitles(screen.onGetTemplate()))
    }

    /**
     * The conflation case the order channel exists for: the map value is unchanged,
     * so a reorder reaches the car screen only through `groupOrder`.
     */
    @Test
    fun aGroupReorderUpdatesTheRowsInPlace() = runTest(mainDispatcherRule.dispatcher) {
        val groups = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Work" to listOf(fav("Office"))
        )
        favoritesProvider.flow.value = groups
        favoritesProvider.order.value = listOf("Cities", "Work")
        val screen = newScreen()
        advanceUntilIdle()
        assertEquals(listOf("Cities", "Work"), singleTitles(screen.onGetTemplate()))

        // Same map instance, same contents — only the order moved.
        favoritesProvider.flow.value = groups
        favoritesProvider.order.value = listOf("Work", "Cities")
        advanceUntilIdle()

        assertEquals(listOf("Work", "Cities"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun aGroupTheOrderDoesNotNameStillAppears() = runTest(mainDispatcherRule.dispatcher) {
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Fresh" to listOf(fav("Brand new"))
        )
        favoritesProvider.order.value = listOf("Cities")
        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(listOf("Cities", "Fresh"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun aNameTheStoreNoLongerHoldsIsSkipped() = runTest(mainDispatcherRule.dispatcher) {
        favoritesProvider.flow.value = mapOf("Cities" to listOf(fav("Rome")))
        favoritesProvider.order.value = listOf("Gone", "Cities")
        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(listOf("Cities"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun groupRowsShowTheNameAndCount() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto-favorites — Group headers shown: the group name and the group's favorite count,
        // under the wording the phone's group card uses. A car list row carries no tinted background,
        // so there is no color indicator.
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome"), fav("Berlin"), fav("Paris")),
            "Solo" to listOf(fav("Only"))
        )
        favoritesProvider.order.value = listOf("Cities", "Solo")
        val screen = newScreen()
        advanceUntilIdle()

        val rows = rows(screen.onGetTemplate())
        val cities = rows.single { it.title.toString() == "Cities" }
        assertEquals(
            carContext.resources.getQuantityString(R.plurals.favorite_count, 3, 3),
            cities.texts.single().toString()
        )
        assertEquals("3 favorites", cities.texts.single().toString())

        val solo = rows.single { it.title.toString() == "Solo" }
        assertEquals("1 favorite", solo.texts.single().toString())
    }

    @Test
    fun anEmptyGroupIsNotListedOnTheCar() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto-favorites — A group holding no favorites is not listed. No car affordance can
        // move a favorite into a group the driver just created, so a car row for it would be a dead
        // end. (The phone's group grid keeps listing it: FavoritesViewModelTest
        // `addGroup creates group and shows snackbar` asserts the new, empty group reaches the grid.)
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Empty" to emptyList()
        )
        favoritesProvider.order.value = listOf("Cities", "Empty")
        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(listOf("Cities"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun theGroupLevelOffersNoManagementAction() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto-favorites — Groups stay read-only; fav-management-ui — Car favorites screen
        // offers no move action. The car templates cannot express the destination-group step, and the
        // surface has to stay operable while driving.
        every { navigationViewModel.navigateTo(any(), any(), any(), any()) } just Runs
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome")),
            "Work" to listOf(fav("Office"))
        )
        favoritesProvider.order.value = listOf("Cities", "Work")
        val groupLevel = newScreen()
        advanceUntilIdle()

        val groupRows = rows(groupLevel.onGetTemplate())
        assertTrue(
            "a car group row must not carry a management action: $groupRows",
            groupRows.all { it.actions.isEmpty() }
        )

        // A group's own rows are read-only too, and selecting one still starts the picker.
        val group = newScreen(groupName = "Cities")
        advanceUntilIdle()
        val favoriteRows = rows(group.onGetTemplate())
        assertTrue(
            "a car favorite row must not carry a management action: $favoriteRows",
            favoriteRows.all { it.actions.isEmpty() }
        )
        favoriteRows.single().onClickDelegate!!.sendClick(mockk(relaxed = true))
        verify { navigationViewModel.navigateTo(51.5136, 7.4653, any(), SurfaceOrigin.CAR) }
    }

    @Test
    fun aGroupRowOpensTheGroupsFavorites() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto-favorites — A group row opens that group's favorites, in the stored favorite
        // order; the push leaves the host's click callback (spec: car-host-fault-isolation).
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Rome"), fav("Berlin")),
            "Work" to listOf(fav("Office"))
        )
        favoritesProvider.order.value = listOf("Cities", "Work")
        val groupLevel = newScreen()
        advanceUntilIdle()

        pushed.clear()
        tapRow(groupLevel.onGetTemplate(), "Cities")
        assertEquals(
            "the click callback must not build the group screen",
            emptyList<FavoritesScreen>(),
            pushed.filterIsInstance<FavoritesScreen>()
        )
        advanceUntilIdle()

        val group = startPushedFavorites().single()
        advanceUntilIdle()

        assertEquals("Cities", group.onGetTemplate().header!!.title.toString())
        assertEquals(listOf("Rome", "Berlin"), singleTitles(group.onGetTemplate()))
    }

    @Test
    fun aFavoriteMovedOnThePhoneAppearsInTheDestinationGroup() =
        runTest(mainDispatcherRule.dispatcher) {
            // Spec: fav-management-ui — A move made on the phone is visible on the car.
            favoritesProvider.flow.value = mapOf(
                "Cities" to listOf(fav("Rome")),
                "Work" to listOf(fav("Office"))
            )
            favoritesProvider.order.value = listOf("Cities", "Work")
            val cities = newScreen(groupName = "Cities")
            val work = newScreen(groupName = "Work")
            advanceUntilIdle()
            assertEquals(listOf("Rome"), singleTitles(cities.onGetTemplate()))

            // The user moves the favorite into another group on the phone: only the store changes.
            favoritesProvider.flow.value = mapOf(
                "Cities" to emptyList(),
                "Work" to listOf(fav("Office"), fav("Rome"))
            )
            advanceUntilIdle()

            assertEquals(listOf("Office", "Rome"), singleTitles(work.onGetTemplate()))
            assertEquals(
                "the source group holds nothing any more",
                listOf(carContext.getString(R.string.no_favorites_saved)),
                singleTitles(cities.onGetTemplate())
            )
        }

}
