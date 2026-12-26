package com.naviveylin.platform.map

import com.naviveylin.searchsurface.SearchResultItem

import android.graphics.Bitmap
import android.graphics.Canvas
import androidx.activity.ComponentActivity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import com.naviveylin.test.ComposeSandboxRule
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.GraphicsMode

/**
 * The phone result row's leading slot draws the type's stylesheet artwork in its own colours
 * (spec: `search-result-row-icon` — the row leads with its type's artwork).
 *
 * Compose's `captureToImage()` times out on Robolectric, so the row is rendered through the
 * native graphics view hierarchy and the frame's pixels are read back
 * (`NavigationStatusRingRasterTest` pattern). The fixture lives in `SearchResultRowFixtures.kt`:
 * this class names no client package, so it does not load the host stub and may pin native graphics
 * (guidelines/BuildTests.md §6a).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class SearchResultRowArtworkRasterTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createAndroidComposeRule<ComponentActivity>()

    /** A two-colour 60x60 icon: red left half, green right half, fully opaque. */
    private fun artwork(): Bitmap {
        val pixels = IntArray(60 * 60) { i ->
            if ((i % 60) < 30) 0xFFFF0000.toInt() else 0xFF00FF00.toInt()
        }
        return Bitmap.createBitmap(pixels, 60, 60, Bitmap.Config.ARGB_8888)
    }

    private fun rasterize(): Bitmap {
        composeRule.waitForIdle()
        val view = composeRule.activity.window.decorView
        val bitmap = Bitmap.createBitmap(
            maxOf(view.width, 1), maxOf(view.height, 1), Bitmap.Config.ARGB_8888
        )
        view.draw(Canvas(bitmap))
        return bitmap
    }

    @Test
    fun `the row's leading slot keeps the type artwork's own colours`() {
        composeRule.setContent {
            MaterialTheme {
                SearchResultItem(
                    entry = searchResultRowEntry(),
                    typeIcon = artwork(),
                    onClick = {}
                )
            }
        }

        val frame = rasterize()
        var red = 0
        var green = 0
        var primary = 0
        for (y in 0 until frame.height) {
            for (x in 0 until frame.width) {
                val px = frame.getPixel(x, y)
                val r = (px shr 16) and 0xFF
                val g = (px shr 8) and 0xFF
                val b = px and 0xFF
                val a = (px ushr 24) and 0xFF
                if (a < 200) continue
                if (r > 200 && g < 80 && b < 80) red++
                if (g > 200 && r < 80 && b < 80) green++
            }
        }
        println("RASTER red=$red green=$green")
        assertTrue("expected red artwork pixels, got red=$red green=$green", red > 0)
        assertTrue("expected green artwork pixels, got red=$red green=$green", green > 0)
    }
}
