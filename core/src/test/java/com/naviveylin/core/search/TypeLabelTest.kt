package com.naviveylin.core.search

import com.framstag.libosmscout.client.DescriptionEntry
import com.framstag.libosmscout.client.ObjectDescription
import com.framstag.libosmscout.client.PoiEntry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * The one decision the five type-showing surfaces share (spec: `i18n-l10n` — An object type is shown by
 * its description, in the device language; change `fix-a-row-states-its-types-localized-name`).
 *
 * The description is what the stylesheet carries for the reader's language; the technical type name is the
 * fallback the bridge's own javadoc names, for a database that carries no description in that language and
 * none in English.
 */
class TypeLabelTest {

    @Test
    fun theDescriptionWinsOverTheTypeName() {
        assertEquals("Restaurant", typeLabel("Restaurant", "amenity_restaurant"))
        // A German description is the one the client resolved, so it wins the same way.
        assertEquals("Hotel", typeLabel("Hotel", "tourism_hotel"))
    }

    @Test
    fun anEmptyDescriptionFallsBackToTheTypeName() {
        assertEquals("amenity_restaurant", typeLabel("", "amenity_restaurant"))
        assertEquals("amenity_restaurant", typeLabel(null, "amenity_restaurant"))
        assertEquals("amenity_restaurant", typeLabel("   ", "amenity_restaurant"))
    }

    @Test
    fun neitherPresentIsNull() {
        assertNull(typeLabel(null, null))
        assertNull(typeLabel("  ", ""))
    }

    @Test
    fun thePoiReaderCarriesTheDescriptionAndTheFallback() {
        assertEquals("Hotel", poiTypeLabel(poi(description = "Hotel", type = "tourism_hotel")))
        assertEquals("tourism_hotel", poiTypeLabel(poi(description = "", type = "tourism_hotel")))
    }

    @Test
    fun theCandidateReaderCarriesTheDescriptionAndTheFallback() {
        assertEquals("Hotel", candidateTypeLabel(candidate(description = "Hotel", type = "tourism_hotel")))
        assertEquals("tourism_hotel", candidateTypeLabel(candidate(description = null, type = "tourism_hotel")))
    }

    private fun poi(description: String, type: String): PoiEntry = PoiEntry().apply {
        objectType = type
        objectTypeDescription = description
    }

    private fun candidate(description: String?, type: String): ObjectDescription =
        ObjectDescription(emptyList<DescriptionEntry>(), Double.NaN, Double.NaN, "area", type, description, 0L)
}
