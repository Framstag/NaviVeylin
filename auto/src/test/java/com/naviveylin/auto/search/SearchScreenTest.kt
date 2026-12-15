package com.naviveylin.auto.search

import android.content.Context
import android.content.pm.PackageManager
import androidx.car.app.OnDoneCallback
import androidx.car.app.ScreenManager
import androidx.car.app.model.Row
import androidx.car.app.model.SearchTemplate
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeMapScreenClient
import com.framstag.libosmscout.client.FavoriteLocation
import com.framstag.libosmscout.client.LocationEntry
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoClientProvider
import com.naviveylin.core.port.AutoFavoritesProvider
import com.naviveylin.core.port.AutoSearchHistoryProvider
import com.naviveylin.core.port.AutoLocationProvider
import com.naviveylin.core.port.AutoPosition
import com.naviveylin.core.platform.AutoSearchProvider
import com.naviveylin.core.runtime.CarMapViewportProvider
import com.naviveylin.core.search.SearchReference
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.addressbook.AddressBookContactsProvider
import com.naviveylin.core.addressbook.AddressBookSearchProvider
import dagger.hilt.EntryPoints
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import io.mockk.verify
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.addressbook.AddressBookScreen
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.testCarContext

/**
 * Template tests for [SearchScreen] (spec: auto-search-suggestions).
 *
 * Empty query shows mode rows + recent searches, the contacts row is gated on
 * `READ_CONTACTS`, typing replaces the suggestions with places results,
 * clearing restores them, a no-results query keeps the mode rows below the
 * "No results found" row, and a history tap pushes a prefilled [SearchScreen].
 *
 * The screen's `mainDispatcher` / `ioDispatcher` are injected with the test
 * dispatcher so all coroutine work (history load, debounced search) is driven
 * deterministically via the shared [kotlinx.coroutines.test.TestCoroutineScheduler].
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class SearchScreenTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private val carContext = testCarContext()
    private val navigationViewModel = mockk<NavigationViewModel>()
    private val screenManager = mockk<ScreenManager>(relaxed = true)
    private val entryPoint = mockk<AutoEntryPoint>()
    private val searchProvider = mockk<AutoSearchProvider>()
    private val historyProvider = mockk<AutoSearchHistoryProvider>()
    private val favoritesProvider = mockk<AutoFavoritesProvider>(relaxed = true)
    private val locationProvider = mockk<AutoLocationProvider>(relaxed = true)
    private val carViewport = CarMapViewportProvider()

    @Before
    fun setUp() {
        every { carContext.getCarService(ScreenManager::class.java) } returns screenManager
        // SearchScreen resolves its providers via EntryPointAccessors, which
        // delegates to EntryPoints.get(applicationContext, ...). Stub the real
        // application context and intercept the Java static delegate (the
        // Kotlin object's @JvmStatic method cannot be mocked reliably).
        every { carContext.applicationContext } returns ApplicationProvider.getApplicationContext<Context>()
        mockkStatic(EntryPoints::class)
        every { EntryPoints.get(any(), AutoEntryPoint::class.java) } returns entryPoint
        every { entryPoint.autoSearchProvider() } returns searchProvider
        // The screen's gate owns the car slot through the provider: a fresh generation per request,
        // and a cancellation that reports whether the request was still live.
        every { searchProvider.beginSearch(any()) } returns 1L
        every { searchProvider.cancelSearch(any()) } returns true
        every { entryPoint.autoSearchHistoryProvider() } returns historyProvider
        every { entryPoint.autoFavoritesProvider() } returns favoritesProvider
        every { favoritesProvider.favoriteLocations() } returns MutableStateFlow(emptyMap())
        // No GPS fix unless a case publishes one, so the reference comes from the car surface's
        // published center (spec: search-result-ranking — distance reference).
        every { entryPoint.autoLocationProvider() } returns locationProvider
        every { locationProvider.position() } returns MutableStateFlow(null)
        // The car surface's published last-frame center: empty unless a case publishes one, which is
        // the state of a session whose map has not drawn a frame yet — the spec's "neither exists"
        // case.
        every { entryPoint.carMapViewportProvider() } returns carViewport

        // The result rows' type artwork: a stub client that answers "no artwork", so the screen's
        // prefetch pass runs and the rows simply carry no icon (spec: search-result-row-icon).
        every { entryPoint.autoClientProvider() } returns mockk<AutoClientProvider>().also { provider ->
            every { provider.client() } returns FakeMapScreenClient()
        }
        // AddressBookScreen (pushed from the contacts mode row) loads contacts
        // in init; keep it inert so the push is side-effect free.
        every { entryPoint.addressBookContactsProvider() } returns mockk<AddressBookContactsProvider>(relaxed = true)
        every { entryPoint.addressBookSearchProvider() } returns mockk<AddressBookSearchProvider>(relaxed = true)
        mockkStatic("androidx.core.content.ContextCompat")
        every {
            androidx.core.content.ContextCompat.checkSelfPermission(any(), any())
        } returns PackageManager.PERMISSION_DENIED
    }

    private fun newScreen(
        initialQuery: String? = null,
        viewportCenter: () -> Pair<Double, Double>? = { null }
    ) = SearchScreen(
        carContext, navigationViewModel,
        initialQuery = initialQuery,
        viewportCenter = viewportCenter,
        mainDispatcher = mainDispatcherRule.dispatcher,
        ioDispatcher = mainDispatcherRule.dispatcher
    )

    /** Drive the screen to the started state so a destroy is a real down edge. */
    private fun startScreen(screen: SearchScreen) {
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_CREATE)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_START)
    }

    private fun titles(template: SearchTemplate): List<String> =
        template.itemList!!.items.map { (it as Row).title.toString() }

    /** Invoke a row's click delegate (host-side callback, no-op response). */
    private fun click(row: Row) = row.onClickDelegate!!.sendClick(object : OnDoneCallback {})

    private fun resultEntry(label: String): LocationEntry = LocationEntry().apply {
        this.label = label
        lat = 51.5136
        lon = 7.4653
        name = label
    }

    @Test
    fun emptyQueryShowsModeRowsAndHistory() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns listOf("Dortmund Hbf", "Café Central")
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        assertEquals(
            listOf("Search POIs near me", "Recent searches", "Dortmund Hbf", "Café Central"),
            titles(template)
        )
    }

    @Test
    fun contactsRowHiddenWithoutPermission() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        assertFalse("contacts row must be hidden without READ_CONTACTS", titles(template).contains("Search contacts"))
    }

    @Test
    fun contactsRowShownWithPermission() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            androidx.core.content.ContextCompat.checkSelfPermission(any(), any())
        } returns PackageManager.PERMISSION_GRANTED
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        assertTrue("contacts row must be shown with READ_CONTACTS", titles(template).contains("Search contacts"))
    }

    @Test
    fun typingReplacesSuggestionsWithResults() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns listOf("Dortmund Hbf")
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        // Suggestions first (history row present).
        assertTrue(titles(screen.onGetTemplate() as SearchTemplate).contains("Dortmund Hbf"))

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        // Typing replaced the suggestions with the places result row.
        assertEquals(listOf("Dortmund Hbf"), titles(screen.onGetTemplate() as SearchTemplate))
    }

    @Test
    fun typedSearchPassesTheGpsFixAsTheDistanceReference() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        val fix = AutoPosition(lat = 51.5, lon = 7.4)
        every { locationProvider.position() } returns MutableStateFlow(fix)
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify {
            searchProvider.searchLocations(
                "Dortmund",
                SearchScreenMapper.MAX_RESULTS,
                SearchReference(51.5, 7.4),
                any()
            )
        }
    }

    @Test
    fun withoutAFixTheCarViewportCenterIsTheReference() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns emptyList()
        val screen = SearchScreen(
            carContext,
            navigationViewModel,
            viewportCenter = { 51.5136 to 7.4653 },
            mainDispatcher = mainDispatcherRule.dispatcher,
            ioDispatcher = mainDispatcherRule.dispatcher
        )
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify {
            searchProvider.searchLocations(
                "Dortmund",
                SearchScreenMapper.MAX_RESULTS,
                SearchReference(51.5136, 7.4653),
                any()
            )
        }
    }

    /**
     * A search opened from a surface that shows no map — the root list, the history list — measures
     * from the car's last drawn frame center, because that is the "current car map viewport center"
     * of a session that has a map (spec: search-result-ranking — distance reference). Issue #42.
     */
    @Test
    fun aSearchWithoutAMapUsesTheLastDrawnCarViewportCenter() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        carViewport.publish(52.52, 13.405)
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns emptyList()
        // Exactly what `RootScreen` and `SearchHistoryScreen` push: no viewport center of its own.
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify {
            searchProvider.searchLocations(
                "Dortmund",
                SearchScreenMapper.MAX_RESULTS,
                SearchReference(52.52, 13.405),
                any()
            )
        }
    }

    /**
     * The map screen's own renderer stays the reference while it is the screen that owns the map: a
     * center another car map left behind must not override the frame this map is drawing (spec:
     * search-result-ranking — distance reference). Issue #42.
     */
    @Test
    fun theMapScreensOwnCenterWinsOverThePublishedOne() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        carViewport.publish(52.52, 13.405)
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns emptyList()
        val screen = SearchScreen(
            carContext,
            navigationViewModel,
            viewportCenter = { 51.5136 to 7.4653 },
            mainDispatcher = mainDispatcherRule.dispatcher,
            ioDispatcher = mainDispatcherRule.dispatcher
        )
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify {
            searchProvider.searchLocations(
                "Dortmund",
                SearchScreenMapper.MAX_RESULTS,
                SearchReference(51.5136, 7.4653),
                any()
            )
        }
    }

    /**
     * The specified "neither exists" case: no GPS fix and no car map has drawn a frame, so the rows
     * carry no distance and the order is tier and quality only (spec: search-result-ranking). Issue #42.
     */
    @Test
    fun noFixAndNoDrawnCarMapMeansNoDistance() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify { searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, null, any()) }
        assertNull(carViewport.center.value)
    }

    @Test
    fun clearingRestoresSuggestions() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns listOf("Dortmund Hbf")
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()
        assertEquals(listOf("Dortmund Hbf"), titles(screen.onGetTemplate() as SearchTemplate))

        screen.SearchCallbackImpl().onSearchTextChanged("")
        // The clear is published through the screen's scope, so the state it produces is read after
        // the dispatcher ran (the gate owns the request lifecycle now).
        advanceUntilIdle()
        assertEquals(
            listOf("Search POIs near me", "Recent searches", "Dortmund Hbf"),
            titles(screen.onGetTemplate() as SearchTemplate)
        )
    }

    @Test
    fun noResultsShowsNoResultsRowThenModeRows() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("xyz", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns emptyList()
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("xyz")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        assertEquals(
            listOf("No results found", "Search POIs near me"),
            titles(template)
        )
    }

    @Test
    fun historyTapPushesScreenWithQuery() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns listOf("Dortmund Hbf")
        every {
            searchProvider.searchLocations("Dortmund Hbf", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns emptyList()
        // The screen doing the tap was opened from a map that is still live, so its own center is the
        // reference; the car surface's retained center is an older frame of the map behind it. Only
        // the screen carrying its center on to the pushed screen can keep the live value.
        carViewport.publish(51.5136, 7.4653)
        val screen = newScreen(viewportCenter = { 52.52 to 13.405 })
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        click(template.itemList!!.items[2] as Row)
        advanceUntilIdle()

        verify { screenManager.push(any<SearchScreen>()) }
        // The pushed screen runs the search for the tapped query (design D2), against the center of
        // the live map the tap came from — not the surface's retained one.
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()
        verify {
            searchProvider.searchLocations(
                "Dortmund Hbf",
                SearchScreenMapper.MAX_RESULTS,
                SearchReference(52.52, 13.405),
                any()
            )
        }
    }

    @Test
    fun favoriteHitListedAboveNativeResults() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("home", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Home Street"))
        every { favoritesProvider.favoriteLocations() } returns MutableStateFlow(
            mapOf("Home" to listOf(FavoriteLocation("Home", 51.5, 7.4)))
        )
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("home")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        // Favorite hit on top (with heart image), native result below.
        val template = screen.onGetTemplate() as SearchTemplate
        assertEquals(listOf("Home", "Home Street"), titles(template))
        assertNotNull("favorite row must carry a heart image", (template.itemList!!.items[0] as Row).image)
    }

    @Test
    fun poiModeRowPushesPoiSearchScreen() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        click(template.itemList!!.items[0] as Row)
        advanceUntilIdle()
        verify { screenManager.push(any<PoiSearchScreen>()) }
    }

    @Test
    fun contactsModeRowPushesAddressBookScreen() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            androidx.core.content.ContextCompat.checkSelfPermission(any(), any())
        } returns PackageManager.PERMISSION_GRANTED
        val screen = newScreen()
        advanceUntilIdle()

        val template = screen.onGetTemplate() as SearchTemplate
        click(template.itemList!!.items[1] as Row)
        advanceUntilIdle()
        verify { screenManager.push(any<AddressBookScreen>()) }
    }

    /**
     * Spec: `search-request-lifecycle` — the minimum query length is 2 characters and is the
     * same on every surface; a query below it runs nothing.
     */
    @Test
    fun oneCharacterQueryRunsNothingOnTheCar() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("D")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify(exactly = 0) { searchProvider.searchLocations(any(), any(), any(), any()) }
    }

    /**
     * Spec: `auto-search` — the car search screen stops its own search when it leaves its
     * started period.
     */
    @Test
    fun leavingTheSearchScreenAbandonsItsSearch() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        // The driver leaves the screen before the debounce elapses (the same lifecycle
        // path the other car screens' tests drive, FavoritesScreenTest#scopeCancelledOnDestroy).
        startScreen(screen)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        verify(exactly = 0) { searchProvider.searchLocations(any(), any(), any(), any()) }
    }

    /**
     * Spec: `auto-search` — no result arrives for a screen that is gone;
     * `auto/screen-observation` — a stopped screen performs no host work. The template
     * refresh itself is device-gated (change task 5.4); this case asserts the publish it
     * would carry.
     */
    @Test
    fun aResultOfAStoppedScreenMakesNoHostCall() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns emptyList()
        every {
            searchProvider.searchLocations("Dortmund", SearchScreenMapper.MAX_RESULTS, any(), any())
        } returns listOf(resultEntry("Dortmund Hbf"))
        val screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("Dortmund")
        startScreen(screen)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        assertFalse(
            "a search abandoned with its screen must not appear in the template",
            titles(screen.onGetTemplate() as SearchTemplate).contains("Dortmund Hbf")
        )
    }

    /**
     * Spec: `auto-search` — a template served while the search is in flight carries the typed query
     * (scenario "A template served while the search is in flight carries the typed query").
     *
     * The host's refresh at the gate's `Searching` publication is this screen's `onGetTemplate`, and
     * this case reads it from inside the in-flight request — the moment the host reads it, with the
     * request begun and its result unpublished. The car's timing is not deterministic here; this is.
     */
    @Test
    fun searchingTemplateCarriesTheQueryTheDriverTyped() =
        runTest(mainDispatcherRule.dispatcher) {
            coEvery { historyProvider.load() } returns emptyList()
            lateinit var screen: SearchScreen
            var inFlight: SearchTemplate? = null
            every {
                searchProvider.searchLocations("do", SearchScreenMapper.MAX_RESULTS, any(), any())
            } answers {
                inFlight = screen.onGetTemplate() as SearchTemplate
                listOf(resultEntry("Dortmund Hbf"))
            }
            screen = newScreen()
            advanceUntilIdle()

            screen.SearchCallbackImpl().onSearchTextChanged("do")
            advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
            advanceUntilIdle()

            val served = inFlight
            assertNotNull("the search in flight must serve a template", served)
            assertEquals(
                "the in-flight template must carry the text the driver typed",
                "do",
                served!!.initialSearchText.toString()
            )
        }

    /**
     * Spec: `auto-search` — a template served while the search is in flight carries a row
     * (scenario "A template served while the search is in flight carries a row"). Read at the same
     * moment as the case above: the host's refresh during a search.
     */
    @Test
    fun searchingTemplateCarriesARow() = runTest(mainDispatcherRule.dispatcher) {
        coEvery { historyProvider.load() } returns listOf("Dortmund Hbf")
        lateinit var screen: SearchScreen
        var inFlight: SearchTemplate? = null
        every {
            searchProvider.searchLocations("do", SearchScreenMapper.MAX_RESULTS, any(), any())
        } answers {
            inFlight = screen.onGetTemplate() as SearchTemplate
            listOf(resultEntry("Dortmund Hbf"))
        }
        screen = newScreen()
        advanceUntilIdle()

        screen.SearchCallbackImpl().onSearchTextChanged("do")
        advanceTimeBy(SearchScreenMapper.SEARCH_DEBOUNCE_MS)
        advanceUntilIdle()

        val served = inFlight
        assertNotNull("the search in flight must serve a template", served)
        assertTrue(
            "the in-flight template must carry at least one row, not the search field alone",
            served!!.itemList?.items.orEmpty().isNotEmpty()
        )
        assertFalse(
            "the in-flight template must not fall back to a bare loading flag",
            served.isLoading
        )
    }
}
