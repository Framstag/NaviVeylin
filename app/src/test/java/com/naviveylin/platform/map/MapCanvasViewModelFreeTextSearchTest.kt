package com.naviveylin.platform.map
import com.naviveylin.core.runtime.BasemapReloadNotifier

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.LocationEntry
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.ui.settings.SettingsController
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import com.naviveylin.core.search.SearchResultRanker
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.onSearchQueryChanged
import com.naviveylin.mapstate.searchLocations

/**
 * Verifies that free-text search results (POIs, regions, other objects found
 * via the MARISA text index in the native layer) flow through the ViewModel
 * unchanged, and that the search call contract (query, limit, admin region
 * handle) is preserved. The native merge/dedup/limit logic itself lives in
 * libosmscout-client-java and is exercised on-device (see change tasks 4.x).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapCanvasViewModelFreeTextSearchTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var viewModel: MapCanvasViewModel

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = LocationService(context),
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
    }

    @After
    fun tearDown() {
        viewModel.cancelScopeForTest()
    }

    private fun poiEntry(
        label: String,
        objectTypeName: String,
        lat: Double,
        lon: Double
    ): LocationEntry = LocationEntry().apply {
        this.label = label
        type = "object"
        objectType = "amenity_cafe"
        this.objectTypeName = objectTypeName
        this.lat = lat
        this.lon = lon
        name = label
        matchQuality = "match"
        refType = "node"
    }

    @Test
    fun freeTextPoiResultSurfacesWithCoordinates() = runTest(mainDispatcherRule.dispatcher) {
        client.nextSearchResults = arrayOf(poiEntry("Café Central", "cafe", 51.5136, 7.4653))

        val results = viewModel.searchLocations("cafe central")

        assertEquals(1, results.size)
        assertEquals("Café Central", results[0].label)
        assertEquals("cafe", results[0].objectTypeName)
        assertEquals(51.5136, results[0].lat, 1e-9)
        assertEquals(7.4653, results[0].lon, 1e-9)
    }

    @Test
    fun freeTextAndStructuredResultsPassThroughInOrder() = runTest(mainDispatcherRule.dispatcher) {
        val structured = poiEntry("Hauptstraße 12", "address", 51.5, 7.4)
        val freeText = poiEntry("Café Central", "cafe", 51.5136, 7.4653)
        client.nextSearchResults = arrayOf(structured, freeText)

        val results = viewModel.searchLocations("cafe central")

        // Ordering is decided by the native merge; the ViewModel must not reorder.
        assertEquals(listOf("Hauptstraße 12", "Café Central"), results.map { it.label })
    }

    @Test
    fun searchCallPassesQueryAndLimitToClient() = runTest(mainDispatcherRule.dispatcher) {
        client.nextSearchResults = arrayOf(poiEntry("Café Central", "cafe", 51.5136, 7.4653))

        viewModel.searchLocations("cafe central")

        assertEquals(listOf("cafe central"), client.searchQueries)
        // A candidate set larger than the displayed list, so the ranking can
        // promote what the backend's own order would have put past the page
        // (spec: search-result-ranking).
        assertEquals(listOf(SearchResultRanker.CANDIDATE_LIMIT), client.searchLimits)
        // No live fix → unconstrained search (handle 0), same as structured search.
        assertEquals(listOf(0L), client.searchAdminRegionHandles)
    }

    @Test
    fun noTextIndexFallsBackToEmptyResultsWithoutCrash() = runTest(mainDispatcherRule.dispatcher) {
        // Database without a text index: native layer returns structured results
        // only; with none matching, the client returns an empty array.
        client.nextSearchResults = emptyArray()

        val results = viewModel.searchLocations("cafe central")

        assertTrue(results.isEmpty())
        assertEquals(listOf("cafe central"), client.searchQueries)
    }

    @Test
    fun nullClientResultFallsBackToEmptyList() = runTest(mainDispatcherRule.dispatcher) {
        client.nextSearchResults = null

        val results = viewModel.searchLocations("cafe central")

        assertTrue(results.isEmpty())
    }

    /**
     * A search request that repeats the previous query text still runs: the trigger
     * is a request, so an equal text must not be conflated away (spec:
     * location-search — A repeated query text still runs the search).
     */
    @Test
    fun repeatedQueryTextRunsAgain() = runTest(mainDispatcherRule.dispatcher) {
        client.nextSearchResults = arrayOf(poiEntry("Bochum", "city", 51.4818, 7.2162))

        viewModel.onSearchQueryChanged("Bochum")
        advanceTimeBy(400)
        runCurrent()
        assertEquals(listOf("Bochum"), client.searchQueries)

        viewModel.onSearchQueryChanged("Bochum")
        advanceTimeBy(400)
        runCurrent()
        assertEquals(listOf("Bochum", "Bochum"), client.searchQueries)
    }
}
