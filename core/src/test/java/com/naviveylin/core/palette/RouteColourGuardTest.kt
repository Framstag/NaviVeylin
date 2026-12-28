package com.naviveylin.core.palette

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The route colour guard (spec `route-appearance`; issue #1353). Plain JUnit — the package is a
 * concept, no Android or native dependency.
 */
class RouteColourGuardTest {

    @Test
    fun `the shipped daylight default is allowed in daylight and refused in the dark`() {
        val day = RouteColour(RouteColourGuard.DEFAULT_DAYLIGHT_ARGB)
        assertEquals(RouteColourVerdict.Allowed, RouteColourGuard.check(day, dark = false))

        val refused = RouteColourGuard.check(day, dark = true)
        assertTrue("the translucent violet over the white night casing is too light for the night label: $refused",
            refused is RouteColourVerdict.Refused)
        val refusal = refused as RouteColourVerdict.Refused
        assertEquals(RouteColourPredicate.TEXT_CONTRAST, refusal.predicate)
        assertEquals(RouteColourGuard.TEXT_MIN, refusal.required, 0.0)
        assertTrue("the measured ratio is the one the refusal reports", refusal.measured < refusal.required)
    }

    @Test
    fun `the corrected dark default is allowed in the dark and refused in daylight`() {
        val night = RouteColour(RouteColourGuard.DEFAULT_DARK_ARGB)
        assertEquals(RouteColourVerdict.Allowed, RouteColourGuard.check(night, dark = true))

        val refused = RouteColourGuard.check(night, dark = false)
        assertTrue("a dark fill over the dark daylight casing fails the label predicate: $refused",
            refused is RouteColourVerdict.Refused)
    }

    @Test
    fun `the dark default clears the night way label and the white casing`() {
        val night = RouteColour(RouteColourGuard.DEFAULT_DARK_ARGB)
        val measurement = RouteColourGuard.measure(night, dark = true)
        assertTrue("text contrast ${measurement.textContrast} must reach 4.5:1",
            measurement.textContrast >= RouteColourGuard.TEXT_MIN)
        assertTrue("edge contrast ${measurement.edgeContrast} must reach 1.25:1",
            measurement.edgeContrast >= RouteColourGuard.EDGE_MIN)
        assertTrue("hue distance ${measurement.minHueDistance} must reach 25 deg",
            measurement.minHueDistance >= RouteColourGuard.HUE_MIN)
    }

    @Test
    fun `the presets offered for each presentation pass the guard in that presentation`() {
        val dayPresets = listOf("#ba68c8d9", "#1e88e5", "#00897b", "#43a047")
        for (hex in dayPresets) {
            val colour = RouteColour.parseHex(hex)!!
            assertEquals("$hex in daylight", RouteColourVerdict.Allowed, RouteColourGuard.check(colour, dark = false))
        }
        val nightPresets = listOf("#7b1fa2", "#4a148c", "#880e4f", "#004d40", "#1b5e20", "#37474f")
        for (hex in nightPresets) {
            val colour = RouteColour.parseHex(hex)!!
            assertEquals("$hex in the dark", RouteColourVerdict.Allowed, RouteColourGuard.check(colour, dark = true))
        }
    }

    @Test
    fun `a colour that is a road hue is refused with its measured hue distance`() {
        val orange = RouteColour.parseHex("#fb8c00")!!
        val refusal = RouteColourGuard.check(orange, dark = false) as RouteColourVerdict.Refused
        assertEquals(RouteColourPredicate.HUE_DISTANCE, refusal.predicate)
        assertEquals(RouteColourGuard.HUE_MIN, refusal.required, 0.0)
        assertEquals(3.1, refusal.measured, 0.1)
    }

    @Test
    fun `hex parsing round-trips opaque and translucent colours and rejects malformed values`() {
        assertEquals(0xd9ba68c8.toInt(), RouteColour.parseHex("#ba68c8d9")!!.argb)
        assertEquals(0x80112233.toInt(), RouteColour.parseHex("#11223380")!!.argb)
        assertEquals("#ba68c8d9", RouteColour(0xd9ba68c8.toInt()).toHex())
        assertEquals("#112233", RouteColour(0xff112233.toInt()).toHex())
        assertEquals(null, RouteColour.parseHex(null))
        assertEquals(null, RouteColour.parseHex(""))
        assertEquals(null, RouteColour.parseHex("112233"))
        assertEquals(null, RouteColour.parseHex("#12345"))
        assertEquals(null, RouteColour.parseHex("#zzzzzz"))
        assertEquals(RouteColour.NONE, RouteColour.argbOrNone(null))
        assertEquals(0xff1e88e5.toInt(), RouteColour.argbOrNone("#1e88e5"))
    }
}
