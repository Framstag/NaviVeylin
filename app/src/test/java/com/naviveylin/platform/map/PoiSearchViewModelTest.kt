package com.naviveylin.platform.map
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.geometry.ProjectionUtils

import android.content.Context
import android.location.Location
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.PoiCategories
import com.framstag.libosmscout.client.PoiEntry
import com.naviveylin.core.search.POI_CANDIDATE_CAP
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.ui.settings.SettingsController
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.ui.route.RoutePanelViewModel
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.runTest
import org.junit.After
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
import com.naviveylin.mapstate.MapCanvasUiState
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.SearchMode
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.closeSearch
import com.naviveylin.mapstate.dismissDetailsSheet
import com.naviveylin.mapstate.onPoiCategorySelected
import com.naviveylin.mapstate.onPoiEntryClick
import com.naviveylin.mapstate.onPoiFilterChanged
import com.naviveylin.mapstate.onPoiRadiusChanged
import com.naviveylin.mapstate.openRoutePanelWithStart
import com.naviveylin.mapstate.openSearch
import com.naviveylin.mapstate.performPoiSearch
import com.naviveylin.mapstate.setRoutePanelViewModel
import com.naviveylin.mapstate.setScreenSize
import com.naviveylin.mapstate.setSearchMode
import com.naviveylin.mapstate.showOnMap
import com.naviveylin.mapstate.updateCenter
import com.naviveylin.mapstate.updateMagnification

/**
 * Verifies the POI search flow in [MapCanvasViewModel] (spec: poi-search):
 * no category preselection and no preload on open, explicit search trigger,
 * result surfacing, single-click details that center the map and fit current
 * location + POI, the 100 km radius range, viewport restore on sheet close,
 * and the close semantics for the details sheet (plain dismiss reopens the
 * POI sheet; Route/Show actions keep it closed).
 */
