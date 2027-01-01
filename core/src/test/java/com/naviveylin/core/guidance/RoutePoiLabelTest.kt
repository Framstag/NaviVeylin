package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The route POI label the map draws for the named place the route passes (spec: `route-poi-label` — The
 * route POI label names the next named place ahead; spec: `route-poi-label` — The route POI label shows
 * only in the last ten seconds before passing).
 *
 * Plain JUnit: the selection and the window are pure `:core` code over the published steps and the live
 * navigation state, so no Robolectric and no JNI stub is involved.
 */
class RoutePoiLabelTest {

    private fun named(distanceFromStart: Double, name: String, lat: Double = 48.1, lon: Double = 11.5) =
        RouteStep().apply {
            kind = RouteStep.Kind.INFORMATIVE
            this.distanceFromStart = distanceFromStart
            this.lat = lat
            this.lon = lon
            poi = RouteStep.Poi().apply {
                this.name = RouteStep.Name().apply { this.name = name }
            }
        }

    private fun unnamed(distanceFromStart: Double) = RouteStep().apply {
        kind = RouteStep.Kind.INFORMATIVE
        this.distanceFromStart = distanceFromStart
    }

    /** The vehicle sits at [along] metres of the route: the live step's remaining distance is the gap. */
    private fun vehicleAt(
        along: Double,
        stepDistanceFromStart: Double = along + 50.0,
        speedKmH: Double = 50.0,
        legDistance: Double = 100.0,
        legTime: Double = 20.0,
        navigating: Boolean = true,
        offRoute: Boolean = false,
        rerouting: Boolean = false,
        route: List<RouteStep> = emptyList()
    ): NavigationState {
        val current = RouteStep().apply {
            kind = RouteStep.Kind.TURN
            this.distanceFromStart = stepDistanceFromStart
            this.legDistance = legDistance
            this.legTime = legTime
            remainingDistance = stepDistanceFromStart - along
        }
        return NavigationState(
            isNavigating = navigating,
            currentStepIndex = 0,
            nextStep = current,
            steps = listOf(current) + route,
            currentSpeedKmH = speedKmH,
            isOffRoute = offRoute,
            isRerouting = rerouting
        )
    }

    @Test
    fun `the next named POI ahead is selected`() {
        val state = vehicleAt(
            along = 1000.0,
            speedKmH = 50.0,
            route = listOf(named(1100.0, "Bahnhof"), named(1300.0, "Markt"))
        )

        val labels = routePoiLabels(state)

        assertEquals(1, labels.size)
        assertEquals("Bahnhof", labels.single().name)
        assertEquals(1100.0, labels.single().alongRouteOffset, 0.0)
    }

    @Test
    fun `no named POI ahead yields no label`() {
        val state = vehicleAt(
            along = 1000.0,
            route = listOf(unnamed(1050.0), unnamed(1100.0))
        )

        assertTrue(routePoiLabels(state).isEmpty())
    }

    @Test
    fun `a passed POI is never selected`() {
        val passed = named(900.0, "Rathaus")
        val ahead = named(1100.0, "Bahnhof")

        val both = vehicleAt(along = 1000.0, route = listOf(passed, ahead))
        assertEquals(listOf("Bahnhof"), routePoiLabels(both).map { it.name })

        val onlyPassed = vehicleAt(along = 1000.0, route = listOf(passed))
        assertTrue(routePoiLabels(onlyPassed).isEmpty())
    }

    @Test
    fun `the label shows within ten seconds of the POI`() {
        // 100 m at 50 km/h (13.89 m/s) is 7.2 s before the POI.
        val state = vehicleAt(along = 1000.0, speedKmH = 50.0, route = listOf(named(1100.0, "Bahnhof")))

        assertEquals(1, routePoiLabels(state).size)
    }

    @Test
    fun `the label is hidden before the window`() {
        // 500 m at 50 km/h is 36 s before the POI.
        val state = vehicleAt(along = 1000.0, speedKmH = 50.0, route = listOf(named(1500.0, "Bahnhof")))

        assertTrue(routePoiLabels(state).isEmpty())
    }

    @Test
    fun `a stop falls back to the planned leg speed`() {
        // A standing vehicle: the leg plans 100 m in 20 s, so the POI 100 m ahead is 20 s away.
        val slowLeg = vehicleAt(
            along = 1000.0,
            speedKmH = 0.0,
            legDistance = 100.0,
            legTime = 20.0,
            route = listOf(named(1100.0, "Bahnhof"))
        )
        assertTrue(routePoiLabels(slowLeg).isEmpty())

        // The same standing vehicle on a leg that plans 100 m in 5 s: the POI is 5 s away.
        val fastLeg = vehicleAt(
            along = 1000.0,
            speedKmH = 0.0,
            legDistance = 100.0,
            legTime = 5.0,
            route = listOf(named(1100.0, "Bahnhof"))
        )
        assertEquals(1, routePoiLabels(fastLeg).size)
    }

    @Test
    fun `the label hides once the vehicle has passed`() {
        val state = vehicleAt(along = 1100.0, speedKmH = 50.0, route = listOf(named(1100.0, "Bahnhof")))

        assertTrue(routePoiLabels(state).isEmpty())
    }

    @Test
    fun `no label while off route or rerouting`() {
        val route = listOf(named(1100.0, "Bahnhof"))

        assertTrue(routePoiLabels(vehicleAt(along = 1000.0, offRoute = true, route = route)).isEmpty())
        assertTrue(routePoiLabels(vehicleAt(along = 1000.0, rerouting = true, route = route)).isEmpty())
        assertTrue(routePoiLabels(vehicleAt(along = 1000.0, navigating = false, route = route)).isEmpty())
    }
}
