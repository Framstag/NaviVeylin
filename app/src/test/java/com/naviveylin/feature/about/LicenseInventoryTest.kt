package com.naviveylin.feature.about

import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.test.MainDispatcherRule

/**
 * Tests for the license screen's data path (spec: about-dialog — list reflects
 * the running build, License without distributable text links to its source,
 * works offline).
 *
 * The generated inventory is the input, so the fixtures here mirror the shape
 * `generateLicenseAssets<Variant>` writes: an identifier per component, a text
 * file for distributed license texts, and a link for licenses whose terms stay
 * with their owner.
 */
class LicenseInventoryTest {

    private val fixture = """
        {
          "appVersion": "2026-09-13-1",
          "components": [
            {
              "name": "expat",
              "version": "2.8.2",
              "identifier": "MIT",
              "licenseName": null,
              "licenseUrl": null,
              "scope": "shipped",
              "noticeRequired": true,
              "textFile": "MIT.txt",
              "note": null,
              "unexpectedFutureField": "ignored"
            },
            {
              "name": "play-services-location",
              "group": "com.google.android.gms",
              "version": "21.1.0",
              "identifier": "LicenseRef-AndroidSDK",
              "licenseName": "Android Software Development Kit License",
              "licenseUrl": "https://developer.android.com/studio/terms.html",
              "scope": "shipped",
              "noticeRequired": false,
              "textFile": null,
              "note": null
            },
            {
              "name": "protobuf",
              "version": "6.33.4",
              "identifier": "BSD-3-Clause",
              "scope": "buildTimeOnly",
              "noticeRequired": false,
              "textFile": null,
              "note": null
            }
          ],
          "texts": [ { "identifier": "MIT", "source": "licenses/texts/MIT.txt" } ],
          "links": [
            {
              "identifier": "LicenseRef-AndroidSDK",
              "name": "Android Software Development Kit License",
              "url": "https://developer.android.com/studio/terms.html"
            }
          ]
        }
    """.trimIndent()

    @Test
    fun `parses the generated inventory`() {
        val inventory = parseLicenseInventory(fixture)
        assertEquals("2026-09-13-1", inventory.appVersion)
        assertEquals(3, inventory.components.size)
        assertEquals("licenses/texts/MIT.txt", inventory.texts.single().sourceDescription)
        assertEquals(
            "https://developer.android.com/studio/terms.html",
            inventory.links.single().url
        )
    }

    @Test
    fun `unknown fields do not break the reader`() {
        // The fixture above carries "unexpectedFutureField": a newer generator
        // must not make an older reader fail.
        assertEquals(3, parseLicenseInventory(fixture).components.size)
    }

    @Test
    fun `component with a distributed text carries its file`() {
        val expat = parseLicenseInventory(fixture).components.first { it.name == "expat" }
        assertEquals("MIT.txt", expat.textFile)
        assertEquals("MIT", expat.identifier)
        assertTrue(expat.isDistributed)
        assertEquals("expat", expat.qualifiedName)
    }

    @Test
    fun `license without distributable text carries a link instead`() {
        val play = parseLicenseInventory(fixture).components
            .first { it.name == "play-services-location" }
        assertNull(play.textFile)
        assertEquals("LicenseRef-AndroidSDK", play.identifier)
        assertEquals("Android Software Development Kit License", play.licenseName)
        assertEquals("https://developer.android.com/studio/terms.html", play.licenseUrl)
        assertEquals("com.google.android.gms:play-services-location", play.qualifiedName)
    }

    @Test
    fun `build time only components are recognisable`() {
        val protobuf = parseLicenseInventory(fixture).components.first { it.name == "protobuf" }
        assertTrue(!protobuf.isDistributed)
        assertEquals("buildTimeOnly", protobuf.scope)
    }
}

