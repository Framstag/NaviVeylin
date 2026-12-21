package com.naviveylin.route

import androidx.test.platform.app.InstrumentationRegistry
import com.framstag.libosmscout.client.InstalledMaps
import com.framstag.libosmscout.client.OSMScoutClient
import java.io.File

/**
 * Route candidates and points derived from the installed map databases (issue #130).
 *
 * The device suites used to hardcode a pair of Andorran or North-Rhine-Westphalian coordinates, so a
 * provisioned AVD holding any other routable region failed with "No routable node near start position"
 * — a routing verdict that reads like a code defect. The bounding box of each installed database is
 * what the app itself uses to pick a start-map viewport (`getDatabaseBoundingBox`), so the suites ask
 * the same source: a database whose box covers a known dense region keeps that region's proven pairs
 * (they carry the roundabouts and motorway corridors the cases look for), and any other routable
 * database gets a deterministic grid drawn from its own box.
 */
object RegionRoutes {

    data class Candidate(
        val name: String,
        val startLat: Double,
        val startLon: Double,
        val destLat: Double,
        val destLon: Double
    )

    data class Point(val name: String, val lat: Double, val lon: Double)

    /** Andorra pairs: the urban corridor along the CG-1 and the CG-3 north end. */
    private val andorra = listOf(
        Candidate("Andorra la Vella -> Escaldes-Engordany", 42.5075, 1.5218, 42.5110, 1.5400),
        Candidate("Andorra la Vella -> La Massana", 42.5075, 1.5218, 42.5450, 1.5150),
        Candidate("Andorra la Vella -> Encamp", 42.5075, 1.5218, 42.5360, 1.5830),
        Candidate("Andorra la Vella -> Sant Julià de Lòria", 42.5075, 1.5218, 42.4630, 1.4910),
        Candidate("Encamp -> Canillo", 42.5360, 1.5830, 42.5680, 1.6000),
        Candidate("Andorra la Vella -> Pas de la Casa", 42.5078, 1.5211, 42.5430, 1.7330)
    )

    /** North-Rhine-Westphalia pairs: the dense city and motorway network of NRW. */
    private val northRhineWestphalia = listOf(
        Candidate("Dortmund centre -> Dortmund north", 51.5136, 7.4653, 51.5400, 7.5000),
        Candidate("Dortmund Hbf -> Cologne Hbf", 51.5177, 7.4592, 50.9430, 6.9580),
        Candidate("Dortmund Hbf -> Bochum Hbf", 51.5177, 7.4592, 51.4785, 7.2260),
        Candidate("Dortmund Hbf -> Essen Hbf (motorway)", 51.5177, 7.4592, 51.4510, 7.0130),
        Candidate("short hop within Dortmund", 51.5136, 7.4653, 51.5200, 7.4700)
    )

    private val andorraAnchor = 42.5075 to 1.5218
    private val northRhineWestphaliaAnchor = 51.5136 to 7.4653

    fun mapDirs(): List<String> {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val mapsDir = File(context.filesDir, "maps")
        return InstalledMaps.findDatabaseDirectories(mapsDir.absolutePath, File(mapsDir, "basemap").absolutePath)
    }

    fun bboxes(client: OSMScoutClient): List<DoubleArray> =
        mapDirs().mapNotNull { dir ->
            val bbox = try {
                client.getDatabaseBoundingBox(dir)
            } catch (e: Exception) {
                null
            }
            bbox?.takeIf { it.size >= 4 && it[2] > it[0] && it[3] > it[1] }
        }

    fun candidates(client: OSMScoutClient): List<Candidate> {
        val result = mutableListOf<Candidate>()
        for (bbox in bboxes(client)) {
            if (covers(bbox, andorraAnchor.first, andorraAnchor.second)) result += andorra
            if (covers(bbox, northRhineWestphaliaAnchor.first, northRhineWestphaliaAnchor.second)) {
                result += northRhineWestphalia
            }
            val known = covers(bbox, andorraAnchor.first, andorraAnchor.second) ||
                covers(bbox, northRhineWestphaliaAnchor.first, northRhineWestphaliaAnchor.second)
            if (!known) result += grid(bbox)
        }
        return result.distinctBy { it.name }
    }

    fun covers(bbox: DoubleArray, lat: Double, lon: Double): Boolean =
        lat in bbox[0]..bbox[2] && lon in bbox[1]..bbox[3]

    /** A deterministic point well outside every installed bounding box. */
    fun outsidePoint(client: OSMScoutClient): Point {
        val boxes = bboxes(client)
        val first = boxes.firstOrNull() ?: DoubleArray(4).also { it[0] = 0.0; it[1] = 0.0; it[2] = 1.0; it[3] = 1.0 }
        var lat = (first[0] - 5.0).coerceIn(-80.0, 80.0)
        var lon = wrapLon(first[1] - 5.0)
        var attempts = 0
        while (boxes.any { covers(it, lat, lon) } && attempts < 10) {
            lat = (lat - 5.0).coerceIn(-80.0, 80.0)
            lon = wrapLon(lon - 5.0)
            attempts++
        }
        return Point("outside the installed map", lat, lon)
    }

    /**
     * Place-name queries that resolve in a known installed region, used by the search-result start case.
     * Unknown regions return an empty list so that case skips instead of matching nothing.
     */
    fun searchQueries(client: OSMScoutClient): List<String> {
        val boxes = bboxes(client)
        if (boxes.any { covers(it, andorraAnchor.first, andorraAnchor.second) }) {
            return listOf("Andorra la Vella")
        }
        if (boxes.any { covers(it, northRhineWestphaliaAnchor.first, northRhineWestphaliaAnchor.second) }) {
            return listOf("Dortmund Hbf", "Bochum", "Dortmund", "Essen", "Köln")
        }
        return emptyList()
    }

    private fun grid(bbox: DoubleArray): List<Candidate> {
        val minLat = bbox[0]
        val minLon = bbox[1]
        val spanLat = bbox[2] - minLat
        val spanLon = bbox[3] - minLon
        val result = mutableListOf<Candidate>()
        // A 3x3 grid of starts over the installed box, each paired with a short diagonal destination, so
        // at least one pair lands near a town; the order prefers shorter routes.
        val fractions = listOf(0.5, 0.25, 0.75)
        for (fy in fractions) {
            for (fx in fractions) {
                val lat = minLat + spanLat * fy
                val lon = minLon + spanLon * fx
                val dLat = spanLat * 0.03
                val dLon = spanLon * 0.03
                val name = "bbox start ${"%.2f".format(fy)},${"%.2f".format(fx)}"
                result += Candidate(name, lat, lon, lat + dLat, lon + dLon)
                result += Candidate(name + " (reverse)", lat, lon, lat - dLat, lon - dLon)
            }
        }
        return result
    }

    private fun wrapLon(lon: Double): Double {
        var value = lon
        while (value < -180.0) value += 360.0
        while (value > 180.0) value -= 360.0
        return value
    }
}
