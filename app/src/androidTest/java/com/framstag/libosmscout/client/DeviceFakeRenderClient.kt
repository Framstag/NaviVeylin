package com.framstag.libosmscout.client

import java.nio.ByteBuffer

/** Device-check fake: returns solid pixels so no native render call is needed for the renderer's frame path. */
class DeviceFakeRenderClient : OSMScoutClient() {
    val renderCalls = mutableListOf<List<Double>>()

    override fun loadStyleSheet(name: String): Boolean = true

    override fun setPreferSymbolIcons(preferSymbolIcons: Boolean) {}

    override fun render(
        width: Int, height: Int,
        lat: Double, lon: Double,
        angle: Double, magnification: Double,
        dpi: Double
    ): IntArray? {
        renderCalls.add(listOf(lat, lon, angle, magnification))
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
        return IntArray(width * height) { 0xFFCCCCCC.toInt() }
    }

    override fun renderInto(
        width: Int, height: Int,
        lat: Double, lon: Double, angle: Double, magnification: Double,
        dpi: Double,
        routeLats: DoubleArray?, routeLons: DoubleArray?,
        favoriteLats: DoubleArray?, favoriteLons: DoubleArray?,
        searchSelLat: Double, searchSelLon: Double,
        trackLats: DoubleArray?, trackLons: DoubleArray?,
        routeColor: Int,
        pixels: ByteBuffer
    ): Boolean {
        if (pixels.capacity() < width * height * 4) return false
        renderCalls.add(listOf(lat, lon, angle, magnification))
        for (i in 0 until width * height) {
            val at = i * 4
            pixels.put(at, 0xCC.toByte())
            pixels.put(at + 1, 0xCC.toByte())
            pixels.put(at + 2, 0xCC.toByte())
            pixels.put(at + 3, 0xFF.toByte())
        }
        return true
    }
}
