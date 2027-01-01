package com.naviveylin.auto.navigation

import android.graphics.Bitmap
import androidx.car.app.model.CarIcon
import androidx.car.app.model.Distance
import androidx.car.app.navigation.model.LaneDirection
import androidx.car.app.navigation.model.Maneuver
import androidx.core.graphics.drawable.IconCompat
import com.framstag.libosmscout.client.LaneTurn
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
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import com.naviveylin.auto.R
import com.naviveylin.auto.host.testCarContext

@RunWith(RobolectricTestRunner::class)
class NavigationTemplateMapperTest {

    private val testIcon: CarIcon by lazy {
        CarIcon.Builder(
            IconCompat.createWithBitmap(Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888))
        ).build()
    }

    private val resolver: StringResolver by lazy { testCarContext().stringResolver() }

    private fun instr(distance: Double, type: TurnType, street: String) =
        stepOf(distance, type, street, "desc", "short")

    /**
     * A published step that carries its own leg — the quantity a route-description row states since
     * change `share-route-rows-in-core` (a row's distance is the run into its manoeuvre, not the
     * distance from the route's start).
     */
    private fun instrWithLeg(leg: Double, type: TurnType, street: String) =
        stepOf(
            distanceTo = leg,
            legDistance = leg,
            turnType = type,
            streetName = street,
            description = "desc",
            shortDescription = "short"
        )

    // --- maneuverTypeFromTurnType ---

    @Test
    fun maneuverType_left() {
        assertEquals(Maneuver.TYPE_TURN_NORMAL_LEFT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.LEFT))
    }

    @Test
    fun maneuverType_right() {
        assertEquals(Maneuver.TYPE_TURN_NORMAL_RIGHT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.RIGHT))
    }

    @Test
    fun maneuverType_sharpLeft() {
        assertEquals(Maneuver.TYPE_TURN_SHARP_LEFT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.SHARP_LEFT))
    }

    @Test
    fun maneuverType_sharpRight() {
        assertEquals(Maneuver.TYPE_TURN_SHARP_RIGHT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.SHARP_RIGHT))
    }

    @Test
    fun maneuverType_slightLeft() {
        assertEquals(Maneuver.TYPE_TURN_SLIGHT_LEFT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.SLIGHTLY_LEFT))
    }

    @Test
    fun maneuverType_slightRight() {
        assertEquals(Maneuver.TYPE_TURN_SLIGHT_RIGHT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.SLIGHTLY_RIGHT))
    }

    @Test
    fun maneuverType_straight() {
        assertEquals(Maneuver.TYPE_STRAIGHT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.STRAIGHT_ON))
    }

    @Test
    fun maneuverType_roundaboutEnter() {
        assertEquals(Maneuver.TYPE_ROUNDABOUT_ENTER_CW,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.ROUNDABOUT_ENTER))
    }

    @Test
    fun maneuverType_roundaboutLeave() {
        assertEquals(Maneuver.TYPE_ROUNDABOUT_EXIT_CW,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.ROUNDABOUT_LEAVE))
    }

    @Test
    fun maneuverType_depart() {
        assertEquals(Maneuver.TYPE_DEPART,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.START))
    }

    @Test
    fun maneuverType_destination() {
        assertEquals(Maneuver.TYPE_DESTINATION,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.TARGET_REACHED))
    }

    @Test
    fun maneuverType_unknownDefaultsToStraight() {
        assertEquals(Maneuver.TYPE_STRAIGHT,
            NavigationTemplateMapper.maneuverTypeFromTurnType(TurnType.MOTORWAY_ENTER))
    }

    // --- laneDirectionShapeFromLaneTurn ---

    @Test
    fun laneShape_left() {
        assertEquals(LaneDirection.SHAPE_NORMAL_LEFT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.LEFT))
    }

    @Test
    fun laneShape_right() {
        assertEquals(LaneDirection.SHAPE_NORMAL_RIGHT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.RIGHT))
    }

    @Test
    fun laneShape_straight() {
        assertEquals(LaneDirection.SHAPE_STRAIGHT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.STRAIGHT_ON))
    }

    @Test
    fun laneShape_sharpLeft() {
        assertEquals(LaneDirection.SHAPE_SHARP_LEFT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.SHARP_LEFT))
    }

    @Test
    fun laneShape_sharpRight() {
        assertEquals(LaneDirection.SHAPE_SHARP_RIGHT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.SHARP_RIGHT))
    }

    @Test
    fun laneShape_slightLeft() {
        assertEquals(LaneDirection.SHAPE_SLIGHT_LEFT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.SLIGHTLY_LEFT))
    }

    @Test
    fun laneShape_slightRight() {
        assertEquals(LaneDirection.SHAPE_SLIGHT_RIGHT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.SLIGHTLY_RIGHT))
    }

    @Test
    fun laneShape_mergeLeft() {
        assertEquals(LaneDirection.SHAPE_SLIGHT_LEFT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.MERGE_TO_LEFT))
    }

    @Test
    fun laneShape_mergeRight() {
        assertEquals(LaneDirection.SHAPE_SLIGHT_RIGHT,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.MERGE_TO_RIGHT))
    }

    @Test
    fun laneShape_nullDefaultsToUnknown() {
        assertEquals(LaneDirection.SHAPE_UNKNOWN,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(null))
    }

    @Test
    fun laneShape_unknownDefaultsToUnknown() {
        assertEquals(LaneDirection.SHAPE_UNKNOWN,
            NavigationTemplateMapper.laneDirectionShapeFromLaneTurn(LaneTurn.UNKNOWN))
    }

    // --- roundDistanceMeters (spec: auto/navigation-view — distance display) ---

    @Test
    fun roundDistanceMeters_showsActualValueUpTo50() {
        assertEquals(0.0, NavigationTemplateMapper.roundDistanceMeters(0.0), 0.01)
        assertEquals(45.0, NavigationTemplateMapper.roundDistanceMeters(45.0), 0.01)
        assertEquals(50.0, NavigationTemplateMapper.roundDistanceMeters(50.0), 0.01)
    }

    @Test
    fun roundDistanceMeters_multiplesOf50Between50And1km() {
        assertEquals(150.0, NavigationTemplateMapper.roundDistanceMeters(137.0), 0.01)
        assertEquals(100.0, NavigationTemplateMapper.roundDistanceMeters(124.0), 0.01)
        assertEquals(200.0, NavigationTemplateMapper.roundDistanceMeters(180.0), 0.01)
        assertEquals(1000.0, NavigationTemplateMapper.roundDistanceMeters(999.0), 0.01)
    }

    @Test
    fun roundDistanceMeters_oneDecimalAbove1km() {
        assertEquals(1200.0, NavigationTemplateMapper.roundDistanceMeters(1234.0), 0.01)
        assertEquals(1400.0, NavigationTemplateMapper.roundDistanceMeters(1350.0), 0.01)
        assertEquals(4300.0, NavigationTemplateMapper.roundDistanceMeters(4321.0), 0.01)
    }

    @Test
    fun distanceForDisplay_usesMetersBelow1kmAndKmAbove() {
        val meters = NavigationTemplateMapper.distanceForDisplay(350.0)
        assertEquals(350.0, meters.displayDistance, 0.01)
        assertEquals(Distance.UNIT_METERS, meters.displayUnit)

        val km = NavigationTemplateMapper.distanceForDisplay(16800.0)
        assertEquals(16.8, km.displayDistance, 0.01)
        assertEquals(Distance.UNIT_KILOMETERS, km.displayUnit)

        val edge = NavigationTemplateMapper.distanceForDisplay(999.0)
        assertEquals(1.0, edge.displayDistance, 0.01)
        assertEquals(Distance.UNIT_KILOMETERS, edge.displayUnit)
    }

    // --- stepForInstruction / lanes / routingInfo (spec: auto/navigation-view) ---

    @Test
    fun stepForInstruction_setsManeuverRoadAndCue() {
        val step = NavigationTemplateMapper.stepForStep(
            instr(350.0, TurnType.LEFT, "Main St"), testIcon, resolver = resolver
        )
        assertEquals(Maneuver.TYPE_TURN_NORMAL_LEFT, step.maneuver!!.type)
        assertEquals("Main St", step.road.toString())
        // The cue carries the car-compact target because the icon already draws the direction
        // (spec: auto/navigation-view — The car step keeps only what its icon cannot say).
        assertEquals("Main St", step.cue.toString())
    }

    @Test
    fun stepForInstruction_hidesBlankStreet() {
        val step = NavigationTemplateMapper.stepForStep(
            instr(100.0, TurnType.RIGHT, ""), testIcon, resolver = resolver
        )
        assertNull(step.road)
        assertEquals("Turn right", step.cue.toString())
    }

    @Test
    fun `the car cue carries no passing clause`() {
        // The place the route passes is drawn as the route POI map label, so the cue is the compact
        // target alone (spec: `route-poi-label` — No instruction surface carries the passing place).
        val step = NavigationTemplateMapper.stepForStep(
            instr(350.0, TurnType.LEFT, "Hauptstraße"), testIcon, resolver = resolver
        )

        assertEquals("Hauptstraße", step.cue.toString())
        assertFalse(step.cue.toString().contains("pass", ignoreCase = true))
    }

    /** A motorway change onto [to], the manoeuvre a signposted destination exists for. */
    private fun motorwayChangeStep(
        destination: String? = "München",
        to: String = "A8",
        distance: Double = 350.0
    ) =
        RouteStep().apply {
            kind = RouteStep.Kind.MOTORWAY_CHANGE
            remainingDistance = distance
            distanceFromStart = distance
            motorwayChange = RouteStep.MotorwayChange().apply {
                from = RouteStep.Name("", "A3")
                this.to = RouteStep.Name("", to)
                move = TurnType.RIGHT
            }
            this.destination = destination
        }

    /** A motorway leave off [from], the manoeuvre an exit's sign names. */
    private fun motorwayLeaveStep(
        destination: String? = "Essen-Zentrum",
        from: String = "A40"
    ) =
        RouteStep().apply {
            kind = RouteStep.Kind.MOTORWAY_LEAVE
            remainingDistance = 350.0
            distanceFromStart = 350.0
            motorwayLeave = RouteStep.MotorwayLeave().apply {
                this.from = RouteStep.Name("", from)
                move = TurnType.RIGHT
            }
            this.destination = destination
        }

    @Test
    fun `a motorway leave's cue carries the destination`() {
        // The exit's sign reaches the driver through the cue, because the routing card draws no road
        // line; the road keeps it for the clusters that do (spec: auto/navigation-view — The
        // instruction cue carries the whole instruction).
        val step = NavigationTemplateMapper.stepForStep(
            motorwayLeaveStep(), testIcon, resolver = resolver
        )

        assertEquals("→ Essen-Zentrum", step.cue.toString())
        assertEquals("→ Essen-Zentrum", step.road.toString())
    }

    @Test
    fun `the current motorway step's cue carries the destination`() {
        // The cue carries the ref and the signposted destination, worded by the same `:core`
        // function the phone overlay reads (spec: auto/navigation-view — The instruction cue
        // carries the whole instruction).
        val step = NavigationTemplateMapper.stepForStep(
            motorwayChangeStep(), testIcon, resolver = resolver
        )

        assertEquals("A8 → München", step.cue.toString())
        assertEquals("A8 → München", step.road.toString())
    }

    @Test
    fun `a motorway change's road still names the target`() {
        // The road is host-optional but not optional to set: a cluster reads it and has no cue.
        val step = NavigationTemplateMapper.stepForStep(
            motorwayChangeStep(), testIcon, resolver = resolver
        )

        assertEquals("A8 → München", step.road.toString())
    }

    @Test
    fun `the next motorway step's cue carries its own destination`() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(
                motorwayChangeStep("München", "A8", distance = 350.0),
                motorwayChangeStep("Nürnberg", "A9", distance = 900.0)
            )
        )

        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!

        assertEquals("A8 → München", info.currentStep!!.road.toString())
        assertEquals("A9 → Nürnberg", info.nextStep!!.road.toString())
        assertEquals("A8 → München", info.currentStep!!.cue.toString())
        assertEquals("A9 → Nürnberg", info.nextStep!!.cue.toString())
    }

    @Test
    fun `a motorway step without a destination keeps the bare reference`() {
        val step = NavigationTemplateMapper.stepForStep(
            motorwayChangeStep(destination = null), testIcon, resolver = resolver
        )

        assertEquals("A8", step.cue.toString())
        assertEquals("A8", step.road.toString())
    }

    @Test
    @Config(qualifiers = "de")
    fun stepForInstruction_cueIsGermanOnGermanLocale() {
        val step = NavigationTemplateMapper.stepForStep(
            instr(350.0, TurnType.LEFT, "Hauptstraße"), testIcon, resolver = resolver
        )
        assertEquals("Hauptstraße", step.cue.toString())
        assertEquals("Hauptstraße", step.road.toString())
    }

    @Test
    fun `a roundabout exit maneuver carries the exit number`() {
        // spec: auto/navigation-view - A roundabout exit uses the number-bearing host maneuver
        val instruction = roundaboutLeave(exit = 3)
        val step = NavigationTemplateMapper.stepForStep(
            instruction, testIcon, resolver = resolver
        )
        assertEquals(3, step.maneuver!!.roundaboutExitNumber)
    }

    // --- the number-bearing roundabout maneuver (spec: auto/navigation-view) ---

    private fun roundaboutLeave(
        exit: Int,
        clockwise: Boolean = true,
        street: String = "Bahnhofstraße",
        distanceFromStart: Double = 350.0
    ) = stepOf(
        350.0, 12.0, 350.0, TurnType.ROUNDABOUT_LEAVE, street,
        "Take exit $exit onto $street", "Exit $exit",
        0.0, TurnType.STRAIGHT_ON, "", "",
        exit, clockwise, 0, distanceFromStart
    )

    @Test
    fun `a known exit ordinal selects a number-bearing maneuver type`() {
        assertEquals(
            Maneuver.TYPE_ROUNDABOUT_ENTER_AND_EXIT_CW,
            NavigationTemplateMapper.maneuverTypeForStep(roundaboutLeave(exit = 3))
        )
    }

    @Test
    fun `an unknown exit ordinal builds a step instead of throwing`() {
        // A number-bearing type with no number is rejected by the host builder, so the fallback has to
        // stay on the numberless type and supply the app's own glyph.
        val instruction = roundaboutLeave(exit = 0)
        val step = NavigationTemplateMapper.stepForStep(
            instruction, testIcon, resolver = resolver
        )

        assertEquals(Maneuver.TYPE_ROUNDABOUT_EXIT_CW, step.maneuver!!.type)
        assertEquals(0, step.maneuver!!.roundaboutExitNumber)
        assertNotNull(step.maneuver!!.icon)
    }

    @Test
    fun `a roundabout exit asks the host for the number as well as our icon`() {
        // Both are supplied: the exit number for the host's own glyph, and our numbered icon, because
        // which of the two the driver sees is host behaviour no test here can observe.
        val step = NavigationTemplateMapper.stepForStep(
            roundaboutLeave(exit = 3), testIcon, resolver = resolver
        )

        assertEquals(3, step.maneuver!!.roundaboutExitNumber)
        assertSame(testIcon, step.maneuver!!.icon)
    }

    @Test
    fun `a counter-clockwise roundabout uses the counter-clockwise type`() {
        assertEquals(
            Maneuver.TYPE_ROUNDABOUT_ENTER_AND_EXIT_CCW,
            NavigationTemplateMapper.maneuverTypeForStep(roundaboutLeave(exit = 3, clockwise = false))
        )
        val enter = stepOf(100.0, TurnType.ROUNDABOUT_ENTER, "Ring", "Enter roundabout", "Roundabout")
        assertEquals(
            Maneuver.TYPE_ROUNDABOUT_ENTER_CW,
            NavigationTemplateMapper.maneuverTypeForStep(enter)
        )
        val enterCcw = stepOf(
            100.0, 0.0, 0.0, TurnType.ROUNDABOUT_ENTER, "Ring", "Enter roundabout", "Roundabout",
            0.0, TurnType.STRAIGHT_ON, "", "", 0, false, 0
        )
        assertEquals(
            Maneuver.TYPE_ROUNDABOUT_ENTER_CCW,
            NavigationTemplateMapper.maneuverTypeForStep(enterCcw)
        )
    }

    @Test
    fun `current and next steps carry different exit numbers`() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(
                roundaboutLeave(exit = 3),
                roundaboutLeave(exit = 1, street = "Marktplatz", distanceFromStart = 700.0)
            )
        )
        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!

        assertEquals(3, info.currentStep!!.maneuver!!.roundaboutExitNumber)
        assertEquals(1, info.nextStep!!.maneuver!!.roundaboutExitNumber)
    }

    @Test
    fun `the host-numbered roundabout keeps the shared cue text`() {
        // The label stays at parity with the phone; only the glyph's source differs.
        val step = NavigationTemplateMapper.stepForStep(
            roundaboutLeave(exit = 3), testIcon, resolver = resolver
        )

        // The cue drops the exit ordinal the icon already draws when the exit names a target.
        assertEquals(Maneuver.TYPE_ROUNDABOUT_ENTER_AND_EXIT_CW, step.maneuver!!.type)
        assertEquals("Bahnhofstraße", step.cue.toString())
    }

    @Test
    fun laneFromTurn_marksRecommended() {
        val recommended = NavigationTemplateMapper.laneFromTurn(LaneTurn.LEFT, true)
        assertEquals(LaneDirection.SHAPE_NORMAL_LEFT, recommended.directions[0].shape)
        assertTrue(recommended.directions[0].isRecommended)

        val plain = NavigationTemplateMapper.laneFromTurn(LaneTurn.RIGHT, false)
        assertFalse(plain.directions[0].isRecommended)
    }

    @Test
    fun routingInfoFromState_setsCurrentAndNextStep() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 1,
            steps = listOf(
                instr(0.0, TurnType.START, "Start St"),
                instr(800.0, TurnType.LEFT, "Main St"),
                instr(900.0, TurnType.RIGHT, "Elm St")
            )
        )
        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!
        assertEquals(800.0, info.currentDistance!!.displayDistance, 0.01)
        assertEquals("Main St", info.currentStep!!.road.toString())
        // Next-next turn is the step after the current one.
        assertEquals("Elm St", info.nextStep!!.road.toString())
    }

    @Test
    fun `the next step is the following manoeuvre, not the next route node`() {
        // The step list carries one entry per described route node (route census on device:
        // steps=501, rows=34), so the entry after the current step is a name/way-type node far more
        // often than it is a turn. The host's next-step row is the following *manoeuvre*.
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(
                instr(1000.0, TurnType.LEFT, "Main St"),
                informativeNode(1050.0, "Hauptstraße"),
                instr(1100.0, TurnType.RIGHT, "Elm St")
            )
        )

        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!

        assertEquals("Main St", info.currentStep!!.road.toString())
        assertEquals("Elm St", info.nextStep!!.road.toString())
        assertEquals(Maneuver.TYPE_TURN_NORMAL_RIGHT, info.nextStep!!.maneuver!!.type)
    }

    @Test
    fun `the exit ordinal of the following manoeuvre is on the next step`() {
        // Before the ring is entered the driver must already read which exit the route takes.
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(
                stepOf(
                    distanceTo = 400.0, turnType = TurnType.ROUNDABOUT_ENTER,
                    streetName = "Kreisverkehr", distanceFromStart = 1000.0
                ),
                informativeNode(1010.0, "Ringstraße"),
                stepOf(
                    distanceTo = 300.0, turnType = TurnType.ROUNDABOUT_LEAVE,
                    streetName = "Bahnhofstraße", roundaboutExitNumber = 2,
                    distanceFromStart = 1035.0
                )
            )
        )

        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!

        assertEquals(2, info.nextStep!!.maneuver!!.roundaboutExitNumber)
        assertEquals("Bahnhofstraße", info.nextStep!!.road.toString())
    }

    @Test
    fun routingInfoFromState_prefersLiveNextInstructionDistance() {
        // The native engine re-emits the current instruction with an updated
        // distance on every position update; the instructions list is frozen
        // at route start. The live value must win, or the displayed distance
        // freezes after the first turn.
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(
                instr(0.0, TurnType.START, "Start St"),
                instr(800.0, TurnType.LEFT, "Main St")
            ),
            nextStep = stepOf(
                distanceTo = 350.0, turnType = TurnType.LEFT,
                streetName = "Main St", distanceFromStart = 800.0
            )
        )
        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!
        assertEquals(350.0, info.currentDistance!!.displayDistance, 0.01)
        assertEquals("Main St", info.currentStep!!.road.toString())
    }

    @Test
    fun routingInfoFromState_rendersArrivalAsDestinationStep() {
        // The arrival instruction now carries the real remaining distance
        // (spec: auto/navigation-view — step distance not frozen at zero):
        // it must render as a destination maneuver with that distance, not an
        // empty step.
        val arrive = stepOf(
            250.0, TurnType.TARGET_REACHED, "", "Arrive", "Arrive"
        )
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(instr(100.0, TurnType.LEFT, "Home St"), arrive),
            nextStep = arrive
        )
        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!
        assertEquals(Maneuver.TYPE_DESTINATION, info.currentStep!!.maneuver!!.type)
        assertEquals(250.0, info.currentDistance!!.displayDistance, 0.01)
    }

    @Test
    fun routingInfoFromState_noNextStepWhenLast() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(instr(100.0, TurnType.LEFT, "Main St"))
        )
        val info = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!
        assertNull(info.nextStep)
    }

    @Test
    fun routingInfoFromState_nullWhenNotNavigating() {
        assertNull(
            NavigationTemplateMapper.routingInfoFromState(
                NavigationState(), { testIcon }, includeLanes = true, resolver = resolver
            )
        )
    }

    @Test
    fun routingInfoFromState_attachesLanesWhenEnabled() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(instr(350.0, TurnType.LEFT, "Main St")),
            laneCount = 2,
            laneSuggested = true,
            laneSuggestedFrom = 0,
            laneSuggestedTo = 0,
            laneTurns = listOf(LaneTurn.LEFT, LaneTurn.STRAIGHT_ON)
        )
        val withLanes = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = true, laneImageFor = { _, _ -> testIcon },
            resolver = resolver
        )!!
        assertEquals(2, withLanes.currentStep!!.lanes.size)
        assertTrue(withLanes.currentStep!!.lanes[0].directions[0].isRecommended)
        assertFalse(withLanes.currentStep!!.lanes[1].directions[0].isRecommended)
        assertNotNull(withLanes.currentStep!!.lanesImage)

        val withoutLanes = NavigationTemplateMapper.routingInfoFromState(
            state, { testIcon }, includeLanes = false, resolver = resolver
        )!!
        assertTrue(withoutLanes.currentStep!!.lanes.isEmpty())
    }

    @Test
    fun instructionsFromCurrentStep_dropsStepsBeforeCurrent() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 1,
            steps = listOf(
                instr(1000.0, TurnType.START, "Start St"),
                instr(800.0, TurnType.LEFT, "Main St"),
                instr(200.0, TurnType.RIGHT, "Elm St")
            )
        )
        val remaining = NavigationTemplateMapper.stepsFromCurrentStep(state)
        assertEquals(listOf("Main St", "Elm St"), remaining.map { streetNameOf(it) })
    }

    @Test
    fun routeDescriptionRows_orderTitleAndCurrentMark() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 1,
            steps = listOf(
                instrWithLeg(0.0, TurnType.START, "Start St"),
                instrWithLeg(800.0, TurnType.LEFT, "Main St"),
                instrWithLeg(200.0, TurnType.RIGHT, "Elm St")
            )
        )
        val rows = NavigationTemplateMapper.routeDescriptionRows(testCarContext(), state)
        assertEquals(2, rows.size)
        assertTrue(rows[0].isCurrent)
        assertFalse(rows[1].isCurrent)
        assertEquals("800 m · Main St", rows[0].title)
        assertEquals("200 m · Elm St", rows[1].title)
        assertEquals(TurnType.RIGHT, rows[1].turnType)
    }

    @Test
    fun routeDescriptionRows_fallsBackToShortDescription() {
        val state = NavigationState(
            isNavigating = true,
            currentStepIndex = 0,
            steps = listOf(instrWithLeg(500.0, TurnType.LEFT, ""))
        )
        val rows = NavigationTemplateMapper.routeDescriptionRows(testCarContext(), state)
        assertEquals("500 m · Turn left", rows[0].title)
    }

    // --- hasStateChanged ---

    @Test
    fun hasStateChanged_returnsTrueForNullOldState() {
        assertTrue(NavigationTemplateMapper.hasStateChanged(null, NavigationState()))
    }

    @Test
    fun hasStateChanged_returnsFalseForIdenticalState() {
        val state = NavigationState(isNavigating = true, remainingDistance = 1000.0)
        assertFalse(NavigationTemplateMapper.hasStateChanged(state, state))
    }

    @Test
    fun hasStateChanged_detectsNavigatingChange() {
        val old = NavigationState(isNavigating = false)
        val new = NavigationState(isNavigating = true)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsDistanceChange() {
        val old = NavigationState(remainingDistance = 1000.0)
        val new = NavigationState(remainingDistance = 500.0)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsRemainingDistanceAcrossTheDisplayedBucket() {
        // The ETA card shows the rounded remaining distance (50 m steps below 1 km,
        // 100 m above), so the template is rebuilt when that displayed number changes — not
        // for every metre of progress.
        val old = NavigationState(remainingDistance = 1000.0)
        val new = NavigationState(remainingDistance = 1100.0)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_ignoresASubBucketRemainingDistanceChange() {
        val old = NavigationState(remainingDistance = 1000.0)
        val new = NavigationState(remainingDistance = 999.4)
        assertFalse(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    // --- rebuild bound: the distance is compared as the host displays it ---

    @Test
    fun hasStateChanged_ignoresAStepDistanceChangeInsideTheDisplayedBucket() {
        // 505 m and 520 m both display as 500 m: rebuilding for the sub-bucket change
        // would send the host a new template (and a new lane image) per GPS update
        // (spec: car-host-fault-isolation — Bounded host-facing traffic while not visible).
        val old = NavigationState(isNavigating = true, nextStep = instr(505.0, TurnType.LEFT, "Main St"))
        val new = NavigationState(isNavigating = true, nextStep = instr(520.0, TurnType.LEFT, "Main St"))
        assertFalse(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsAStepDistanceChangeAcrossTheDisplayedBucket() {
        val old = NavigationState(isNavigating = true, nextStep = instr(505.0, TurnType.LEFT, "Main St"))
        val new = NavigationState(isNavigating = true, nextStep = instr(560.0, TurnType.LEFT, "Main St"))
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_ignoresASubBucketChangeOverOneKilometre() {
        val old = NavigationState(isNavigating = true, nextStep = instr(2_010.0, TurnType.LEFT, "Main St"))
        val new = NavigationState(isNavigating = true, nextStep = instr(2_040.0, TurnType.LEFT, "Main St"))
        assertFalse(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun displayedDistanceBucket_isAbsentWithoutACurrentStep() {
        assertEquals(-1L, NavigationTemplateMapper.displayedDistanceBucket(null))
        assertEquals(-1L, NavigationTemplateMapper.displayedDistanceBucket(Double.NaN))
    }

    @Test
    fun displayedDistanceBucket_followsTheDisplayedRounding() {
        assertEquals(
            NavigationTemplateMapper.displayedDistanceBucket(505.0),
            NavigationTemplateMapper.displayedDistanceBucket(520.0)
        )
        assertNotEquals(
            NavigationTemplateMapper.displayedDistanceBucket(505.0),
            NavigationTemplateMapper.displayedDistanceBucket(560.0)
        )
        assertEquals(
            NavigationTemplateMapper.displayedDistanceBucket(2_010.0),
            NavigationTemplateMapper.displayedDistanceBucket(2_040.0)
        )
        assertNotEquals(
            NavigationTemplateMapper.displayedDistanceBucket(2_010.0),
            NavigationTemplateMapper.displayedDistanceBucket(2_100.0)
        )
    }

    @Test
    fun displayedDistanceBucket_clampsNegativeDistances() {
        assertEquals(
            NavigationTemplateMapper.displayedDistanceBucket(0.0),
            NavigationTemplateMapper.displayedDistanceBucket(-5.0)
        )
    }

    @Test
    fun hasStateChanged_detectsReroutingChange() {
        val old = NavigationState(isRerouting = false)
        val new = NavigationState(isRerouting = true)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsLaneCountChange() {
        val old = NavigationState(laneCount = 2)
        val new = NavigationState(laneCount = 3)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_ignoresASubMinuteArrivalEstimateChange() {
        // The ETA card renders the arrival as a clock time at the displayed minute, so two
        // estimates inside one displayed minute cannot change the template — the engine re-emits
        // the estimate on every position update.
        val old = NavigationState(etaMillis = 1_700_000_000_000)
        val new = NavigationState(etaMillis = 1_700_000_030_000)
        assertFalse(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsAnArrivalEstimateChangeAcrossTheDisplayedMinute() {
        val old = NavigationState(etaMillis = 1_700_000_000_000)
        val new = NavigationState(etaMillis = 1_700_000_060_000)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsNextInstructionBecomingNull() {
        val old = NavigationState(
            nextStep = stepOf(
                100.0, com.framstag.libosmscout.client.TurnType.LEFT,
                "Main St", "Turn left into Main St", "Turn left"
            )
        )
        val new = NavigationState(nextStep = null)
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsNextInstructionAppearing() {
        val old = NavigationState(nextStep = null)
        val new = NavigationState(
            nextStep = stepOf(
                100.0, com.framstag.libosmscout.client.TurnType.LEFT,
                "Main St", "Turn left into Main St", "Turn left"
            )
        )
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    @Test
    fun hasStateChanged_detectsNextInstructionDescriptionChange() {
        val old = NavigationState(
            nextStep = stepOf(
                100.0, com.framstag.libosmscout.client.TurnType.LEFT,
                "Main St", "Turn left into Main St", "Turn left"
            )
        )
        val new = NavigationState(
            nextStep = stepOf(
                100.0, com.framstag.libosmscout.client.TurnType.RIGHT,
                "Elm St", "Turn right into Elm St", "Turn right"
            )
        )
        assertTrue(NavigationTemplateMapper.hasStateChanged(old, new))
    }

    // --- off-route instruction panel (spec: `auto/off-route-indicator`) ---

    private fun offRouteState(
        isOffRoute: Boolean = true,
        isRerouting: Boolean = false,
        calculation: com.naviveylin.core.guidance.RouteCalculation? = null
    ) = NavigationState(
        isNavigating = true,
        isOffRoute = isOffRoute,
        isRerouting = isRerouting,
        calculation = calculation,
        currentStepIndex = 0,
        steps = listOf(
            instr(800.0, TurnType.LEFT, "Main St"),
            instr(900.0, TurnType.RIGHT, "Elm St")
        ),
        nextStep = instr(800.0, TurnType.LEFT, "Main St")
    )

    private fun routingInfo(state: NavigationState) = NavigationTemplateMapper.routingInfoFromState(
        state, { testIcon }, includeLanes = false, resolver = resolver
    )!!

    @Test
    fun theOffRouteStateReplacesTheManoeuvreCue() {
        val info = routingInfo(offRouteState())
        val current = info.currentStep!!

        assertEquals(
            "the panel states the condition",
            resolver.get(R.string.off_route_panel_cue),
            current.cue.toString()
        )
        assertNull("no road the vehicle is not on", current.road)
        assertNotEquals(
            "and never the manoeuvre it has already missed",
            "Turn left",
            current.cue.toString()
        )
        assertEquals(
            "the distance shown is the next manoeuvre's, not the missed step's 800 m",
            900.0,
            info.currentDistance!!.displayDistance,
            0.01
        )
    }

    @Test
    fun theNextStepSurvivesTheOffRouteState() {
        val info = routingInfo(offRouteState())

        assertEquals("Elm St", info.nextStep!!.road.toString())
        assertEquals(Maneuver.TYPE_TURN_NORMAL_RIGHT, info.nextStep!!.maneuver!!.type)
    }

    @Test
    fun aCalculationInFlightLeavesThePanelInTheOffRouteState() {
        val info = routingInfo(
            offRouteState(
                isRerouting = true,
                calculation = com.naviveylin.core.guidance.RouteCalculation(
                    token = 1L, destLat = 52.5, destLon = 13.4, percent = 40
                )
            )
        )

        assertEquals(
            resolver.get(R.string.off_route_panel_cue),
            info.currentStep!!.cue.toString()
        )
        assertEquals("Elm St", info.nextStep!!.road.toString())
    }

    @Test
    fun theManoeuvreCueReturnsWhenBackOnRoute() {
        val info = routingInfo(offRouteState(isOffRoute = false))

        assertEquals("Main St", info.currentStep!!.road.toString())
        assertNotEquals(
            "the panel describes the route again",
            resolver.get(R.string.off_route_panel_cue),
            info.currentStep!!.cue.toString()
        )
    }

    @Test
    fun noOffRouteStateWithoutNavigation() {
        assertNull(
            NavigationTemplateMapper.routingInfoFromState(
                offRouteState().copy(isNavigating = false),
                { testIcon },
                includeLanes = false,
                resolver = resolver
            )
        )
    }

    @Test
    fun `the car cue keeps only the target street the icon cannot draw`() {
        val step = NavigationTemplateMapper.stepForStep(
            instr(350.0, TurnType.LEFT, "Hauptstraße"), testIcon, resolver = resolver
        )

        assertEquals("Hauptstraße", step.cue.toString())
        assertEquals("Hauptstraße", step.road.toString())
    }

    @Test
    fun `the car cue writes a motorway destination with an arrow`() {
        val step = NavigationTemplateMapper.stepForStep(
            motorwayChangeStep(), testIcon, resolver = resolver
        )

        assertEquals("A8 → München", step.cue.toString())
        assertEquals("A8 → München", step.road.toString())
    }

    @Test
    fun `the car cue drops the roundabout exit ordinal when the exit names a target`() {
        val step = NavigationTemplateMapper.stepForStep(
            roundaboutLeave(exit = 3), testIcon, resolver = resolver
        )

        assertEquals("Bahnhofstraße", step.cue.toString())
    }

    @Test
    fun `the car cue keeps the exit ordinal when the exit names no target`() {
        val step = NavigationTemplateMapper.stepForStep(
            roundaboutLeave(exit = 3, street = ""), testIcon, resolver = resolver
        )

        assertEquals("Exit 3", step.cue.toString())
    }
}
