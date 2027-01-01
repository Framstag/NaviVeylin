package com.naviveylin.mapoverlay

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * The route POI pill on the phone map (spec: `route-poi-label` — Both variants draw the route POI
 * label on the map).
 *
 * Plain JUnit over the placement seam: the composable projects with the same path as the GPS marker
 * ([projectMarkerRaw]) and hands the projected anchor to this function, so the anchor position and the
 * hide-out-of-band rule are asserted here without a composed screen.
 */
class RoutePoiLabelOverlayTest {

    private val area = Rect(Offset.Zero, Offset(1080f, 1920f))

    @Test
    fun `the label is drawn at the POI position on the phone map`() {
        val topLeft = routePoiLabelPillTopLeft(
            anchor = Offset(300f, 400f),
            pillWidthPx = 120f,
            pillHeightPx = 40f,
            area = area,
            gapPx = 20f
        )

        // Centred on the POI's projected position, one pill plus its gap above it.
        assertEquals(Offset(240f, 340f), topLeft)
    }

    @Test
    fun `the label hides when its anchor leaves the map area`() {
        val outside = routePoiLabelPillTopLeft(
            anchor = Offset(1200f, 400f),
            pillWidthPx = 120f,
            pillHeightPx = 40f,
            area = area,
            gapPx = 20f
        )
        assertNull(outside)

        // Inside the map area, but the pill above it would leave the top edge.
        val clipped = routePoiLabelPillTopLeft(
            anchor = Offset(300f, 10f),
            pillWidthPx = 120f,
            pillHeightPx = 40f,
            area = area,
            gapPx = 20f
        )
        assertNull(clipped)
    }
}
