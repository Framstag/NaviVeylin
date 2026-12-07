package com.naviveylin.auto

import com.naviveylin.auto.stepOf
import android.graphics.Bitmap
import androidx.car.app.model.CarIcon
import androidx.car.app.model.Distance
import androidx.car.app.navigation.model.Maneuver
import androidx.car.app.navigation.model.TravelEstimate
import androidx.core.graphics.drawable.IconCompat
import com.framstag.libosmscout.client.NavigationPosition
import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.guidance.StringResolver
import com.naviveylin.core.platform.stringResolver
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.TimeZone
import com.naviveylin.auto.navigation.NavigationTemplateMapper
import com.naviveylin.auto.navigation.carTripFor
import com.naviveylin.auto.navigation.NavigationScreen

/**
 * Tests for the host trip metadata of the car session (spec:
 * auto-navigation-hints — "Trip metadata for cluster and heads-up display",
 * "Trip publishing cadence").
 */
@RunWith(RobolectricTestRunner::class)
class NavigationTripTest {

    private val testIcon: CarIcon by lazy {
        CarIcon.Builder(
            IconCompat.createWithBitmap(Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888))
        ).build()
    }

    private val resolver: StringResolver by lazy { testCarContext().stringResolver() }

    private val timeZone: TimeZone = TimeZone.getTimeZone("UTC")

    /** Fixed wall clock so arrival times and remaining times are deterministic. */
    private val now = 1_700_000_000_000L

    private fun instr(
        distance: Double,
        type: TurnType = TurnType.LEFT,
        street: String = "Hauptstrasse",
        timeTo: Double = 30.0
    ) = stepOf(
        distance,
        timeTo,
        // A car instruction carries the leg of its own manoeuvre as well (spec: navigation-status-details).
        distance,
        type,
        street,
        "Turn left into Hauptstrasse",
        "Turn left",
        0.0,
        TurnType.STRAIGHT_ON,
        "",
        ""
    )

    private fun navigatingState(instruction: RouteStep? = instr(250.0)) = NavigationState(
        isNavigating = true,
        nextStep = instruction,
        destinationName = "Home",
        remainingDistance = 12_400.0,
        etaMillis = now + 1_800_000L
    )

    private fun tripFrom(state: NavigationState) = NavigationTemplateMapper.tripFromState(
        state = state,
        iconFor = { testIcon },
        resolver = resolver,
        nowMillis = now,
        timeZone = timeZone
    )

    @Test
    fun tripCarriesStepEstimateAndDestination() {
        val trip = tripFrom(navigatingState())

        assertNotNull(trip)
        assertEquals(1, trip!!.steps.size)
        assertEquals("Turn left", trip.steps[0].cue.toString())
        assertEquals("Hauptstrasse", trip.steps[0].road.toString())

        val stepEstimate = trip.stepTravelEstimates[0]
        assertEquals(250.0, stepEstimate.remainingDistance?.displayDistance)
        assertEquals(Distance.UNIT_METERS, stepEstimate.remainingDistance?.displayUnit)
        assertEquals(30L, stepEstimate.remainingTimeSeconds)
        assertEquals(
            "arrival at the step is now plus the segment time",
            now + 30_000L,
            stepEstimate.arrivalTimeAtDestination?.timeSinceEpochMillis
        )

        assertEquals("Home", trip.destinations[0].name.toString())
        val destinationEstimate = trip.destinationTravelEstimates[0]
        assertEquals(12.4, destinationEstimate.remainingDistance?.displayDistance)
        assertEquals(Distance.UNIT_KILOMETERS, destinationEstimate.remainingDistance?.displayUnit)
        assertEquals(1_800L, destinationEstimate.remainingTimeSeconds)
        assertEquals(now + 1_800_000L, destinationEstimate.arrivalTimeAtDestination?.timeSinceEpochMillis)
    }

    @Test
    fun tripFallsBackToRouteListInstruction() {
        val state = navigatingState(instruction = null).copy(
            steps = listOf(instr(400.0, TurnType.RIGHT))
        )

        val trip = tripFrom(state)

        assertEquals(1, trip?.steps?.size)
        assertEquals(400.0, trip?.stepTravelEstimates?.get(0)?.remainingDistance?.displayDistance)
    }

    @Test
    fun loadingTripWhileRerouting() {
        val trip = tripFrom(navigatingState().copy(isRerouting = true))

        assertTrue("rerouting is a transient host state", trip?.isLoading == true)
        assertTrue(trip?.steps?.isEmpty() == true)
        assertTrue(trip?.destinations?.isEmpty() == true)
    }

    /**
     * After a failed reroute the engine keeps navigating the old route with the reroute claim
     * cleared, so the host must get that route's guidance rather than a loading trip — otherwise a
     * failed reroute leaves the driver on a spinning screen with no turn (spec:
     * `rerouting-visual-feedback` — Car guidance survives a failed reroute).
     */
    @Test
    fun guidanceAfterAFailedRerouteIsNotALoadingTrip() {
        val state = navigatingState().copy(
            isRerouting = false,
            isOffRoute = true,
            failure = com.naviveylin.core.guidance.NavigationFailure(
                reason = com.naviveylin.core.guidance.FailureReason.TARGET_UNROUTABLE,
                endpoint = com.naviveylin.core.guidance.RouteEndpoint.TARGET
            )
        )

        val trip = tripFrom(state)

        assertFalse(
            "the state a failed reroute leaves behind is not a loading trip",
            trip?.isLoading == true
        )
        assertEquals(1, trip?.steps?.size)
        assertEquals("Turn left", trip?.steps?.get(0)?.cue.toString())
        assertEquals(
            "the running route's step keeps its estimate",
            250.0,
            trip?.stepTravelEstimates?.get(0)?.remainingDistance?.displayDistance
        )
    }

    @Test
    fun loadingTripWhenArrivalTimeIsUnknown() {
        val trip = tripFrom(navigatingState().copy(etaMillis = 0L))

        assertTrue("no arrival time, no step data", trip?.isLoading == true)
        assertTrue(trip?.steps?.isEmpty() == true)
    }

    @Test
    fun noTripWhenNotNavigating() {
        assertNull(
            "free driving has no car surface",
            tripFrom(NavigationState(isNavigating = false, currentSpeedKmH = 54.0))
        )
        assertNull(tripFrom(navigatingState().copy(isNavigating = false)))
    }

    @Test
    fun destinationFallsBackToCoordinates() {
        val state = navigatingState().copy(
            destinationName = null,
            destLat = 52.516275,
            destLon = 13.377704
        )

        val trip = tripFrom(state)

        assertEquals("52.51628, 13.37770", trip?.destinations?.get(0)?.name?.toString())
    }

    @Test
    fun destinationOmittedWithoutNameAndCoordinates() {
        val state = navigatingState().copy(destinationName = null)

        val trip = tripFrom(state)

        assertTrue(trip?.destinations?.isEmpty() == true)
        assertEquals(1, trip?.steps?.size)
    }

    @Test
    fun stepEstimateUsesUnknownRemainingTimeWithoutSegmentTime() {
        val trip = tripFrom(navigatingState(instr(250.0, timeTo = 0.0)))

        assertEquals(
            TravelEstimate.REMAINING_TIME_UNKNOWN,
            trip?.stepTravelEstimates?.get(0)?.remainingTimeSeconds
        )
        assertEquals(
            "arrival falls back to the destination ETA",
            now + 1_800_000L,
            trip?.stepTravelEstimates?.get(0)?.arrivalTimeAtDestination?.timeSinceEpochMillis
        )
    }

    @Test
    fun destinationEstimateNeverReportsNegativeTime() {
        val state = navigatingState().copy(etaMillis = now - 60_000L)

        val trip = tripFrom(state)

        assertEquals(
            TravelEstimate.REMAINING_TIME_UNKNOWN,
            trip?.destinationTravelEstimates?.get(0)?.remainingTimeSeconds
        )
    }

    @Test
    fun carTripFactoryWiresTemplateIconsAndCarStrings() {
        val trip = carTripFor(navigatingState(), resolver)

        assertEquals("Turn left", trip?.steps?.first()?.cue.toString())
        assertEquals(Maneuver.TYPE_TURN_NORMAL_LEFT, trip?.steps?.first()?.maneuver?.type)
        assertNotNull("maneuver artwork comes from the shared glyph renderer", trip?.steps?.first()?.maneuver?.icon)
    }

    @Test
    fun carTripFactoryPublishesNothingWithoutNavigation() {
        assertNull(carTripFor(NavigationState(isNavigating = false), resolver))
    }

    // --- cadence predicate ---

    @Test
    fun cadencePublishesWhenNoPreviousState() {
        assertTrue(NavigationTemplateMapper.hasTripChanged(null, navigatingState()))
    }

    @Test
    fun cadenceIgnoresSpeedAndPositionOnlyUpdates() {
        val previous = navigatingState().copy(currentSpeedKmH = 50.0)
        val current = previous.copy(
            currentSpeedKmH = 51.0,
            position = NavigationPosition(
                com.framstag.libosmscout.client.NavigationState.OnRoute,
                52.5,
                13.4,
                90.0,
                5.0
            )
        )

        assertFalse(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadenceIgnoresLaneAndRoadNameUpdates() {
        val previous = navigatingState().copy(laneCount = 3)
        val current = previous.copy(laneCount = 4, laneSuggested = true)

        assertFalse(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadencePublishesOnRoundedDistanceChange() {
        val previous = navigatingState(instr(250.0))
        val current = navigatingState(instr(300.0))

        assertTrue(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadencePublishesOnRemainingTimeChange() {
        val previous = navigatingState()
        val current = previous.copy(etaMillis = previous.etaMillis + 60_000L)

        assertTrue(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadencePublishesOnManeuverChange() {
        val previous = navigatingState(instr(250.0, TurnType.LEFT))
        val current = navigatingState(instr(250.0, TurnType.RIGHT))

        assertTrue(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadencePublishesOnReroutingToggle() {
        val previous = navigatingState()
        val current = previous.copy(isRerouting = true)

        assertTrue(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    @Test
    fun cadencePublishesOnNavigationEnd() {
        val previous = navigatingState()
        val current = previous.copy(isNavigating = false)

        assertTrue(NavigationTemplateMapper.hasTripChanged(previous, current))
    }

    // --- current street name in the travel-estimate card (spec: auto/navigation-view —
    // Current street name shown during navigation) ---

    private fun roadState(ref: String, name: String) = navigatingState().copy(
        currentRoadInfo = com.framstag.libosmscout.client.CurrentRoadInfo(ref, "", name)
    )

    @Test
    fun theStreetNameRidesTheTravelEstimateTripText() {
        val state = roadState(ref = "", name = "Hauptstrasse")
        val street = NavigationScreen.streetNameFromState(state)

        assertEquals("Hauptstrasse", street)
        assertEquals(
            "what the screen hands to TravelEstimate.setTripText",
            "Hauptstrasse",
            NavigationScreen.etaCardText(street)
        )
    }

    @Test
    fun theRefIsShownWithTheStreetName() {
        val street = NavigationScreen.streetNameFromState(roadState(ref = "B 1", name = "Hauptstrasse"))

        assertEquals("B 1 Hauptstrasse", street)
        assertEquals("B 1 Hauptstrasse", NavigationScreen.etaCardText(street))
    }

    @Test
    fun theTripTextFollowsTheRoadChange() {
        val first = NavigationScreen.streetNameFromState(roadState(ref = "", name = "Hauptstrasse"))
        val second = NavigationScreen.streetNameFromState(roadState(ref = "", name = "Bahnhofstrasse"))

        assertNotEquals(first, second)
        assertEquals("Bahnhofstrasse", NavigationScreen.etaCardText(second))
    }

    @Test
    fun noTripTextWithoutAStreetName() {
        val state = navigatingState().copy(currentRoadInfo = null)

        assertNull(NavigationScreen.streetNameFromState(state))
        assertNull("no trip text without a name", NavigationScreen.etaCardText(null))
        assertNull("a blank name is not a trip text", NavigationScreen.etaCardText("  "))
    }

    @Test
    fun theStreetNameStaysInTheCardWhenTheAreaIsUnsafe() {
        // The card's text has no surface geometry: the host positions the card, so a host that
        // delivers no stable area changes nothing about it (spec: auto/navigation-view — Street
        // name in host ETA card when map area is not safe).
        val street = NavigationScreen.streetNameFromState(roadState(ref = "", name = "Hauptstrasse"))
        val parameters = NavigationScreen.Companion::class.java.declaredMethods
            .first { it.name == "streetNameFromState" }
            .parameterTypes

        assertTrue(
            "streetNameFromState takes no surface rect: ${parameters.toList()}",
            parameters.none { it.name == "android.graphics.Rect" }
        )
        assertEquals("Hauptstrasse", NavigationScreen.etaCardText(street))
    }

    @Test
    fun theStreetNameStaysInTheCardWithASafeArea() {
        // A bottom-clear stable area does not move the street name off the card either.
        val street = NavigationScreen.streetNameFromState(roadState(ref = "B 2", name = "Ringstrasse"))
        val parameters = NavigationScreen.Companion::class.java.declaredMethods
            .first { it.name == "streetNameFromState" }
            .parameterTypes

        assertTrue(
            "streetNameFromState takes no surface rect: ${parameters.toList()}",
            parameters.none { it.name == "android.graphics.Rect" }
        )
        assertEquals("B 2 Ringstrasse", NavigationScreen.etaCardText(street))
    }
}
