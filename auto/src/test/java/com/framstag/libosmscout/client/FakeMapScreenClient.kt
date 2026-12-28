package com.framstag.libosmscout.client

import java.util.concurrent.CopyOnWriteArrayList

/**
 * [OSMScoutClient] test double for the car map screen's host-callback paths
 * (spec: car-host-fault-isolation — Host callbacks answer promptly): answers the
 * calls the map screen's init and tap path make from plain fields, so a screen can be
 * built and tapped without the native library. Lives in the client package to access
 * the package-private constructor, like [FakeAutoRenderClient]/[FakeClientWithBbox].
 *
 * Only the non-render paths are stubbed; the renderer never draws in these tests (no
 * car surface is ever delivered).
 */
class FakeMapScreenClient(
    /** Candidates the tap path returns; empty means "details screen with coordinates". */
    var candidates: List<ObjectDescription> = emptyList(),
    var styleSheetLoadResult: Boolean = true,
    var boundingBox: DoubleArray? = null
) : OSMScoutClient() {

    /** Style names passed to [loadStyleSheet] in call order. */
    val styleSheetLoads = mutableListOf<String>()

    /** True once [getDescriptionCandidates] was reached. */
    var candidateLookups: Int = 0

    /**
     * Stylesheet flags pushed to the native side, in call order. Copy-on-write: the pushes come from a
     * real background dispatcher while the case iterates the list on the test thread, so a plain
     * `mutableListOf` throws `ConcurrentModificationException` under a loaded suite (found by task 4.3's
     * full `:auto` run).
     */
    val styleSheetFlags: MutableList<Pair<String, Boolean>> = CopyOnWriteArrayList()

    /**
     * Thread names of the [setStyleSheetFlag] calls, in call order: the flag reloads the
     * style variant on the DB thread, so a host callback must never be the caller
     * (spec: car-host-fault-isolation — Host callbacks answer promptly).
     */
    val styleSheetFlagThreads: MutableList<String> = CopyOnWriteArrayList()

    override fun loadStyleSheet(name: String): Boolean {
        styleSheetLoads.add(name)
        return styleSheetLoadResult
    }

    override fun setStyleSheetFlag(key: String, value: Boolean) {
        styleSheetFlags.add(key to value)
        styleSheetFlagThreads.add(Thread.currentThread().name)
    }

    /**
     * Symbol/icon preferences passed to [setPreferSymbolIcons]. The car has no control for the
     * preference, so nothing here pushes it; the override keeps a screen that renders after the phone
     * changed it away from the host stub's missing symbol (spec: `map-styles` — Car surface follows
     * the shared preference without a control).
     */
    val preferSymbolIconsCalls = CopyOnWriteArrayList<Boolean>()

    override fun setPreferSymbolIcons(preferSymbolIcons: Boolean) {
        preferSymbolIconsCalls.add(preferSymbolIcons)
    }

    /**
     * The screen's renderer may render once a surface is delivered; the native render
     * cannot run in a JVM test, so dummy pixel data answers instead (same shape as
     * [FakeAutoRenderClient]).
     */
    override fun render(
        width: Int,
        height: Int,
        lat: Double,
        lon: Double,
        angle: Double,
        magnification: Double,
        dpi: Double
    ): IntArray = IntArray(width * height) { 0xFFCCCCCC.toInt() }

    override fun renderWithRouteAndPois(
        width: Int,
        height: Int,
        lat: Double,
        lon: Double,
        angle: Double,
        magnification: Double,
        dpi: Double,
        routeLats: DoubleArray?,
        routeLons: DoubleArray?,
        favoriteLats: DoubleArray?,
        favoriteLons: DoubleArray?,
        searchSelLat: Double,
        searchSelLon: Double,
        trackLats: DoubleArray?,
        trackLons: DoubleArray?,
        routeColor: Int
    ): IntArray = IntArray(width * height) { 0xFFCCCCCC.toInt() }

    /** The buffer-taking render path: the same dummy pixels, written into the caller's storage. */
    override fun renderInto(
        width: Int,
        height: Int,
        lat: Double,
        lon: Double,
        angle: Double,
        magnification: Double,
        dpi: Double,
        routeLats: DoubleArray?,
        routeLons: DoubleArray?,
        favoriteLats: DoubleArray?,
        favoriteLons: DoubleArray?,
        searchSelLat: Double,
        searchSelLon: Double,
        trackLats: DoubleArray?,
        trackLons: DoubleArray?,
        routeColor: Int,
        pixels: java.nio.ByteBuffer
    ): Boolean {
        val target = pixels.asIntBuffer()
        target.clear()
        target.put(IntArray(width * height) { 0xFFCCCCCC.toInt() })
        return true
    }

    override fun getStyleSheetDirectory(): String = ""

    override fun getActiveStyleSheet(): String = "standard.oss"

    override fun wasLastStyleLoadSuccessful(): Boolean = true

    override fun getDatabaseBoundingBox(path: String): DoubleArray? = boundingBox

    override fun getDescriptionCandidates(
        lat: Double,
        lon: Double,
        magnification: Int
    ): List<ObjectDescription> {
        candidateLookups++
        return candidates
    }

    /** Reverse geocode of the tapped point (details screen init): no address in these tests. */
    override fun getAddressAt(lat: Double, lon: Double): Array<String>? = null

    /**
     * Type artwork for the result rows: none by default, so a build that reaches native
     * artwork on a test path is visible as a request rather than as a missing symbol
     * (change `search-result-row-content`, spec: search-result-row-icon).
     */
    val typeIconRequests = mutableListOf<Pair<String, Int>>()

    override fun renderTypeIcon(objectType: String, sizePx: Int): IntArray? {
        typeIconRequests.add(objectType to sizePx)
        return null
    }

    /** Selected-object description (details screen init): none in these tests. */
    override fun getDescription(lat: Double, lon: Double, magnification: Int): ObjectDescription? = null

    override fun getRoadAt(lat: Double, lon: Double, bearing: Double): RoadInfo? = null

    override fun isInitialized(): Boolean = true

    // --- search request lifecycle (change `fix-search-cancellation`) ---
    // The car screens' searches go through [SearchGate], whose seam is these two calls plus the
    // generation-carrying search. The double mirrors the native registry: one live generation per slot,
    // and a cancel that reports whether the request it named was still live.

    /** Slot names passed to [beginSearch] in call order. */
    val begunSearchSlots = mutableListOf<String>()

    /** Every cancellation with the outcome the double reported for it. */
    val cancelledSearches = mutableListOf<Pair<Long, Boolean>>()

    /** Slot -> the generation the double handed out (absent = no live request for that slot). */
    val liveSearchGenerations = mutableMapOf<String, Long>()

    /** Generations passed to [searchPOIsByTypes] in call order. */
    val poiSearchGenerations = mutableListOf<Long>()

    /** Candidate counts [searchPOIsByTypes] was asked for, in call order. */
    val poiSearchCandidateCounts = mutableListOf<Int>()

    /**
     * Rows [searchPOIsByTypes] returns (default: empty), capped at the candidate count the caller asked
     * for — a real walk cannot return more candidates than it was asked for, so a double that ignored the
     * count would make a screen's fetch budget untestable.
     */
    var nextPoiResults: Array<PoiEntry>? = emptyArray()

    private var nextSearchGeneration = 0L

    override fun beginSearch(slot: String): Long {
        begunSearchSlots.add(slot)
        val generation = ++nextSearchGeneration
        liveSearchGenerations[slot] = generation
        return generation
    }

    override fun cancelSearch(generation: Long): Boolean {
        val slot = liveSearchGenerations.entries.firstOrNull { it.value == generation }?.key
        val wasLive = slot != null

        if (wasLive) {
            liveSearchGenerations.remove(slot)
        }

        cancelledSearches.add(generation to wasLive)
        return wasLive
    }

    override fun searchPOIsByTypes(
        typeNames: Array<String>,
        lat: Double, lon: Double,
        radiusMeters: Double, limit: Int,
        generation: Long
    ): Array<PoiEntry>? {
        poiSearchGenerations.add(generation)
        poiSearchCandidateCounts.add(limit)
        return nextPoiResults?.take(limit)?.toTypedArray()
    }
}
