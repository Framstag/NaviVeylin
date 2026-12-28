package com.framstag.libosmscout.client

/**
 * Test double for [OSMScoutClient] that returns dummy pixel data.
 * Lives in the client package to access the package-private constructor.
 * Used by the [com.naviveylin.auto.AutoMapRendererTestSupport] cases to avoid loading the native
 * library.
 */
class FakeAutoRenderClient : OSMScoutClient() {

    /** Style names passed to [loadStyleSheet] in call order. */
    val styleSheetLoads = mutableListOf<String>()

    /** Return value of the next [loadStyleSheet] call (true = success). */
    var styleSheetLoadResult: Boolean = true

    /**
     * Invoked at the start of [render] and [renderWithRouteAndPois] — lets a test
     * mutate renderer state while a native render is in flight (the renderer runs
     * the native render outside its surface lock).
     */
    var onRender: (() -> Unit)? = null

    /** `[lat, lon, angle, magnification]` of every native render call, in order. */
    val renderCalls = mutableListOf<List<Double>>()

    /**
     * DPI carried by every native render call, in order (spec: `render-projection-dpi` —
     * the projection DPI travels with the request).
     */
    val renderDpis = mutableListOf<Double>()

    override fun loadStyleSheet(name: String): Boolean {
        styleSheetLoads.add(name)
        return styleSheetLoadResult
    }

    /** Symbol/icon preferences passed to [setPreferSymbolIcons] in call order. */
    val preferSymbolIconsCalls = mutableListOf<Boolean>()

    override fun setPreferSymbolIcons(preferSymbolIcons: Boolean) {
        preferSymbolIconsCalls.add(preferSymbolIcons)
    }
    override fun render(
        width: Int, height: Int,
        lat: Double, lon: Double,
        angle: Double, magnification: Double,
        dpi: Double
    ): IntArray? {
        renderCalls.add(listOf(lat, lon, angle, magnification))
        renderDpis.add(dpi)
        onRender?.invoke()
        return IntArray(width * height) { 0xFFCCCCCC.toInt() }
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
        renderCalls.add(listOf(lat, lon, angle, magnification))
        lastRouteColour = routeColor
        renderDpis.add(dpi)
        onRender?.invoke()
        return IntArray(width * height) { 0xFFCCCCCC.toInt() }
    }

    /** The route colour of the last render call (0 = stylesheet default). */
    @Volatile
    var lastRouteColour: Int = 0

    /** The buffer-taking render path: the same request and pixels, written into the caller's storage. */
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
        renderCalls.add(listOf(lat, lon, angle, magnification))
        lastRouteColour = routeColor
        renderDpis.add(dpi)
        onRender?.invoke()
        val target = pixels.asIntBuffer()
        target.clear()
        target.put(IntArray(width * height) { 0xFFCCCCCC.toInt() })
        return true
    }

    /** Type artwork for the result rows: none, so this stub never needs the native symbol. */
    override fun renderTypeIcon(objectType: String, sizePx: Int): IntArray? = null
}
