package com.naviveylin.route

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.framstag.libosmscout.client.InstalledMaps
import com.framstag.libosmscout.client.OSMScoutClient
import com.framstag.libosmscout.client.OSMScoutClientBuilder
import com.framstag.libosmscout.client.RouteCallback
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.RoutingProfile
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.core.diagnostics.EngineTimeSource
import com.naviveylin.core.geometry.haversineDistanceMeters
import com.naviveylin.core.runtime.EngineDispatchers
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.feature.navigation.VoiceOutput
import com.naviveylin.location.LocationService
import com.naviveylin.navigation.NavigationEngine
import com.naviveylin.navigation.VoiceGuidance
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sqrt
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Device check for #46(c): instruction distance keeps updating while reroute is suppressed. */
@RunWith(AndroidJUnit4::class)
class RerouteSuppressedDeviceTest {
    private val tag = "RerouteSuppressed"

    private fun client(): OSMScoutClient {
        val ctx = InstrumentationRegistry.getInstrumentation().targetContext
        val mapsDir = File(ctx.filesDir, "maps")
        val dirs = InstalledMaps.findDatabaseDirectories(mapsDir.absolutePath, "basemap")
        assumeTrue("no map", dirs.isNotEmpty())
        val c = OSMScoutClientBuilder().withMapLookupDirectories(mapsDir.absolutePath).withPhysicalDpi(420.0).build()
        assumeTrue("no db", c.openDatabases(dirs.toTypedArray()).count { it } > 0)
        return c
    }

    private fun calc(c: OSMScoutClient, p: RegionRoutes.Candidate): RouteEntry? {
        val l = CountDownLatch(1); var r: RouteEntry? = null
        c.calculateRouteWithProfile(p.startLat, p.startLon, p.destLat, p.destLon, RoutingProfile(), object : RouteCallback {
            override fun onProgress(percent: Int) = Unit
            override fun onSuccess(e: RouteEntry) { r = e; l.countDown() }
            override fun onError(message: String) { l.countDown() }
            override fun onCancel() { l.countDown() }
        })
        l.await(120, TimeUnit.SECONDS); return r
    }

    private fun await(engine: NavigationEngine, ms: Long, f: () -> Boolean): Boolean {
        val end = System.currentTimeMillis() + ms
        while (System.currentTimeMillis() < end) { if (f()) return true; Thread.sleep(100) }
        return f()
    }

    private fun segDist(lat: Double, lon: Double, lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
        val cosLat = cos(Math.toRadians(lat))
        val x = (lon - lon1) * cosLat * 111_320.0
        val y = (lat - lat1) * 111_320.0
        val dx = (lon2 - lon1) * cosLat * 111_320.0
        val dy = (lat2 - lat1) * 111_320.0
        val len2 = dx * dx + dy * dy
        val t = if (len2 <= 0.0) 0.0 else ((x * dx + y * dy) / len2).coerceIn(0.0, 1.0)
        val px = t * dx; val py = t * dy
        return sqrt((x - px) * (x - px) + (y - py) * (y - py))
    }

    private fun minDist(lat: Double, lon: Double, lats: DoubleArray, lons: DoubleArray): Double {
        var best = Double.MAX_VALUE
        for (i in 1 until lats.size) {
            val d = segDist(lat, lon, lats[i - 1], lons[i - 1], lats[i], lons[i])
            if (d < best) best = d
        }
        return best
    }

