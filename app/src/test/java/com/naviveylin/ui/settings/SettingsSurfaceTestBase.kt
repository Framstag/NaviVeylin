package com.naviveylin.ui.settings

import android.Manifest
import android.app.Application
import android.content.Context
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.unit.dp
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.R
import com.naviveylin.data.SettingsStorage
import com.naviveylin.test.ComposeSandboxRule
import com.naviveylin.test.MainDispatcherRule
import java.io.File
import org.junit.Before
import org.junit.Rule
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertRangeInfoEquals
import androidx.compose.ui.test.onChildren
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.data.AppSettings
import com.naviveylin.data.AssetCopier
import com.naviveylin.data.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.data.SearchHistoryRepository
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.navigation.NavigationViewModel
import com.naviveylin.test.engineUnderTest
import com.naviveylin.platform.map.MapCanvasViewModel
import com.naviveylin.platform.map.openRoutePanelWithStart
import com.naviveylin.platform.map.setNavigationViewModel
import com.naviveylin.platform.map.setRoutePanelViewModel
import com.naviveylin.ui.route.RouteOverlayAnchor
import com.naviveylin.ui.route.RoutePanelViewModel
import com.naviveylin.ui.route.RouteSessionState
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Test

// The rules, the stored settings and the fixtures the settings-surface cases share. The cases themselves are
// `SettingsSurfaceTest` — the root, a topic page, the entry points and the map behind the surface — and
// `SettingsSurfaceRowsTest`, the rows each topic carries and the editors they open.
abstract class SettingsSurfaceTestBase {
    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @get:Rule
    val composeRule = createAndroidComposeRule<ComponentActivity>()

