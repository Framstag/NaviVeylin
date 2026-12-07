package com.naviveylin.auto.search

import android.content.Context
import androidx.car.app.AppManager
import androidx.car.app.Screen
import androidx.car.app.ScreenManager
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import androidx.lifecycle.Lifecycle
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoSearchHistoryProvider
import com.naviveylin.core.port.NavigationViewModel
import dagger.hilt.EntryPoints
import io.mockk.coEvery
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import java.util.concurrent.CountDownLatch
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.yield
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.R
import com.naviveylin.auto.host.MainDispatcherRule
import com.naviveylin.auto.host.testCarContext

/**
 * Template tests for [SearchHistoryScreen] (spec: `car-list-row-limit` — A car list never presents
 * more rows than the host displays; Items beyond the capacity stay reachable).
 *
 * The car search history is a car list whose length is whatever the shared store holds — up to
 * `SearchHistoryRepository.MAX_ENTRIES` = 50 entries — so it obeys the capability like the favourites
 * lists and the address book: it asks the connected host for its row capacity on the screen's own
 * scope, presents at most that many entries and keeps the remainder behind the `More (n)` row. The
 * library's own default is 6, so any host whose list budget is smaller than the store's 50 would lose
 * the older searches silently without the cap.
 *
 * The screen resolves its provider via `EntryPointAccessors`, which delegates to
 * `EntryPoints.get(applicationContext, ...)` — stub the real application context and intercept the Java
 * static delegate (the same harness as [FavoritesScreenTest] and [AddressBookScreenTest]).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class SearchHistoryScreenTest {

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    private val carContext = testCarContext()
    private val navigationViewModel = mockk<NavigationViewModel>()
    private val entryPoint = mockk<AutoEntryPoint>()
    private val historyProvider = mockk<AutoSearchHistoryProvider>()

    /** The host's constraint service: the row capacity of one list (spec: car-list-row-limit). */
    private val constraintManager = mockk<ConstraintManager>()

    /** The screen manager the pushes land on, with every pushed screen recorded. */
    private val screenManager = mockk<ScreenManager>(relaxed = true)
    private val pushed = mutableListOf<Screen>()

    /** How often the screen asked the host for its capacity, across all screens of a case. */
    private var capacityQueries = 0

    /** The row capacity the fake host reports for a list. */
    private var hostCapacity = CarListCapacityReader.LIBRARY_DEFAULT

    /** Eleven stored searches, youngest first — one more than the library default and than 8. */
    private val entries: List<String> = (1..11).map { "query-$it" }

    @Before
    fun setUp() {
        every { carContext.getCarService(ScreenManager::class.java) } returns screenManager
        every { screenManager.push(any<Screen>()) } answers { pushed += firstArg<Screen>() }
        // `Screen.invalidate()` asks the host through AppManager: the screen publishes the loaded
        // history and the capacity answer asynchronously, and both re-render.
        every { carContext.getCarService(AppManager::class.java) } returns mockk(relaxed = true)
        every { carContext.applicationContext } returns ApplicationProvider.getApplicationContext<Context>()
        every { carContext.carAppApiLevel } returns 7
        every { carContext.getCarService(ConstraintManager::class.java) } returns constraintManager
        every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
            capacityQueries++
            hostCapacity
        }
        mockkStatic(EntryPoints::class)
        every { EntryPoints.get(any(), AutoEntryPoint::class.java) } returns entryPoint
        coEvery { historyProvider.load() } returns entries
        every { entryPoint.autoSearchHistoryProvider() } returns historyProvider
    }

    /** A screen in its started period, as the host starts it. */
    private fun newScreen(): SearchHistoryScreen = start(
        SearchHistoryScreen(carContext, navigationViewModel)
    )

    private fun start(screen: SearchHistoryScreen): SearchHistoryScreen {
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_CREATE)
        screen.dispatchLifecycleEvent(Lifecycle.Event.ON_START)
        return screen
    }

    /** The screens a row tap pushed, each started the way the host starts a pushed screen. */
    private fun startPushed(): List<SearchHistoryScreen> =
        pushed.filterIsInstance<SearchHistoryScreen>().onEach { start(it) }

    /** The rows of the single list a `ListTemplate` carries. */
    private fun rows(template: ListTemplate): List<Row> =
        template.singleList!!.items.filterIsInstance<Row>()

    private fun singleTitles(template: ListTemplate): List<String> =
        rows(template).map { it.title.toString() }

    private fun more(count: Int): String = carContext.getString(R.string.more_items, count)

    /** Tap the row titled [title] — the way the host delivers it: through the row's click delegate. */
    private fun tapRow(template: ListTemplate, title: String) {
        val row = rows(template).firstOrNull { it.title.toString() == title }
        assertNotNull("no row titled $title in ${singleTitles(template)}", row)
        row!!.onClickDelegate!!.sendClick(mockk(relaxed = true))
    }

    /**
     * The slice the case asserts: the stored searches as the host's capacity cuts them, with the page row when
     * the store holds more (spec `car-list-row-limit` — A car list never presents more rows than the host
     * displays; Every item is reachable exactly once). The screen publishes the history and the host's capacity
     * from two separate `Dispatchers.Default` hops, so a template is on offer before the answer has replaced the
     * library's default 6: awaiting "the loading row is gone" returns that default-bound template, and the case
     * then reads rows and a page row the host never shows (guidelines/BuildTests.md §6e — a case drives the seam
     * and awaits observable state; issue #1157). So the wait names the slice it needs. The bound is a backstop,
     * not the assertion (spec `unit-test-suite-runtime` — A case awaits the state it needs, not a proxy of it).
     */
    private suspend fun TestScope.awaitLoaded(
        screen: SearchHistoryScreen,
        page: Int = 0,
        turns: Int = 5_000
    ): ListTemplate {
        val expected = expectedSlice(page)
        repeat(turns) {
            // The two reads resume on the screen's own dispatcher: pump the turns they are queued on before the
            // template is read.
            advanceUntilIdle()
            val template = screen.onGetTemplate()
            if (singleTitles(template) == expected) return template
            yield()
        }
        throw AssertionError(
            "the car history did not load $expected within $turns pumps: " +
                singleTitles(screen.onGetTemplate())
        )
    }

    /**
     * The titles the host's capacity builds for [page] of the store's searches: the capacity-many rows the page
     * shows and, past the last of them, the page row that counts the entries it did not show.
     */
    private fun expectedSlice(page: Int): List<String> {
        val starts = page * hostCapacity
        val slice = entries.drop(starts).take(hostCapacity)
        val remaining = entries.size - starts - slice.size
        return slice + if (remaining > 0) listOf(more(remaining)) else emptyList()
    }

    // --- The row capacity (spec: car-list-row-limit — A car list never presents more rows than the
    // host displays; Items beyond the capacity stay reachable) ---

    @Test
    fun theSearchHistoryListFitsTheHostsCapacity() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The list fits the host's capacity" and the requirement's "SHALL take that capacity
        // from the host rather than from a fixed constant". The fake host deliberately reports a
        // capacity that is NOT the library default: a screen that ignored the host's answer and used
        // its own fallback of 6 would show `query-1 … query-6` with `More (5)`, so both the row slice
        // and the count in the page row have to follow the host's 8. The query count is what shows the
        // number is the host's rather than a constant the screen carries (the precedent is
        // FavoritesScreenTest.theTemplateBuildPerformsNoHostQuery).
        hostCapacity = 8
        val screen = newScreen()

        assertEquals(
            (1..8).map { "query-$it" } + more(3),
            singleTitles(awaitLoaded(screen))
        )
        assertEquals("one capacity query per screen start", 1, capacityQueries)
        repeat(3) { screen.onGetTemplate() }
        assertEquals("a template build queried the host", 1, capacityQueries)
    }

    @Test
    fun thePageRowOpensTheNextSliceOfTheHistory() = runTest(mainDispatcherRule.dispatcher) {
        // Spec: "The final row opens the next page" / "Every item is reachable exactly once" — the
        // page the row opens continues the same ordered history: it begins with the first entry the
        // previous page did not show and reaches the last entry.
        hostCapacity = 8
        val screen = newScreen()
        awaitLoaded(screen)
        tapRow(screen.onGetTemplate(), more(3))
        advanceUntilIdle()
        val next = startPushed().single()

        assertEquals(
            "the page begins with the first entry the previous page did not show",
            (9..11).map { "query-$it" },
            singleTitles(awaitLoaded(next, page = 1))
        )
    }

    @Test
    fun theLoadedSliceIsTheHostsCapacitySlice() =
        runTest(mainDispatcherRule.dispatcher) {
            // The host is slower than the history store — the ordering a loaded CI machine produces, where the
            // two `Dispatchers.Default` hops land in either order. The template published before the answer
            // carries the library default (6 rows, `More (5)`), so a case — or a driver — that read the first
            // non-loading template took a page row the host's own capacity never shows, and the page that row
            // opened overlapped the page before it (spec `car-list-row-limit` — every item is reachable exactly
            // once; guidelines/BuildTests.md §6e — a case drives the seam and awaits observable state).
            val capacityGate = CountDownLatch(1)
            coEvery { historyProvider.load() } answers {
                entries
            }
            every { constraintManager.getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST) } answers {
                capacityGate.await()
                capacityQueries++
                hostCapacity
            }
            hostCapacity = 8

            val screen = newScreen()
            val loading = listOf(carContext.getString(R.string.loading))
            // Pump the screen while the host's answer is held: the history's own continuation lands in one of
            // these turns and publishes the library's default-bound template.
            var turns = 0
            while (turns++ < 5_000 && singleTitles(screen.onGetTemplate()) == loading) {
                advanceUntilIdle()
                yield()
            }
            assertEquals(
                "the screen's slice before the answer is the library's default",
                (1..6).map { "query-$it" } + more(5),
                singleTitles(screen.onGetTemplate())
            )

            capacityGate.countDown()
            assertEquals(
                "the slice the case waits on is the host's, not the library's default",
                (1..8).map { "query-$it" } + more(3),
                singleTitles(awaitLoaded(screen))
            )
        }
}
