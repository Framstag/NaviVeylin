package com.naviveylin.core.palette

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow

/**
 * A colour as the route paint and the shipped stylesheets express it: one ARGB word, `0xAARRGGBB`.
 * The alpha channel is part of the colour — the daylight route fill is translucent over its opaque
 * casing, so a colour's rendered centre is the fill composited over that casing, never the fill alone.
 */
data class RouteColour(val argb: Int) {
    val alpha: Int get() = (argb ushr 24) and 0xff
    val red: Int get() = (argb ushr 16) and 0xff
    val green: Int get() = (argb ushr 8) and 0xff
    val blue: Int get() = argb and 0xff

    /** The colour as the stylesheet writes it: `#rrggbb`, or `#rrggbbaa` when translucent. */
    fun toHex(): String =
        if (alpha == 0xff) {
            "#%02x%02x%02x".format(red, green, blue)
        } else {
            "#%02x%02x%02x%02x".format(red, green, blue, alpha)
        }

    /** Source-over compositing: this colour drawn on top of an opaque [background]. */
    fun over(background: RouteColour): RouteColour {
        val a = alpha / 255.0
        val r = (red * a + background.red * (1 - a)).toInt()
        val g = (green * a + background.green * (1 - a)).toInt()
        val b = (blue * a + background.blue * (1 - a)).toInt()
        return RouteColour(opaque(r, g, b))
    }

    companion object {
        /** The sentinel a render request carries when no colour was chosen: keep the stylesheet's. */
        const val NONE: Int = 0

        fun opaque(red: Int, green: Int, blue: Int): Int =
            (0xff shl 24) or ((red and 0xff) shl 16) or ((green and 0xff) shl 8) or (blue and 0xff)

        /** Parses `#rrggbb` or `#rrggbbaa`; null for anything else, so a bad stored value falls back. */
        fun parseHex(value: String?): RouteColour? {
            val text = value?.trim()?.lowercase() ?: return null
            if (!text.startsWith("#")) return null
            val hex = text.substring(1)
            if (hex.length != 6 && hex.length != 8) return null
            if (hex.any { it !in "0123456789abcdef" }) return null
            val rgb = hex.substring(0, 6).toInt(16)
            val alpha = if (hex.length == 8) hex.substring(6, 8).toInt(16) else 0xff
            return RouteColour((alpha shl 24) or rgb)
        }

        /** The 0xAARRGGBB word the native bridge reads; [NONE] when [value] is not a colour. */
        fun argbOrNone(value: String?): Int = parseHex(value)?.argb ?: NONE
    }
}

/** The three readability predicates a route colour is held to. */
enum class RouteColourPredicate {
    /** Contrast between the route's composited centre and the way label drawn on top of it. */
    TEXT_CONTRAST,

    /** Contrast between the route's composited centre and its opaque casing. */
    EDGE_CONTRAST,

    /** Angular hue distance from the nearest road-class colour of the presentation. */
    HUE_DISTANCE,
}

/** The result of holding one colour to the guard. */
sealed class RouteColourVerdict {
    data object Allowed : RouteColourVerdict()

    /**
     * The colour is not readable where the route is drawn. [measured] is the ratio
     * ([RouteColourPredicate.TEXT_CONTRAST]/[RouteColourPredicate.EDGE_CONTRAST]) or the hue distance in
     * degrees ([RouteColourPredicate.HUE_DISTANCE]); [required] is the threshold it missed.
     */
    data class Refused(
        val predicate: RouteColourPredicate,
        val measured: Double,
        val required: Double
    ) : RouteColourVerdict()
}

/** The three measurements the guard takes of one route colour in one presentation. */
data class RouteColourMeasurement(
    val textContrast: Double,
    val edgeContrast: Double,
    val minHueDistance: Double
)

/**
 * The route colour guard (spec `route-appearance`; issue #1353): a colour a user may choose for the
 * active route's fill is refused unless it clears the same three predicates the shipped defaults are
 * held to, evaluated in the presentation it will be drawn in.
 *
 * The reference colours are the shipped standard style sheet's: the casing is the stylesheet's
 * constant for the presentation (`#6a1b9a` daylight, `#ffffff` dark), the way label is its
 * `wayLabelColor` (`#000000` / `#cccccc`) and the road-class colours are its `motorway`..`tertiary`
 * and road fills. The arithmetic is the one `DaylightPaletteContrastTest` pins: WCAG contrast over
 * sRGB linearised channels, and hue as the shortest angular distance in degrees.
 */
object RouteColourGuard {
    /** Text: the way label drawn over the route centre must stay readable. */
    const val TEXT_MIN: Double = 4.5

    /** The route's rim must still read as a border, not be swallowed by the fill. */
    const val EDGE_MIN: Double = 1.25

    /** The route's hue must not be a road class hue. */
    const val HUE_MIN: Double = 25.0

    /** The shipped daylight fill (`stylesheets/include/route.oss`, `@routeColor` under `IF daylight`). */
    const val DEFAULT_DAYLIGHT_ARGB: Int = 0xd9ba68c8.toInt()

