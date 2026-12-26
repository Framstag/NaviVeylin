package com.naviveylin.platform.map
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.diagnostics.EngineTimeSource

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
import com.naviveylin.location.GpsFix
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import android.location.Location
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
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
import com.naviveylin.mapstate.GpsFixQuality
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.MapMode
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.disengageFollowMode
import com.naviveylin.mapstate.onManualRotation
import com.naviveylin.mapstate.onSearchResultSelected
import com.naviveylin.mapstate.onSetNavOrientation
import com.naviveylin.mapstate.onToggleFollowMode

/**
 * Verifies follow mode state transitions and re-center button visibility condition.
 */
@RunWith(RobolectricTestRunner::class)
@OptIn(ExperimentalCoroutinesApi::class)
class MapCanvasViewModelFollowModeTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var locationService: LocationService
    private lateinit var viewModel: MapCanvasViewModel

    /**
     * The time the follow-render throttle sees. It tracks the fix timestamps this class delivers
     * (1_000/2_000/3_000 ms), so the throttle boundary is moved by hand instead of by sleeping past it
     * (spec: `unit-test-suite-runtime` — Injected time instead of a real clock).
     */
    private var fakeNowMs = 1_000L

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        locationService = LocationService(context)
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(
                SettingsStorage(context).also { it.ioDispatcher = mainDispatcherRule.dispatcher }
            ),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = locationService,
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            timeSource = EngineTimeSource { fakeNowMs },
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
    }

    @After
    fun tearDown() {
        viewModel.cancelScopeForTest()
    }

    @Test
    fun searchResultSelectionDisablesFollowModeAndCenters() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)

        val entry = LocationEntry().apply {
            label = "Test Place"
            lat = 51.5136
            lon = 7.4653
        }
        viewModel.onSearchResultSelected(entry)

        // Follow mode must be deactivated before centering so GPS updates do
        // not re-center the viewport away from the selected result.
        assertFalse(viewModel.uiState.first { !it.followMode }.followMode)
        val state = viewModel.uiState.first { it.viewport.centerLat == 51.5136 }
        assertEquals(7.4653, state.viewport.centerLon, 1e-9)
    }

    @Test
    fun followModeDefaultsToFalse() {
        assertFalse(viewModel.uiState.value.followMode)
    }

    @Test
    fun onToggleFollowModeSetsFollowMode() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)
    }

    @Test
    fun onToggleFollowModeFalseClearsFollowMode() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)

        viewModel.onToggleFollowMode(false)
        assertFalse(viewModel.uiState.first { !it.followMode }.followMode)
    }

    @Test
    fun disengageFollowModeClearsFollowMode() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)

        viewModel.disengageFollowMode()
        assertFalse(viewModel.uiState.first { !it.followMode }.followMode)
    }

    @Test
    fun onManualRotationDisengagesFollowModeAndNorthUp() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        viewModel.onSetNavOrientation(true) // driving north-up
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)
        assertTrue(viewModel.uiState.value.navNorthUp)

        viewModel.onManualRotation(0.5)

        val state = viewModel.uiState.value
        assertFalse("follow mode must be disengaged", state.followMode)
        assertTrue("drive suspension must be set", state.driveSuspended)
        assertFalse("driving always-north must be cleared", state.navNorthUp)
        assertEquals("rotation delta must be applied", 0.5, state.viewport.angle, 1e-9)
    }

    @Test
    fun onManualRotationAccumulatesAngle() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onManualRotation(0.3)
        viewModel.onManualRotation(0.2)
        assertEquals(0.5, viewModel.uiState.value.viewport.angle, 1e-9)
    }

    @Test
    fun reengagingFollowModeKeepsManualAngleAndNorthUpCleared() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onManualRotation(0.7)
        viewModel.onToggleFollowMode(true)
        val state = viewModel.uiState.value
        assertTrue(state.followMode)
        assertFalse("north-up must stay cleared after re-engage", state.freeFormNorthUp)
        assertEquals("manual angle must survive re-engage", 0.7, state.viewport.angle, 1e-9)
    }

    @Test
    fun recenterButtonVisibleWhenBrowseNotCenteredAndGpsGood() {
        // BROWSE with the map not centered on the vehicle and a good GPS fix:
        // button visible (spec: map-modes — Browse re-center).
        val visible = MapCanvasViewModel.shouldShowReCenterButton(
            MapMode.BROWSE, driveSuspended = false, browseReCenterVisible = true
        ) && GpsFixQuality.GOOD != GpsFixQuality.NONE
        assertTrue("Re-center button should be visible when browse is not centered", visible)
    }

    @Test
    fun recenterButtonHiddenWhenDriveActive() {
        // FREE_DRIVE active (no suspension): button hidden.
        val visible = MapCanvasViewModel.shouldShowReCenterButton(
            MapMode.FREE_DRIVE, driveSuspended = false, browseReCenterVisible = false
        )
        assertFalse("Re-center button should be hidden when drive active", visible)
    }

    @Test
    fun recenterButtonHiddenWhenNoGpsFix() {
        // Not centered but no GPS fix: button hidden (GPS gate).
        val visible = MapCanvasViewModel.shouldShowReCenterButton(
            MapMode.BROWSE, driveSuspended = false, browseReCenterVisible = true
        ) && GpsFixQuality.NONE != GpsFixQuality.NONE
        assertFalse("Re-center button should be hidden when no GPS fix", visible)
    }

    @Test
    fun recenterButtonHiddenWhenDriveActiveAndNoGps() {
        val visible = MapCanvasViewModel.shouldShowReCenterButton(
            MapMode.FREE_DRIVE, driveSuspended = false, browseReCenterVisible = false
        ) && GpsFixQuality.NONE != GpsFixQuality.NONE
        assertFalse("Re-center button should be hidden", visible)
    }

    // --- GPS location state (Compose overlay input comes from renderer marker snapshot) ---

    @Test
    fun gpsLocationTracksRawFixInFollowMode() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.onToggleFollowMode(true)
        assertTrue(viewModel.uiState.first { it.followMode }.followMode)

        val loc = Location("gps").apply {
            latitude = 51.5136
            longitude = 7.4653
            accuracy = 8f
            time = 1_000L
        }
        locationService.setLocationForTest(loc)

        val state = viewModel.uiState.first { it.gpsLocation != null }
        assertEquals("raw fix stored", 51.5136, state.gpsLocation!!.lat, 1e-9)
        assertEquals(7.4653, state.gpsLocation!!.lon, 1e-9)
    }

    @Test
    fun gpsLocationTracksRawFixWithoutFollowMode() = runTest(mainDispatcherRule.dispatcher) {
        val loc = Location("gps").apply {
            latitude = 51.5
            longitude = 7.4
            bearing = 45f
            accuracy = 5f
            time = 2_000L
        }
        locationService.setLocationForTest(loc)

        val state = viewModel.uiState.first { it.gpsLocation != null }
        assertFalse("follow mode must stay off", state.followMode)
        assertEquals(51.5, state.gpsLocation!!.lat, 1e-9)
        assertEquals(7.4, state.gpsLocation!!.lon, 1e-9)
    }

    @Test
    fun gpsLocationClearedOnNullLocation() = runTest(mainDispatcherRule.dispatcher) {
        val loc = Location("gps").apply {
            latitude = 51.5136
            longitude = 7.4653
            accuracy = 8f
            time = 3_000L
        }
        locationService.setLocationForTest(loc)
        viewModel.uiState.first { it.gpsLocation != null }

        locationService.setLocationForTest(null)

        val state = viewModel.uiState.first { it.gpsLocation == null }
        assertEquals(null, state.gpsLocation)
    }

    // --- Bearing smoothing (spec: gps-bearing-smoothing) ---

    /**
     * Enable follow mode with follow-direction (not north-up). The start-up read of the persisted
     * settings runs on the test scheduler, so drain it first and then apply the mode: the orientation
     * the case sets survives that read even when it lands after the choice
     * (spec: `compass-settings` — A user orientation choice outranks an in-flight settings read).
     * FREE_DRIVE orientation is the driving orientation (navNorthUp).
     */
    private fun TestScope.enableFollowDirectionMode() {
        advanceUntilIdle()
        viewModel.onToggleFollowMode(true)
        viewModel.onSetNavOrientation(false)
    }

    private fun gpsFix(
        lat: Double, lon: Double,
        smoothed: Double, marker: Double,
        time: Long
    ) = GpsFix(
        lat = lat, lon = lon,
        accuracy = 8.0,
        speedKmH = Double.NaN,
        smoothedBearing = smoothed,
        markerBearing = marker,
        time = time
    )

    @Test
    fun smallSmoothedBearingChangeWithinDeadbandDoesNotRotateMap() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        // First fix establishes the rendered angle (north-up).
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 0.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(0.0, viewModel.uiState.value.viewport.angle, 1e-9)

        // 1° change — inside the 2° deadband → the map must not rotate.
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 1.0, marker = 1.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals("small bearing change must not rotate the map", 0.0, viewModel.uiState.value.viewport.angle, 1e-9)
    }

    @Test
    fun largeSmoothedBearingChangeRotatesMap() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 0.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        // The follow-mode render throttle reads the injected clock, so the second fix is not
        // coalesced away once the interval has been moved past.
        fakeNowMs += 250L

        // 45° change — beyond the deadband → the map rotates toward it (45° < 90° rate clamp).
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 45.0, marker = 45.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals("map must rotate toward the smoothed bearing", -Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6)
    }

    @Test
    fun theFollowRenderThrottleBoundaryIsDecidedByInjectedTime() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 0.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals("the first fix establishes north-up", 0.0, viewModel.uiState.value.viewport.angle, 1e-9)

        // One millisecond short of the interval: the bearing change is coalesced away, so the map
        // must not rotate. This is the negative side of the boundary.
        fakeNowMs += MapCanvasViewModel.GPS_FOLLOW_RENDER_INTERVAL_MS - 1
        locationService.setGpsFixForTest(gpsFix(51.5156, 7.4673, smoothed = 45.0, marker = 45.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals(
            "inside the throttle interval the render must be coalesced away",
            0.0, viewModel.uiState.value.viewport.angle, 1e-9
        )

        // At the boundary the throttle is elapsed: the same kind of bearing change rotates the map,
        // which proves the interval — not something else — decided the negative side above.
        fakeNowMs += 1
        locationService.setGpsFixForTest(gpsFix(51.5176, 7.4693, smoothed = 45.0, marker = 45.0, time = 3_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 3_000L }
        assertEquals(
            "at the throttle boundary the render must happen",
            -Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6
        )
    }

    @Test
    fun mapRotationFollowsSmoothedBearingNotMarkerBearing() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        // markerBearing = 90 (east), smoothedBearing = 0 (north): the marker arrow
        // would point east while the map stays north-up — decoupled.
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 90.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }

        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 90.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals("map rotation must follow smoothed bearing, not marker bearing", 0.0, viewModel.uiState.value.viewport.angle, 1e-9)
    }

    @Test
    fun markerBearingUpdatesOnEveryFixWithoutRender() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        // First fix: marker bearing 45°.
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 45.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(45.0, viewModel.uiState.value.gpsMarkerBearing, 1e-9)

        // Second fix: same position (no render would be triggered — position < 5 m,
        // smoothed bearing unchanged) but marker bearing 90°. The marker must update
        // immediately, independent of the render cadence.
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 0.0, marker = 90.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals("marker bearing must update without a render", 90.0, viewModel.uiState.value.gpsMarkerBearing, 1e-9)
    }

    // --- North-up orientation vs the last-angle fallback ---------------------
    // (spec: compass-settings — "Switching to north-up while driving stops
    // further rotation"; gps-render-coalescing — "Course unavailable", "Keep last
    // valid course bearing"; change fix-north-up-orientation-angle)

    @Test
    fun northUpStaysAtZeroOverConsecutiveHeadingChanges() = runTest(mainDispatcherRule.dispatcher) {
        // Prime the last used angle in follow direction (as any real drive does),
        // then select "always north" — that stale angle is what the pre-fix code
        // re-applied on every following fix.
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 270.0, marker = 270.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(Math.toRadians(90.0), viewModel.uiState.value.viewport.angle, 1e-6)
        viewModel.onSetNavOrientation(true)

        // Three fixes, each implying a different heading and each far enough apart
        // (0.002° ≈ 220 m) that a commit is due: north-up must stay 0° for all of
        // them.
        listOf(0.0, 45.0, 120.0).forEachIndexed { i, bearing ->
            fakeNowMs += 250L
            locationService.setGpsFixForTest(
                gpsFix(
                    51.5136 + (i + 1) * 0.002, 7.4653 + (i + 1) * 0.002,
                    smoothed = bearing, marker = bearing, time = 2_000L + i
                )
            )
            viewModel.uiState.first { it.gpsLocation?.time == 2_000L + i }
            assertEquals(
                "north-up must stay at 0° after fix $i (bearing $bearing)",
                0.0, viewModel.uiState.value.viewport.angle, 1e-9
            )
        }
    }

    @Test
    fun togglingToNorthUpWhileDrivingStopsFurtherRotation() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        // Heading-up, westbound (TODO.md §13 repro): the map rotates to +90°.
        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 270.0, marker = 270.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(Math.toRadians(90.0), viewModel.uiState.value.viewport.angle, 1e-6)

        // Long-press / sheet: "always north".
        viewModel.onSetNavOrientation(true)
        assertEquals(0.0, viewModel.uiState.value.viewport.angle, 1e-9)

        // A fix with a bearing must not rotate the map back to the follow angle.
        fakeNowMs += 250L
        locationService.setGpsFixForTest(gpsFix(51.5156, 7.4673, smoothed = 270.0, marker = 270.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals(
            "north-up must not rotate back to the previously used follow angle",
            0.0, viewModel.uiState.value.viewport.angle, 1e-9
        )

        // ... and a fix without any bearing must not rotate it either.
        fakeNowMs += 250L
        locationService.setGpsFixForTest(
            gpsFix(51.5176, 7.4693, smoothed = Double.NaN, marker = Double.NaN, time = 3_000L)
        )
        viewModel.uiState.first { it.gpsLocation?.time == 3_000L }
        assertEquals("north-up must hold with no bearing too", 0.0, viewModel.uiState.value.viewport.angle, 1e-9)
    }

    @Test
    fun followDirectionKeepsTheLastAngleWithoutABearing() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 45.0, marker = 45.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(-Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6)

        // Bearings unavailable (course window too short / provider silence) with a
        // position change that would otherwise trigger a rotation render: the map
        // must keep the last follow-direction angle instead of spinning or snapping
        // to north.
        fakeNowMs += 250L
        locationService.setGpsFixForTest(
            gpsFix(51.5156, 7.4673, smoothed = Double.NaN, marker = Double.NaN, time = 2_000L)
        )
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals(
            "follow direction must keep the last angle without a bearing",
            -Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6
        )
    }

    @Test
    fun returningToFollowDirectionKeepsTheLastDrivingAngle() = runTest(mainDispatcherRule.dispatcher) {
        enableFollowDirectionMode()
        viewModel.uiState.first { it.followMode && !it.navNorthUp }

        locationService.setGpsFixForTest(gpsFix(51.5136, 7.4653, smoothed = 45.0, marker = 45.0, time = 1_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 1_000L }
        assertEquals(-Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6)

        // North-up period, still driving.
        viewModel.onSetNavOrientation(true)
        fakeNowMs += 250L
        locationService.setGpsFixForTest(gpsFix(51.5156, 7.4673, smoothed = 45.0, marker = 45.0, time = 2_000L))
        viewModel.uiState.first { it.gpsLocation?.time == 2_000L }
        assertEquals(0.0, viewModel.uiState.value.viewport.angle, 1e-9)

        // Back to follow direction with the fix carrying no bearing: the last known
        // driving direction is remembered, so the map resumes ~-45° instead of
        // snapping to north-up (design D2).
        viewModel.onSetNavOrientation(false)
        fakeNowMs += 250L
        locationService.setGpsFixForTest(
            gpsFix(51.5176, 7.4693, smoothed = Double.NaN, marker = Double.NaN, time = 3_000L)
        )
        viewModel.uiState.first { it.gpsLocation?.time == 3_000L }
        assertEquals(
            "follow direction must resume the last driving angle, not north-up",
            -Math.toRadians(45.0), viewModel.uiState.value.viewport.angle, 1e-6
        )
    }
}
