package com.naviveylin.auto.map

import android.content.Context
import androidx.activity.OnBackPressedCallback
import androidx.activity.OnBackPressedDispatcher
import androidx.car.app.CarContext
import androidx.car.app.ScreenManager
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.port.NavigationViewModel
import io.mockk.every
import io.mockk.mockk
import io.mockk.verify
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.R
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.testCarContext

/**
 * One page of the car map menu (spec: car-list-row-limit — The final row opens the next page / Back
 * navigation returns to the previous page; design D2/D3/D4, issue #1112).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MenuPageScreenTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private lateinit var carContext: CarContext
    private val navigationViewModel = mockk<NavigationViewModel>(relaxed = true)

    /** The host's constraint service: the row capacity of one list (spec: car-list-row-limit). */
    private val constraintManager = mockk<ConstraintManager>()
    private val screenManager = mockk<ScreenManager>(relaxed = true)

    /** The row capacity the fake host reports for a list. */
    private var hostCapacity = 4

    /** The back callback the screen registered with the host's dispatcher. */
    private var backCallback: OnBackPressedCallback? = null

    @Before
    fun setUp() {
        carContext = testCarContext()
        every { carContext.applicationContext } returns
            ApplicationProvider.getApplicationContext<Context>()
        every { carContext.getCarService(ScreenManager::class.java) } returns screenManager
        every { carContext.carAppApiLevel } returns 7
        every { carContext.getCarService(ConstraintManager::class.java) } returns constraintManager
        every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
            hostCapacity
        }
        every { carContext.getOnBackPressedDispatcher() } returns mockk<OnBackPressedDispatcher>(
            relaxed = true
        ).apply {
            every { addCallback(any(), any()) } answers { backCallback = secondArg() }
        }
    }

    /** A page in its started period, with the capacity hop owned by the test scheduler. */
    private fun newPage(page: Int, mapUnavailable: Boolean = false): MenuPageScreen {
        val screen = MenuPageScreen(
            carContext = carContext,
            navigationViewModel = navigationViewModel,
            page = page,
            resolvedDark = MutableStateFlow(false),
            mapUnavailable = mapUnavailable,
            backgroundDispatcher = mainDispatcherRule.dispatcher
        )
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_CREATE)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_START)
        return screen
    }

    private fun titles(screen: MenuPageScreen): List<String> =
        (screen.onGetTemplate() as ListTemplate).singleList!!.items
            .map { (it as Row).title.toString() }

    @Test
    fun thePageRowCarriesTheMenusNextEntries() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The final row opens the next page" / "Every item is reachable exactly once" — at the
        // host's capacity of four rows the menu's first page holds three entries plus its page row, so
        // the page this row opens begins with the first entry that page did not show (issue #1112).
        val page = newPage(page = 1)
        advanceUntilIdle()

        assertEquals(listOf("Search history", "Diagnostics", "About"), titles(page))
        assertEquals(
            "the last page offers no further row",
            listOf("Search history", "Diagnostics", "About"),
            titles(page).filterNot { it.startsWith("More") }
        )
    }

    @Test
    fun thePageCarriesTheHostsCapacity() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The capacity follows the host" — the page slices the sequence at the capacity its own
        // read of the host reported, not at the library default and not at the first page's answer.
        hostCapacity = 1
        val page = newPage(page = 1)
        advanceUntilIdle()

        assertEquals(
            listOf("All favorites", carContext.getString(R.string.more_items, 4)),
            titles(page)
        )
    }

    @Test
    fun theDegradedPageKeepsTheSameSequence() = runTest(mainDispatcherRule.dispatcher) {
        // The notice is an entry of the sequence, so a page opened from a degraded menu must count it:
        // with seven entries at a capacity of four, page 1 starts at the fourth entry and carries the
        // page row for the entry that still follows, so no entry is skipped or repeated (design D5).
        val page = newPage(page = 1, mapUnavailable = true)
        advanceUntilIdle()

        assertEquals(
            listOf(
                "Search for POIs",
                "Search history",
                "Diagnostics",
                carContext.getString(R.string.more_items, 1)
            ),
            titles(page)
        )
    }

    @Test
    fun theDegradedLastPageEndsOnTheEntryBehindTheNotice() = runTest(mainDispatcherRule.dispatcher) {
        // The sequence's tail is still reached: page 2 of a degraded menu holds the entries the notice
        // pushed one slot further (design D5).
        val page = newPage(page = 2, mapUnavailable = true)
        advanceUntilIdle()

        assertEquals(listOf("About"), titles(page))
    }

    @Test
    fun thePageReturnsToTheMenuOnBack() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "Back navigation returns to the previous page" — the page registers the host's back
        // callback, and the gesture pops the host stack back onto the menu that opened it.
        newPage(page = 1)
        advanceUntilIdle()

        assertEquals("the page registers its own back callback", true, backCallback != null)
        backCallback!!.handleOnBackPressed()

        verify(exactly = 1) { screenManager.pop() }
    }
}