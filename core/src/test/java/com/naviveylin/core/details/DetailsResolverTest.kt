package com.naviveylin.core.details

import com.framstag.libosmscout.client.DescriptionEntry
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.ObjectDescription
import com.naviveylin.core.guidance.formatCoordinatePair
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.Locale

/**
 * Pure resolver tests (spec: auto-destination-details — address/area/title
 * scenarios; spec: enhanced-details-sheet — lead behavior). The `phoneFixture*`
 * tests mirror the expected outputs of the phone details dialog compose tests
 * (`LocationDetailsDialogComposeTest`) one-to-one: the resolver must reproduce
 * the phone derivation exactly. Two cases cover the input model itself
 * (`kotlin:S6218` — spec: auto-destination-details, "The details input compares
 * its resolved address by content").
 */
@RunWith(RobolectricTestRunner::class)
class DetailsResolverTest {

    private fun entry(section: String, label: String, value: String, subsection: String = ""): DescriptionEntry =
        DescriptionEntry().apply {
            sectionKey = section
            subsectionKey = subsection
            labelKey = label
            this.value = value
        }

    private fun description(vararg entries: DescriptionEntry): ObjectDescription =
        ObjectDescription(entries.toList(), 51.5, 7.4)

    private fun input(
        label: String? = null,
        name: String? = null,
        admin: String? = null,
        postal: String? = null,
        description: ObjectDescription? = null,
        resolved: Array<String>? = null
    ) = DetailsInput(
        label = label,
        name = name,
        adminRegionHierarchy = admin,
        postalArea = postal,
        description = description,
        resolvedAddress = resolved
    )

    // ------------------------------------------------------------------
    // Address resolution (spec scenarios)
    // ------------------------------------------------------------------

