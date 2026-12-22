package com.naviveylin.route

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.framstag.libosmscout.client.InstalledMaps
import com.framstag.libosmscout.client.OSMScoutClient
import com.framstag.libosmscout.client.OSMScoutClientBuilder
import com.framstag.libosmscout.client.RouteCallback
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.RoutingProfile
import com.naviveylin.core.geometry.haversineDistanceMeters
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.abs
import kotlin.math.cos
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Device check for #707: the published route ends at the requested target. */
@RunWith(AndroidJUnit4::class)
class RouteTargetPositionDeviceTest {

    private data class Point(val name: String, val lat: Double, val lon: Double)
    private data class Outcome(val route: RouteEntry?, val detail: String?)

    private val tolerance = 1.0
    private val lengthTolerance = 0.02

    private fun client(): OSMScoutClient {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val mapsDir = File(context.filesDir, "maps")
        val mapDirs = InstalledMaps.findDatabaseDirectories(mapsDir.absolutePath, File(mapsDir, "basemap").absolutePath)
        assumeTrue("no installed map directory", mapDirs.isNotEmpty())
        val c = OSMScoutClientBuilder().withMapLookupDirectories(mapsDir.absolutePath)
            .withPhysicalDpi(420.0).build()
        assumeTrue("no map database", c.openDatabases(mapDirs.toTypedArray()).count { it } > 0)
        return c
    }

    private fun route(c: OSMScoutClient, from: Point, to: Point): Outcome {
        val latch = CountDownLatch(1)
        var entry: RouteEntry? = null
        var detail: String? = null
        c.calculateRouteWithObjectsAsync(
            from.lat, from.lon, 0L, null, to.lat, to.lon, 0L, null, RoutingProfile(),
            object : RouteCallback {
                override fun onProgress(percent: Int) = Unit
                override fun onSuccess(e: RouteEntry) { entry = e; latch.countDown() }
                override fun onErrorDetail(kind: Int, message: String, nearest: Double) { detail = message; latch.countDown() }
                override fun onError(message: String) { detail = message; latch.countDown() }
                override fun onCancel() { latch.countDown() }
            }
        )
        assertTrue("route did not answer", latch.await(60, TimeUnit.SECONDS))
        return Outcome(entry, detail)
    }

    private fun polylineLength(lats: DoubleArray, lons: DoubleArray): Double {
        var sum = 0.0
        for (i in 1 until lats.size) sum += haversineDistanceMeters(lats[i - 1], lons[i - 1], lats[i], lons[i])
        return sum
    }

    @Test
    fun publishedTargetIsTheRequestedTargetPosition() {
        val c = client()
        try {
            var baseRoute: RouteEntry? = null
            var roadStart: Point? = null
            for (candidate in RegionRoutes.candidates(c)) {
                val from = Point("${candidate.name} start", candidate.startLat, candidate.startLon)
                val to = Point("${candidate.name} end", candidate.destLat, candidate.destLon)
                val r = route(c, from, to).route ?: continue
                val lats = r.latitudes ?: continue
                val lons = r.longitudes ?: continue
                if (lats.size < 2) continue
                if (route(c, Point("road node", lats[0], lons[0]), to).route != null) {
                    baseRoute = r
                    roadStart = Point("road start", lats[0], lons[0])
                    break
                }
            }
            assumeTrue("no routable candidate", baseRoute != null && roadStart != null)
            val lats = baseRoute!!.latitudes!!
            val lons = baseRoute!!.longitudes!!
            val baseIdx = (lats.size / 2).coerceIn(0, lats.size - 1)
            val baseLat = lats[baseIdx]
            val baseLon = lons[baseIdx]
            val latStep = 0.0015
            val lonStep = latStep / cos(Math.toRadians(baseLat))
            val offsets = listOf(1.0 to 1.0, -1.0 to 1.0, 1.0 to -1.0, -1.0 to -1.0, 2.0 to 2.0, -2.0 to 2.0)

            var found: Pair<Point, RouteEntry>? = null
            var offPolylineMeters = -1.0
            for ((latMul, lonMul) in offsets) {
                val target = Point("off-network target near ${baseIdx}", baseLat + latStep * latMul, baseLon + lonStep * lonMul)
                val entry = route(c, roadStart!!, target).route ?: continue
                val la = entry.latitudes ?: continue
                val lo = entry.longitudes ?: continue
                if (la.size < 2) continue
                val lastSeg = haversineDistanceMeters(la[la.size - 2], lo[lo.size - 2], la[la.size - 1], lo[lo.size - 1])
                if (lastSeg > tolerance) {
                    found = target to entry
                    break
                }
            }
            assumeTrue("no off-network target near a route", found != null)
            val (target, entry) = found!!
            val la = entry.latitudes!!
            val lo = entry.longitudes!!
            val last = la.size - 1
            val publishedGap = haversineDistanceMeters(target.lat, target.lon, la[last], lo[last])
            val approach = haversineDistanceMeters(la[last - 1], lo[last - 1], la[last], lo[last])
            val lastStep = entry.steps?.lastOrNull()
            assertNotNull("route has steps", lastStep)
            val stepGap = haversineDistanceMeters(target.lat, target.lon, lastStep!!.lat, lastStep.lon)
            val polyline = polylineLength(la, lo)
            val sumLegs = entry.steps!!.sumOf { it.legDistance }
            android.util.Log.i(
                "RouteTargetPosition",
                "target vs published last point=${publishedGap}m approach=${approach}m " +
                    "lastStepGap=${stepGap}m lastKind=${lastStep.kind} lastStepDist=${lastStep.distanceFromStart} " +
                    "legs=$sumLegs total=${entry.distance} polyline=$polyline legsRatio=${sumLegs / entry.distance}"
            )
            assertTrue("published end is ${publishedGap}m from requested target", publishedGap <= tolerance)
            assertTrue("last segment is an approach (${approach}m)", approach > tolerance)
            assertTrue("last step is ${stepGap}m from requested target", stepGap <= tolerance)
            assertTrue("last step kind is TARGET", lastStep.kind == RouteStep.Kind.TARGET)
            assertTrue(
                "leg sums ${sumLegs} vs total ${entry.distance} disagree by more than tolerance",
                abs(sumLegs - entry.distance) <= entry.distance * lengthTolerance
            )
            assertTrue(
                "polyline ${polyline} vs total ${entry.distance} disagree by more than tolerance",
                abs(polyline - entry.distance) <= entry.distance * lengthTolerance
            )
        } finally {
            c.close()
        }
    }
}
