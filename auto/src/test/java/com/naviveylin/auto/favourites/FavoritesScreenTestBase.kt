package com.naviveylin.auto.favourites

import android.content.Context
import androidx.car.app.AppManager
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.StarredFavoriteLocation
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoFavoritesProvider
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.guidance.SurfaceOrigin
import dagger.hilt.EntryPoints
import io.mockk.every
import io.mockk.just
import io.mockk.mockk
import io.mockk.mockkStatic
import io.mockk.Runs
import io.mockk.verify
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.coroutines.yield
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import java.util.concurrent.ConcurrentLinkedQueue
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.R
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.testCarContext

// The fake host, the fake providers and the template readers the favourites-screen cases share. The cases
// themselves are `FavoritesScreenTest`.
@OptIn(ExperimentalCoroutinesApi::class)
abstract class FavoritesScreenTestBase {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    internal val carContext = testCarContext()
    internal val navigationViewModel = mockk<NavigationViewModel>()
    internal val entryPoint = mockk<AutoEntryPoint>()
    internal val favoritesProvider = FakeFavoritesProvider()

    /** The host's constraint service: the row capacity of one list (spec: car-list-row-limit). */
    internal val constraintManager = mockk<ConstraintManager>()

    /** The screen manager the pushes land on, with every pushed screen recorded. */
    internal val screenManager = mockk<ScreenManager>(relaxed = true)
    internal val pushed = mutableListOf<Screen>()

    /** How often the screen asked the host for its capacity, across all screens of a case. */
    internal var capacityQueries = 0

    /** The car API level the fake host reports (car-app 1.7.0's `CarContext.getCarAppApiLevel`). */
    internal var hostApiLevel = 7

    /** The row capacity the fake host reports for a list. */
    internal var hostCapacity = CarListCapacityReader.LIBRARY_DEFAULT

    /** When true, the fake host's capacity query fails (a dead or unanswering host). */
    internal var hostQueryFails = false

