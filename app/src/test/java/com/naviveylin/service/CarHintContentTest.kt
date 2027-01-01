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
                ManoeuvreLabel.TURN_INTO -> "${args[0]} into ${args[1]}"
                ManoeuvreLabel.CAR_DESTINATION -> "→ ${args[0]}"
                ManoeuvreLabel.CAR_TARGET_DESTINATION -> "${args[0]} → ${args[1]}"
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

    @Test
    fun `the hint carries no passing clause`() {
        // The place the leg passes is drawn as the route POI map label, so the hint's primary text is
        // the compact target alone (spec: `route-poi-label` — No instruction surface carries the
        // passing place).
        val state = NavigationState(
            isNavigating = true,
            nextStep = instruction(),
            steps = listOf(instruction()),
            remainingDistance = 12_400.0,
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Hauptstrasse", hint?.title)
        assertTrue(hint?.title?.contains("pass", ignoreCase = true) != true)
    }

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
    fun aMotorwayLeavesTitleCarriesTheSignpostedDestination() {
        // The exit's sign is what tells two exits of one junction apart; the icon already draws the
        // direction, so the title carries only the destination and the secondary text keeps distance
        // and arrival time (spec: `auto-navigation-hints` — The car hint names the signposted
        // destination).
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayLeave(),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("→ Essen-Zentrum", hint?.title)
        assertEquals("450 m · 14:32", hint?.text)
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

        assertEquals("Hauptstrasse", hint?.title)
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
    fun aMotorwayChangesTitleCarriesTheSignpostedDestination() {
        // The hint's primary title carries the motorway and the signposted destination with an arrow;
        // the direction the icon already draws is dropped, so a motorway fork no longer reads as two
        // identical "Keep right" hints (spec: `auto-navigation-hints` — The car hint names the
        // signposted destination).
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayChange(destination = "München"),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("A8 → München", hint?.title)
        assertEquals("450 m · 14:32", hint?.text)
    }

    @Test
    fun aMotorwayChangeWithoutADestinationNamesTheMotorwayReference() {
        // With no signposted destination record the title is the motorway reference alone, and the
        // secondary text stays distance and arrival time.
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayChange(destination = null),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("A8", hint?.title)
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
        assertEquals("500 m", hint?.text)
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
    fun thePhoneWordingIsUnchangedWhileTheCarTitleIsCompact() {
        // The phone wording stays byte-identical; only the car's compact title drops the direction
        // the icon draws (spec: `turn-instruction-localization` — Shared resources for phone and
        // Auto; `auto-navigation-view` — The car step keeps only what its icon cannot say).
        val cases = listOf(
            Triple(instruction(), "Turn left into Hauptstrasse", "Hauptstrasse"),
            Triple(instruction(turnType = TurnType.RIGHT, streetName = "Ringstrasse"), "Turn right into Ringstrasse", "Ringstrasse"),
            Triple(instruction(turnType = TurnType.START, streetName = ""), "Start", "Start")
        )

        for ((case, phone, car) in cases) {
            val state = NavigationState(isNavigating = true, nextStep = case)
            val carTitle = NavigationNotificationContentFormatter.carHint(
                state, resolver, etaClock = { "14:32" }, locale = Locale.US
            )?.title
            val onScreen = ManoeuvreLabels.description(resolver, manoeuvreFromStep(case))

            assertEquals("phone wording stays unchanged", phone, onScreen)
            assertEquals("car title is the compact target", car, carTitle)
        }
    }

    @Test
    fun theCarHintTitleIsTheCompactTargetAndNotTheDirection() {
        val state = NavigationState(
            isNavigating = true,
            nextStep = instruction(),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("Hauptstrasse", hint?.title)
        assertEquals("250 m · 14:32", hint?.text)
    }

    @Test
    fun aMotorwayDestinationIsWordedInThePrimaryTitleWithAnArrow() {
        val state = NavigationState(
            isNavigating = true,
            nextStep = motorwayChange(destination = "München"),
            etaMillis = 1_700_000_000_000L
        )

        val hint = NavigationNotificationContentFormatter.carHint(
            state, resolver, etaClock = { "14:32" }, locale = Locale.US
        )

        assertEquals("A8 → München", hint?.title)
        assertEquals("450 m · 14:32", hint?.text)
    }

    @Test
    fun theSecondaryTextOmitsAnUnknownArrivalTime() {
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
        assertEquals("500 m", hint?.text)
    }
}
