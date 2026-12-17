package com.naviveylin.auto.map

import android.content.Context
import androidx.car.app.CarContext
import androidx.car.app.ScreenManager
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.car.app.model.Template
import androidx.car.app.navigation.model.MapWithContentTemplate
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleRegistry
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeMapScreenClient
import com.framstag.libosmscout.client.OSMScoutClient
import com.naviveylin.core.port.AutoClientProvider
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoFavoritesProvider
import com.naviveylin.core.port.AutoLocationProvider
import com.naviveylin.core.port.AutoPosition
import com.naviveylin.core.port.AutoSettings
import com.naviveylin.core.port.AutoSettingsProvider
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.port.NavigationViewModel
import dagger.hilt.EntryPoints
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.coroutines.yield
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNotSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowSystemClock
import java.time.Duration
import com.naviveylin.auto.host.SessionCarSurfaceHost
import com.naviveylin.auto.R
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.ScreenUnderTestRegistry
import com.naviveylin.auto.host.testCarContext

/**
 * Tests for [MapScreen]'s host-callback paths (spec: car-host-fault-isolation — Host callbacks
 * answer promptly).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapScreenTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var appContext: Context
    private lateinit var carContext: CarContext
    private lateinit var navigationViewModel: NavigationViewModel
    private lateinit var stateFlow: MutableStateFlow<NavigationState>
    private val entryPoint = mockk<AutoEntryPoint>(relaxed = true)

    /** Records the thread name every [AutoClientProvider.client] call ran on. */
    private val clientThreads = mutableListOf<String>()

    /** The thread the case runs on: a resolution on it is a resolution on the host thread. */
    private val mainThread = Thread.currentThread()

    /**
     * True when [AutoClientProvider.client] was ever resolved on the main (host) thread —
     * the one invariant every car path has to keep (spec: car-host-fault-isolation — Host
     * callbacks answer promptly). Compared by thread **identity**, never by name: under
     * Robolectric a coroutine's thread name carries a `@coroutine#N` suffix, so a name
     * comparison against the bare main-thread name can never match (measured 2026-10-08:
     * `SDK 34 Main Thread @coroutine#6` against `SDK 34 Main Thread` — the assertion this
     * feeds was therefore vacuous until it compared identity).
     */
    @Volatile
    private var clientResolvedOnMainThread = false

    /** The last thread that resolved the client (scalar, safe to poll concurrently). */
    @Volatile
    private var lastClientThread: Thread? = null

    /**
     * True while a host callback's synchronous body is running: set by the case around the
     * callback under test. The screen's background work must never resolve the client inside
     * that body (spec: car-host-fault-isolation — Host callbacks answer promptly).
     */
    @Volatile
    private var insideHostCallback = false

    /** True when the client was resolved inside a host callback's synchronous body. */
    @Volatile
    private var clientResolvedInsideHostCallback = false

    private val client: OSMScoutClient = FakeMapScreenClient()
    private val clientProvider = object : AutoClientProvider {
        override fun client(): OSMScoutClient {
            val thread = Thread.currentThread()
            clientThreads += thread.name
            lastClientThread = thread
            if (thread === mainThread) clientResolvedOnMainThread = true
            if (insideHostCallback) clientResolvedInsideHostCallback = true
            return client
        }

        override suspend fun openMapDatabases(filesDir: String) = Unit
    }

    @Before
    fun setUp() {
        appContext = ApplicationProvider.getApplicationContext()
        carContext = testCarContext()
        every { carContext.applicationContext } returns appContext
        every { carContext.resources } returns appContext.resources
        every { carContext.filesDir } returns appContext.filesDir
        every { carContext.getCarService(ScreenManager::class.java) } returns mockk(relaxed = true)
        every { carContext.isDarkMode() } returns false
        every { entryPoint.autoClientProvider() } returns clientProvider
        // The screens collect these flows in their init; a relaxed mock of a StateFlow throws
        // KotlinNothingValueException on collect (SharedFlow.collect returns Nothing), so the
        // test supplies real flows.
        every { entryPoint.autoFavoritesProvider() } returns mockk<AutoFavoritesProvider>().apply {
            every { favoriteLocations() } returns MutableStateFlow(emptyMap())
        }
        every { entryPoint.autoLocationProvider() } returns mockk<AutoLocationProvider>().apply {
            every { position() } returns MutableStateFlow(null)
        }
        every { entryPoint.basemapReloadNotifier() } returns mockk<BasemapReloadNotifier>().apply {
            every { revision } returns MutableStateFlow(0L)
        }
        mockkStatic(EntryPoints::class)
        every { EntryPoints.get(any(), AutoEntryPoint::class.java) } returns entryPoint

        stateFlow = MutableStateFlow(NavigationState())
        navigationViewModel = mockk(relaxed = true)
        every { navigationViewModel.state } returns stateFlow
    }

    @Test
    fun theSurfaceDeliveryPushesNoNativeStylesheetFlagOnTheHostThread() = runTest(mainDispatcherRule.dispatcher) {
        // The surface-delivery callback used to push the day/night stylesheet flag itself,
        // i.e. it scheduled a style-sheet reload on the native DB thread while answering the
        // host (spec: car-host-fault-isolation — Host callbacks answer promptly). It now
        // publishes the request and the flag is applied by the screen's background collector.
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host
        val fake = client as FakeMapScreenClient
        val dark = MutableStateFlow(false)
        val screen = mapScreen(carContext, navigationViewModel, resolvedDark = dark)
        val lifecycle = screen.lifecycle as LifecycleRegistry
        val hostThread = Thread.currentThread().name

        // The renderer must exist and the readiness push must be through before the delivery,
        // so the delivery is the callback that has to decide about the pending night variant.
        val dayApplied = awaitDaylightPush(fake, value = true)
        assertTrue("the readiness path applies the day variant, got ${fake.styleSheetFlags}", dayApplied >= 1)
        fake.styleSheetFlags.clear()
        fake.styleSheetFlagThreads.clear()
        dark.value = true

        // The host already holds a surface when the screen starts: attach hands it over.
        host.onSurfaceAvailable(surfaceContainer())
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.STARTED

        // dark = true means the daylight flag is unset (night variant). The delivery callback
        // must not push it synchronously — it publishes the request.
        assertEquals(
            "the delivery callback pushes no native flag, got ${fake.styleSheetFlags}",
            0,
            fake.styleSheetFlags.count { it.first == "daylight" && it.second == false }
        )

        val pushed = awaitDaylightPush(fake, value = false)
        assertEquals("the flag is applied once", 1, pushed)
        val index = fake.styleSheetFlags.indexOfFirst { it.first == "daylight" && it.second == false }
        assertFalse(
            "the flag is applied off the host thread, got ${fake.styleSheetFlagThreads}",
            fake.styleSheetFlagThreads[index] == hostThread
        )

        destroy(screen)
    }

    @Test
    fun theCarSurfaceNeverPushesTheSymbolIconPreference() = runTest(mainDispatcherRule.dispatcher) {
        // The car has no control for the preference and must not set it: the native client is one
        // process-wide instance, so the car map renders whatever the phone persisted
        // (spec: `map-styles` — Car surface follows the shared preference without a control;
        // spec: `cross-variant-ui-parity` — A phone-only control whose effect reaches the car).
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host
        val fake = client as FakeMapScreenClient
        val screen = mapScreen(carContext, navigationViewModel, resolvedDark = MutableStateFlow(false))
        val lifecycle = screen.lifecycle as LifecycleRegistry

        awaitDaylightPush(fake, value = true)
        host.onSurfaceAvailable(surfaceContainer())
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.STARTED
        awaitDaylightPush(fake, value = true)

        assertTrue(
            "the car screen must leave the preference to the phone, got ${fake.preferSymbolIconsCalls}",
            fake.preferSymbolIconsCalls.isEmpty()
        )

        destroy(screen)
    }

    @Test
    fun aStyleSwitchLoadsTheStylesheetSetOnce() = runTest(mainDispatcherRule.dispatcher) {
        // A car style switch used to cost two stylesheet loads: the load that switches the style,
        // then a forced `daylight` push because the app assumed the fresh variant might not carry
        // the flag. The native load installs the currently enabled flags together with the new
        // style (`OSMScoutClient.cpp` — `loadStyleSheet` passes `GetStyleFlags()` into the load), so
        // the re-application is redundant (spec: `map-styles` — A style switch loads the stylesheet
        // set once; guideline `MapRendering.md` §15).
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host
        val settings = mockk<AutoSettingsProvider>()
        every { entryPoint.autoSettingsProvider() } returns settings
        coEvery { settings.load() } returns AutoSettings(styleSheet = "standard")
        val position = MutableStateFlow<AutoPosition?>(null)
        every { entryPoint.autoLocationProvider() } returns mockk<AutoLocationProvider>().apply {
            every { position() } returns position
        }
        val fake = client as FakeMapScreenClient
        val screen = mapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = MutableStateFlow(false),
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        val lifecycle = screen.lifecycle as LifecycleRegistry
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.STARTED

        // The startup flag push and the persisted style's load are through before the switch. The push is
        // applied by a collector on a background dispatcher, so it is awaited rather than assumed: a plain
        // `advanceUntilIdle` is enough on an idle machine and not under a loaded suite (measured 2026-10-29, the
        // full `:auto` run in the gate failed this line with `got []` while the focused run passed).
        advanceUntilIdle()
        awaitDaylightPush(fake, value = true)
        val flagPushesBeforeTheSwitch = fake.styleSheetFlags.count { it.first == "daylight" }
        assertEquals(
            "the startup applies the day variant exactly once, got ${fake.styleSheetFlags}",
            1,
            flagPushesBeforeTheSwitch
        )

        // The user switches the style on the settings screen; the periodic settings re-read (5 s
        // throttle) picks it up on the next GPS fix.
        coEvery { settings.load() } returns AutoSettings(styleSheet = "cycle")
        ShadowSystemClock.advanceBy(Duration.ofSeconds(6))
        position.value = AutoPosition(lat = 51.5, lon = 7.4, bearing = 90.0, speedKmH = 50.0)
        advanceUntilIdle()

        assertEquals(
            "one load per style — the switch adds no second load",
            listOf("standard", "cycle"),
            fake.styleSheetLoads.toList()
        )
        assertEquals(
            "the style load carries the daylight flag — the switch adds no flag application, " +
                "got ${fake.styleSheetFlags}",
            flagPushesBeforeTheSwitch,
            fake.styleSheetFlags.count { it.first == "daylight" }
        )

        destroy(screen)
    }

    @Test
    fun theFlagIsAppliedBeforeAnyStyleLoadSucceeds() = runTest(mainDispatcherRule.dispatcher) {
        // The startup push does not wait for a style load. A car map screen can exist before the session
        // opened the databases (`NavigationSession.kt:504`, `RootScreen.kt:127`), and the flag is not
        // lost there: `DBThread::SetStyleFlag` stores it whenever the database set is initialized, and
        // `isInitializedInternal()` is an `all_of` over that set — vacuously true while it is empty
        // (`DBThread.cpp:91-95`, `:422-427`) — while the open path installs the stored flags as the new
        // database's style config (`DBThread.cpp:323`, `:360-369`). Gating the push behind "a load
        // succeeded" therefore buys nothing and can cost the flag entirely on a screen whose single load
        // fails (spec: `map-styles` — A style switch loads the stylesheet set once; guideline
        // `MapRendering.md` §15 "Startup race").
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host
        val settings = mockk<AutoSettingsProvider>()
        every { entryPoint.autoSettingsProvider() } returns settings
        coEvery { settings.load() } returns AutoSettings(styleSheet = "standard")
        val position = MutableStateFlow<AutoPosition?>(null)
        every { entryPoint.autoLocationProvider() } returns mockk<AutoLocationProvider>().apply {
            every { position() } returns position
        }
        val fake = client as FakeMapScreenClient
        // No style load succeeds in this window — the state the deferral treated as "the databases are
        // not open yet". The native side accepts the flag in exactly this state.
        fake.styleSheetLoadResult = false
        val screen = mapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = MutableStateFlow(false),
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        val lifecycle = screen.lifecycle as LifecycleRegistry
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.STARTED
        advanceUntilIdle()
        awaitDaylightPush(fake, value = true)

        assertTrue(
            "the style load is attempted and fails, got ${fake.styleSheetLoads}",
            fake.styleSheetLoads.isNotEmpty()
        )
        assertEquals(
            "the flag is applied without waiting for a successful load, got ${fake.styleSheetFlags}",
            1,
            fake.styleSheetFlags.count { it.first == "daylight" && it.second }
        )

        destroy(screen)
    }

    /**
     * Count the daylight-flag pushes with [value], bounded in real time: the collector applies
     * the request on a real background dispatcher, which the test scheduler cannot drain, and the
     * renderer's init uses one too. `advanceUntilIdle` runs first so the queued main-thread work
     * (renderer publish, readiness observer) progresses as well.
     */
    private fun TestScope.awaitDaylightPush(
        fake: FakeMapScreenClient,
        value: Boolean,
        timeoutMs: Long = 3_000
    ): Int {
        var count = fake.styleSheetFlags.count { it.first == "daylight" && it.second == value }
        // The collector applies the request on a real background dispatcher, so the test scheduler is
        // driven while that work progresses and the observable state is awaited — no wall-clock deadline
        // and no sleep (spec `unit-test-suite-runtime` — Awaiting state, not a deadline).
        runBlocking {
            withTimeoutOrNull<Boolean>(timeoutMs) {
                while (count == 0) {
                    advanceUntilIdle()
                    count = fake.styleSheetFlags.count { it.first == "daylight" && it.second == value }
                    if (count == 0) yield()
                }
                true
            }
        }
        advanceUntilIdle()
        return fake.styleSheetFlags.count { it.first == "daylight" && it.second == value }
    }

    /** A host-delivered surface a renderer can lock (see [SessionCarSurfaceHostTest]). */
    private fun surfaceContainer(): androidx.car.app.SurfaceContainer {
        val surface = mockk<android.view.Surface>(relaxed = true).apply {
            every { isValid } returns true
            every { lockCanvas(any()) } returns mockk<android.graphics.Canvas>(relaxed = true)
        }
        return mockk<androidx.car.app.SurfaceContainer>(relaxed = true).apply {
            every { this@apply.surface } returns surface
            every { width } returns 1920
            every { height } returns 720
            every { this@apply.dpi } returns 240
        }
    }

    @Test
    fun theTapPathDoesNotResolveTheNativeClientOnTheHostThread() = runTest(mainDispatcherRule.dispatcher) {
        // The native client's first touch builds it (stylesheet sync, dlopen, native setup), and
        // the car-app library runs the surface click on the app's main thread: resolving it there
        // blocks the answer to the host (spec: car-host-fault-isolation — Host callbacks answer
        // promptly).
        //
        // The screen's background hops run on the case's own test dispatcher, so `advanceUntilIdle`
        // owns the candidate lookup and `clientThreads` is only ever read here, on the test thread
        // (spec `unit-test-suite-runtime` — A case's own bookkeeping is read only on the test
        // thread).
        val screen = mapScreen(
            carContext,
            navigationViewModel,
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        // Drain the renderer init's own client resolution first: the assertion after the tap is
        // about the tap, not about the init.
        advanceUntilIdle()
        val beforeTap = clientThreads.toList()

        insideHostCallback = true
        try {
            screen.onLocationSelected(51.5, 7.4)
        } finally {
            insideHostCallback = false
        }
        val onCallbackReturn = clientThreads.toList()

        assertFalse(
            "the click callback resolves no client inline, got $onCallbackReturn",
            clientResolvedInsideHostCallback
        )
        assertEquals(
            "the click callback returns before any client work, got $onCallbackReturn",
            beforeTap,
            onCallbackReturn
        )

        advanceUntilIdle()
        val afterLookup = clientThreads.toList()

        assertTrue(
            "the candidate lookup resolves the client on the case's own dispatcher, got $afterLookup",
            afterLookup.size > onCallbackReturn.size
        )
        destroy(screen)
    }

    @Test
    fun theProductionDefaultResolvesTheNativeClientOnABackgroundThread() = runTest(mainDispatcherRule.dispatcher) {
        // Every production call site (RootScreen, DetailsScreen, NavigationSession) passes no
        // dispatcher, so the default must keep the native client off the host thread: that is the
        // risk the additive parameter carries (design D3; spec `unit-test-suite-runtime` — A case
        // awaits the state it needs, not a proxy of it).
        val screen = mapScreen(carContext, navigationViewModel)
        val resolvedOn = awaitBackgroundClientResolution()

        assertNotNull("the production default resolves the native client", resolvedOn)
        assertNotSame(
            "the production default resolves the native client off the main thread",
            mainThread,
            resolvedOn
        )
        assertFalse(
            "the production default never resolves the native client on the main thread",
            clientResolvedOnMainThread
        )
        destroy(screen)
    }

    /**
     * Await the client resolution a real background dispatcher performs, reading only the scalars
     * the provider publishes — never `clientThreads`, which that thread appends to. The test
     * scheduler is driven while the real pool progresses and the published state is awaited; the
     * bound is a backstop, not the assertion (spec `unit-test-suite-runtime` — A case awaits the
     * state it needs, not a proxy of it).
     */
    private fun TestScope.awaitBackgroundClientResolution(timeoutMs: Long = 3_000): Thread? {
        var resolved: Thread? = lastClientThread
        runBlocking {
            withTimeoutOrNull<Boolean>(timeoutMs) {
                while (resolved == null) {
                    advanceUntilIdle()
                    resolved = lastClientThread
                    if (resolved == null) yield()
                }
                true
            }
        }
        advanceUntilIdle()
        return lastClientThread
    }

    @Test
    fun aTapAfterTheScreenIsDestroyedStartsNoWork() = runTest(mainDispatcherRule.dispatcher) {
        // A per-tap CoroutineScope was never reclaimed (spec: car-host-fault-isolation — Host
        // callbacks answer promptly). The screen's scope is cancelled in onDestroy, so a tap that
        // arrives after the screen is gone cannot start client work.
        val screen = mapScreen(
            carContext,
            navigationViewModel,
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        advanceUntilIdle()
        destroy(screen)
        val resolvedBefore = clientThreads.size

        screen.onLocationSelected(51.5, 7.4)
        advanceUntilIdle()

        assertEquals(
            "a destroyed screen starts no client work, got ${clientThreads.toList()}",
            resolvedBefore,
            clientThreads.size
        )
    }

    @Test
    fun theMapScreenAsksItsHostForTheMenuCapacity() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: car-list-row-limit — A car list never presents more rows than the host displays /
        // The capacity follows the host (issue #1112). The menu used to send its whole sequence and
        // let the host cut it silently; it now takes the capacity from the host's own constraint
        // service, so the rows it sends and the entries behind its page row agree with the host.
        val constraintManager = mockk<ConstraintManager>()
        var capacityQueries = 0
        every { carContext.carAppApiLevel } returns 7
        every { carContext.getCarService(ConstraintManager::class.java) } returns constraintManager
        every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
            capacityQueries++
            4
        }
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host

        val screen = mapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = MutableStateFlow(false),
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        val lifecycle = screen.lifecycle as LifecycleRegistry
        host.onSurfaceAvailable(surfaceContainer())
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.STARTED
        advanceUntilIdle()

        val rows = menuRows(screen.onGetTemplate())
        assertEquals(
            "the menu presents at most the host's four rows, its page row included",
            listOf(
                "Free driving",
                "All favorites",
                "Search for POIs",
                carContext.getString(R.string.more_items, 3)
            ),
            rows.map { it.title.toString() }
        )
        assertEquals("the screen asked the host for itself", 1, capacityQueries)
        destroy(screen)
    }

    @Test
    fun theCapacityReadStaysOffTheBuildPath() = runTest(mainDispatcherRule.dispatcher) {
        // guidelines/UICar.md: the capacity query is a binder call and a template build must not do
        // it; the first template therefore presents the library's default bound and asks nothing
        // (design D1). Before ON_START no read has run, so a build that queried would show up here.
        val constraintManager = mockk<ConstraintManager>()
        var capacityQueries = 0
        every { carContext.carAppApiLevel } returns 7
        every { carContext.getCarService(ConstraintManager::class.java) } returns constraintManager
        every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
            capacityQueries++
            4
        }
        val host = SessionCarSurfaceHost()
        every { entryPoint.autoSurfaceHost() } returns host

        val screen = mapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = MutableStateFlow(false),
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        val rows = menuRows(screen.onGetTemplate())

        assertEquals("the build asked the host nothing", 0, capacityQueries)
        assertEquals(
            "and the library's default still bounds it",
            MapMenuMapper.menuEntries(mapUnavailable = false).size,
            rows.size
        )
        destroy(screen)
    }

    /**
     * Build the screen this case asserts on, tracked so the rule's teardown joins it before Main is restored
     * ([ScreenUnderTestRegistry]; spec `unit-test-suite-runtime` — A finished case's screen is joined before Main
     * is restored). The parameters mirror the constructor's two risk carriers: the dark-presentation state every
     * case overrides, and the dispatcher its background hops run on.
     */
    private fun mapScreen(
        carContext: CarContext,
        navigationViewModel: NavigationViewModel,
        resolvedDark: StateFlow<Boolean> = MutableStateFlow(carContext.isDarkMode()),
        backgroundDispatcher: CoroutineDispatcher = Dispatchers.Default
    ): MapScreen = ScreenUnderTestRegistry.track(
        MapScreen(
            carContext,
            navigationViewModel,
            resolvedDark = resolvedDark,
            backgroundDispatcher = backgroundDispatcher
        )
    )

    /** The rows of the map's content list (the menu the host draws in the content slot). */
    private fun menuRows(template: Template): List<Row> =
        (template as MapWithContentTemplate).contentTemplate.let { content ->
            (content as ListTemplate).singleList!!.items.map { it as Row }
        }

    /**
     * Drive the screen to DESTROYED so its scope (and the renderer it built) stops: a screen
     * leaked into the next test keeps a render loop running against this test's fake client.
     */
    private fun destroy(screen: MapScreen) {
        val lifecycle = screen.lifecycle as LifecycleRegistry
        // INITIALIZED -> DESTROYED is not a legal lifecycle transition; go through CREATED.
        lifecycle.currentState = Lifecycle.State.CREATED
        lifecycle.currentState = Lifecycle.State.DESTROYED
    }
}
