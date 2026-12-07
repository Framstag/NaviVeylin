package com.naviveylin.auto

import androidx.car.app.model.Action
import androidx.car.app.model.ActionStrip
import androidx.car.app.model.ListTemplate
import androidx.car.app.navigation.model.MapController
import androidx.car.app.navigation.model.MapWithContentTemplate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import io.mockk.mockk
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.render.CarGlyphs
import com.naviveylin.auto.map.MapMenuMapper
import com.naviveylin.auto.map.MapTemplateFactory
import com.naviveylin.auto.map.MapStripActions

/**
 * Smoke tests for [MapTemplateFactory] (spec: auto-map-layout — the content
 * box is the app menu with header; the right strip carries search, settings
 * and zoom; no map action strip).
 */
@RunWith(RobolectricTestRunner::class)
class MapTemplateFactoryTest {

    private val noop: () -> Unit = {}
    private val onEntry: (MapMenuMapper.MenuEntry) -> Unit = {}

    /**
     * The menu's content as the screens build it: the entry sequence sliced at [capacity] and the
     * [page] index (spec: car-list-row-limit — A car list never presents more rows than the host
     * displays; design D1/D3, issue #1112).
     */
    private fun menuContent(
        capacity: Int = CarListCapacityReader.LIBRARY_DEFAULT,
        page: Int = 0,
        mapUnavailable: Boolean = false,
        onEntry: (MapMenuMapper.MenuEntry) -> Unit = this.onEntry,
        onNextPage: () -> Unit = noop
    ): ListTemplate = MapTemplateFactory.buildMenuContent(
        carContext = testCarContext(),
        page = MapMenuMapper.page(
            entries = MapMenuMapper.menuEntries(mapUnavailable = mapUnavailable),
            capacity = capacity,
            page = page
        ),
        onEntry = onEntry,
        onNextPage = onNextPage
    )

    private fun rows(content: ListTemplate): List<androidx.car.app.model.Row> =
        content.singleList!!.items.map { it as androidx.car.app.model.Row }

    private fun titles(content: ListTemplate): List<String> = rows(content).map { it.title.toString() }

    private fun controller(): MapController = MapController.Builder().build()

    @Test
    fun templateHasController() {
        val template = MapTemplateFactory.buildTemplate(controller(), menuContent())
        assertTrue(template.mapController != null)
    }

    @Test
    fun menuHasHeaderWithAppIconAndTitle() {
        val content = menuContent()
        assertEquals("NaviVeylin", content.header!!.title.toString())
        // APP_ICON renders the app icon as the start header action.
        assertEquals(Action.APP_ICON, content.header!!.startHeaderAction)
    }

    @Test
    fun theMenuCarriesSixRowsWithNoStarredEntry() {
        // Spec: auto-map-layout — Content box acts as the app menu (issue #1111): the starred level is
        // reached from the all-favourites group level's first row, so the menu spends no row on a second
        // entry point and carries one per destination it opens. The library's default capacity holds
        // the whole sequence, so no page row is needed (issue #1112).
        val content = menuContent()
        val rows = rows(content)
        assertEquals(6, rows.size)
        assertEquals(
            listOf(
                "Free driving", "All favorites",
                "Search for POIs", "Search history", "Diagnostics", "About"
            ),
            titles(content)
        )
        assertTrue(rows.all { it.onClickDelegate != null })
        assertTrue(
            "the starred entry is not a menu row any more",
            titles(content).none { it == testCarContext().getString(R.string.starred_favorites) }
        )
    }

    @Test
    fun theMenuFitsTheHostsCapacity() {
        // Spec: car-list-row-limit — A car list never presents more rows than the host displays /
        // The final row opens the next page (issue #1112). The menu takes its capacity from the host:
        // a host that displays four rows gets three entries plus the page row for the rest — the page
        // row is *inside* the capacity, because a row past it is the row the host ignores.
        var nextPageTaps = 0
        val narrow = menuContent(capacity = 4, onNextPage = { nextPageTaps++ })
        assertEquals(
            listOf("Free driving", "All favorites", "Search for POIs", "More (3)"),
            titles(narrow)
        )
        assertEquals("no row beyond the host's four", 4, titles(narrow).size)
        rows(narrow).last().onClickDelegate!!.sendClick(mockk(relaxed = true))
        assertEquals("the page row opens the next page", 1, nextPageTaps)

        // A host that displays the whole menu gets no page row at all.
        assertEquals(6, titles(menuContent(capacity = 6)).size)
        assertTrue(
            "the last page offers no further row",
            titles(menuContent(capacity = 6)).none { it.startsWith("More") }
        )

        // A larger host shows more of the sequence on its first page — still within its own limit.
        assertEquals(5, titles(menuContent(capacity = 5)).size)
        assertEquals("More (2)", titles(menuContent(capacity = 5)).last())
    }