    @Before
    fun setUp() {
        every { carContext.getCarService(ScreenManager::class.java) } returns screenManager
        every { screenManager.push(any<Screen>()) } answers { pushed += firstArg<Screen>() }
        // `Screen.invalidate()` asks the host through AppManager: the screen's list observation is
        // only invalidated while it is started, so this service is reached now (an unstubbed service
        // makes the observation fault instead of updating the list).
        every { carContext.getCarService(AppManager::class.java) } returns mockk(relaxed = true)
        every { carContext.applicationContext } returns ApplicationProvider.getApplicationContext<Context>()
        // A production host: a modern car API level that answers the capacity query with the Car App
        // Library's own default, so a case has to opt into a different host explicitly.
        every { carContext.carAppApiLevel } answers { hostApiLevel }
        every { carContext.getCarService(ConstraintManager::class.java) } returns constraintManager
        every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
            capacityQueries++
            if (hostQueryFails) throw IllegalStateException("host is dead")
            hostCapacity
        }
        mockkStatic(EntryPoints::class)
        every { EntryPoints.get(any(), AutoEntryPoint::class.java) } returns entryPoint
        every { entryPoint.autoFavoritesProvider() } returns favoritesProvider
    }

    /**
     * A screen in its started period, with the hop that touches the provider owned by the test
     * scheduler (design D1's injectable dispatcher). The favorites/order observation lives on that
     * period (spec: auto/screen-observation; design D6), so a case that wants the list to observe the
     * store has to start the screen the way the host does.
     */
    internal fun newScreen(
        starredOnly: Boolean = false,
        groupName: String? = null,
        page: Int = 0
    ): FavoritesScreen = start(
        FavoritesScreen(
            carContext = carContext,
            navigationViewModel = navigationViewModel,
            starredOnly = starredOnly,
            groupName = groupName,
            page = page,
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
    )

    /**
     * A screen started with no dispatcher: the production default owns the hop that resolves the
     * provider, which is what
     * [theProductionDefaultResolvesTheFavoritesProviderOnABackgroundThread] asserts.
     */
    internal fun newScreenWithProductionDefault(): FavoritesScreen =
        start(FavoritesScreen(carContext, navigationViewModel))

    internal fun start(screen: FavoritesScreen): FavoritesScreen {
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_CREATE)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_START)
        return screen
    }

    /** The screens the row taps pushed, each started the way the host starts a pushed screen. */
    internal fun startPushedFavorites(): List<FavoritesScreen> =
        pushed.filterIsInstance<FavoritesScreen>().onEach { start(it) }

    /** The rows of the single list a `ListTemplate` carries. */
    internal fun rows(template: ListTemplate): List<Row> =
        template.singleList!!.items.filterIsInstance<Row>()

    internal fun singleTitles(template: ListTemplate): List<String> =
        rows(template).map { it.title.toString() }

    internal fun fav(name: String) = FavoriteLocation(name, 51.5136, 7.4653)

    /** Tap the row titled [title] — the way the host delivers it: through the row's click delegate. */
    internal fun tapRow(template: ListTemplate, title: String) {
        val row = rows(template).firstOrNull { it.title.toString() == title }
        assertNotNull("no row titled $title in ${singleTitles(template)}", row)
        row!!.onClickDelegate!!.sendClick(mockk(relaxed = true))
    }

    /**
     * Pump the test scheduler while the resolution's real background dispatcher progresses, until
     * every source accessor has been reached. The bound is a backstop, not the assertion
     * (spec `unit-test-suite-runtime` — A case awaits the state it needs, not a proxy of it).
     */
    internal fun TestScope.awaitAccessorThreads(expected: Int, timeoutMs: Long = 3_000) {
        runBlocking {
            withTimeoutOrNull(timeoutMs) {
                while (favoritesProvider.accessorThreads.size < expected) {
                    advanceUntilIdle()
                    yield()
                }
                true
            }
        }
        advanceUntilIdle()
    }

    /**
     * The risk the additive dispatcher parameter carries: every production call site (RootScreen,
     * MapScreen, the session) passes no dispatcher, so the default itself must keep the provider — and
     * with it the native client's first touch, which builds it — off the car-app host thread
     * (spec: auto-map-renderer — "A screen observation resolves its provider off the host thread";
     * design D1).
     */

    // --- The row capacity (spec: car-list-row-limit — A car list never presents more rows than the
    // host displays; Items beyond the capacity stay reachable; design D2/D4) ---

    /** A store of [count] single-favorite groups, in group order. */
    internal fun groupStore(count: Int) {
        val names = (1..count).map { "Group$it" }
        favoritesProvider.flow.value = names.associateWith { listOf(fav("Fav-$it")) }
        favoritesProvider.order.value = names
    }

    @Test
    fun aLargerHostCapacityShowsMoreRows() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The capacity follows the host" — the same store shows every group on a host that
        // reports 8 rows, while the library default of 6 caps the list and leaves the rest behind the
        // page row.
        groupStore(8)

        hostCapacity = 8
        val larger = newScreen()
        advanceUntilIdle()
        assertEquals((1..8).map { "Group$it" }, singleTitles(larger.onGetTemplate()))

        hostCapacity = 6
        val smaller = newScreen()
        advanceUntilIdle()
        assertEquals(
            (1..6).map { "Group$it" } + carContext.getString(R.string.more_items, 2),
            singleTitles(smaller.onGetTemplate())
        )
    }

    @Test
    fun anUnanswerableHostFallsBackToTheLibraryDefault() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "A host that cannot be asked uses the library's default" — a host below car API 2
        // (ConstraintManager is @RequiresCarApi(2), the manifest declares minCarApiLevel = 1) and a
        // host whose query fails. Both must render a bounded list, never an unbounded one.
        groupStore(8)
        val expected = (1..6).map { "Group$it" } + carContext.getString(R.string.more_items, 2)

        hostApiLevel = 1
        val oldHost = newScreen()
        advanceUntilIdle()
        assertEquals(
            "a host below car API 2 must not be queried at all",
            0,
            capacityQueries
        )
        assertEquals(expected, singleTitles(oldHost.onGetTemplate()))

        hostApiLevel = 7
        hostQueryFails = true
        val deadHost = newScreen()
        advanceUntilIdle()
        assertEquals(1, capacityQueries)
        assertEquals(expected, singleTitles(deadHost.onGetTemplate()))
    }

    @Test
    fun eachScreenReadsTheCapacityForItself() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "Capacity is re-read per screen" — a value cached from the first screen would be a
        // different content type's or moment's answer.
        groupStore(1)

        newScreen()
        advanceUntilIdle()
        assertEquals("one query per screen start", 1, capacityQueries)

        newScreen(groupName = "Group1")
        advanceUntilIdle()
        assertEquals("the second screen asked for itself", 2, capacityQueries)
    }

    @Test
    fun theTemplateBuildPerformsNoHostQuery() = runTest(mainDispatcherRule.dispatcher) {
        // The read belongs to the started period and runs off the host thread (design D2): building a
        // template, which the host calls from its own answering path, must not call the host.
        groupStore(2)
        val screen = newScreen()
        advanceUntilIdle()
        val afterStart = capacityQueries

        repeat(3) { screen.onGetTemplate() }

        assertEquals("a template build queried the host", afterStart, capacityQueries)
        assertEquals(1, capacityQueries)
    }

    @Test
    fun thePageRowOpensTheNextSlice() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The final row opens the next page", "The list fits the host's capacity", "The last
        // page offers no further row" — the screen-level cap: page 0 carries exactly the capacity's
        // rows plus the page row, and following the row reaches the remainder.
        hostCapacity = 2
        groupStore(3)

        val first = newScreen()
        advanceUntilIdle()
        assertEquals(
            listOf("Group1", "Group2", carContext.getString(R.string.more_items, 1)),
            singleTitles(first.onGetTemplate())
        )

        pushed.clear()
        tapRow(first.onGetTemplate(), carContext.getString(R.string.more_items, 1))
        advanceUntilIdle()
        val second = startPushedFavorites().single()
        advanceUntilIdle()

        assertEquals(
            "the next page begins with the first item the previous page did not show",
            listOf("Group3"),
            singleTitles(second.onGetTemplate())
        )
    }

    // --- Starred mode (spec auto-favorites — one ordered list; spec starred-ordering) ---

    @Test
    fun theGroupLevelCarriesTheStarredEntryFirst() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: auto-favorites — The all-favourites mode lists the starred entry first when there is
        // one (issue #1111). The entry is the first row of the level's ordered sequence, carries the
        // starred wording and its count, and the menu no longer spends a row on it.
        groupStore(2)
        favoritesProvider.starred.value = starred("Cities" to "Berlin", "Cities" to "Rome")

        val screen = newScreen()
        advanceUntilIdle()

        val rows = rows(screen.onGetTemplate())
        assertEquals(
            listOf("Starred favorites", "Group1", "Group2"),
            rows.map { it.title.toString() }
        )
        assertEquals(
            "the entry carries the starred level's count",
            carContext.resources.getQuantityString(R.plurals.favorite_count, 2, 2),
            rows.first().texts.single().toString()
        )
        assertNotNull("the entry opens the starred level", rows.first().onClickDelegate)
    }

    @Test
    fun noStarredEntryWhileNothingIsStarred() = runTest(mainDispatcherRule.dispatcher) {
        groupStore(2)

        val screen = newScreen()
        advanceUntilIdle()

        assertEquals(
            listOf("Group1", "Group2"),
            singleTitles(screen.onGetTemplate())
        )
    }

    @Test
    fun theStarredEntryOpensTheStarredLevel() = runTest(mainDispatcherRule.dispatcher) {
        groupStore(1)
        favoritesProvider.starred.value = starred("Cities" to "Berlin")

        val screen = newScreen()
        advanceUntilIdle()

        pushed.clear()
        tapRow(screen.onGetTemplate(), "Starred favorites")
        advanceUntilIdle()

        val pushedScreens = startPushedFavorites()
        advanceUntilIdle()
        assertEquals("one push", 1, pushedScreens.size)
        assertEquals(
            "the pushed screen is the starred level",
            carContext.getString(R.string.starred_favorites),
            pushedScreens.single().onGetTemplate().header!!.title.toString()
        )
        assertEquals(
            listOf("Berlin"),
            singleTitles(pushedScreens.single().onGetTemplate())
        )
    }

    @Test
    fun theStarredEntryIsPartitionedWithTheGroups() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: car-list-row-limit — the level's rows are partitioned at the host capacity, so the
        // starred entry pages with the groups instead of being a fixed header later pages lose
        // (issue #1111). A capacity of one puts the entry alone on the first page and the groups behind
        // the page row.
        hostCapacity = 1
        groupStore(2)
        favoritesProvider.starred.value = starred("Cities" to "Berlin")

        val first = newScreen()
        advanceUntilIdle()
        assertEquals(
            listOf("Starred favorites", carContext.getString(R.string.more_items, 2)),
            singleTitles(first.onGetTemplate())
        )

        pushed.clear()
        tapRow(first.onGetTemplate(), carContext.getString(R.string.more_items, 2))
        advanceUntilIdle()
        val second = startPushedFavorites().single()
        advanceUntilIdle()

        assertEquals(
            "the next page begins with the first row the entry's page did not show",
            listOf("Group1", carContext.getString(R.string.more_items, 1)),
            singleTitles(second.onGetTemplate())
        )
    }

    internal fun starred(vararg entries: Pair<String, String>) =
        entries.map { StarredFavoriteLocation(it.first, fav(it.second)) }

    @Test
    fun starredModeRendersTheStoredStarredOrderAsOneList() =
        runTest(mainDispatcherRule.dispatcher) {
            val screen = newScreen(starredOnly = true)
            favoritesProvider.flow.value = mapOf(
                "Cities" to listOf(fav("Berlin"), fav("Rome")),
                "Work" to listOf(fav("Office"))
            )
            // One order spanning groups: the Work favorite sits between the two
            // Cities favorites, which group sections could not express.
            favoritesProvider.starred.value = starred(
                "Cities" to "Berlin", "Work" to "Office", "Cities" to "Rome"
            )
            advanceUntilIdle()

            val template = screen.onGetTemplate()
            assertEquals(listOf("Berlin", "Office", "Rome"), singleTitles(template))
            assertTrue(
                "the starred mode is one list, not group sections",
                template.sectionedLists.isEmpty()
            )
        }

    @Test
    fun aStarredReorderUpdatesTheListInPlace() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(starredOnly = true)
        favoritesProvider.starred.value = starred("Cities" to "Berlin", "Cities" to "Rome")
        advanceUntilIdle()
        assertEquals(listOf("Berlin", "Rome"), singleTitles(screen.onGetTemplate()))

        // Reordered on the phone while the car screen is open.
        favoritesProvider.starred.value = starred("Cities" to "Rome", "Cities" to "Berlin")
        advanceUntilIdle()

        assertEquals(listOf("Rome", "Berlin"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun starredModeOffersNoReorderAffordanceAndSelectionStillNavigates() =
        runTest(mainDispatcherRule.dispatcher) {
            every { navigationViewModel.navigateTo(any(), any(), any(), any()) } just Runs
            val screen = newScreen(starredOnly = true)
            favoritesProvider.starred.value = starred("Cities" to "Rome")
            advanceUntilIdle()

            val rows = rows(screen.onGetTemplate())
            assertTrue("car rows must not carry reorder actions", rows.all { it.actions.isEmpty() })

            rows.first().onClickDelegate?.sendClick(mockk(relaxed = true))
            verify { navigationViewModel.navigateTo(51.5136, 7.4653, any(), SurfaceOrigin.CAR) }
        }

    @Test
    fun starredModeWithNothingStarredShowsTheHint() = runTest(mainDispatcherRule.dispatcher) {
        val screen = newScreen(starredOnly = true)
        favoritesProvider.flow.value = mapOf("Cities" to listOf(fav("Rome")))
        advanceUntilIdle()

        assertEquals(listOf("No starred favorites"), singleTitles(screen.onGetTemplate()))
    }

    @Test
    fun starredOrderBeyondTheCapacityPagesThroughTheRest() = runTest(mainDispatcherRule.dispatcher) {
        // The starred mode keeps its one-flat-list shape and gains only the cap (task 3.3): its rows
        // are ordered by the starred order and the page row reaches the remainder.
        hostCapacity = 2
        favoritesProvider.flow.value = mapOf(
            "Cities" to listOf(fav("Berlin"), fav("Rome")),
            "Work" to listOf(fav("Office"), fav("Gym"), fav("Home"))
        )
        favoritesProvider.starred.value = starred(
            "Cities" to "Berlin", "Work" to "Office", "Cities" to "Rome",
            "Work" to "Gym", "Work" to "Home"
        )

        val first = newScreen(starredOnly = true)
        advanceUntilIdle()
        assertEquals(
            listOf("Berlin", "Office", carContext.getString(R.string.more_items, 3)),
            singleTitles(first.onGetTemplate())
        )

        pushed.clear()
        tapRow(first.onGetTemplate(), carContext.getString(R.string.more_items, 3))
        advanceUntilIdle()
        val second = startPushedFavorites().single()
        advanceUntilIdle()
        assertEquals(
            listOf("Rome", "Gym", carContext.getString(R.string.more_items, 1)),
            singleTitles(second.onGetTemplate())
        )

        pushed.clear()
        tapRow(second.onGetTemplate(), carContext.getString(R.string.more_items, 1))
        advanceUntilIdle()
        val third = startPushedFavorites().single()
        advanceUntilIdle()
        assertEquals("the last page offers no further row", listOf("Home"), singleTitles(third.onGetTemplate()))
    }

    /** In-memory [AutoFavoritesProvider] backed by a [MutableStateFlow]. */
    internal class FakeFavoritesProvider : AutoFavoritesProvider {
        val flow = MutableStateFlow<Map<String, List<FavoriteLocation>>>(emptyMap())

        /** The group order channel the screen renders the group level from. */
        val order = MutableStateFlow<List<String>>(emptyList())

        /** The starred-order channel the starred mode renders from. */
        val starred = MutableStateFlow<List<StarredFavoriteLocation>>(emptyList())

        /**
         * The calling thread of every source accessor: the production default must resolve the
         * provider (and the native client with it) off the car-app host thread. A concurrent queue
         * because that resolution runs on whichever thread the production default owns.
         */
        val accessorThreads = ConcurrentLinkedQueue<Pair<String, Thread>>()

        override fun favoriteLocations(): StateFlow<Map<String, List<FavoriteLocation>>> {
            accessorThreads += "favoriteLocations" to Thread.currentThread()
            return flow
        }

        override fun groupOrder(): StateFlow<List<String>> {
            accessorThreads += "groupOrder" to Thread.currentThread()
            return order
        }

        override fun starredOrder(): StateFlow<List<StarredFavoriteLocation>> {
            accessorThreads += "starredOrder" to Thread.currentThread()
            return starred
        }

        /**
         * The store's initialisation outcome (spec: `auto-favorites` — The favourites list
         * distinguishes a loading store from an empty one). An initialised store is the default, so a
         * case that asserts the list has to say nothing about it; the readiness cases flip it.
         */
        val ready = MutableStateFlow(true)

        /**
         * Whether every source accessor faults (issue #995: a store that cannot be observed is reported
         * as unavailable, not left loading). Both resolution attempts fault, so the screen is handed the
         * observation's failure state.
         */
        var failAccessors = false

        /** How many times the store's initialisation was attempted (issue #994 — the exit re-observes). */
        var initAttempts = 0
            private set

        /**
         * When true the store's initialisation never returns, so the started period's resolution never
         * reaches a publication — the wait the screen's bound must end (issue #994).
         */
        var blockInit = false

        override fun storeReady(): StateFlow<Boolean> {
            if (failAccessors) throw IllegalStateException("provider unavailable")
            return ready
        }

        override suspend fun init(filePath: String): Boolean {
            initAttempts += 1
            if (blockInit) awaitCancellation()
            return true
        }
        override suspend fun addFavorite(name: String, lat: Double, lon: Double) = true
        override suspend fun removeFavorite(lat: Double, lon: Double) = true
    }
}
