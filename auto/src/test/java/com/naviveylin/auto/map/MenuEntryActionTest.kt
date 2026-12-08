package com.naviveylin.auto.map

import android.content.Context
import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.port.NavigationViewModel
import io.mockk.every
import io.mockk.mockk
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.testCarContext

/**
 * The one tap dispatcher the car map menu and its pages share (spec: auto-map-layout — Content box
 * acts as the app menu; design D5 of `fix-car-menu-row-capacity`, issue #1112).
 *
 * A row must open the same screen whichever page presented it, so every entry's action is asserted
 * here rather than through one of the two templates that call it.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MenuEntryActionTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var carContext: CarContext
    private val navigationViewModel = mockk<NavigationViewModel>(relaxed = true)
    private val resolvedDark = MutableStateFlow(false)

    /** The screens the host stack was asked to push, in order. */
    private val pushed = mutableListOf<Screen>()

    @Before
    fun setUp() {
        carContext = testCarContext()
        every { carContext.applicationContext } returns
            ApplicationProvider.getApplicationContext<Context>()
        val screenManager = mockk<ScreenManager>(relaxed = true)
        every { carContext.getCarService(ScreenManager::class.java) } returns screenManager
        every { screenManager.push(any()) } answers { pushed += firstArg<Screen>() }
    }

    /** Invoke one entry's tap the way the host does: the row's click delegate, on the main thread. */
    private fun tap(entry: MapMenuMapper.MenuEntry) = runTest(mainDispatcherRule.dispatcher) {
        menuEntryAction(
            entry = entry,
            carContext = carContext,
            scope = this,
            navigationViewModel = navigationViewModel,
            resolvedDark = resolvedDark
        ).invoke()
    }

    @Test
    fun everyDestinationOpensItsScreen() {
        // Each of the menu's six destinations pushes exactly one screen, and the tap names the screen
        // it opened (design D5).
        for (entry in MapMenuMapper.menuEntries(mapUnavailable = false)) {
            pushed.clear()
            tap(entry)
            assertEquals("$entry pushes one screen", 1, pushed.size)
            assertEquals(entry.toString(), screenNameOf(entry), pushed.single()::class.simpleName)
        }
    }

    @Test
    fun theDegradedNoticeOpensNothing() {
        // The notice is a state statement, not a destination: its row carries no click, and a
        // defensive tap of the dispatcher's action is a no-op rather than a push (design D5).
        tap(MapMenuMapper.MenuEntry.MAP_UNAVAILABLE)
        assertEquals("the notice pushes nothing", 0, pushed.size)
    }

    /** The screen class a destination is expected to open. */
    private fun screenNameOf(entry: MapMenuMapper.MenuEntry): String? = when (entry) {
        MapMenuMapper.MenuEntry.MAP_UNAVAILABLE -> null
        MapMenuMapper.MenuEntry.FREE_DRIVING -> "FreeDrivingScreen"
        MapMenuMapper.MenuEntry.ALL_FAVORITES -> "FavoritesScreen"
        MapMenuMapper.MenuEntry.POI_SEARCH -> "PoiSearchScreen"
        MapMenuMapper.MenuEntry.SEARCH_HISTORY -> "SearchHistoryScreen"
        MapMenuMapper.MenuEntry.DIAGNOSTICS -> "DiagnosticsScreen"
        MapMenuMapper.MenuEntry.ABOUT -> "AboutScreen"
    }
}