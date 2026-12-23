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
import kotlin.math.roundToInt
import org.junit.AfterClass
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.BeforeClass
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Device check of the position a calculated route publishes its target at (spec: `osmscout-jni` —
 * *The published route ends at the requested target position*; design D1/D2/D3/D5).
 *
 * This runs on a device because the JVM suite's JNI stub ships no symbols: `ResolveRoutePosition`'s
 * snapping, `TransformRouteDataToPoints` and the step collector exist only in the real `.so`.
 *
 * The contract is that an off-network target is published as the requested position, with the approach
 * from the snapped node as the last polyline segment, that the last instruction position is that same
 * position, and that the approach enters the published total and the last step's leg distance. A target
 * that is the routed node publishes that vertex with no duplicate trailing vertex.
 *
 * Every message reports metres and names, never a coordinate pair.
 */
@RunWith(AndroidJUnit4::class)
class RouteTargetPositionDeviceTest {

    private data class Point(val name: String, val lat: Double, val lon: Double)

    private data class Outcome(val route: RouteEntry?, val detail: String?)

    companion object {

        /** The snap tolerance the bridge decides with (`kRouteTargetSnapToleranceMeters`). */
        private const val requestedTargetToleranceMeters = 1.0

        /** The agreement the published numbers owe each other (spec: `osmscout-jni` — one route, one length). */
        private const val lengthTolerance = 0.02

        /** A start on the carriageway of a Cologne main road, for the routes below. */
        private val roadStart = Point("Köln, Neumarkt", 50.9353, 6.9448)

        /** A target in the middle of the Fühlinger See, off the routable network by more than a hundred metres. */
        private val offNetworkTarget = Point("Fühlinger See, open water", 51.0040, 6.9290)

        private var client: OSMScoutClient? = null

        @JvmStatic
        @BeforeClass
        fun openMaps() {
            val context = InstrumentationRegistry.getInstrumentation().targetContext
            val mapsDir = File(context.filesDir, "maps")
            val mapDirs = InstalledMaps.findDatabaseDirectories(mapsDir.absolutePath, "basemap")
            assumeTrue("no installed map directory to route on", mapDirs.isNotEmpty())

            val built = OSMScoutClientBuilder()
                .withMapLookupDirectories(mapsDir.absolutePath)
                .withPhysicalDpi(420.0)
                .build()
            val opened = built.openDatabases(mapDirs.toTypedArray()).count { it }
            assumeTrue("no map database could be opened", opened > 0)
            client = built
        }

        @JvmStatic
        @AfterClass
        fun closeMaps() {
            client?.close()
            client = null
        }

        private fun route(from: Point, to: Point): Outcome {
            val latch = CountDownLatch(1)
            var route: RouteEntry? = null
            var detail: String? = null

            client!!.calculateRouteWithObjectsAsync(
                from.lat, from.lon, 0L, null,
                to.lat, to.lon, 0L, null,
                RoutingProfile(),
                object : RouteCallback {
                    override fun onProgress(percent: Int) = Unit

                    override fun onSuccess(entry: RouteEntry) {
                        route = entry
                        latch.countDown()
                    }

                    override fun onErrorDetail(
                        kind: Int,
                        message: String,
                        nearestRoadDistanceMeters: Double
                    ) {
                        detail = message
                        latch.countDown()
                    }

                    override fun onError(message: String) {
                        detail = message
                        latch.countDown()
                    }

                    override fun onCancel() {
                        latch.countDown()
                    }
                }
            )

            assertTrue("the calculation did not answer in 30 s", latch.await(30, TimeUnit.SECONDS))
            return Outcome(route, detail)
        }

        /** The length of the drawn polyline, on the same sphere the app's own distance uses. */
        private fun polylineLengthMeters(lats: DoubleArray, lons: DoubleArray): Double {
            var sum = 0.0
            for (i in 1 until lats.size) {
                sum += haversineDistanceMeters(lats[i - 1], lons[i - 1], lats[i], lons[i])
            }
            return sum
        }

        /**
         * The routed vertex the router snapped the requested target to: the nearest published vertex,
         * ignoring a trailing vertex that is the requested target itself (published by the fixed bridge).
         */
        private fun snappedRoutedVertex(lats: DoubleArray, lons: DoubleArray, target: Point): Point {
            val lastGap = haversineDistanceMeters(target.lat, target.lon, lats[lats.size - 1], lons[lons.size - 1])
            val end = if (lastGap <= requestedTargetToleranceMeters) lats.size - 2 else lats.size - 1
            var best = 0
            var nearest = Double.POSITIVE_INFINITY
            for (i in 0..end) {
                val d = haversineDistanceMeters(target.lat, target.lon, lats[i], lons[i])
                if (d < nearest) {
                    nearest = d
                    best = i
                }
            }
            return Point("the snapped target node", lats[best], lons[best])
        }

        private fun metres(value: Double) = "${value.roundToInt()} m"

        /** Routes and asserts that the map produced one, naming the bridge's own reason when it did not. */
        private fun routedEntry(from: Point, to: Point): RouteEntry {
            val outcome = route(from, to)
            assertNotNull(
                "a route from ${from.name} to ${to.name} across the installed map must route " +
                    "(${outcome.detail})",
                outcome.route
            )
            return outcome.route!!
        }
    }

