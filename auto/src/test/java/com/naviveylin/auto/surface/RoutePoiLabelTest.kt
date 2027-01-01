package com.naviveylin.auto.surface

import android.graphics.Rect
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The route POI pill on the car surface (spec: `route-poi-label` — Both variants draw the route POI
 * label on the map; spec: `route-poi-label` — The car label draws without per-frame allocation).
 *
 * Plain JUnit over Robolectric's android.graphics: the placement is a pure function over the
 * projected anchor and the surface's stable band, and the geometry it fills is one reused instance, so
 * no surface and no renderer is needed.
 */
@RunWith(RobolectricTestRunner::class)
class RoutePoiLabelTest {

    private val stable = Rect(0, 0, 800, 480)

    @Test
    fun `the label is drawn at the POI position on the car surface`() {
        val scratch = RoutePoiLabelScratch()

        val drawn = placeRoutePoiLabel(
            scratch = scratch,
            anchorX = 400f,
            anchorY = 300f,
            textWidth = 100f,
            textSize = 20f,
            density = 2f,
            stable = stable
        )

        assertTrue(drawn)
        // Centred on the POI's projected x, and above the anchor by the pill plus its gap.
        assertEquals(350f - 12f, scratch.rect.left, 0.01f)
        assertEquals(450f + 12f, scratch.rect.right, 0.01f)
        assertEquals(300f - ROUTE_POI_LABEL_GAP_DP * 2f, scratch.rect.bottom, 0.01f)
        assertEquals(400f - 50f, scratch.textX, 0.01f)
    }

    @Test
    fun `the label hides when its anchor leaves the stable band`() {
        val outside = placeRoutePoiLabel(
            scratch = RoutePoiLabelScratch(),
            anchorX = 900f,
            anchorY = 300f,
            textWidth = 100f,
            textSize = 20f,
            density = 2f,
            stable = stable
        )
        assertFalse(outside)

        // Inside the band, but the pill above it would cross the top edge.
        val clipped = placeRoutePoiLabel(
            scratch = RoutePoiLabelScratch(),
            anchorX = 400f,
            anchorY = 10f,
            textWidth = 100f,
            textSize = 20f,
            density = 2f,
            stable = stable
        )
        assertFalse(clipped)
    }

    @Test
    fun `label drawings reuse their draw objects`() {
        // One scratch and one rect for every frame: a second placement refills the very object the
        // first one used, so drawing the label allocates no geometry.
        val rect = routePoiLabelScratch.rect

        placeRoutePoiLabel(
            scratch = routePoiLabelScratch,
            anchorX = 400f,
            anchorY = 300f,
            textWidth = 100f,
            textSize = 20f,
            density = 2f,
            stable = stable
        )
        placeRoutePoiLabel(
            scratch = routePoiLabelScratch,
            anchorX = 410f,
            anchorY = 320f,
            textWidth = 100f,
            textSize = 20f,
            density = 2f,
            stable = stable
        )

        assertSame(rect, routePoiLabelScratch.rect)
    }
}
