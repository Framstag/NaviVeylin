package com.naviveylin.core.guidance

import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType
import com.naviveylin.core.R
import com.naviveylin.core.platform.stringRes
import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * The car's compact wording (spec: `auto/navigation-view` — The car step keeps only what its icon
 * cannot say; spec: `turn-instruction-localization` — The car compact wording is a separate
 * `:core` resource set). Plain JUnit — the builder is context-free and the resolver is a fake over
 * the English and German string sets.
 */
class CarCompactLabelsTest {

    private class FakeResolver(private val strings: Map<Int, String>) : StringResolver {
        override fun get(resId: Int, vararg args: Any): String {
            val template = strings[resId] ?: error("no string for resId $resId")
            return if (args.isEmpty()) template else String.format(template, *args)
        }

        override fun get(label: ManoeuvreLabel, vararg args: Any): String = get(label.stringRes, *args)
    }

    private val en = FakeResolver(ENGLISH)
    private val de = FakeResolver(GERMAN)

    private fun manoeuvre(
        kind: RouteStep.Kind,
        move: TurnType? = null,
        name: String? = null,
        ref: String? = null,
        destination: String? = null,
        exit: Int? = null,
        motorwayTo: String? = null
    ) = Manoeuvre(
        kind = kind,
        move = move,
        roundaboutExit = exit,
        clockwise = null,
        motorwayFrom = null,
        motorwayTo = motorwayTo,
        name = name,
        ref = ref,
        destination = destination,
        typeName = null,
        lat = 0.0,
        lon = 0.0,
        legDistanceMeters = 0.0,
        legTimeSeconds = 0.0,
        databaseId = 0L,
        pathObjectOffset = 0L,
        nodeIndex = 0L
    )

    @Test
    fun `the cue keeps only the target street the icon cannot draw`() {
        val turn = manoeuvre(RouteStep.Kind.TURN, move = TurnType.LEFT, name = "Hauptstraße")

        assertEquals("Hauptstraße", CarCompactLabels.cue(en, turn))
        assertEquals("Hauptstraße", CarCompactLabels.cue(de, turn))
    }

    @Test
    fun `the car compact wording carries no passing clause`() {
        // The place the leg passes is the route POI map label, never a clause of the compact wording
        // (spec: `route-poi-label` — No instruction surface carries the passing place).
        val turn = manoeuvre(RouteStep.Kind.TURN, move = TurnType.LEFT, name = "Hauptstraße")

        assertEquals("Hauptstraße", CarCompactLabels.cue(en, turn))
        assertEquals("Hauptstraße", CarCompactLabels.cue(de, turn))
    }

    @Test
    fun `a motorway target and signposted destination use a plain arrow`() {
        val change = manoeuvre(
            RouteStep.Kind.MOTORWAY_CHANGE,
            move = TurnType.RIGHT,
            motorwayTo = "A8",
            destination = "München"
        )

        assertEquals("A8 → München", CarCompactLabels.cue(en, change))
        assertEquals("A8 → München", CarCompactLabels.cue(de, change))
    }

    @Test
    fun `a signposted destination with no target keeps only the arrow`() {
        val leave = manoeuvre(RouteStep.Kind.MOTORWAY_LEAVE, destination = "Essen-Zentrum")

        assertEquals("→ Essen-Zentrum", CarCompactLabels.cue(en, leave))
    }

    @Test
    fun `a roundabout exit with a target drops the ordinal and without one keeps it`() {
        val withTarget = manoeuvre(
            RouteStep.Kind.ROUNDABOUT_LEAVE, name = "Bahnhofstraße", exit = 3
        )
        val withoutTarget = manoeuvre(RouteStep.Kind.ROUNDABOUT_LEAVE, exit = 3)

        assertEquals("Bahnhofstraße", CarCompactLabels.cue(en, withTarget))
        assertEquals("Exit 3", CarCompactLabels.cue(en, withoutTarget))
        assertEquals("Ausfahrt 3", CarCompactLabels.cue(de, withoutTarget))
    }

    @Test
    fun `a manoeuvre that names nothing falls back to its short wording`() {
        val turn = manoeuvre(RouteStep.Kind.TURN, move = TurnType.LEFT)

        assertEquals("Turn left", CarCompactLabels.cue(en, turn))
        assertEquals("Links abbiegen", CarCompactLabels.cue(de, turn))
    }

    private companion object {
        private val ENGLISH = mapOf(
            R.string.nav_start to "Start",
            R.string.nav_arrive to "Arrive",
            R.string.nav_roundabout to "Roundabout",
            R.string.nav_exit_roundabout to "Exit %1\$d",
            R.string.nav_enter_motorway to "Enter motorway",
            R.string.nav_leave_motorway to "Leave motorway",
            R.string.nav_turn_left to "Turn left",
            R.string.nav_turn_right to "Turn right",
            R.string.nav_straight_on to "Straight on",
            R.string.nav_car_destination to "→ %1\$s",
            R.string.nav_car_target_destination to "%1\$s → %2\$s"
        )

        private val GERMAN = mapOf(
            R.string.nav_start to "Start",
            R.string.nav_arrive to "Ankunft",
            R.string.nav_roundabout to "Kreisverkehr",
            R.string.nav_exit_roundabout to "Ausfahrt %1\$d",
            R.string.nav_enter_motorway to "Auf Autobahn auffahren",
            R.string.nav_leave_motorway to "Autobahn verlassen",
            R.string.nav_turn_left to "Links abbiegen",
            R.string.nav_turn_right to "Rechts abbiegen",
            R.string.nav_straight_on to "Geradeaus",
            R.string.nav_car_destination to "→ %1\$s",
            R.string.nav_car_target_destination to "%1\$s → %2\$s"
        )
    }
}
