package com.naviveylin.platform.map

import com.naviveylin.mapcanvas.TileCache

import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class TileCacheTest {

    private lateinit var cache: TileCache

    /** The DPI every key of the pre-DPI cases uses. */
    private val dpi = 96.0

    /** A second display's DPI — the same geo tile is different content at another DPI. */
    private val otherDpi = 236.0

    @Before
    fun setUp() {
        cache = TileCache(maxSize = 10)
    }

    @Test
    fun `put and get tile`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        val bitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(key, bitmap, 1L)
        val retrieved = cache.get(key, 1L)
        assertNotNull(retrieved)
        assertSame(bitmap, retrieved)
    }

    @Test
    fun `get returns null for missing key`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        assertNull(cache.get(key, 1L))
    }

    @Test
    fun `get returns null for epoch mismatch`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        val bitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(key, bitmap, 1L)
        assertNull(cache.get(key, 2L))
    }

    @Test
    fun `contains returns true for cached tile`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        val bitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(key, bitmap, 1L)
        assertTrue(cache.contains(key, 1L))
    }

    @Test
    fun `contains returns false for missing tile`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        assertFalse(cache.contains(key, 1L))
    }

    @Test
    fun `LRU eviction removes oldest entry`() {
        val maxSize = 3
        val smallCache = TileCache(maxSize = 3)

        // Fill cache
        for (i in 0 until maxSize) {
            val key = TileCache.TileKey(8, i, 0, dpi)
            val bitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
            smallCache.put(key, bitmap, 1L)
        }

        // All 3 should be present
        assertEquals(maxSize, smallCache.size())

        // Add one more — should evict the oldest (0,0)
        val newKey = TileCache.TileKey(8, 3, 0, dpi)
        val newBitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        smallCache.put(newKey, newBitmap, 1L)

        assertEquals(maxSize, smallCache.size())
        assertNull(smallCache.get(TileCache.TileKey(8, 0, 0, dpi), 1L))
        assertNotNull(smallCache.get(TileCache.TileKey(8, 1, 0, dpi), 1L))
        assertNotNull(smallCache.get(TileCache.TileKey(8, 2, 0, dpi), 1L))
        assertNotNull(smallCache.get(TileCache.TileKey(8, 3, 0, dpi), 1L))
    }

    @Test
    fun `tiles at different zoom levels do not collide`() {
        val keyLow = TileCache.TileKey(8, 0, 0, dpi)
        val keyHigh = TileCache.TileKey(14, 0, 0, dpi)
        val bmp = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(keyLow, bmp, 1L)
        assertNotNull(cache.get(keyLow, 1L))
        assertNull(cache.get(keyHigh, 1L))
    }

    /**
     * Tile content is a function of the DPI the tile was rendered at (spec: `tile-cache`
     * — "A different render DPI does not serve stale tiles"): the same geographic tile
     * rendered for another display must not be composed into a frame projected at this
     * display's DPI.
     */
    @Test
    fun `tiles at different render DPI do not collide`() {
        val renderedAt = TileCache.TileKey(8, 0, 0, dpi)
        val wantedAt = TileCache.TileKey(8, 0, 0, otherDpi)
        val bmp = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(renderedAt, bmp, 1L)

        assertNotNull(cache.get(renderedAt, 1L))
        assertNull(cache.get(wantedAt, 1L))

        // Rendering the other DPI's tile adds a second entry instead of replacing the first.
        val otherBmp = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(wantedAt, otherBmp, 1L)
        assertEquals(2, cache.size())
        assertNotNull(cache.get(renderedAt, 1L))
        assertNotNull(cache.get(wantedAt, 1L))
    }

    @Test
    fun `retainEpoch removes stale entries`() {
        val key1 = TileCache.TileKey(8, 0, 0, dpi)
        val key2 = TileCache.TileKey(8, 0, 1, dpi)
        val bmp1 = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        val bmp2 = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(key1, bmp1, 1L)
        cache.put(key2, bmp2, 2L)

        cache.retainEpoch(2L)

        assertNull(cache.get(key1, 1L))
        assertNotNull(cache.get(key2, 2L))
        assertEquals(1, cache.size())
    }

    @Test
    fun `clear removes all tiles`() {
        val key = TileCache.TileKey(8, 0, 0, dpi)
        val bitmap = android.graphics.Bitmap.createBitmap(256, 256, android.graphics.Bitmap.Config.ARGB_8888)
        cache.put(key, bitmap, 1L)
        cache.clear()
        assertEquals(0, cache.size())
    }

    private fun bitmap(side: Int): android.graphics.Bitmap =
        android.graphics.Bitmap.createBitmap(side, side, android.graphics.Bitmap.Config.ARGB_8888)

    private val tileBytes: Long = 256L * 256L * 4L

    @Test
    fun byteBudgetEvictsLeastRecentlyUsed() {
        val smallCache = TileCache(maxSize = 10, maxBytes = 2L * tileBytes)
        val keys = (0 until 3).map { TileCache.TileKey(8, it, 0, dpi) }
        smallCache.put(keys[0], bitmap(256), 1L)
        smallCache.put(keys[1], bitmap(256), 1L)
        // Touch the older tile so its sibling is the least recently used entry.
        assertNotNull(smallCache.get(keys[0], 1L))

        smallCache.put(keys[2], bitmap(256), 1L)

        assertEquals("the byte budget caps the retained tiles", 2, smallCache.size())
        assertNotNull("the recently used tile stays", smallCache.get(keys[0], 1L))
        assertNull("the least recently used tile is evicted", smallCache.get(keys[1], 1L))
        assertNotNull("the new tile is retained", smallCache.get(keys[2], 1L))
        assertTrue(smallCache.retainedBytes() <= 2L * tileBytes)
    }

    @Test
    fun byteBudgetShrinksWithHigherDpi() {
        val maxBytes = 4L * tileBytes
        val lowDpiCache = TileCache(maxSize = 100, maxBytes = maxBytes)
        val highDpiCache = TileCache(maxSize = 100, maxBytes = maxBytes)
        for (i in 0 until 8) {
            lowDpiCache.put(TileCache.TileKey(8, i, 0, dpi), bitmap(256), 1L)
            highDpiCache.put(TileCache.TileKey(8, i, 0, otherDpi), bitmap(512), 1L)
        }

        assertEquals("four 256x256 tiles fit the budget", 4, lowDpiCache.size())
        assertEquals("one 512x512 tile fits the same byte budget", 1, highDpiCache.size())
    }

    @Test
    fun recentTileStillServedWithinByteBudget() {
        val smallCache = TileCache(maxSize = 10, maxBytes = 4L * tileBytes)
        val key = TileCache.TileKey(8, 0, 0, dpi)
        val bmp = bitmap(256)
        smallCache.put(key, bmp, 1L)

        assertSame(bmp, smallCache.get(key, 1L))
        assertTrue(smallCache.contains(key, 1L))
    }

    @Test
    fun retainedBytesAreReported() {
        val smallCache = TileCache(maxSize = 10, maxBytes = 4L * tileBytes)
        smallCache.put(TileCache.TileKey(8, 0, 0, dpi), bitmap(256), 1L)
        smallCache.put(TileCache.TileKey(8, 1, 0, dpi), bitmap(256), 1L)

        assertEquals(2L * tileBytes, smallCache.retainedBytes())
        smallCache.clear()
        assertEquals(0L, smallCache.retainedBytes())
    }
}