    internal lateinit var context: Context
    internal lateinit var controller: SettingsController
    internal var mapManagerOpened = 0
    internal var aboutOpened = 0
    internal lateinit var viewModel: MapCanvasViewModel
    internal lateinit var routePanelViewModel: RoutePanelViewModel

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        RuntimeEnvironment.setQualifiers("w411dp-h891dp")
        shadowOf(ApplicationProvider.getApplicationContext<Application>())
            .grantPermissions(Manifest.permission.ACCESS_FINE_LOCATION)
        File(context.filesDir, "maps/search_history.json").delete()
        controller = SettingsController(SettingsStorage(context))
        mapManagerOpened = 0
        aboutOpened = 0
    }

    // ---- fixtures ----

    // ---- fixtures ----

    internal fun launchSurface(
        root: List<SettingsTopicTable> = SettingsRegistry.root,
        topic: SettingsTopic? = null
    ) {
        composeRule.setContent {
            SettingsSurfaceHost(
                controller = controller,
                onOpenMapManager = { mapManagerOpened++ },
                onOpenAbout = { aboutOpened++ },
                root = root
            )
        }
        composeRule.runOnIdle {
            if (topic == null) controller.openRoot() else controller.openTopic(topic)
        }
        composeRule.waitForIdle()
    }

    /** A resource-backed label, resolved the way the surface resolves it. */
    internal fun label(res: Int): String = context.getString(res)

    /** The one switch a row carries: the row's tag is on the label column, the toggle is below it. */
    internal fun switchOf(key: String) = composeRule.onNode(
        isToggleable() and hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + key)),
        useUnmergedTree = true
    )

    /**
     * One numeric row's slider as the user can reach it: the value it shows is the stored one and the
     * range it offers is the row's own payload, read off the control rather than off the code.
     */
    internal fun assertSliderRange(key: String, current: Int, min: Int, max: Int) {
        val slider = composeRule
            .onNodeWithTag(SETTINGS_SLIDER_TAG_PREFIX + key)
            .performScrollTo()
        slider.assertRangeInfoEquals(
            ProgressBarRangeInfo(current.toFloat(), min.toFloat()..max.toFloat(), steps = max - min - 1)
        )
    }

    /** The tags the topic page shows, in the order it shows them: sections and rows, top to bottom. */
    internal fun pageOrder(): List<String> =
        composeRule.onNodeWithTag(SETTINGS_TOPIC_TAG)
            .onChildren()
            .fetchSemanticsNodes()
            .mapNotNull { node -> node.config.getOrNull(SemanticsProperties.TestTag) }

    /**
     * Wait until the settings file holds a document [holds] accepts: a row's write is a coroutine on
     * the rule's scheduler and lands in the file on the storage's own dispatcher.
     */
    internal fun awaitStored(holds: (AppSettings) -> Boolean) {
        composeRule.waitForIdle()
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        composeRule.waitUntil(timeoutMillis = 5_000) {
            // The write the row made is a coroutine on the rule's dispatcher, so each poll drains it
            // before asking the file: the storage's read is a fresh one on the real dispatcher, which
            // this rule cannot advance, and advancing only once before the loop leaves a write that
            // was queued after that call unanswered (#1048).
            mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
            runBlocking { SettingsStorage(context).load() }.let(holds)
        }
    }

    internal fun row(
        key: String,
        section: SettingsSection,
        labelRes: Int = android.R.string.copy,
        scope: SettingScope = SettingScope.SHARED,
        control: SettingControl = SettingControl.SWITCH,
        helpShortRes: Int? = null,
        surfaceContentDescriptionRes: Int? = null,
        payload: SettingControlPayload? = null,
        enabled: (AppSettings) -> Boolean = { true },
        write: ((AppSettings, String) -> AppSettings)? =
            { settings, value -> settings.copy(keepScreenOn = value == "on") }
    ): SettingSpec = SettingSpec(
        key = key,
        topic = section.topic,
        section = section,
        scope = scope,
        labelRes = labelRes,
        helpShortRes = helpShortRes,
        control = control,
        payload = payload,
        surfaceContentDescriptionRes = surfaceContentDescriptionRes,
        enabled = enabled,
        read = { settings: AppSettings -> if (settings.keepScreenOn) "on" else "off" },
        write = write
    )

    internal companion object {
        /** The car's own voice switch: the row whose long help this class opens. */
        const val CAR_ROW = "voice-guidance-car"

        /** The overspeed warning delta the topic's slider edits. */
        const val OVERSPEED_ROW = "overspeed-warning"
        /** The "Karte" topic's map style row: the `SELECT` whose options open on their own surface. */
        const val MAP_STYLE_ROW = "map-style"
        /** The "Karte" topic's POI-symbol switch: the row a change without a save action toggles. */
        const val POI_SYMBOLS_ROW = "poi-symbols"
    }

    /** The map screen's own dependencies, as `MapLayerStackComposeTest` builds them. */
    internal fun setUpMap(): FakeOSMScoutClient {
        val client = FakeOSMScoutClient()
        val locationService = LocationService(context)
        // The controller's storage reads the document on the settings dispatcher, and the row shows
        // the document the controller publishes. Left on the default `Dispatchers.IO`, that read is a
        // thread the rule never advances: `advanceUntilIdle` below returns while the read is still in
        // flight, and a case that asserts the row's value on the first frame reads the defaults the
        // controller starts at. That read won its race here and lost it on a loaded runner — the same
        // tree that passed the scan at 3b6a4acf failed it at d885082d with no source change (#1048).
        // On the rule's dispatcher the read is part of the queue `advanceUntilIdle` drains, so the row
        // renders the persisted document deterministically.
        val settingsStorage = SettingsStorage(context)
            .also { it.ioDispatcher = mainDispatcherRule.dispatcher }
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(settingsStorage),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context)
                .also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = locationService,
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = com.naviveylin.feature.share.SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
        routePanelViewModel = RoutePanelViewModel(
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context)
                .also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = locationService,
            context = context,
            settingsStorage = SettingsStorage(context)
        )
        routePanelViewModel.defaultDispatcher = mainDispatcherRule.dispatcher
        viewModel.setNavigationViewModel(
            NavigationViewModel(engineUnderTest({ client }, LocationService(context), context))
        )
        viewModel.setRoutePanelViewModel(routePanelViewModel)
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        return client
    }

    internal fun entry(label: String): LocationEntry = LocationEntry().apply {
        this.label = label
        lat = 51.5136
        lon = 7.4653
        matchQuality = "coordinate"
    }

    internal fun route(): RouteEntry = RouteEntry().apply {
        distance = 12_400.0
        duration = 1_500.0
        latitudes = doubleArrayOf(51.5136, 51.5226)
        longitudes = doubleArrayOf(7.4653, 7.4653)
    }

    /** Opens the session in REVIEWING on a two-point route, as `RouteSessionCardExitTest` does. */
    internal fun openSessionOnRoute() {
        routePanelViewModel.setStartLocation(entry("Start"))
        routePanelViewModel.setDestLocation(entry("Destination"))
        routePanelViewModel.adoptRoute(route(), Vehicle.CAR)
        viewModel.openRoutePanelWithStart(null)
        routePanelViewModel.setOverlayAnchor(RouteOverlayAnchor.EXPANDED)
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        assertEquals(RouteSessionState.REVIEWING, routePanelViewModel.sessionState.value)
    }
}