    @Test
    fun instructionDistanceKeepsChangingWhileRerouteIsSuppressed() {
        val c = client()
        try {
            var chosen: Pair<RegionRoutes.Candidate, RouteEntry>? = null; var best = Double.MAX_VALUE
            for (p in RegionRoutes.candidates(c)) {
                val r = calc(c, p) ?: continue
                val la = r.latitudes ?: continue; val lo = r.longitudes ?: continue
                var len = 0.0; for (i in 1 until la.size) len += haversineDistanceMeters(la[i - 1], lo[i - 1], la[i], lo[i])
                if (len < best) { best = len; chosen = p to r }
            }
            assumeTrue("no route", chosen != null)
            val e = chosen!!.second; val lats = e.latitudes!!; val lons = e.longitudes!!
            val ctx = InstrumentationRegistry.getInstrumentation().targetContext
            val engine = NavigationEngine({ c }, LocationService(ctx), ctx, EngineTimeSource.System,
                EngineDispatchers.Production, SettingsStorage(ctx), VoiceGuidance(ctx, VoiceOutput.NoOp))
            try {
                engine.start(e, Vehicle.CAR)
                assumeTrue("not navigating", await(engine, 10_000) { engine.state.value.isNavigating })
                await(engine, 10_000) { engine.state.value.nextStep != null }
                val cum = DoubleArray(lats.size)
                for (i in 1 until lats.size) cum[i] = cum[i - 1] + haversineDistanceMeters(lats[i - 1], lons[i - 1], lats[i], lons[i])
                val total = cum.last(); var idx = 0; var fix = 0; var tgt = 0.0
                while (idx < lats.size && tgt < total / 3.0 && fix < 400) {
                    engine.processLocation(lats[idx], lons[idx], 12.0, 5.0, System.currentTimeMillis() + fix * 1000L)
                    fix++; Thread.sleep(80); tgt += 20.0
                    while (idx < lats.size && cum[idx] < tgt) idx++
                }
                val before = engine.state.value
                var baseI = -1; var dirE = 0.0; var dirN = 0.0; var chosenSign = 1.0
                for (i in idx.coerceIn(10, lats.size - 60) until minOf(lats.size - 40, idx + 400)) {
                    val lat0 = lats[i]; val lon0 = lons[i]; val cosLat = cos(Math.toRadians(lat0))
                    val dE = (lons[i] - lons[i - 5]) * cosLat; val dN = lats[i] - lats[i - 5]
                    val len = sqrt(dE * dE + dN * dN).coerceAtLeast(1e-12)
                    val uE = dE / len; val uN = dN / len
                    if (abs(uN) < 0.8) continue
                    for (sign in listOf(1.0, -1.0)) {
                        var ok = true
                        for (n in 0..7) {
                            val along = n * 3.0
                            val lat = lat0 + uN * (along / 111_320.0) + sign * uE * (27.0 / 111_320.0)
                            val lon = lon0 + uE * (along / (111_320.0 * cosLat)) - sign * uN * (27.0 / (111_320.0 * cosLat))
                            if (minDist(lat, lon, lats, lons) < 21.0) { ok = false; break }
                        }
                        if (ok) { baseI = i; dirE = uE; dirN = uN; chosenSign = sign; break }
                    }
                    if (baseI >= 0) break
                }
                assumeTrue("no straight off-route stretch", baseI >= 0)
                val lat0 = lats[baseI]; val lon0 = lons[baseI]; val cosLat = cos(Math.toRadians(lat0))
                val gateBefore = engine.rerouteGate.needsDeviation()
                Log.i(tag, "ON fixes=$fix gate=$gateBefore next=${before.nextStep?.kind}:${before.nextStep?.remainingDistance}")
                var last: Double? = before.nextStep?.remainingDistance
                var changes = 0
                var lastRem = Double.NaN
                for (n in 0..7) {
                    val along = n * 3.0
                    val lat = lat0 + dirN * (along / 111_320.0) + chosenSign * dirE * (27.0 / 111_320.0)
                    val lon = lon0 + dirE * (along / (111_320.0 * cosLat)) - chosenSign * dirN * (27.0 / (111_320.0 * cosLat))
                    engine.processLocation(lat, lon, 12.0, 5.0, System.currentTimeMillis() + (fix + n) * 1000L)
                    Thread.sleep(900)
                    val st = engine.state.value; val rem = st.nextStep?.remainingDistance
                    if (rem != null) lastRem = rem
                    Log.i(tag, "OFF n=$n kind=${st.nextStep?.kind} rem=$rem gate=${engine.rerouteGate.needsDeviation()} state=${st.isOffRoute}/${st.isRerouting}")
                    if (rem != null && rem != last) {
                        changes++
                        last = rem
                    }
                }
                val gateAfter = engine.rerouteGate.needsDeviation()
                Log.i(tag, "SUMMARY gate=$gateBefore->$gateAfter changes=$changes lastRem=$lastRem")
                assertTrue("gate was not entered/suppressed (gateAfter=$gateAfter)", !gateAfter)
                assertTrue("instruction distance kept updating while suppressed (changes=$changes, lastRem=$lastRem)", changes >= 2 && lastRem > 0.0)
            } finally { engine.stopNavigation() }
        } finally { c.close() }
    }
}