    /** The shipped dark fill (`@routeColor` under `ELSE`), corrected to clear [TEXT_MIN]. */
    const val DEFAULT_DARK_ARGB: Int = 0xff7b1fa2.toInt()

    private val DAYLIGHT_CASING = RouteColour(0x6a1b9a)
    private val DARK_CASING = RouteColour(0xffffff)

    private val DAYLIGHT_LABEL = RouteColour(0x000000)
    private val DARK_LABEL = RouteColour(0xcccccc)

    private val DAYLIGHT_ROAD_COLOURS = listOf(
        RouteColour(0x7d7af5), // motorway
        RouteColour(0xa3a1f5), // trunk
        RouteColour(0xf58b8b), // primary
        RouteColour(0xfdd08a), // secondary
        RouteColour(0xfef271), // tertiary
        RouteColour(0xffffff)  // road
    )

    private val DARK_ROAD_COLOURS = listOf(
        RouteColour(0x2f2ca5), // motorway  = darken(#4440ec, 0.3)
        RouteColour(0x5251a5), // trunk     = darken(#7674ec, 0.3)
        RouteColour(0xa52c2f), // primary   = darken(#ec4044, 0.3)
        RouteColour(0xb1782f), // secondary = darken(#fdac44, 0.3)
        RouteColour(0xb1a94f), // tertiary  = darken(#fef271, 0.3)
        RouteColour(0xb2b2b2)  // road      = darken(#ffffff, 0.5)
    )

    /** The colour the active route is drawn in for a stored value: [RouteColour.NONE] means stylesheet default. */
    fun argbFor(stored: String?): Int = RouteColour.argbOrNone(stored)

    /** The composited centre the fill produces over its presentation's opaque casing. */
    fun compositedCentre(fill: RouteColour, dark: Boolean): RouteColour =
        fill.over(if (dark) DARK_CASING else DAYLIGHT_CASING)

    /** Holds [colour] to the three predicates in the presentation it will be drawn in. */
    fun check(colour: RouteColour, dark: Boolean): RouteColourVerdict {
        val measurement = measure(colour, dark)

        if (measurement.textContrast < TEXT_MIN) {
            return RouteColourVerdict.Refused(
                RouteColourPredicate.TEXT_CONTRAST,
                measurement.textContrast,
                TEXT_MIN
            )
        }

        if (measurement.edgeContrast < EDGE_MIN) {
            return RouteColourVerdict.Refused(
                RouteColourPredicate.EDGE_CONTRAST,
                measurement.edgeContrast,
                EDGE_MIN
            )
        }

        if (measurement.minHueDistance < HUE_MIN) {
            return RouteColourVerdict.Refused(
                RouteColourPredicate.HUE_DISTANCE,
                measurement.minHueDistance,
                HUE_MIN
            )
        }

        return RouteColourVerdict.Allowed
    }

    /** The three measurements of [colour] in the presentation it will be drawn in. */
    fun measure(colour: RouteColour, dark: Boolean): RouteColourMeasurement {
        val casing = if (dark) DARK_CASING else DAYLIGHT_CASING
        val label = if (dark) DARK_LABEL else DAYLIGHT_LABEL
        val roads = if (dark) DARK_ROAD_COLOURS else DAYLIGHT_ROAD_COLOURS
        val centre = compositedCentre(colour, dark)

        var nearest = Double.MAX_VALUE
        for (road in roads) {
            nearest = min(nearest, hueDistance(centre, road))
        }

        return RouteColourMeasurement(
            textContrast = contrast(centre, label),
            edgeContrast = contrast(centre, casing),
            minHueDistance = nearest
        )
    }

    /** WCAG contrast ratio, 1.0 (identical) to 21.0 (black on white), over sRGB channels. */
    fun contrast(a: RouteColour, b: RouteColour): Double {
        val la = luminance(a)
        val lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /** Relative luminance as WCAG defines it (alpha ignored: the caller composites first). */
    fun luminance(colour: RouteColour): Double =
        0.2126 * channelLuminance(colour.red) +
            0.7152 * channelLuminance(colour.green) +
            0.0722 * channelLuminance(colour.blue)

    /** Shortest angular distance between two hues, in degrees (0..180). */
    fun hueDistance(a: RouteColour, b: RouteColour): Double {
        val raw = abs(hueOf(a) - hueOf(b)) % 360
        return min(raw, 360 - raw)
    }

    /** The hue of a colour in degrees (0..360); a grey has hue 0. */
    fun hueOf(colour: RouteColour): Double {
        val r = colour.red / 255.0
        val g = colour.green / 255.0
        val b = colour.blue / 255.0
        val max = maxOf(r, g, b)
        val min = minOf(r, g, b)
        val delta = max - min
        if (delta == 0.0) return 0.0
        val hue = when (max) {
            r -> 60 * (((g - b) / delta) % 6)
            g -> 60 * (((b - r) / delta) + 2)
            else -> 60 * (((r - g) / delta) + 4)
        }
        return if (hue < 0) hue + 360 else hue
    }

    private fun channelLuminance(channel: Int): Double {
        val s = channel / 255.0
        return if (s <= 0.04045) s / 12.92 else ((s + 0.055) / 1.055).pow(2.4)
    }
}
