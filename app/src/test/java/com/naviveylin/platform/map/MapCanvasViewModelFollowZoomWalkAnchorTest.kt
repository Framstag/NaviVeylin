package com.naviveylin.platform.map

import com.naviveylin.mapcanvas.MapRenderer

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.naviveylin.core.follow.ZoomWalk
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.data.ViewportStorage
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.location.GpsFix
import com.naviveylin.location.LocationService
import com.naviveylin.test.MainDispatcherRule
import com.naviveylin.ui.settings.SettingsController
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.applyRenderedFrame
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.enterFreeDrive
import com.naviveylin.mapstate.followRenderCenterLat
import com.naviveylin.mapstate.followRenderCenterLon
import com.naviveylin.mapstate.followRenderTarget
import com.naviveylin.mapstate.renderMap
import com.naviveylin.mapstate.setFreeDrivingAnchor
import com.naviveylin.mapstate.setMapRendererForTest
import com.naviveylin.mapstate.setScreenSize

/**
 * Regression guard for the follow-mode bounded zoom walk: each walked frame is
 * rendered at its own magnification, so its viewport center must be re-anchored
 * for that magnification or the vehicle drifts off its non-center follow anchor
 * (and off screen at bottom-center).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapCanvasViewModelFollowZoomWalkAnchorTest {

    private companion object {
        const val CANVAS_W = 120
        const val CANVAS_H = 200
        const val DPI = 160.0
        const val MAX_WALK_FRAMES = 40
    }

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var locationService: LocationService
    private lateinit var settingsStorage: SettingsStorage
    private lateinit var viewModel: MapCanvasViewModel
    private lateinit var renderer: MapRenderer
    private var fakeNowMs = System.currentTimeMillis()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        locationService = LocationService(context)
        settingsStorage = SettingsStorage(context)
        settingsStorage.ioDispatcher = mainDispatcherRule.dispatcher
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(settingsStorage),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = locationService,
            darkModeController = DarkModeController(settingsStorage),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            timeSource = EngineTimeSource { fakeNowMs },
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
        viewModel.rendererDispatcher = mainDispatcherRule.dispatcher
    }

    @After
    fun tearDown() {
        viewModel.cancelScopeForTest()
    }

    private fun injectFix(lat: Double, lon: Double, speedKmH: Double) {
        val field = LocationService::class.java.getDeclaredField("_location")
        field.isAccessible = true
        @Suppress("UNCHECKED_CAST")
        val flow = field.get(locationService) as MutableStateFlow<GpsFix?>
        flow.value = GpsFix(
            lat = lat,
            lon = lon,
            accuracy = 5.0,
            speedKmH = speedKmH,
            smoothedBearing = Double.NaN,
            markerBearing = Double.NaN,
            time = fakeNowMs
        )
    }

    private fun TestScope.wireRenderer() {
        renderer = MapRenderer(client, dpi = DPI, scope = backgroundScope)
        renderer.screenWidth = CANVAS_W
        renderer.screenHeight = CANVAS_H
        viewModel.setScreenSize(CANVAS_W, CANVAS_H)
        viewModel.setMapRendererForTest(renderer)
    }

    private suspend fun TestScope.landCurrentFrame(): MapRenderer.FrameState {
        mainDispatcherRule.dispatcher.scheduler.advanceTimeBy(1_000)
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        val frame = renderer.frameFlow.value
        viewModel.applyRenderedFrame(frame)
        return frame
    }

    @Test
    fun `auto zoom walk keeps the vehicle on the bottom center anchor on every landed frame`() =
        runTest(mainDispatcherRule.dispatcher) {
            wireRenderer()
            advanceUntilIdle()
            viewModel.setFreeDrivingAnchor(VehicleAnchorPosition.BOTTOM_CENTER)
            advanceUntilIdle()
            injectFix(51.5, 7.4, 0.0)
            advanceTimeBy(1)
            runCurrent()
            assertEquals("bottom-center resolved anchor", 0.9, viewModel.uiState.value.resolvedAnchor.fy, 1e-6)

            viewModel.enterFreeDrive()
            viewModel.renderMap()
            val initial = landCurrentFrame()
            assertEquals("initial free-drive frame is the drive preset", 15.0, initial.viewport.mag, 1e-9)

            // A new fix with unknown/zero speed drives the stationary target 18; the first
            // auto-zoom commit starts a bounded walk from 15 to 18.
            fakeNowMs += 230L
            injectFix(51.501, 7.401, 0.0)
            advanceTimeBy(1)
            runCurrent()
            assertTrue(
                "the auto-zoom commit starts a walk",
                !viewModel.uiState.value.zoomWalkStepMag.isNaN()
            )

            var guard = 0
            while (!viewModel.uiState.value.zoomWalkStepMag.isNaN() && guard++ < MAX_WALK_FRAMES) {
                val step = viewModel.uiState.value.zoomWalkStepMag
                mainDispatcherRule.dispatcher.scheduler.advanceTimeBy(1_000)
                mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
                val frame = renderer.frameFlow.value
                assertEquals("the frame rendered for this walked step", step, frame.viewport.mag, 1e-6)
                val state = viewModel.uiState.value
                val centerLat = viewModel.followRenderCenterLat()
                val centerLon = viewModel.followRenderCenterLon()
                assertFalse("follow render center lat is finite", centerLat.isNaN())
                assertFalse("follow render center lon is finite", centerLon.isNaN())
                val (expectedLat, expectedLon) = viewModel.followRenderTarget(
                    centerLat,
                    centerLon,
                    frame.viewport.mag,
                    state.viewport.angle
                )
                assertFalse("expected center lat is finite", expectedLat.isNaN())
                assertFalse("expected center lon is finite", expectedLon.isNaN())
                assertEquals(
                    "viewport center lat re-anchored for walked mag ${frame.viewport.mag}",
                    expectedLat,
                    frame.viewport.lat,
                    1e-7
                )
                assertEquals(
                    "viewport center lon re-anchored for walked mag ${frame.viewport.mag}",
                    expectedLon,
                    frame.viewport.lon,
                    1e-7
                )
                viewModel.applyRenderedFrame(frame)
            }
            assertTrue("the walk ran more than one step", guard > 1)
            assertTrue("the walk finished", viewModel.uiState.value.zoomWalkStepMag.isNaN())
            assertTrue(
                "the walk stayed within the frame guard",
                guard < MAX_WALK_FRAMES
            )
            assertTrue(
                "the walked step window is bounded",
                ZoomWalk.ZOOM_BLIT_WINDOW <= 0.25
            )
        }
}
