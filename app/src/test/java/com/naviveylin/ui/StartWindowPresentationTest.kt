package com.naviveylin.ui

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.w3c.dom.Element

/**
 * The window the platform draws before the first Compose frame (spec `dark-mode`, "The window
 * before the first frame carries the presentation"; issue #1328).
 *
 * Plain JUnit over the resource XML: Gradle runs unit tests with the module directory as the
 * working directory, so `src/main/res` resolves relative to `app/` — the same idiom as
 * `GermanTranslationCompletenessTest` in this source set.
 */
class StartWindowPresentationTest {

    private fun resources(path: String): Element {
        val file = File(path)
        assertTrue("$path is missing", file.exists())
        return DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(file).documentElement
    }

    /** The `<item>` name → value pairs of one `<style>`, in file order. */
    private fun styleItems(path: String, styleName: String): Map<String, String> {
        val styles = resources(path).getElementsByTagName("style")
        for (i in 0 until styles.length) {
            val style = styles.item(i) as Element
            if (style.getAttribute("name") != styleName) continue
            val items = LinkedHashMap<String, String>()
            val children = style.childNodes
            for (j in 0 until children.length) {
                val child = children.item(j)
                if (child !is Element || child.tagName != "item") continue
                items[child.getAttribute("name")] = child.textContent.trim()
            }
            return items
        }
        throw AssertionError("$path carries no style named $styleName")
    }

    private fun colour(path: String, colourName: String): String {
        val colours = resources(path).getElementsByTagName("color")
        for (i in 0 until colours.length) {
            val colour = colours.item(i) as Element
            if (colour.getAttribute("name") == colourName) return colour.textContent.trim()
        }
        throw AssertionError("$path carries no colour named $colourName")
    }

    /** Relative luminance (0 = black, 1 = white) of an `#AARRGGBB` or `#RRGGBB` literal. */
    private fun luminance(argb: String): Double {
        val hex = argb.removePrefix("#")
        assertTrue("$argb is not a 6- or 8-digit colour literal", hex.length == 6 || hex.length == 8)
        val rgb = if (hex.length == 8) hex.substring(2) else hex
        val r = rgb.substring(0, 2).toInt(16)
        val g = rgb.substring(2, 4).toInt(16)
        val b = rgb.substring(4, 6).toInt(16)
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0
    }

    private val theme = "Theme.NaviVeylin"
    private val baseTheme = "src/main/res/values/themes.xml"
    private val windowBackground = "android:windowBackground"
    private val windowColour = "@color/start_window_background"

    @Test
    fun aDarkStartWindowIsDark() {
        val base = styleItems(baseTheme, theme)
        assertEquals(
            "the start theme must paint the pre-first-frame window with the window-background colour",
            windowColour,
            base[windowBackground],
        )

        val light = colour("src/main/res/values/colors.xml", "start_window_background")
        val dark = colour("src/main/res/values-night/colors.xml", "start_window_background")

        assertTrue("the default window background $light is not light", luminance(light) > 0.8)
        assertTrue(
            "the night-qualified window background $dark is not dark — a dark-presentation start draws it",
            luminance(dark) < 0.2,
        )
    }

    @Test
    fun theSplashWindowNamesTheSameBackground() {
        val base = styleItems(baseTheme, theme)
        val v31 = styleItems("src/main/res/values-v31/themes.xml", theme)

        assertNotNull("the v31 theme drops the window background", v31[windowBackground])
        assertEquals(windowColour, v31[windowBackground])
        assertEquals(
            "the Android 12+ splash background must name the same colour as the window it hands over to",
            v31[windowBackground],
            v31["android:windowSplashScreenBackground"],
        )
        // A v31 style replaces the base one wholesale, so every base item has to be repeated.
        for ((name, value) in base) {
            assertEquals("the v31 theme does not repeat $name", value, v31[name])
        }
    }
}
