package com.naviveylin.auto.render

import android.graphics.PixelFormat
import android.media.ImageReader
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.framstag.libosmscout.client.DeviceFakeRenderClient
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.abs
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Device-side observation of the pan-release re-anchor (item #304): drives the pan path the
 * host calls (PanModeListener enter -> scroll -> release) against a renderer drawing on a real
 * Surface, and checks that releasing pan re-anchors the viewport and lands a fresh frame.
 */
@RunWith(AndroidJUnit4::class)
class PanReleaseReanchorDeviceTest {

    @Test
    fun panReleaseRequestsTheReanchoredFrame() {
        val width = 1024
        val height = 768
        val reader = ImageReader.newInstance(width, height, PixelFormat.RGBA_8888, 4)
        reader.setOnImageAvailableListener({ it.acquireLatestImage()?.close() }, Handler(Looper.getMainLooper()))
        val surface = reader.surface
        val client = DeviceFakeRenderClient()
        val renderer = newRenderer(client)
        val frames = AtomicInteger(0)
        renderer.overlayDrawer = { _, _, _ -> frames.incrementAndGet() }
        try {
            val fixLat = 42.50500
            val fixLon = 1.51000
            renderer.setGpsMarker(fixLat, fixLon, 0.0, 5.0, 0.0)
            renderer.onSurfaceCreated(surface, width, height)
            waitUntil("first frame after surface created") { frames.get() >= 1 }

            val handler = MapPanHandler({ renderer }, AutoZoomController(), { width to height })

            handler.onPanModeChanged(true)
            assertTrue("pan mode engaged", handler.panning)
            assertFalse("follow disengaged while panned", renderer.isFollowMode())
            Thread.sleep(500)

            val beforeScroll = frames.get()
            handler.onScroll(300f, 0f)
            waitUntil("frame after pan scroll") { frames.get() > beforeScroll }
            Thread.sleep(500)

            val beforeRelease = frames.get()
            val pannedLat = renderer.viewportState.value.lat
            val pannedLon = renderer.viewportState.value.lon
            // A moving fix stream keeps the follow extrapolation loop active after release,
            // so the displayed viewport eases away from the panned center on the next tick.
            renderer.setGpsMarker(fixLat, fixLon, 0.0, 5.0, 36.0)

            handler.onPanModeChanged(false)
            assertFalse("pan mode released", handler.panning)
            assertTrue("follow re-engaged on release", renderer.isFollowMode())
            waitUntil("re-anchored frame after pan release") { frames.get() > beforeRelease }
            waitUntil("viewport re-anchors away from the panned center") {
                val vp = renderer.viewportState.value
                abs(vp.lat - pannedLat) > 1e-5 || abs(vp.lon - pannedLon) > 1e-5
            }

            val after = renderer.viewportState.value
            Log.d(
                "DeviceCheck",
                "panRelease framesBeforeRelease=$beforeRelease framesAfter=${frames.get()} " +
                    "renders=${client.renderCalls.size} panned=$pannedLat,$pannedLon " +
                    "after=${after.lat},${after.lon} fix=$fixLat,$fixLon reanchored=true"
            )
            assertTrue(
                "release re-anchors the viewport away from the panned center: " +
                    "panned=$pannedLat,$pannedLon after=${after.lat},${after.lon}",
                abs(after.lat - pannedLat) > 1e-5 || abs(after.lon - pannedLon) > 1e-5
            )
        } finally {
            renderer.shutdown()
            renderer.onSurfaceDestroyed()
            reader.close()
        }
    }

    private fun waitUntil(what: String, timeoutMs: Long = 8_000, condition: () -> Boolean) {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (System.currentTimeMillis() < deadline) {
            if (condition()) return
            Thread.sleep(50)
        }
        assertTrue("timed out waiting for $what", condition())
    }

    private fun newRenderer(client: DeviceFakeRenderClient): AutoMapRenderer {
        // AutoMapRenderer's constructor is internal to :auto; its full Kotlin constructor is
        // public in JVM bytecode, and the synthetic defaults constructor supplies lat/lon/zoom/
        // followMode/loops from the renderer's own defaults (mask bits 2..6 set = 124).
        val ctor = AutoMapRenderer::class.java.getDeclaredConstructor(
            com.framstag.libosmscout.client.OSMScoutClient::class.java,
            Double::class.javaPrimitiveType,
            Double::class.javaPrimitiveType,
            Double::class.javaPrimitiveType,
            Int::class.javaPrimitiveType,
            Boolean::class.javaPrimitiveType,
            Class.forName("com.naviveylin.auto.render.RenderLoopSupervisor"),
            Int::class.javaPrimitiveType,
            Class.forName("kotlin.jvm.internal.DefaultConstructorMarker")
        )
        ctor.isAccessible = true
        return ctor.newInstance(client, 160.0, 0.0, 0.0, 0, false, null, 124, null)
    }
}
