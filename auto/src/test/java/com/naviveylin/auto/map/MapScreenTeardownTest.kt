package com.naviveylin.auto.map

import android.content.Context
import androidx.car.app.CarContext
import androidx.car.app.ScreenManager
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeMapScreenClient
import com.framstag.libosmscout.client.OSMScoutClient
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.ScreenUnderTestRegistry
import com.naviveylin.auto.host.testCarContext
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoClientProvider
import com.naviveylin.core.port.AutoFavoritesProvider
import com.naviveylin.core.port.AutoLocationProvider
import com.naviveylin.core.port.NavigationViewModel
import com.naviveylin.core.runtime.BasemapReloadNotifier
import dagger.hilt.EntryPoints
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import kotlin.coroutines.EmptyCoroutineContext
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.Job
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.withContext
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.FixMethodOrder
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.MethodSorters
import org.robolectric.RobolectricTestRunner

/**
 * The pair that holds the car screens' teardown contract (spec `unit-test-suite-runtime` — A finished case's
 * screen is joined before Main is restored).
 *
 * Case `a…` ends the way `MapScreenTest`'s two host-thread cases did in CI run 48935302570 (1020 tests, 2 failed):
 * it builds a screen and returns while that screen is still dispatching through `Dispatchers.Main` from a real
 * thread — the shape of every screen publish that lands on Main (the stylesheet flag push, the availability
 * mirror, the renderer publication after `withContext(backgroundDispatcher)`). Case `b…` is the neighbour that
 * used to fail in its own `MainDispatcherRule.starting` with
 * `IllegalStateException: Dispatchers.Main is used concurrently with setting it`.
 *
 * The guard asserts the *invariant* both cases depend on rather than the microsecond overlap itself: the finished
 * case's screen must no longer be running when the next case installs Main, and the teardown must have *waited*
 * for it (the delta's "a cancel that returns immediately is not enough").
 */
@RunWith(RobolectricTestRunner::class)
@OptIn(ExperimentalCoroutinesApi::class)
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
class MapScreenTeardownTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var appContext: Context
    private lateinit var carContext: CarContext
    private lateinit var navigationViewModel: NavigationViewModel
    private val entryPoint = mockk<AutoEntryPoint>(relaxed = true)

    @Before
    fun setUp() {
        appContext = ApplicationProvider.getApplicationContext()
        carContext = testCarContext()
        every { carContext.applicationContext } returns appContext
        every { carContext.resources } returns appContext.resources
        every { carContext.filesDir } returns appContext.filesDir
        every { carContext.getCarService(ScreenManager::class.java) } returns mockk(relaxed = true)
        every { carContext.isDarkMode() } returns false
        every { entryPoint.autoClientProvider() } returns object : AutoClientProvider {
            override fun client(): OSMScoutClient = FakeMapScreenClient()
            override suspend fun openMapDatabases(filesDir: String) = Unit
        }
        // The screen collects these flows in its init; a relaxed mock of a StateFlow throws
        // KotlinNothingValueException on collect (SharedFlow.collect returns Nothing), so the test supplies real
        // flows.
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

        navigationViewModel = mockk(relaxed = true)
        every { navigationViewModel.state } returns MutableStateFlow(NavigationState())
    }

    @Test
    fun aCaseThatEndsWithScreenWorkStillDispatchingThroughMain() = runTest(mainDispatcherRule.dispatcher) {
        val screen = ScreenUnderTestRegistry.track(MapScreen(carContext, navigationViewModel))
        screenBuiltByTheFirstCase = screen
        // A real thread reading `Dispatchers.Main` and dispatching to it, for as long as the screen is allowed to
        // run (`Dispatchers.Main` is null for the duration of `setMain`, so any dispatch in that window is the
        // crash this contract is about). `delay` is the suspension point that lets the rule's cancel stop the
        // loop — without it the loop would outlive even a cancelled scope.
        screen.screenScopeForTest.launch(Dispatchers.Default) {
            while (true) {
                Dispatchers.Main.dispatch(EmptyCoroutineContext, Runnable { })
                delay(2)
            }
        }
        // A tail cancellation cannot interrupt. It is what makes "the teardown *waits*" observable: a
        // `scope.cancel()` that returns at once leaves this running into the next case, while a teardown that
        // joins cannot return before the tail finished. Its length must outlast the gap between the case body and
        // the rule's `finished`, and stays far inside the seam's 5000 ms join bound.
        tailOfTheFirstCase = screen.screenScopeForTest.launch(Dispatchers.Default) {
            withContext(NonCancellable) { delay(150) }
        }
    }

    @Test
    fun bTheFinishedCasesScreenIsStoppedBeforeMainIsRestored() = runTest(mainDispatcherRule.dispatcher) {
        val screen = screenBuiltByTheFirstCase
            ?: error("the first case must have built a screen")
        assertFalse(
            "the finished case's screen must be stopped before the next case installs Main",
            screen.screenScopeForTest.coroutineContext[Job]?.isActive ?: true
        )
        assertTrue(
            "the teardown must wait for the case's work — a cancel alone returns before the tail finished",
            tailOfTheFirstCase?.isCompleted == true
        )
        assertEquals(
            "no screen of the finished case may outlive its teardown (the join must actually wait)",
            0,
            ScreenUnderTestRegistry.screensThatOutlivedTheirTeardownForTest()
        )
        var ranOnMain = false
        withContext(Dispatchers.Main) { ranOnMain = true }
        assertTrue("Main is usable again in the neighbouring case", ranOnMain)
    }

    private companion object {
        /** The screen the first case builds; read by the second, which is the guard. */
        var screenBuiltByTheFirstCase: MapScreen? = null

        /** The uninterruptible tail of that screen's work, whose completion is the proof of the join. */
        var tailOfTheFirstCase: Job? = null
    }
}