    @Test
    fun addressCombinesStreetHouseNumberPostalAndCity() {
        // "Hauptstraße 12, 44339 Dortmund"
        val input = input(
            description = description(
                entry("Location", "Address", "12"),
                entry("Location", "Location", "Hauptstraße")
            ),
            resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339")
        )
        assertEquals("Hauptstraße 12, 44339 Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun addressWithStreetAndHouseNumberOnly() {
        // No postal/city anywhere → street + house number only.
        val input = input(
            description = description(
                entry("Location", "Address", "12"),
                entry("Location", "Location", "Hauptstraße")
            )
        )
        assertEquals("Hauptstraße 12", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun addressStreetFromReverseLookup() {
        // Description lacks a street; the location index knows it.
        val input = input(
            description = description(entry("Location", "Address", "12")),
            resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339")
        )
        assertEquals("Hauptstraße 12, 44339 Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun addressFallsBackToDigitLabelAsStreet() {
        // Address search result: label carries the street.
        val input = input(
            label = "Hauptstraße 12",
            admin = "Eving/Dortmund/Dortmund",
            description = description(entry("Location", "Address", "12"))
        )
        assertEquals("Hauptstraße 12, Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun addressWithHouseNumberAndCityOnly() {
        val input = input(
            admin = "Eving/Dortmund/Dortmund",
            description = description(entry("Location", "Address", "12"))
        )
        assertEquals("12, Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun addressNullWithoutHouseNumber() {
        assertNull(
            DetailsResolver.resolveAddress(
                input(description = description(entry("General", "Type", "hotel")))
            )
        )
    }

    @Test
    fun addressIgnoresCoordinateLabel() {
        // Coordinate labels are never streets.
        assertNull(
            DetailsResolver.resolveAddress(input(label = "51.50000, 7.40000"))
        )
    }

    @Test
    fun addressIgnoresLabelEqualToName() {
        // "Hotel Central" with no digit and equal to name → not a street.
        assertNull(
            DetailsResolver.resolveAddress(
                input(
                    label = "Hotel Central",
                    name = "Hotel Central",
                    description = description(entry("General", "Name", "Hotel Central"))
                )
            )
        )
    }

    // ------------------------------------------------------------------
    // Area resolution (spec scenarios)
    // ------------------------------------------------------------------

    @Test
    fun areaUsesAdminRegionHierarchy() {
        assertEquals(
            "Eving/Dortmund/Dortmund",
            DetailsResolver.resolveArea(input(admin = "Eving/Dortmund/Dortmund"))
        )
    }

    @Test
    fun areaFallsBackToReverseRegion() {
        assertEquals(
            "Dortmund",
            DetailsResolver.resolveArea(input(resolved = arrayOf("", "", "Dortmund", "44139")))
        )
    }

    @Test
    fun areaFallsBackToDescriptionIsIn() {
        val input = input(
            description = description(
                entry("Location", "IsIn", "Dortmund, Dortmund, Nordrhein-Westfalen", subsection = "AdminLevel")
            )
        )
        assertEquals("Dortmund, Dortmund, Nordrhein-Westfalen", DetailsResolver.resolveArea(input))
    }

    @Test
    fun areaFallsBackToPostalArea() {
        assertEquals("44139", DetailsResolver.resolveArea(input(resolved = arrayOf("", "", "", "44139"))))
        assertEquals("44339", DetailsResolver.resolveArea(input(postal = "44339")))
    }

    @Test
    fun areaNullWithoutAnyData() {
        assertNull(DetailsResolver.resolveArea(input()))
    }

    // ------------------------------------------------------------------
    // Title resolution (spec scenarios)
    // ------------------------------------------------------------------

    @Test
    fun titleShowsObjectNameFromDescription() {
        val input = input(
            description = description(
                entry("General", "Name", "Mario's"),
                entry("General", "Type", "restaurant")
            )
        )
        assertEquals("Mario's", title(input))
    }

    @Test
    fun titleFallsBackToEntryName() {
        assertEquals("Mario's", title(input(name = "Mario's")))
    }

    @Test
    fun titleFallsBackToFullAddress() {
        val input = input(
            description = description(
                entry("Location", "Address", "22"),
                entry("Location", "Location", "Kleppingstr.")
            ),
            resolved = arrayOf("", "", "Dortmund", "44139")
        )
        assertEquals("Kleppingstr. 22, 44139 Dortmund", title(input))
    }

    @Test
    fun titleFallsBackToLabel() {
        assertEquals("Mario's", title(input(label = "Mario's")))
    }

    @Test
    fun titleFallsBackToNameHint() {
        assertEquals(
            "Mario's",
            title(input(), nameHint = "Mario's")
        )
    }

    @Test
    fun titleFallsBackToGeneric() {
        // The resolver owns no display word (spec: i18n-l10n — shared module
        // owns no wording): the caller's generic title is what comes back, not
        // a built-in English literal.
        assertEquals(genericTitle, title(input()))
        assertEquals("Standort", DetailsResolver.resolveTitle(input(), "Standort"))
    }

    @Test
    fun destinationNamePrefersNameOverAddress() {
        // POI name beats the address as destination identity.
        val input = input(
            name = "Mario's",
            description = description(
                entry("Location", "Address", "22"),
                entry("Location", "Location", "Kleppingstr.")
            ),
            resolved = arrayOf("", "", "Dortmund", "44139")
        )
        assertEquals("Mario's", DetailsResolver.resolveDestinationName(input))
    }

    @Test
    fun titleExcludesCoordinateLabel() {
        // Long-press labels are coordinates — not titles.
        assertEquals(genericTitle, title(input(label = "51.50000, 7.40000")))
        assertEquals(genericTitle, title(input(label = "51.50000, 7.40000"), nameHint = null))
    }

    @Test
    fun titleUsesNonCoordinateLabel() {
        assertEquals("Mario's", title(input(label = "Mario's")))
    }

    @Test
    fun titleExcludesTheCoordinateLabelTheAppActuallyProduces() {
        // Design D6 drift guard: whatever `formatCoordinatePair` emits must stay
        // recognisable as "a coordinate label, not a title" — including on a
        // German device, where the label used to be formatted with the device
        // locale and stopped matching the detector (spec: enhanced-details-sheet
        // — Coordinate label falls back to generic).
        val previous = Locale.getDefault()
        try {
            Locale.setDefault(Locale.GERMANY)
            val label = formatCoordinatePair(51.5, 7.4)
            assertEquals("51.50000, 7.40000", label)

            assertEquals(genericTitle, title(input(label = label)))
            assertNull(DetailsResolver.resolveAddress(input(label = label)))
        } finally {
            Locale.setDefault(previous)
        }
    }

    // ------------------------------------------------------------------
    // DetailsData bundle + shared display entries (task 1.1/1.3)
    // ------------------------------------------------------------------

    @Test
    fun resolveProducesCompleteBundle() {
        val input = input(
            label = "Hauptstraße 12",
            admin = "Eving/Dortmund/Dortmund",
            description = description(
                entry("Location", "Address", "12"),
                entry("Location", "Location", "Hauptstraße"),
                entry("General", "Type", "restaurant"),
                entry("General", "OpeningHours", "Mo-Fr 09:00-18:00")
            )
        )
        val data = DetailsResolver.resolve(input, genericTitle)
        assertEquals("Hauptstraße 12, Dortmund", data.title)
        assertEquals("Hauptstraße 12, Dortmund", data.address)
        assertEquals("Eving/Dortmund/Dortmund", data.area)
        assertEquals("Hauptstraße 12, Dortmund", data.destinationName)
        // Street/address entries deduped, blanks dropped, rest kept in order.
        assertEquals(
            listOf("Type", "OpeningHours"),
            data.displayEntries.map { it.labelKey }
        )
    }

    @Test
    fun displayEntriesDropBlanksAndStreetAddressDuplicates() {
        val input = input(
            description = description(
                entry("Location", "Address", "12"),
                entry("Location", "Location", "Hauptstraße"),
                entry("General", "Name", "   "),
                entry("General", "Type", "restaurant"),
                entry("Contact", "Phone", "")
            )
        )
        assertEquals(
            listOf("Type"),
            DetailsResolver.filterDisplayEntries(input).map { it.labelKey }
        )
    }

    @Test
    fun typeRowShowsTheTypeDescription() {
        // The description service publishes the type's technical name as the Type entry's value;
        // the row shows the description the bridge resolved for the object instead
        // (spec: enhanced-details-sheet — the Type row shows the type's description).
        val input = input(
            description = typedDescription(
                "Hotel",
                entry("General", "Type", "tourism_hotel"),
                entry("General", "Name", "Mario's")
            )
        )
        assertEquals(
            listOf("Hotel", "Mario's"),
            DetailsResolver.filterDisplayEntries(input).map { it.value }
        )
    }

    @Test
    fun typeRowKeepsTheIdentifierWhenTheTypeCarriesNoDescription() {
        // A type the database carries no description for (null from a native library of an older
        // vintage, empty from a type configuration without one) keeps the entry's own value.
        val missing = input(
            description = typedDescription(null, entry("General", "Type", "tourism_hotel"))
        )
        val blank = input(
            description = typedDescription("", entry("General", "Type", "tourism_hotel"))
        )
        assertEquals(
            listOf("tourism_hotel"),
            DetailsResolver.filterDisplayEntries(missing).map { it.value }
        )
        assertEquals(
            listOf("tourism_hotel"),
            DetailsResolver.filterDisplayEntries(blank).map { it.value }
        )
    }

    @Test
    fun displayEntriesKeepIsIn() {
        // IsIn is not a street/address duplicate — it stays (phone parity).
        val input = input(
            description = description(
                entry("Location", "IsIn", "Dortmund, Dortmund, Nordrhein-Westfalen", subsection = "AdminLevel")
            )
        )
        assertEquals(
            listOf("IsIn"),
            DetailsResolver.filterDisplayEntries(input).map { it.labelKey }
        )
    }

    // ------------------------------------------------------------------
    // Phone fixture parity (task 1.3): expected values copied from
    // LocationDetailsDialogComposeTest, fed through the same inputs.
    // ------------------------------------------------------------------

    private fun phoneEntry(
        label: String = "Hotel Central",
        admin: String? = "Eving/Dortmund/Dortmund"
    ) = LocationEntry().apply {
        this.label = label
        this.lat = 51.5
        this.lon = 7.4
        this.adminRegionHierarchy = admin
    }

    @Test
    fun phoneFixture_areaFallsBackToDescriptionIsIn() {
        val entry = phoneEntry(admin = null)
        val desc = description(
            entry("Location", "Address", "12"),
            entry("Location", "Location", "Hauptstraße"),
            entry("Location", "IsIn", "Dortmund, Dortmund, Nordrhein-Westfalen", subsection = "AdminLevel")
        )
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertEquals("Dortmund, Dortmund, Nordrhein-Westfalen", DetailsResolver.resolveArea(input))
    }

    @Test
    fun phoneFixture_fullAddressWithStreetAndHouseNumber() {
        val entry = phoneEntry()
        val desc = objectDescription(
            entry("Location", "Address", "12"),
            entry("Location", "Location", "Hauptstraße"),
            entry("General", "Type", "hotel")
        )
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        // Phone compose test expects "Hauptstraße 12, Dortmund" (title + row).
        assertEquals("Hauptstraße 12, Dortmund", DetailsResolver.resolveAddress(input))
        assertEquals("Hauptstraße 12, Dortmund", title(input))
        assertEquals("Eving/Dortmund/Dortmund", DetailsResolver.resolveArea(input))
    }

    @Test
    fun phoneFixture_addressIncludesCityWhenOnlyHouseNumber() {
        val entry = phoneEntry()
        val desc = objectDescription(entry("Location", "Address", "12"))
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertEquals("12, Dortmund", DetailsResolver.resolveAddress(input))
        assertEquals("12, Dortmund", title(input))
    }

    @Test
    fun phoneFixture_streetFromReverseLookup() {
        val entry = phoneEntry()
        val desc = objectDescription(entry("Location", "Address", "12"))
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc,
            resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339")
        )
        assertEquals("Hauptstraße 12, 44339 Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun phoneFixture_streetFromSearchLabel() {
        val entry = phoneEntry(label = "Hauptstraße 12")
        val desc = objectDescription(entry("Location", "Address", "12"))
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertEquals("Hauptstraße 12, Dortmund", DetailsResolver.resolveAddress(input))
    }

    @Test
    fun phoneFixture_noAddressWithoutHouseNumber() {
        val entry = phoneEntry()
        val desc = objectDescription(entry("General", "Type", "hotel"))
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertNull(DetailsResolver.resolveAddress(input))
    }

    @Test
    fun phoneFixture_titleShowsObjectName() {
        val entry = phoneEntry(label = "51.50000, 7.40000")
        val desc = objectDescription(
            entry("General", "Name", "Mario's"),
            entry("General", "Type", "restaurant")
        )
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertEquals("Mario's", title(input))
    }

    @Test
    fun phoneFixture_titleFallsBackToAddress() {
        val entry = phoneEntry(label = "51.50000, 7.40000", admin = null)
        val desc = objectDescription(
            entry("Location", "Address", "12"),
            entry("Location", "Location", "Hauptstraße")
        )
        val input = input(
            label = entry.label,
            name = entry.name,
            admin = entry.adminRegionHierarchy,
            postal = entry.postalArea,
            description = desc
        )
        assertEquals("Hauptstraße 12", title(input))
    }

    // ------------------------------------------------------------------
    // The input model compares its resolved address by content
    // ------------------------------------------------------------------

    @Test
    fun testTheSameResolvedAddressIsOneValue() {
        val first = input(label = "Hotel Central", resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339"))
        val second = input(label = "Hotel Central", resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339"))

        assertEquals("two inputs holding the same address are equal", first, second)
        assertEquals("and hash alike", first.hashCode(), second.hashCode())
    }

    @Test
    fun testADifferentResolvedAddressIsAnotherValue() {
        val first = input(label = "Hotel Central", resolved = arrayOf("Hauptstraße", "12", "Dortmund", "44339"))
        val second = input(label = "Hotel Central", resolved = arrayOf("Hauptstraße", "14", "Dortmund", "44339"))

        assertNotEquals("the house number is part of the compared address", first, second)
    }

    private val genericTitle = "Standort (test)"

    /** Title with the test's generic title, the way a surface calls the resolver. */
    private fun title(input: DetailsInput, nameHint: String? = null): String =
        DetailsResolver.resolveTitle(input, genericTitle, nameHint)

    private fun objectDescription(vararg entries: DescriptionEntry): ObjectDescription =
        ObjectDescription(entries.toList(), 51.5, 7.4)

    /** The same entries on an object whose type description the bridge resolved. */
    private fun typedDescription(
        typeDescription: String?,
        vararg entries: DescriptionEntry
    ): ObjectDescription =
        ObjectDescription(entries.toList(), 51.5, 7.4, "node", "tourism_hotel", typeDescription, 0L)
}