    @Test
    fun publishedTargetIsTheRequestedTargetPosition() {
        val entry = routedEntry(roadStart, offNetworkTarget)

        val lats = entry.latitudes
        val lons = entry.longitudes
        assertNotNull("the route carries a polyline", lats)
        assertNotNull("the route carries a polyline", lons)
        assertTrue("the polyline has at least two points", lats!!.size >= 2)

        val last = lats.size - 1
        val publishedGap =
            haversineDistanceMeters(offNetworkTarget.lat, offNetworkTarget.lon, lats[last], lons!![last])
        val lastStep = entry.steps?.lastOrNull()
        val stepGap = lastStep?.let {
            haversineDistanceMeters(offNetworkTarget.lat, offNetworkTarget.lon, it.lat, it.lon)
        }
        val approach = haversineDistanceMeters(lats[last - 1], lons[last - 1], lats[last], lons[last])

        android.util.Log.i(
            "RouteTargetPosition",
            "requested target vs published last point ${metres(publishedGap)}, " +
                "vs last step ${stepGap?.let { metres(it) } ?: "no step"}, " +
                "final segment ${metres(approach)}, total ${metres(entry.distance)}"
        )

        assertTrue(
            "the published polyline ends ${metres(publishedGap)} from the requested target " +
                "(${offNetworkTarget.name}); it must end where the caller asked to go",
            publishedGap <= requestedTargetToleranceMeters
        )
        assertTrue(
            "the last step is published ${stepGap?.let { metres(it) } ?: "without a position"} from the " +
                "requested target; it must be the same position as the polyline's last point",
            stepGap != null && stepGap <= requestedTargetToleranceMeters
        )
        assertTrue(
            "the chosen target was already on the routable network (final segment ${metres(approach)}); " +
                "this case measures an off-network target and needs one",
            approach > requestedTargetToleranceMeters
        )
    }

    @Test
    fun targetOnNetworkIsPublishedUnchanged() {
        val first = routedEntry(roadStart, offNetworkTarget)
        val firstLats = first.latitudes
        val firstLons = first.longitudes
        assertNotNull("the route carries a polyline", firstLats)
        assertNotNull("the route carries a polyline", firstLons)
        assertTrue("the polyline has at least two points", firstLats!!.size >= 2)
        val snapped = snappedRoutedVertex(firstLats, firstLons!!, offNetworkTarget)

        val entry = routedEntry(roadStart, snapped)
        val lats = entry.latitudes
        val lons = entry.longitudes
        assertNotNull("the route carries a polyline", lats)
        assertNotNull("the route carries a polyline", lons)
        assertTrue("the polyline has at least two points", lats!!.size >= 2)

        val last = lats.size - 1
        val gap = haversineDistanceMeters(snapped.lat, snapped.lon, lats[last], lons!![last])
        val lastSegment = haversineDistanceMeters(lats[last - 1], lons[last - 1], lats[last], lons[last])

        android.util.Log.i(
            "RouteTargetPosition",
            "on-network target: published last point ${metres(gap)} from the request, " +
                "final segment ${metres(lastSegment)}"
        )

        assertTrue(
            "a target that is the routed node publishes that vertex, but it is ${metres(gap)} away",
            gap <= requestedTargetToleranceMeters
        )
        assertTrue(
            "an on-network target must not add a duplicate last vertex, but the final segment is " +
                metres(lastSegment),
            lastSegment > requestedTargetToleranceMeters
        )
    }

    @Test
    fun snappedTargetKeepsOneRouteLength() {
        val entry = routedEntry(roadStart, offNetworkTarget)

        val total = entry.distance
        val steps: Array<RouteStep>? = entry.steps
        assertNotNull("the route carries structured steps", steps)
        val lats = entry.latitudes
        val lons = entry.longitudes
        assertNotNull("the route carries a polyline", lats)
        assertNotNull("the route carries a polyline", lons)
        val legs = steps!!.sumOf { it.legDistance }
        val drawn = polylineLengthMeters(lats!!, lons!!)
        val lastStep = steps.last()

        val snapped = snappedRoutedVertex(lats, lons, offNetworkTarget)
        val approach = haversineDistanceMeters(
            snapped.lat, snapped.lon, offNetworkTarget.lat, offNetworkTarget.lon
        )

        android.util.Log.i(
            "RouteTargetPosition",
            "lengths: total ${metres(total)}, step legs ${metres(legs)}, " +
                "drawn polyline ${metres(drawn)}, approach ${metres(approach)}, " +
                "last step from start ${metres(lastStep.distanceFromStart)}, " +
                "last leg ${metres(lastStep.legDistance)}"
        )

        assertTrue(
            "the chosen target was already on the routable network (approach ${metres(approach)}); " +
                "this case measures an off-network target and needs one",
            approach > requestedTargetToleranceMeters
        )
        assertTrue(
            "the last step's leg ${metres(lastStep.legDistance)} must include the " +
                "${metres(approach)} approach",
            lastStep.legDistance >= approach
        )
        assertTrue(
            "the published total ${metres(total)} and the last step's distance from start " +
                "${metres(lastStep.distanceFromStart)} are one route",
            abs(lastStep.distanceFromStart - total) <= total * lengthTolerance
        )
        assertTrue(
            "the published total ${metres(total)} and the step legs ${metres(legs)} are one route, " +
                "but they differ by more than ${(lengthTolerance * 100).roundToInt()} %",
            abs(legs - total) <= total * lengthTolerance
        )
        assertTrue(
            "the published total ${metres(total)} and the drawn polyline ${metres(drawn)} are one " +
                "route, but they differ by more than ${(lengthTolerance * 100).roundToInt()} %",
            abs(drawn - total) <= total * lengthTolerance
        )
    }
}
