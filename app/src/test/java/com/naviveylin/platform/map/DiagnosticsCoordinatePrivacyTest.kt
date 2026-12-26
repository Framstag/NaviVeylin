package com.naviveylin.platform.map

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.ui.settings.SettingsController
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.feature.share.SharedLocationOutcome
import com.naviveylin.feature.share.SharedLocationRequest
import com.naviveylin.test.MainDispatcherRule
import java.io.File
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLog
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.initMap
import com.naviveylin.mapstate.onLongPress
import com.naviveylin.mapstate.setScreenSize

/**
 * The privacy rule from the diagnostics side: a position-dependent log or
 * diagnostics line carries precision-free identity instead of a coordinate (spec:
 * auto-diagnostics — Diagnostics carry no coordinates / Long-press mapping evidence
 * stays usable).
 *
 * The logcat stream is captured through Robolectric's `ShadowLog` and the file-backed
 * entry through [DiagnosticsLog], so both halves of the rule are asserted on the real
 * call paths rather than on a source scan (which the build gate
 * `checkNoCoordinatesInLogs` owns).
 *
 * Default Robolectric sandbox (no `@Config`) — this class instantiates
 * [FakeOSMScoutClient] and therefore loads the JNI stub, per the AGENTS.md rule.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class DiagnosticsCoordinatePrivacyTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private lateinit var viewModel: MapCanvasViewModel
    private lateinit var sharedLocationHandler: SharedLocationHandler
    private lateinit var logFile: File

    /** A coordinate-shaped token: 1-3 integer digits followed by 4+ decimals. */
    private val coordinateShaped = Regex("""-?\b\d{1,3}\.\d{4,}\b""")

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
        sharedLocationHandler = SharedLocationHandler()
        viewModel = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = LocationService(context),
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = sharedLocationHandler,
            basemapReloadNotifier = BasemapReloadNotifier(),
            context = context
        )
        viewModel.defaultDispatcher = mainDispatcherRule.dispatcher
        logFile = File(context.filesDir, "diagnostics/privacy-${System.nanoTime()}.log")
        DiagnosticsLog.reset()
        DiagnosticsLog.initForTest(logFile)
        ShadowLog.clear()
    }

    @After
    fun tearDown() {
        viewModel.cancelScopeForTest()
        DiagnosticsLog.reset()
        logFile.parentFile?.deleteRecursively()
    }

    private fun TestScope.capturedLogcat(): List<String> {
        val logs = ShadowLog.getLogs().map { "${it.tag}: ${it.msg}" }
        ShadowLog.clear()
        return logs
    }

    @Test
    fun longPressLogsThePixelAndMagnificationInsteadOfAPosition() = runTest {
        viewModel.onLongPress(51.51391, 7.47434, screenX = 123, screenY = 456)

        val logcat = capturedLogcat()
        val fileEntries = DiagnosticsLog.readEntries()

        assertFalse(
            "no logcat line may carry a coordinate-shaped token: $logcat",
            logcat.any { coordinateShaped.containsMatchIn(it) }
        )
        val longPressEntry = fileEntries.firstOrNull { it.contains("LONGPRESS") }
        assertTrue(
            "the file-backed entry must exist and name the press point: $fileEntries",
            longPressEntry != null &&
                longPressEntry.contains("x=123") &&
                longPressEntry.contains("y=456") &&
                longPressEntry.contains("mag=")
        )
        assertFalse(
            "the file-backed entry must not carry a coordinate: $longPressEntry",
            coordinateShaped.containsMatchIn(longPressEntry!!)
        )
    }

    @Test
    fun theIdentityFieldsSurviveWithoutAScreenPoint() = runTest {
        // Callers without a screen point (tests, non-gesture callers) still get an
        // entry that identifies the event without a coordinate.
        viewModel.onLongPress(51.51391, 7.47434)

        val longPressEntry = DiagnosticsLog.readEntries().firstOrNull { it.contains("LONGPRESS") }

        assertTrue("the entry exists", longPressEntry != null)
        assertTrue("it carries the magnification", longPressEntry!!.contains("mag="))
        assertFalse(
            "and no coordinate",
            coordinateShaped.containsMatchIn(longPressEntry)
        )
    }

    @Test
    fun sharedLocationLogsTheShapeInsteadOfTheCoordinatesOrTheLabelText() =
        runTest(mainDispatcherRule.dispatcher) {
            viewModel.setScreenSize(100, 100)
            viewModel.initMap("/data/maps/testmap")
            client.nextCandidateDescriptions = emptyList()

            // A label that is itself a coordinate pair — a shape a share can carry and the
            // parser used to synthesize for a share without a subject — must never reach a log line.
            sharedLocationHandler.submit(
                SharedLocationOutcome.Request(
                    SharedLocationRequest(lat = 51.5142, lon = 7.4653, label = "51.51420, 7.46530")
                )
            )
            // The log line is written before the request reaches the details sheet, so
            // waiting for the sheet is waiting for the line (initMap's style push runs
            // on the native DB thread, so advanceUntilIdle alone cannot see map-ready).
            viewModel.uiState.first { it.showDetailsSheet }

            val logcat = capturedLogcat()
            val line = logcat.firstOrNull { it.contains("Shared location:") }
            assertTrue("the shared-location line is logged: $logcat", line != null)
            assertTrue("it names the request shape: $line", line!!.contains("shape=coordinates"))
            assertTrue("and the label's origin: $line", line.contains("labelHint=present"))
            assertFalse("the label text must not be logged: $line", line.contains("51.51420"))
            assertFalse(
                "no logcat line may carry a coordinate-shaped token: $logcat",
                logcat.any { coordinateShaped.containsMatchIn(it) }
            )
        }

    /**
     * A shared map link that cannot be read logs its shape only: the link text is the thing the
     * flow refuses to search for, so it must not reach the diagnostics either (spec:
     * share/location-receiving — An unreadable shared map link is reported, never searched).
     */
    @Test
    fun unreadableSharedLinkLogsShapeOnly() = runTest(mainDispatcherRule.dispatcher) {
        viewModel.setScreenSize(100, 100)
        viewModel.initMap("/data/maps/testmap")

        sharedLocationHandler.submit(SharedLocationOutcome.UnusableLink)
        // The hint is the line's successor on the same path: waiting for it waits for the log.
        viewModel.uiState.first { it.snackbarMessage != null }

        val logcat = capturedLogcat()
        val line = logcat.firstOrNull { it.contains("Shared location:") }
        assertTrue("the unreadable-share line is logged: $logcat", line != null)
        assertTrue("it names the shape: $line", line!!.contains("shape=unusable"))
        assertFalse("never the link text: $line", line.contains("http"))
        assertFalse(
            "no logcat line may carry a coordinate-shaped token: $logcat",
            logcat.any { coordinateShaped.containsMatchIn(it) }
        )
    }
}