@RunWith(RobolectricTestRunner::class)
class PoiSearchViewModelTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var locationService: LocationService
    private lateinit var viewModel: MapCanvasViewModel

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        locationService = LocationService(context)
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = locationService,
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

    private fun poiEntry(label: String, objectType: String, distance: Double): PoiEntry =
        PoiEntry().apply {
            this.label = label
            this.objectType = objectType
            this.distance = distance
            lat = 51.5136
            lon = 7.4653
        }

    /**
     * Whether a position projects inside the canvas at the state's viewport.
     *
     * Used instead of asserting a magnification number: the spec asks for both the
     * current location and the POI to be visible, and that is what must hold when the
     * fit's floor changes (spec: poi-search — Details via single click).
     */
    private fun isVisible(state: MapCanvasUiState, lat: Double, lon: Double): Boolean {
        val dpi = context.resources.displayMetrics.densityDpi.toDouble()
        val vp = ProjectionUtils.viewport(
            state.viewport.centerLat, state.viewport.centerLon, state.viewport.magnification,
            CANVAS_WIDTH, CANVAS_HEIGHT, dpi, state.viewport.angle
        )
        val (x, y) = vp.geoToScreenRotated(lat, lon)
        return x >= 0.0 && x <= CANVAS_WIDTH.toDouble() && y >= 0.0 && y <= CANVAS_HEIGHT.toDouble()
    }

    /** Open the unified dialog and switch to POIs mode (spec: search-dialog). */
    private fun openPoiSearch() {
        viewModel.openSearch()
        viewModel.setSearchMode(SearchMode.POIS)
    }

    /** True while the search dialog is open in POIs mode. */
    private fun isPoiSearchOpen(state: MapCanvasUiState): Boolean =
        state.searchOpen && state.searchMode == SearchMode.POIS

    @Test
    fun openPoiSearchHasNoCategoryAndNoResults() {
        openPoiSearch()

        val state = viewModel.uiState.value
        assertTrue(isPoiSearchOpen(state))
        assertNull("no category preselected", state.poiCategory)
        assertTrue("no preloaded results", state.poiResults.isEmpty())
        assertFalse(state.isPoiSearching)
        assertTrue("no search triggered on open", client.poiSearchCategories.isEmpty())
    }

    @Test
    fun performPoiSearchWithoutCategoryDoesNothing() {
        openPoiSearch()

        viewModel.performPoiSearch()

        val state = viewModel.uiState.value
        assertFalse(state.isPoiSearching)
        assertTrue("native search not called", client.poiSearchCategories.isEmpty())
    }

    @Test
    fun performPoiSearchPopulatesResults() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(
            poiEntry("Hotel Central", "tourism_hotel", 1200.0),
            poiEntry("Motel West", "tourism_motel", 3400.0)
        )

        viewModel.performPoiSearch()
        val state = viewModel.uiState.first { it.poiResults.isNotEmpty() }

        // The POI gate calls the generation-carrying type-name entry point, so the request's type
        // names are what the double records for the chosen category (change `fix-search-cancellation`).
        assertEquals(
            PoiCategories.getTypeNames(PoiCategories.HOTELS)!!.toList(),
            client.poiSearchTypeNames.single()
        )
        assertEquals(2, state.poiResults.size)
        assertEquals("Hotel Central", state.poiResults[0].label)
        assertFalse(state.isPoiSearching)
        assertNull(state.poiSearchError)
    }

    @Test
    fun performPoiSearchFailureSetsError() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        client.poiSearchError = RuntimeException("native boom")

        viewModel.performPoiSearch()
        val state = viewModel.uiState.first { it.poiSearchError != null }

        assertNotNull(state.poiSearchError)
        assertTrue(state.poiResults.isEmpty())
        assertFalse(state.isPoiSearching)
    }

    @Test
    fun clickOpensDetailsCentersMapAndClosesPoiSheet() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.RESTAURANTS)
        client.nextPoiResults = arrayOf(poiEntry("Pizzeria Roma", "amenity_restaurant", 500.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        val magBefore = viewModel.uiState.value.viewport.magnification

        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])

        val state = viewModel.uiState.first { it.showDetailsSheet }
        assertFalse("POI sheet closed on selection", isPoiSearchOpen(state))
        assertTrue(state.detailsFromPoiSearch)
        assertNotNull(state.selectedLocation)
        assertEquals("Pizzeria Roma", state.selectedLocation!!.label)
        assertEquals("map centered on POI", 51.5136, state.viewport.centerLat, 1e-9)
        assertEquals("map centered on POI", 7.4653, state.viewport.centerLon, 1e-9)
        assertEquals("no GPS fix: zoom unchanged", magBefore, state.viewport.magnification, 1e-9)
    }

    @Test
    fun searchCapturesCenterAndClickSetsSelectionHighlight() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.RESTAURANTS)
        client.nextPoiResults = arrayOf(poiEntry("Pizzeria Roma", "amenity_restaurant", 500.0))
        viewModel.performPoiSearch()
        val searched = viewModel.uiState.first { it.poiResults.isNotEmpty() }
        assertEquals("search center captured", searched.viewport.centerLat, searched.poiSearchCenterLat, 1e-9)
        assertEquals("search center captured", searched.viewport.centerLon, searched.poiSearchCenterLon, 1e-9)
        assertTrue("no selection before click", searched.poiSelectedLat.isNaN())

        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])

        val state = viewModel.uiState.first { it.showDetailsSheet }
        assertEquals("selected POI lat", 51.5136, state.poiSelectedLat, 1e-9)
        assertEquals("selected POI lon", 7.4653, state.poiSelectedLon, 1e-9)

        // Plain dismiss reopens the POI sheet; the embedded map keeps the highlight.
        viewModel.dismissDetailsSheet()
        val reopened = viewModel.uiState.first { it.searchOpen && it.searchMode == SearchMode.POIS }
        assertEquals("highlight survives reopen", 51.5136, reopened.poiSelectedLat, 1e-9)
        assertEquals("highlight survives reopen", 7.4653, reopened.poiSelectedLon, 1e-9)
    }

    @Test
    fun closePoiSearchClearsSelectionHighlight() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 1200.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])
        viewModel.uiState.first { it.showDetailsSheet }
        viewModel.dismissDetailsSheet()
        viewModel.uiState.first { it.searchOpen && it.searchMode == SearchMode.POIS }

        viewModel.closeSearch()

        val state = viewModel.uiState.value
        assertTrue(state.poiSelectedLat.isNaN())
        assertTrue(state.poiSelectedLon.isNaN())
    }

    @Test
    fun fitZoomShowsCurrentLocationAndPoi() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.setScreenSize(CANVAS_WIDTH, CANVAS_HEIGHT)
        viewModel.updateMagnification(18.0)
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        // GPS fix far from the POI
        locationService.setLocationForTest(Location("gps").apply {
            latitude = 51.5
            longitude = 7.4
            accuracy = 8f
        })
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 12000.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        val magBefore = viewModel.uiState.value.viewport.magnification

        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])

        val state = viewModel.uiState.first { it.showDetailsSheet }
        assertTrue(
            "zoom zoomed out to fit both locations (before=$magBefore, after=${state.viewport.magnification})",
            state.viewport.magnification < magBefore
        )
        // Both positions must be visible at the applied magnification — not the old
        // area-favorites floor of 14: the fix is far enough that a floor-14 fit cannot
        // show it (spec: poi-search — Distant POI zooms out below the area-favorites
        // floor, which is what this assertion used to pin to 14.0 before that
        // behaviour changed).
        assertTrue(
            "the POI must be visible (mag=${state.viewport.magnification})",
            isVisible(viewModel.uiState.value, 51.5136, 7.4653)
        )
        assertTrue(
            "the current location must be visible (mag=${state.viewport.magnification})",
            isVisible(viewModel.uiState.value, 51.5, 7.4)
        )
    }

    @Test
    fun closePoiSearchRestoresViewportSnapshot() = runTest(mainDispatcherRule.dispatcher) {
        // Pre-search viewport
        viewModel.updateCenter(52.0, 8.0)
        val magBefore = viewModel.uiState.value.viewport.magnification
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 900.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])
        viewModel.uiState.first { it.showDetailsSheet }
        // Selection moved the map
        assertEquals(51.5136, viewModel.uiState.value.viewport.centerLat, 1e-9)

        // Reopen the POI sheet (plain dismiss) and close it explicitly
        viewModel.dismissDetailsSheet()
        assertTrue(isPoiSearchOpen(viewModel.uiState.value))
        viewModel.closeSearch()

        val state = viewModel.uiState.value
        assertFalse(isPoiSearchOpen(state))
        assertEquals("center restored", 52.0, state.viewport.centerLat, 1e-9)
        assertEquals("center restored", 8.0, state.viewport.centerLon, 1e-9)
        assertEquals("zoom restored", magBefore, state.viewport.magnification, 1e-9)
    }

    @Test
    fun changingCategoryDoesNotRerunSearchOrClearResults() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 900.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }

        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        viewModel.onPoiRadiusChanged(20000.0)

        val state = viewModel.uiState.value
        assertEquals("results not cleared by selection change", 1, state.poiResults.size)
        assertEquals("no auto re-search", 1, client.poiSearchTypeNames.size)
        assertEquals(PoiCategories.GROCERY, state.poiCategory)
        assertEquals(20000.0, state.poiRadiusMeters, 1e-9)
    }

    @Test
    fun poiRadiusStepsReach100Km() {
        assertEquals(8, MapCanvasViewModel.POI_RADIUS_STEPS_M.size)
        assertEquals(100000.0, MapCanvasViewModel.POI_RADIUS_STEPS_M.last(), 1e-9)
        assertEquals(5000.0, MapCanvasViewModel.DEFAULT_POI_RADIUS_METERS, 1e-9)
    }

    @Test
    fun plainDismissReopensPoiSheetWithResults() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 900.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])
        viewModel.uiState.first { it.showDetailsSheet }

        viewModel.dismissDetailsSheet()

        val state = viewModel.uiState.value
        assertTrue("plain dismiss reopens POI sheet", isPoiSearchOpen(state))
        assertFalse(state.showDetailsSheet)
        assertEquals("results intact", 1, state.poiResults.size)
    }

    @Test
    fun showActionCentersMapAndKeepsPoiSheetClosed() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        client.nextPoiResults = arrayOf(poiEntry("Supermarkt", "shop_supermarket", 300.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])
        viewModel.uiState.first { it.showDetailsSheet }

        viewModel.showOnMap()

        val state = viewModel.uiState.value
        assertFalse(state.showDetailsSheet)
        assertFalse("show action keeps POI sheet closed", isPoiSearchOpen(state))
        assertFalse(state.detailsFromPoiSearch)
        assertEquals("map centered on POI", 51.5136, state.viewport.centerLat, 1e-9)
        assertEquals("map centered on POI", 7.4653, state.viewport.centerLon, 1e-9)
    }

    @Test
    fun routeActionKeepsPoiSheetClosed() = runTest(mainDispatcherRule.dispatcher) {
        val routeVm = RoutePanelViewModel(
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = LocationService(context),
            context = context,
            settingsStorage = SettingsStorage(context)
        ).apply { defaultDispatcher = mainDispatcherRule.dispatcher }
        viewModel.setRoutePanelViewModel(routeVm)

        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)
        client.nextPoiResults = arrayOf(poiEntry("Hotel Central", "tourism_hotel", 800.0))
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }
        viewModel.onPoiEntryClick(viewModel.uiState.value.poiResults[0])
        viewModel.uiState.first { it.showDetailsSheet }

        // LocationDetailsSheet invokes onRouteToLocation() then onDismiss()
        viewModel.openRoutePanelWithStart(viewModel.uiState.value.selectedLocation)
        viewModel.dismissDetailsSheet()

        val state = viewModel.uiState.value
        assertTrue("route panel open", state.showRoutePanel)
        assertFalse(state.showDetailsSheet)
        assertFalse("route action keeps POI sheet closed", isPoiSearchOpen(state))
    }

    // ── The name filter and the candidate set it needs ─────────────────────────
    // spec: poi-search — A name filter narrows a POI result list; A filtered search asks for a
    // candidate set, not a page (change `poi-name-filter`, design D1–D4).

    private fun poi(
        label: String,
        distance: Double,
        operator: String? = null,
        brand: String? = null
    ): PoiEntry = poiEntry(label, "shop_supermarket", distance).apply {
        this.operator = operator
        this.brand = brand
    }

    /** One search's candidates: [count] entries named [prefix] and [i], nearest first. */
    private fun candidates(count: Int, prefix: String, from: Int = 1): Array<PoiEntry> =
        (from until from + count).map { poi("$prefix $it", it.toDouble()) }.toTypedArray()

    /** Open POIs mode, select [category] and run the search the case starts from. */
    private suspend fun searchFor(category: String, results: Array<PoiEntry>) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(category)
        client.nextPoiResults = results
        viewModel.performPoiSearch()
        viewModel.uiState.first { !it.isPoiSearching && it.poiCandidates.isNotEmpty() }
    }

    @Test
    fun aFilterChangeRunsNoSearch() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        // A term typed before the search is part of that one search, not a search of its own.
        viewModel.onPoiFilterChanged("rewe")
        client.nextPoiResults = arrayOf(
            poi("REWE Markt", 100.0),
            poi("Bäckerei Schmitt", 200.0),
            poi("REWE City", 300.0)
        )
        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }

        assertEquals("one search ran", 1, client.poiSearchGenerations.size)
        assertEquals(
            listOf("REWE Markt", "REWE City"),
            viewModel.uiState.value.poiResults.map { it.label }
        )

        viewModel.onPoiFilterChanged("rewe m")
        val state = viewModel.uiState.first { it.poiFilter == "rewe m" }

        assertEquals("the list narrows from the candidates in hand", listOf("REWE Markt"), state.poiResults.map { it.label })
        assertEquals("and no search runs", 1, client.poiSearchGenerations.size)
    }

    @Test
    fun aCategoryChangeStillNeedsTheSearchButton() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, arrayOf(poi("REWE Markt", 100.0)))

        viewModel.onPoiCategorySelected(PoiCategories.HOTELS)

        assertEquals("a category change runs no walk", 1, client.poiSearchGenerations.size)
        assertFalse(viewModel.uiState.value.isPoiSearching)
    }

    @Test
    fun theFirstNonEmptyFilterWidensTheFetchOnce() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, candidates(MapCanvasViewModel.MAX_POI_RESULTS, "Markt"))
        assertEquals(
            "an unfiltered search asks for the display limit",
            listOf(MapCanvasViewModel.MAX_POI_RESULTS),
            client.poiSearchLimits
        )

        client.nextPoiResults = candidates(MapCanvasViewModel.MAX_POI_RESULTS, "REWE Markt")
        viewModel.onPoiFilterChanged("r")
        viewModel.uiState.first { it.poiWidened }

        assertEquals(
            "the first non-blank term asks once for the candidate cap",
            listOf(MapCanvasViewModel.MAX_POI_RESULTS, POI_CANDIDATE_CAP),
            client.poiSearchLimits
        )
    }

    @Test
    fun laterFilterKeystrokesAskTheBackendForNothing() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, candidates(MapCanvasViewModel.MAX_POI_RESULTS, "Markt"))
        client.nextPoiResults = candidates(MapCanvasViewModel.MAX_POI_RESULTS, "REWE Markt")
        viewModel.onPoiFilterChanged("r")
        viewModel.uiState.first { it.poiWidened }
        val requestsAfterTheWiden = client.poiSearchGenerations.size

        viewModel.onPoiFilterChanged("re")
        viewModel.onPoiFilterChanged("rew")
        viewModel.uiState.first { it.poiFilter == "rew" }

        assertEquals(
            "later keystrokes ask the backend for nothing",
            requestsAfterTheWiden,
            client.poiSearchGenerations.size
        )
    }

    @Test
    fun aNewSearchNarrowsTheFetchAgain() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, candidates(MapCanvasViewModel.MAX_POI_RESULTS, "REWE Markt"))
        viewModel.onPoiFilterChanged("rewe")
        viewModel.uiState.first { it.poiWidened }

        // Still filtered: the search button asks for the candidate set again.
        viewModel.performPoiSearch()
        viewModel.uiState.first { client.poiSearchLimits.size == 3 }
        assertEquals(POI_CANDIDATE_CAP, client.poiSearchLimits.last())

        // Cleared: the next search asks for the display limit again.
        viewModel.onPoiFilterChanged("")
        viewModel.performPoiSearch()
        viewModel.uiState.first { client.poiSearchLimits.size == 4 }
        assertEquals(
            "an unfiltered search narrows the fetch again",
            MapCanvasViewModel.MAX_POI_RESULTS,
            client.poiSearchLimits.last()
        )
    }

    @Test
    fun aFailedWidenKeepsTheRowsOnScreen() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, candidates(MapCanvasViewModel.MAX_POI_RESULTS, "REWE Markt"))
        val rowsBefore = viewModel.uiState.value.poiResults.size

        client.poiSearchError = RuntimeException("native boom")
        viewModel.onPoiFilterChanged("rewe")
        val state = viewModel.uiState.first { it.snackbarMessage != null }

        assertEquals("the previous candidates stay", rowsBefore, state.poiCandidates.size)
        assertEquals("the rows stay displayed", rowsBefore, state.poiResults.size)
        assertNull("the failure does not take the sheet over", state.poiSearchError)
        assertFalse(state.isPoiSearching)
    }

    @Test
    fun aFilterWithoutACategoryRunsNothing() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()

        viewModel.onPoiFilterChanged("rewe")

        assertTrue("no walk without a category", client.poiSearchGenerations.isEmpty())
        assertFalse(viewModel.uiState.value.isPoiSearching)
        assertEquals("rewe", viewModel.uiState.value.poiFilter)
    }

    @Test
    fun aFilteredSearchAsksForTheCandidateCap() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        viewModel.onPoiFilterChanged("rewe")
        client.nextPoiResults = arrayOf(poi("REWE Markt", 100.0))

        viewModel.performPoiSearch()
        viewModel.uiState.first { it.poiResults.isNotEmpty() }

        assertEquals(
            "a filtered search asks for the candidate cap",
            listOf(POI_CANDIDATE_CAP),
            client.poiSearchLimits
        )
    }

    @Test
    fun anUnfilteredSearchAsksForTheDisplayLimit() = runTest(mainDispatcherRule.dispatcher) {
        searchFor(PoiCategories.GROCERY, arrayOf(poi("REWE Markt", 100.0)))

        assertEquals(
            "an unfiltered search asks for the display limit",
            listOf(MapCanvasViewModel.MAX_POI_RESULTS),
            client.poiSearchLimits
        )
    }

    @Test
    fun theDisplayedListIsTheNearestMatches() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        viewModel.onPoiFilterChanged("rewe")
        // Every candidate matches; the display maximum is what cuts the list.
        client.nextPoiResults = candidates(MapCanvasViewModel.MAX_POI_RESULTS + 20, "REWE Markt")

        viewModel.performPoiSearch()
        val state = viewModel.uiState.first { it.poiCandidates.isNotEmpty() }

        assertEquals(
            "the displayed list is the nearest display-max matches",
            (1..MapCanvasViewModel.MAX_POI_RESULTS).map { "REWE Markt $it" },
            state.poiResults.map { it.label }
        )
    }

    @Test
    fun aMatchPastTheDisplayLimitIsFound() = runTest(mainDispatcherRule.dispatcher) {
        openPoiSearch()
        viewModel.onPoiCategorySelected(PoiCategories.GROCERY)
        viewModel.onPoiFilterChanged("rewe")
        // The only match sits behind a display limit's worth of nearer non-matching entries: a filter
        // applied to a list the display limit already truncated could not see it (design D2).
        client.nextPoiResults = candidates(120, "Bäckerei") + arrayOf(poi("REWE Markt", 90_000.0))

        viewModel.performPoiSearch()
        val state = viewModel.uiState.first { it.poiCandidates.isNotEmpty() }

        assertEquals(listOf("REWE Markt"), state.poiResults.map { it.label })
    }

    private companion object {
        /** Canvas these cases lay out (`setScreenSize`). */
        const val CANVAS_WIDTH = 1080
        const val CANVAS_HEIGHT = 2100
    }
}