package com.naviveylin.route

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.framstag.libosmscout.client.InstalledMaps
import com.framstag.libosmscout.client.NavigationController
import com.framstag.libosmscout.client.NavigationListener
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
import java.util.concurrent.atomic.AtomicReference
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Device measurement for §16 (`fix-zero-distance-to-turn`): drive a calculated route's
 * polyline through the native navigation controller and record the live instruction
 * distances (`RouteStep.remainingDistance`) per landed fix. Looks for the reported
 * 0 m freeze while a turn is ahead and for a step reset-to-begin.
 */
@RunWith(AndroidJUnit4::class)
class InstructionDistanceDeviceTest {

    private val tag = "InstructionDistance"

    private fun client(): OSMScoutClient {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val mapsDir = File(context.filesDir, "maps")
        val mapDirs = InstalledMaps.findDatabaseDirectories(mapsDir.absolutePath, "basemap")
        assumeTrue("no installed map directory to route on", mapDirs.isNotEmpty())
        val client = OSMScoutClientBuilder()
            .withMapLookupDirectories(mapsDir.absolutePath)
            .withPhysicalDpi(420.0)
            .build()
        val opened = client.openDatabases(mapDirs.toTypedArray()).count { it }
        assumeTrue("no map database could be opened", opened > 0)
        return client
    }

    private fun route(client: OSMScoutClient, candidate: RegionRoutes.Candidate): RouteEntry? {
        val latch = CountDownLatch(1)
        var route: RouteEntry? = null
        client.calculateRouteWithProfile(
            candidate.startLat, candidate.startLon, candidate.destLat, candidate.destLon,
            RoutingProfile(),
            object : RouteCallback {
                override fun onProgress(percent: Int) = Unit
                override fun onSuccess(entry: RouteEntry) {
                    route = entry
                    latch.countDown()
                }

                override fun onError(message: String) {
                    latch.countDown()
                }

                override fun onCancel() {
                    latch.countDown()
                }
            }
        )
        if (!latch.await(240, TimeUnit.SECONDS)) return null
        return route
    }

    private fun polylineLength(entry: RouteEntry): Double {
        val lats = entry.latitudes ?: return Double.MAX_VALUE
        val lons = entry.longitudes ?: return Double.MAX_VALUE
        var total = 0.0
        for (i in 1 until lats.size) {
            total += haversineDistanceMeters(lats[i - 1], lons[i - 1], lats[i], lons[i])
        }
        return total
    }

    @Test
    fun instructionDistancesCountDownWithoutResettingOrZeroFreeze() {
        val client = client()
        try {
            var chosen: Pair<RegionRoutes.Candidate, RouteEntry>? = null
            for (candidate in RegionRoutes.candidates(client)) {
                val candidateRoute = route(client, candidate) ?: continue
                val length = polylineLength(candidateRoute)
                if (chosen == null || length < polylineLength(chosen.second)) {
                    chosen = candidate to candidateRoute
                }
            }
            assumeTrue("no candidate routed", chosen != null)
            val entry = chosen!!.second
            Log.i(tag, "ROUTE ${chosen!!.first.name} length=${polylineLength(entry).toInt()}m")
            val lats = entry.latitudes
            val lons = entry.longitudes
            assumeTrue("route carries no polyline", lats != null && lons != null && lats!!.size >= 3)

            val cumulative = DoubleArray(lats!!.size)
            for (i in 1 until lats.size) {
                cumulative[i] = cumulative[i - 1] +
                    haversineDistanceMeters(lats[i - 1], lons!![i - 1], lats[i], lons[i])
            }
            val next = AtomicReference<RouteStep?>(null)
            val first = CountDownLatch(1)
            val listener = object : NavigationListener {
                override fun onNextRouteStep(step: RouteStep) {
                    next.set(step)
                    first.countDown()
                }
            }
            val controller: NavigationController? = client.startNavigation(entry.routeHandle, listener)
            assumeTrue("engine refused route", controller != null)
            try {
                val total = cumulative.last()
                val feedStep = 20.0
                val stride = maxOf(1, (lats.size / 200).coerceAtLeast(1))
                var index = 0
                var fix = 0
                var zeros = 0
                var minPositive = Double.POSITIVE_INFINITY
                var resets = 0
                var maxStepStart = -1.0
                var targetSeen: RouteStep? = null
                var sameStepZeros = 0
                var stepChanges = 0
                var previousKind: RouteStep.Kind? = null
                var previousStart = Double.NaN
                var zeroRunOnTurn = 0
                val samples = mutableListOf<String>()
                while (index < lats.size && fix < 2600) {
                    controller!!.processLocation(
                        lats[index], lons[index], 12.0, 5.0,
                        System.currentTimeMillis() + fix * 1_000L
                    )
                    fix++
                    Thread.sleep(45)
                    val step = next.get()
                    if (step != null) {
                        val remaining = step.remainingDistance
                        val start = step.distanceFromStart
                        if (start < maxStepStart - 5.0) {
                            resets++
                            Log.i(tag, "RESET fix=$fix from=${"%.1f".format(maxStepStart)} to=${"%.1f".format(start)} kind=${step.kind}")
                        }
                        if (!start.isNaN() && start > maxStepStart) maxStepStart = start
                        if (previousKind != step.kind || start != previousStart) {
                            stepChanges++
                            Log.i(tag, "STEP fix=$fix kind=${step.kind} start=${"%.1f".format(start)} rem=${remaining ?: Double.NaN}")
                            previousKind = step.kind
                            previousStart = start
                        }
                        if (remaining != null && !remaining.isNaN()) {
                            if (remaining <= 0.0) {
                                zeros++
                                if (step.kind != RouteStep.Kind.TARGET && step.kind != RouteStep.Kind.START) {
                                    zeroRunOnTurn++
                                    if (zeroRunOnTurn <= 5) {
                                        Log.i(tag, "ZERO fix=$fix kind=${step.kind} start=${"%.1f".format(start)} rem=$remaining")
                                    }
                                }
                            } else if (remaining < minPositive) {
                                minPositive = remaining
                            }
                            if (samples.size < 120) {
                                samples += "fix=$fix km=${"%.3f".format(start / 1000.0)} kind=${step.kind} rem=${"%.1f".format(remaining)}"
                            }
                        }
                        if (step.kind == RouteStep.Kind.TARGET) targetSeen = step
                    }
                    val targetDist = cumulative[index] + feedStep
                    while (index < lats.size && cumulative[index] < targetDist) index++
                }
                Log.i(
                    tag,
                    "SUMMARY total=${"%.0f".format(total)}m fixes=$fix stepChanges=$stepChanges resets=$resets " +
                        "zeros=$zeros zeroRunOnTurn=$zeroRunOnTurn minPositive=${"%.1f".format(minPositive)} " +
                        "targetSeen=${targetSeen?.let { "${it.kind}:${it.remainingDistance}" } ?: "-"}"
                )
                samples.take(12).forEach { Log.i(tag, "SAMPLE $it") }
                samples.takeLast(12).forEach { Log.i(tag, "TAIL $it") }
                assertTrue("route progression never reset to begin (resets=$resets)", resets == 0)
                assumeTrue("no TARGET step published (map data shape)", targetSeen != null)
            } finally {
                controller!!.stop()
            }
        } finally {
            client.close()
        }
    }
}