    @Test
    fun theDegradedNoticeIsADisabledFirstRow() {
        // Spec: car-host-fault-isolation — A repeatedly faulting car renderer recovers, then
        // degrades visibly: when the map cannot be drawn (and the surface therefore cannot be
        // trusted to carry the message), the host-drawn content list states it. Not clickable —
        // it is a state statement, not an action. It is an *entry of the menu's sequence*, so it
        // spends one of the host's rows rather than being added on top of them (issue #1112).
        val roomy = menuContent(capacity = 7, mapUnavailable = true)
        val rows = rows(roomy)

        assertEquals(
            "the notice leads the list",
            testCarContext().getString(R.string.map_unavailable),
            rows.first().title.toString()
        )
        assertEquals("not clickable", null, rows.first().onClickDelegate)
        assertEquals("the normal rows stay", 7, rows.size)

        // At the library's default capacity the notice is a row the host would otherwise spend on a
        // destination: the remaining entries move behind the page row instead of being truncated — and
        // the page row itself stays inside the capacity.
        val narrowed = menuContent(mapUnavailable = true)
        assertEquals(
            "the notice spends a row of the capacity, not one beyond it",
            6,
            rows(narrowed).size
        )
        assertEquals(
            "and the entries it displaced stay reachable",
            testCarContext().getString(R.string.more_items, 2),
            titles(narrowed).last()
        )
        assertTrue(
            "so the last destinations are behind the page row, not truncated",
            titles(narrowed).none { it == testCarContext().getString(R.string.about) }
        )
    }

    @Test
    fun aHealthyMapCarriesNoNotice() {
        val titles = titles(menuContent())

        assertTrue(titles.none { it == testCarContext().getString(R.string.map_unavailable) })
    }

    @Test
    fun noMapActionStrip() {
        val controller = controller()
        assertEquals(null, controller.mapActionStrip)
    }

    @Test
    fun templateCarriesSearchSettingsZoom() {
        val strip = ActionStrip.Builder()
            .addAction(MapStripActions.searchAction {})
            .addAction(MapStripActions.settingsAction {})
            .addAction(MapStripActions.zoomInAction {})
            .addAction(MapStripActions.zoomOutAction {})
            .build()
        val template = MapTemplateFactory.buildTemplate(controller(), menuContent(), strip)
        assertEquals(4, template.actionStrip!!.actions.size)
    }

    @Test
    fun fullScreenTemplateHasNoContentSlot() {
        // Spec: auto/free-driving — the free-driving view fills the surface
        // with no host-rendered content box. NavigationTemplate is the only
        // template without a content slot (MapWithContentTemplate showed a
        // "Free driving" box, MapTemplate a "No items" placeholder).
        // NavigationTemplate's mapActionStrip forbids custom-titled actions,
        // so the map strip carries the icon-only exit action and the right
        // action strip the titled zoom controls.
        val mapStrip = ActionStrip.Builder()
            .addAction(Action.Builder().setIcon(CarGlyphs.exit).build())
            .build()
        val strip = ActionStrip.Builder()
            .addAction(Action.Builder().setTitle("+").build())
            .addAction(Action.Builder().setTitle("-").build())
            .build()
        val template = MapTemplateFactory.buildFullScreenTemplate(mapStrip, strip)
        assertEquals(1, template.mapActionStrip!!.actions.size)
        assertEquals(2, template.actionStrip!!.actions.size)
        // Spec: "No travel estimate shown" / "No turn-by-turn guidance
        // shown" — free driving has no destination, so the template must not
        // carry a travel estimate or navigation info.
        assertEquals(null, template.destinationTravelEstimate)
        assertEquals(null, template.navigationInfo)
    }

    @Test
    fun freeDrivingRowInvokesCallback() {
        // Spec: auto/free-driving — "Free driving entered from map menu". The
        // row's click must reach the MapScreen handler that pushes the
        // free-driving screen (the push itself needs a live CarContext, same
        // constraint as MapScreenTest; the wiring seam is this callback).
        val tapped = mutableListOf<MapMenuMapper.MenuEntry>()
        val content = menuContent(onEntry = { tapped += it })
        val freeDrivingRow = rows(content)[0]
        assertEquals("Free driving", freeDrivingRow.title.toString())
        freeDrivingRow.onClickDelegate!!.sendClick(mockk(relaxed = true))
        assertEquals(
            "Free driving row must invoke its callback with its own entry",
            listOf(MapMenuMapper.MenuEntry.FREE_DRIVING),
            tapped
        )
    }

    @Test
    fun theNoFrameTemplateSpendsItsContentSlotOnTheNoticeAlone() {
        // Spec: auto/free-driving — A full-screen car map with no frame states that the map is
        // unavailable (design D2). The template that has a content slot spends it on the one
        // disabled notice row and keeps the strips the screen already had, so a map that never drew
        // a frame loses no affordance.
        val mapStrip = ActionStrip.Builder()
            .addAction(Action.Builder().setIcon(CarGlyphs.exit).build())
            .build()
        val strip = ActionStrip.Builder()
            .addAction(Action.Builder().setTitle("+").build())
            .addAction(Action.Builder().setTitle("-").build())
            .build()

        val template = MapTemplateFactory.buildMapUnavailableTemplate(
            testCarContext(),
            mapActionStrip = mapStrip,
            actionStrip = strip
        )

        val rows = (template.contentTemplate as ListTemplate).singleList!!.items
        assertEquals("the host slot carries the notice and nothing else", 1, rows.size)
        assertEquals(
            "and it says the map is unavailable",
            testCarContext().getString(R.string.map_unavailable),
            (rows.single() as androidx.car.app.model.Row).title.toString()
        )
        assertEquals("the map strip is the screen's own", 1, template.mapController!!.mapActionStrip!!.actions.size)
        assertEquals("and so is the right strip", 2, template.actionStrip!!.actions.size)
        org.junit.Assert.assertFalse(
            "the notice is a state statement, not an action",
            (rows.single() as androidx.car.app.model.Row).isEnabled
        )
    }
}
