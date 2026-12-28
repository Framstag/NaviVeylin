package com.framstag.libosmscout.client

import java.util.concurrent.CopyOnWriteArrayList

/** The colour every test render fills its pixels with, shared by the fake's companion and [createTestPixels]. */
internal val FAKE_TEST_PIXEL_COLOR: Int = android.graphics.Color.rgb(200, 220, 240)

abstract class FakeRenderBase : OSMScoutClient() {
    /** Recorded (key, value) style flag pushes in call order. */
    val styleFlags: MutableList<Pair<String, Boolean>> = CopyOnWriteArrayList()

    /**
     * Every native call that a stylesheet variant depends on, in call order: `flag:<key>=<value>` and
     * `render`. The record is what lets a case assert *ordering* — that a variant push preceded the
     * first frame request — which the [styleFlags] list alone cannot show.
     */
    val variantCalls: MutableList<String> = CopyOnWriteArrayList()

    /**
     * The `daylight` flag value in effect at each render, in call order; null when no push was made
     * before that render. This is the record that pins *which variant a frame was rendered under*:
     * a push that lands after the first frame shows up as a null (or previous) entry.
     */
    val daylightAtRender: MutableList<Boolean?> = CopyOnWriteArrayList()

    /** The `daylight` flag value the client currently carries; null until a push arrives. */
    @Volatile
    var currentDaylight: Boolean? = null

    /** Number of [render] invocations (full direct native renders). */
    val renderCount = java.util.concurrent.atomic.AtomicInteger(0)

    /** Number of [renderWithRouteAndPois] invocations (per-tile renders + overlay renders). */
    val renderWithRouteAndPoisCount = java.util.concurrent.atomic.AtomicInteger(0)

    /** When true both render entry points return null (native render produced nothing). */
    @Volatile
    var renderReturnsNull: Boolean = false

    /**
     * Search-selection marker latitude from the last [renderWithRouteAndPois] (NaN when unset). */
    var lastSearchSelLat: Double = Double.NaN

    /** Search-selection marker longitude from the last [renderWithRouteAndPois] (NaN when unset). */
    var lastSearchSelLon: Double = Double.NaN

    /** Route polyline latitudes from the last [renderWithRouteAndPois] (null when unset). */
    var lastRouteLats: DoubleArray? = null

    /** Route polyline longitudes from the last [renderWithRouteAndPois] (null when unset). */
    var lastRouteLons: DoubleArray? = null

    /** Route colour passed to the last render entry point (0 when the stylesheet's own was kept). */
    @Volatile
    var lastRouteColour: Int = 0

    /** Magnification of the last render (either entry point; -1 until first render). */
    @Volatile
    var lastRenderMag: Double = -1.0

    /** Magnifications of every native render, in order (for render-order assertions). */
    val renderMags = java.util.concurrent.CopyOnWriteArrayList<Double>()

    /** Latitude of the last render (NaN until first render). */
    @Volatile
    var lastRenderLat: Double = Double.NaN

    /** Longitude of the last render (NaN until first render). */
    @Volatile
    var lastRenderLon: Double = Double.NaN

    override fun render(
        width: Int, height: Int,
        lat: Double, lon: Double,
        angle: Double, magnification: Double,
        dpi: Double
    ): IntArray? {
        renderCount.incrementAndGet()
        variantCalls.add("render")
        daylightAtRender.add(currentDaylight)
        lastRenderLat = lat
        lastRenderLon = lon
        lastRenderMag = magnification
        renderMags.add(magnification)
        lastRenderDpi = dpi
        renderDpis.add(dpi)
        if (renderReturnsNull) return null
        return createTestPixels(width, height)
    }

    override fun renderWithRouteAndPois(
        width: Int, height: Int,
        lat: Double, lon: Double, angle: Double, magnification: Double,
        dpi: Double,
        routeLats: DoubleArray?, routeLons: DoubleArray?,
        favoriteLats: DoubleArray?, favoriteLons: DoubleArray?,
        searchSelLat: Double, searchSelLon: Double,
        trackLats: DoubleArray?, trackLons: DoubleArray?,
        routeColor: Int
    ): IntArray? {
        renderWithRouteAndPoisCount.incrementAndGet()
        variantCalls.add("render")
        daylightAtRender.add(currentDaylight)
        lastSearchSelLat = searchSelLat
        lastSearchSelLon = searchSelLon
        lastRouteLats = routeLats
        lastRouteLons = routeLons
        lastRouteColour = routeColor
        lastRenderLat = lat
        lastRenderLon = lon
        lastRenderMag = magnification
        renderMags.add(magnification)
        lastRenderDpi = dpi
        renderDpis.add(dpi)
        if (renderReturnsNull) return null
        return createTestPixels(width, height)
    }

    private fun createTestPixels(width: Int, height: Int): IntArray {
        val pixels = IntArray(width * height)
        pixels.fill(FAKE_TEST_PIXEL_COLOR)
        return pixels
    }

    /** Number of [renderInto] invocations (the caller-owned-buffer render path). */
    val renderIntoCount = java.util.concurrent.atomic.AtomicInteger(0)

    /** When true [renderInto] reports no frame without writing (native render produced nothing). */
    @Volatile
    var renderIntoReturnsFalse: Boolean = false

