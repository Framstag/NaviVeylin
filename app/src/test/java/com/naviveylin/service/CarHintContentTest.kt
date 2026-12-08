package com.naviveylin.service

import com.naviveylin.test.stepOf
import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType
import com.naviveylin.core.guidance.NavigationState
import com.naviveylin.core.R
import com.naviveylin.core.guidance.ManoeuvreLabel
import com.naviveylin.core.guidance.StringResolver
import com.naviveylin.core.guidance.stringResolver
import com.naviveylin.core.guidance.ManoeuvreLabels
import com.naviveylin.core.guidance.manoeuvreFromStep
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.Locale

/**
 * Tests for the car-screen hint content of the ongoing notification
 * (spec: auto-navigation-hints — "Car hint content", "No car surface for free
 * driving"). Plain JUnit: the formatter stays Android-free, the string
 * resolver is faked.
 */
class CarHintContentTest {

    private val resolver: StringResolver = stringResolver(
        byId = { resId, args ->
            when (resId) {
                R.string.nav_hint_neutral -> "Navigation active"
                R.string.nav_hint_distance_eta -> "${args[0]} · ${args[1]}"
                else -> "res:$resId"
            }
        },
        byLabel = { label, args ->
            when (label) {
                ManoeuvreLabel.TURN_LEFT -> "Turn left"
                ManoeuvreLabel.TURN_RIGHT -> "Turn right"
                ManoeuvreLabel.STRAIGHT_ON -> "Straight on"
                ManoeuvreLabel.KEEP_RIGHT -> "Keep right"
                ManoeuvreLabel.TOWARDS -> "towards ${args[0]}"
                ManoeuvreLabel.START -> "Start"
                ManoeuvreLabel.LEAVE_MOTORWAY -> "Leave motorway"
                ManoeuvreLabel.KEEP_ONTO -> "Keep onto ${args[0]}"
                ManoeuvreLabel.ENTER_ONTO -> "Enter ${args[0]}"
                ManoeuvreLabel.TURN_INTO -> "Turn into ${args[0]}"
                else -> error("no wording for $label")
            }
        }
    )

    private fun instruction(
        turnType: TurnType = TurnType.LEFT,
        streetName: String = "Hauptstrasse",
        description: String = "Turn left into Hauptstrasse",
        shortDescription: String = "Turn left",
        distanceTo: Double = 250.0
    ) = stepOf(distanceTo, turnType, streetName, description, shortDescription)

    /** A motorway change onto the A8, the manoeuvre a signposted destination exists for. */
    private fun motorwayChange(destination: String? = "München") = RouteStep().apply {
        kind = RouteStep.Kind.MOTORWAY_CHANGE
        remainingDistance = 450.0
        motorwayChange = RouteStep.MotorwayChange().apply {
            from = RouteStep.Name("", "A3")
            to = RouteStep.Name("", "A8")
            move = TurnType.RIGHT
        }
        this.destination = destination
    }

    private fun motorwayLeave(destination: String? = "Essen-Zentrum") = RouteStep().apply {
        kind = RouteStep.Kind.MOTORWAY_LEAVE
        remainingDistance = 450.0
        motorwayLeave = RouteStep.MotorwayLeave().apply {
            from = RouteStep.Name("", "A40")
            move = TurnType.RIGHT
        }
        this.destination = destination
    }

    @Test
    fun aMotorwayLeavesSecondaryTextCarriesTheSignpostedDestination() {
        // The exit's sign is what tells two exits of one junction apart, and the hint words it through
        // the same gate the overlay and the car's target street use (spec: `auto-navigation-hints` —
        // The car hint names the signposted destination).
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayLeave(),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Leave motorway", hint?.title)
        assertEquals("450 m · 14:32 · towards Essen-Zentrum", hint?.text)
    }

    @Test
    fun instructionIsThePrimaryCarText() {
        val state = NavigationState(
            isNavigating = true,
            nextStep = instruction(),
            destinationName = "Home",
            remainingDistance = 12_400.0,
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Turn left", hint?.title)
        assertEquals("250 m · 14:32", hint?.text)
        assertEquals(TurnType.LEFT, hint?.turnType)
    }

    @Test
    fun maneuverWithoutStreetNameKeepsInstructionWording() {
        val state = NavigationState(
            isNavigating = true,
            nextStep = instruction(
                streetName = "",
                description = "Turn left",
                shortDescription = "Turn left"
            ),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Turn left", hint?.title)
        assertTrue("no street composition expected", hint?.title?.contains("into") == false)
    }

    @Test
    fun aMotorwayChangesSecondaryTextCarriesTheSignpostedDestination() {
        // The hint's primary text stays the manoeuvre; the destination joins the secondary text so a
        // motorway fork stops reading as two identical "Keep right" hints (spec:
        // `auto-navigation-hints` — The car hint names the signposted destination).
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayChange(destination = "München"),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Keep right", hint?.title)
        assertEquals("450 m · 14:32 · A8 towards München", hint?.text)
    }

    @Test
    fun aMotorwayChangeWithoutADestinationKeepsTodaysSecondaryText() {
        // Every other hint is byte-identical to what it showed before the clause existed.
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayChange(destination = null),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Keep right", hint?.title)
        assertEquals("450 m · 14:32", hint?.text)
    }

    @Test
    fun neutralHintWhileNoManeuverIsKnown() {
        val state = NavigationState(
            isNavigating = true,
            isRerouting = true,
            remainingDistance = 500.0,
            etaMillis = 0L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Navigation active", hint?.title)
        assertEquals("500 m · --:--", hint?.text)
        assertNull("no maneuver, no icon", hint?.turnType)
    }

    @Test
    fun neutralHintWhenInstructionsListHasNoCurrentEntry() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 4,
            steps = emptyList(),
            remainingDistance = 1_200.0
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Navigation active", hint?.title)
        assertNull(hint?.turnType)
    }

    @Test
    fun noCarHintWhileFreeDriving() {
        val state = NavigationState(isNavigating = false, currentSpeedKmH = 54.0)

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertNull("free driving has no car surface", hint)
    }

    @Test
    fun carTitleMatchesOnScreenNextTurnText() {
        // The car hint and the phone overlay word a manoeuvre from the same builder, so the two
        // cannot disagree — that is what the retired text comparison used to check by hand
        // (spec: `turn-instruction-localization` — one wording for both variants).
        val cases = listOf(
            instruction(),
            instruction(turnType = TurnType.RIGHT, streetName = "Ringstrasse"),
            instruction(turnType = TurnType.START, streetName = "")
        )

        for (case in cases) {
            val state = NavigationState(isNavigating = true, nextStep = case)
            val carTitle = NavigationNotificationContentFormatter.carHint(
                state, resolver, etaClock = { "14:32" }, locale = Locale.US
            )?.title
            val onScreen = ManoeuvreLabels.short(resolver, manoeuvreFromStep(case))

            assertEquals("car hint title must equal the on-screen next-turn text", onScreen, carTitle)
        }
    }
}
