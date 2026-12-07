package com.naviveylin.auto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import com.naviveylin.auto.host.CarListCapacityReader
import com.naviveylin.auto.map.MapMenuMapper

/**
 * The car map menu's ordered entry sequence and its pages (spec: car-list-row-limit — Every item is
 * reachable exactly once; spec: auto-map-layout — Content box acts as the app menu; design D1/D3/D5,
 * issue #1112).
 */
class MapMenuMapperTest {

    @Test
    fun theMenuCarriesOneEntryPerDestination() {
        // Six destinations, in the order the driver sees them; nothing else (the starred level is
        // reached through the all-favourites group level, issue #1111).
        assertEquals(
            listOf(
                MapMenuMapper.MenuEntry.FREE_DRIVING,
                MapMenuMapper.MenuEntry.ALL_FAVORITES,
                MapMenuMapper.MenuEntry.POI_SEARCH,
                MapMenuMapper.MenuEntry.SEARCH_HISTORY,
                MapMenuMapper.MenuEntry.DIAGNOSTICS,
                MapMenuMapper.MenuEntry.ABOUT
            ),
            MapMenuMapper.menuEntries()
        )
    }

    @Test
    fun theDegradedNoticeIsAnEntryOfTheSequence() {
        // The notice is not added to the rows: it leads the sequence, so it is partitioned with the
        // destinations and spends one of the host's rows instead of pushing a destination out.
        val entries = MapMenuMapper.menuEntries(mapUnavailable = true)
        assertEquals(MapMenuMapper.MenuEntry.MAP_UNAVAILABLE, entries.first())
        assertEquals(7, entries.size)
        assertFalse("the notice states a condition, it is not an action", entries.first().enabled)
        assertTrue("every destination stays an action", entries.drop(1).all { it.enabled })
    }

    @Test
    fun thePagesPartitionTheSequenceOfEntries() {
        // Spec: "Every item is reachable exactly once" — following the page rows to the end presents
        // every entry, each on exactly one page.
        val entries = MapMenuMapper.menuEntries()
        for (capacity in 1..8) {
            val seen = mutableListOf<MapMenuMapper.MenuEntry>()
            var page = 0
            while (true) {
                val slice = MapMenuMapper.page(entries, capacity, page)
                seen += slice.rows
                if (!slice.hasFurtherPage) break
                assertEquals(
                    "the page row counts what is still behind it",
                    entries.size - seen.size,
                    slice.remaining
                )
                page++
            }
            assertEquals("capacity $capacity presents every entry once", entries, seen)
        }
    }

    @Test
    fun theNoticeTravelsWithThePages() {
        // A degraded menu carries seven entries; at the library's default capacity six rows are the
        // limit, so the slice leaves the page row a slot and the remaining two entries follow it on the
        // next page — no entry is cut to make the page row fit.
        val entries = MapMenuMapper.menuEntries(mapUnavailable = true)
        val first = MapMenuMapper.page(entries, CarListCapacityReader.LIBRARY_DEFAULT, page = 0)
        val second = MapMenuMapper.page(entries, CarListCapacityReader.LIBRARY_DEFAULT, page = 1)

        assertEquals(
            listOf(MapMenuMapper.MenuEntry.DIAGNOSTICS, MapMenuMapper.MenuEntry.ABOUT),
            second.rows
        )
        assertFalse("the last page offers no further row", second.hasFurtherPage)
        assertEquals(2, first.remaining)
        assertEquals("the page row fits inside the host's rows", 5, first.rows.size)
        assertEquals(entries, first.rows + second.rows)
    }
}