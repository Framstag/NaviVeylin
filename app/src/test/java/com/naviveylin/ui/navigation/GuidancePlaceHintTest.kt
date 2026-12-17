package com.naviveylin.ui.navigation

import android.content.Context
import android.graphics.Bitmap
import androidx.car.app.model.CarIcon
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.core.graphics.drawable.IconCompat
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.RouteStep
import com.framstag.libosmscout.client.TurnType
import com.naviveylin.auto.navigation.NavigationTemplateMapper
import com.naviveylin.core.guidance.ManoeuvreLabels
import com.naviveylin.core.guidance.isDataOnly
import com.naviveylin.core.guidance.manoeuvreFromStep
import com.naviveylin.core.guidance.passedPlaceFrom
import com.naviveylin.core.guidance.routeRows
import com.naviveylin.core.platform.stringResolver
import com.naviveylin.test.ComposeSandboxRule
import com.naviveylin.test.stepOf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The instruction names the place the route passes (spec: `auto-navigation-hints` — An instruction names
 * what the manoeuvre passes; `guidelines/UI.md` §6).
 *
 * The record arrives end to end already: the router attaches a `POIAtRoute` to the node it sits beside,
 * the step collector publishes it as `RouteStep.poi`, and the guidance copy keeps it — but no surface read
 * it, so the driver got the manoeuvre and the street only. These cases assert the two surfaces the one
 * `:core` value reaches: the phone card's third line and the car's instruction cue, worded by
 * `ManoeuvreLabels.passing` so a leg that passes nothing adds no clause, and the place itself never
 * becomes a manoeuvre or a row.
 */
@RunWith(RobolectricTestRunner::class)
class GuidancePlaceHintTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    private val resolver = ApplicationProvider.getApplicationContext<Context>().stringResolver()

    private val icon: CarIcon by lazy {
        CarIcon.Builder(
            IconCompat.createWithBitmap(Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888))
        ).build()
    }

    /**
     * A facts-only step carrying the record the router attached — the shape
     * `RouteStepCollector::OnPOIAtRoute` publishes (`step.kind` INFORMATIVE, `step.poi` filled).
     */
    private fun placeStep(atMeters: Double, place: String): RouteStep = RouteStep().apply {
        kind = RouteStep.Kind.INFORMATIVE
        distanceFromStart = atMeters
        poi = RouteStep.Poi().apply {
            name = RouteStep.Name(place, "")
            distance = atMeters
        }
    }

    private val turn = stepOf(900.0, TurnType.LEFT, "Hauptstraße")

    private val route = listOf(placeStep(300.0, "Bahnhof"), turn)

    @Test
    fun aTurnNamesThePlaceItPasses() {
        // The leg that ends at the turn carries the record: one selection, in `:core`.
        assertEquals("Bahnhof", passedPlaceFrom(route, turn))

        // The phone's third line — the same wording the car's cue carries.
        val clause = ManoeuvreLabels.passing(resolver, passedPlaceFrom(route, turn))
        assertEquals("passing Bahnhof", clause)
        composeRule.setContent { NextTurnOverlay(step = turn, routeSteps = route) }
        composeRule.onNodeWithTag("nextTurnPassedPlace").assertIsDisplayed()
        composeRule.onNodeWithText("passing Bahnhof").assertIsDisplayed()

        // The car's instruction text.
        val cue = NavigationTemplateMapper.stepForStep(
            step = turn,
            icon = icon,
            resolver = resolver,
            passedPlace = passedPlaceFrom(route, turn)
        ).cue.toString()
        assertEquals("Turn left into Hauptstraße passing Bahnhof", cue)

        // The guard: the place is a fact, so it never becomes a manoeuvre nor a row of the list.
        assertTrue(isDataOnly(manoeuvreFromStep(route[0])))
        assertEquals(1, routeRows(route).size)
    }

    @Test
    fun aTurnPassingNothingCarriesNoClause() {
        val bare = listOf(turn)

        assertNull(passedPlaceFrom(bare, turn))

        composeRule.setContent { NextTurnOverlay(step = turn, routeSteps = bare) }
        composeRule.onNodeWithTag("nextTurnPassedPlace").assertDoesNotExist()

        // Byte for byte today's cue: no clause, and no dangling preposition.
        val cue = NavigationTemplateMapper.stepForStep(
            step = turn,
            icon = icon,
            resolver = resolver,
            passedPlace = passedPlaceFrom(bare, turn)
        ).cue.toString()
        assertEquals("Turn left into Hauptstraße", cue)
    }
}
