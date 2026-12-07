package com.naviveylin.auto.map
import com.naviveylin.auto.favourites.FavoritesScreenMapper
import com.naviveylin.auto.R

/**
 * The car map menu's ordered row sequence and its pages (spec: auto-map-layout — Content box acts
 * as the app menu; spec: car-list-row-limit — A car list never presents more rows than the host
 * displays; design D1/D3/D5, issue #1112).
 *
 * The menu is one sequence of [MenuEntry] values in the order the driver sees them; the screen
 * slices it at the host's capacity with [page] and renders the slice. The degraded notice is
 * **an entry of the sequence** ([entries]`(mapUnavailable = true)` prepends it), not a row the
 * template adds: added rows would push one destination past the host's capacity, which is exactly
 * the truncation this change removes (design D5).
 *
 * Pure: the entries are declarations, the slicing is arithmetic, and no host or resource is read
 * here — a case can assert the whole partition without a started screen.
 */
object MapMenuMapper {

    /**
     * One destination the menu offers, in its presentation order. [enabled] false marks a state
     * statement rather than an action (the degraded notice), so the row carries no click.
     */
    enum class MenuEntry(val titleRes: Int, val enabled: Boolean = true) {
        /** The map could not be drawn (spec: car-host-fault-isolation — degrades visibly). */
        MAP_UNAVAILABLE(R.string.map_unavailable, enabled = false),
        FREE_DRIVING(R.string.free_driving),
        ALL_FAVORITES(R.string.all_favorites),
        POI_SEARCH(R.string.search_pois),
        SEARCH_HISTORY(R.string.search_history),
        DIAGNOSTICS(R.string.diagnostics),
        ABOUT(R.string.about)
    }

    /**
     * The menu's ordered sequence: the six destinations, with the degraded notice first while the
     * map is unavailable ([mapUnavailable]).
     *
     * The notice leads because it states why the map is missing; the destinations follow in their
     * declaration order, and the order is the traversal order of the pages (design D1/D5).
     */
    fun menuEntries(mapUnavailable: Boolean = false): List<MenuEntry> {
        val destinations = MenuEntry.entries.filter { it != MenuEntry.MAP_UNAVAILABLE }
        return if (mapUnavailable) listOf(MenuEntry.MAP_UNAVAILABLE) + destinations else destinations
    }

    /**
     * The `page`-th slice of [entries] at the host's `capacity` rows, and how many entries remain after
     * it (spec: car-list-row-limit — A car list never presents more rows than the host displays / The
     * final row opens the next page; design D3).
     *
     * The host ignores rows over its limit with no signal, so the slice leaves the page row's slot
     * **inside** the capacity rather than adding the page row beyond it: a page row past the limit would
     * be the row the host drops, which is exactly the remainder it exists to make reachable. So a
     * sequence longer than the capacity is sliced at `capacity - 1` (one page-row slot short), and a
     * sequence that fits uses the whole capacity and carries no page row.
     *
     * The partition arithmetic itself is the suite's single copy, [FavoritesScreenMapper.page]: the menu
     * takes the same slicing every other car list uses rather than a second implementation that could
     * disagree on the edges. A capacity below 1 (or a capacity of 1 with a remainder) leaves one entry
     * per page — an unusable answer still gets a traversal that terminates.
     */
    fun page(
        entries: List<MenuEntry>,
        capacity: Int,
        page: Int = 0
    ): FavoritesScreenMapper.Page<MenuEntry> {
        val hostRows = if (capacity < 1) 1 else capacity
        val perPage = if (entries.size > hostRows) maxOf(1, hostRows - 1) else hostRows
        return FavoritesScreenMapper.page(entries, perPage, page)
    }
}