    /**
     * The buffer-taking render path: the same request and the same pixels as the allocating one,
     * written into the caller's storage. The fake answers through the same recorders the two
     * allocating entry points use — and, like the old seam, through the PLAIN recorder when the
     * request carries no overlay arrays — so the request assertions of the renderer suites keep
     * their meaning for this path.
     */
    override fun renderInto(
        width: Int, height: Int,
        lat: Double, lon: Double, angle: Double, magnification: Double,
        dpi: Double,
        routeLats: DoubleArray?, routeLons: DoubleArray?,
        favoriteLats: DoubleArray?, favoriteLons: DoubleArray?,
        searchSelLat: Double, searchSelLon: Double,
        trackLats: DoubleArray?, trackLons: DoubleArray?,
        routeColor: Int,
        pixels: java.nio.ByteBuffer
    ): Boolean {
        renderIntoCount.incrementAndGet()
        lastRouteColour = routeColor
        val hasOverlays = (favoriteLats != null && favoriteLats.isNotEmpty()) ||
            !searchSelLat.isNaN() ||
            (routeLats != null && routeLats.isNotEmpty()) ||
            (trackLats != null && trackLons != null)
        val rendered = if (hasOverlays) {
            renderWithRouteAndPois(
                width, height, lat, lon, angle, magnification, dpi,
                routeLats, routeLons, favoriteLats, favoriteLons, searchSelLat, searchSelLon,
                trackLats, trackLons, routeColor
            )
        } else {
            render(width, height, lat, lon, angle, magnification, dpi)
        } ?: return false
        if (renderIntoReturnsFalse) return false
        if (pixels.capacity() < rendered.size * 4) return false
        val target = pixels.asIntBuffer()
        target.clear()
        target.put(rendered)
        return true
    }

    // --- Route calculation / navigation stubs (used by car-only route fallback tests) ---

    /** Route delivered by [calculateRouteWithProfile]; null → [deliverRouteError]. */
    var routeToDeliver: RouteEntry? = null

    /** Navigation listener captured from the last [startNavigationWithVehicle] call. */
    @Volatile
    var navigationListener: NavigationListener? = null

    /** Number of [startNavigationWithVehicle] invocations (native controllers started). */
    @Volatile
    var navigationStartCount = 0

    /** Profile of the last [calculateRouteWithProfile] call. */
    @Volatile
    var lastRouteProfile: RoutingProfile? = null

    /** (lat, lon) of the last [calculateRouteWithProfile] call. */
    @Volatile
    var lastRouteStart: Pair<Double, Double>? = null

    /** (lat, lon) destination of the last [calculateRouteWithProfile] call. */
    @Volatile
    var lastRouteDest: Pair<Double, Double>? = null

    /**
     * The thread [calculateRouteWithProfile] was invoked on — the seam a case uses to prove the
     * engine's native work runs on its injected dispatcher (spec: `navigation-engine` — Engine
     * lifecycle and threading).
     */
    @Volatile
    var lastRouteCalculationThread: Thread? = null

    /** Error text delivered when [routeToDeliver] is null. */
    var deliverRouteError: String? = null

    /**
     * The failure kind delivered with [deliverRouteError], one of [RouteCallback]'s `KIND_*` constants.
     * A case that is about the *cause* sets it, so it can assert the reason the surfaces word instead of
     * a sentence (spec: `routing-failure-reporting` — A failed route calculation reports a reason).
     */
    var deliverRouteErrorKind: Int = RouteCallback.KIND_UNKNOWN

    /** The nearest-road distance delivered with [deliverRouteError]; NaN means the router found none. */
    var deliverRouteErrorDistanceMeters: Double = Double.NaN

    /**
     * Throwable thrown synchronously by [calculateRouteWithProfile] instead of
     * delivering a route. Models a failure at the engine's native boundary: pass an
     * `Error` (e.g. `UnsatisfiedLinkError`) to prove the boundary confines more than
     * exceptions (spec: `navigation-engine` — Native failure is confined, not fatal).
     */
    var routeCalculationError: Throwable? = null

    /** Number of [calculateRouteWithProfile] invocations. */
    @Volatile
    var routeCalculationCount = 0

    /** Progress values delivered to the callback, in order, before its outcome. */
    var progressToReport: List<Int> = emptyList()

    /**
     * When true, [calculateRouteWithProfile] keeps the calculation open: it reports
     * [progressToReport] and records its callback in [pendingRouteCallbacks] instead of
     * delivering a route or an error, so a test can drive the in-flight state
     * (spec: `route-calculation-feedback` — In-flight route calculation is part of the
     * shared navigation state).
     */
    @Volatile
    var holdRouteDelivery = false

    /** Callbacks of held [calculateRouteWithProfile] invocations, in call order. */
    @Volatile
    var pendingRouteCallbacks: MutableList<RouteCallback> =
        java.util.Collections.synchronizedList(mutableListOf())

    /** Number of [cancelRoute] invocations. */
    @Volatile
    var cancelRouteCount = 0


    /**
     * DPIs carried by every native render request, in call order (both entry
     * points) — the projection DPI is part of the request, never client state
     * (spec: `render-projection-dpi`).
     */
    val renderDpis = java.util.concurrent.CopyOnWriteArrayList<Double>()

    /** DPI of the last render (either entry point; NaN until first render). */
    @Volatile
    var lastRenderDpi: Double = Double.NaN
}
