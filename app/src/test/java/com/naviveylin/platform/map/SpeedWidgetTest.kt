package com.naviveylin.platform.map

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import com.naviveylin.test.ComposeSandboxRule
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapoverlay.SpeedWidget
import com.naviveylin.mapoverlay.isSpeedOverLimit
import com.naviveylin.mapoverlay.speedBadgeContainerColor
import com.naviveylin.mapoverlay.speedBadgeTextColor
import com.naviveylin.mapoverlay.speedBadgeTextStyle
import com.naviveylin.mapoverlay.speedLimitDigitsStyle
import com.naviveylin.mapoverlay.speedWidgetInput

/**
 * Compose UI tests for the on-map speed widget (spec: map-speed-widget):
 * badge + round max-speed sign rendering, overspeed color rule, and the
 * hidden state when no speed data is available.
 */
@RunWith(RobolectricTestRunner::class)
class SpeedWidgetTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    // --- Overspeed color rule (pure function) ---

    @Test
    fun overLimitWhenExceedingMaxBy5Plus() {
        assertTrue(isSpeedOverLimit(56.0, 50.0))
        // Explicit delta (range 0-30) honored.
        assertTrue(isSpeedOverLimit(56.0, 50.0, overspeedWarningDeltaKmh = 5))
    }

    @Test
    fun overLimitAtExactlyMaxPlusDelta() {
        // `>=`: at exactly max + delta the warning triggers (was the old
        // strict `>` boundary which stayed normal at 55/50).
        assertTrue(isSpeedOverLimit(55.0, 50.0))
    }

    @Test
    fun notOverLimitBelowMaxPlusDelta() {
        assertFalse(isSpeedOverLimit(54.0, 50.0))
        assertFalse(isSpeedOverLimit(50.0, 50.0))
        assertFalse(isSpeedOverLimit(40.0, 50.0))
    }

    @Test
    fun deltaZeroWarnsAtTheLimit() {
        assertTrue(isSpeedOverLimit(50.0, 50.0, overspeedWarningDeltaKmh = 0))
        assertFalse(isSpeedOverLimit(49.5, 50.0, overspeedWarningDeltaKmh = 0))
    }

    @Test
    fun customDeltaChangesBoundary() {
        assertTrue(isSpeedOverLimit(53.0, 50.0, overspeedWarningDeltaKmh = 3))
        assertFalse(isSpeedOverLimit(52.0, 50.0, overspeedWarningDeltaKmh = 3))
        assertTrue(isSpeedOverLimit(80.0, 50.0, overspeedWarningDeltaKmh = 30))
        assertFalse(isSpeedOverLimit(79.0, 50.0, overspeedWarningDeltaKmh = 30))
    }

    @Test
    fun notOverLimitWhenMaxUnknown() {
        assertFalse(isSpeedOverLimit(80.0, Double.NaN))
        assertFalse(isSpeedOverLimit(80.0, 0.0))
        assertFalse(isSpeedOverLimit(80.0, -1.0))
        // Unknown max never warns regardless of the delta.
        assertFalse(isSpeedOverLimit(80.0, Double.NaN, overspeedWarningDeltaKmh = 0))
    }

    // --- Rendering ---

    @Test
    fun badgeShowsCurrentSpeed() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = 48.0, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedWidget").assertIsDisplayed()
        composeRule.onNodeWithTag("speedBadge").assertIsDisplayed()
        composeRule.onNodeWithText("48 km/h").assertIsDisplayed()
    }

    @Test
    fun badgeWidthStableAcrossSpeedValues() {
        // The badge reserves the widest value ("999 km/h") so it does not
        // resize when the speed changes (e.g. 48 → 120 km/h).
        var speed by mutableStateOf(48.0)
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = speed, maxSpeedKmH = 50.0)
        }
        val width48 = composeRule.onNodeWithTag("speedBadge").fetchSemanticsNode().size.width
        composeRule.runOnIdle { speed = 120.0 }
        val width120 = composeRule.onNodeWithTag("speedBadge").fetchSemanticsNode().size.width
        assertEquals(width48, width120)
    }

    @Test
    fun badgeReservesMaxWidthText() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = 48.0, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedBadgeMaxText").assertIsDisplayed()
    }

    @Test
    fun limitSignShownWhenMaxKnown() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = 48.0, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedLimitSign").assertIsDisplayed()
        composeRule.onNodeWithText("50").assertIsDisplayed()
    }

    @Test
    fun limitSignHiddenWhenMaxUnknown() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = 48.0, maxSpeedKmH = Double.NaN)
        }
        composeRule.onNodeWithTag("speedBadge").assertIsDisplayed()
        composeRule.onNodeWithTag("speedLimitSign").assertDoesNotExist()
    }

    @Test
    fun limitSpaceReservedWhenRequested() {
        // Bottom-anchored placements: the sign slot stays reserved (invisible)
        // so the badge does not shift when the limit sign is hidden.
        composeRule.setContent {
            SpeedWidget(
                currentSpeedKmH = 48.0,
                maxSpeedKmH = Double.NaN,
                reserveLimitSpace = true
            )
        }
        composeRule.onNodeWithTag("speedBadge").assertIsDisplayed()
        composeRule.onNodeWithTag("speedLimitSign").assertDoesNotExist()
        composeRule.onNodeWithTag("speedLimitPlaceholder").assertIsDisplayed()
    }

    @Test
    fun limitSignShownWhenReservingSpace() {
        composeRule.setContent {
            SpeedWidget(
                currentSpeedKmH = 48.0,
                maxSpeedKmH = 50.0,
                reserveLimitSpace = true
            )
        }
        composeRule.onNodeWithTag("speedLimitSign").assertIsDisplayed()
        composeRule.onNodeWithTag("speedLimitPlaceholder").assertDoesNotExist()
    }

    // --- Hidden state ---

    @Test
    fun hiddenWhenSpeedNaN() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = Double.NaN, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
    }

    @Test
    fun hiddenWhenSpeedNegative() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = -1.0, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
    }

    @Test
    fun slotReservedWhenHiddenAndRequested() {
        // Bottom-anchored placements: when no speed data is available the
        // widget slot stays reserved (invisible) so the compass above it does
        // not shift when the widget appears or disappears.
        composeRule.setContent {
            SpeedWidget(
                currentSpeedKmH = Double.NaN,
                maxSpeedKmH = Double.NaN,
                reserveSlotWhenHidden = true
            )
        }
        composeRule.onNodeWithTag("speedWidgetSlot").assertIsDisplayed()
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
        composeRule.onNodeWithTag("speedBadge").assertDoesNotExist()
        composeRule.onNodeWithTag("speedLimitSign").assertDoesNotExist()
    }

    @Test
    fun slotNotReservedByDefault() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = Double.NaN, maxSpeedKmH = 50.0)
        }
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
        composeRule.onNodeWithTag("speedWidgetSlot").assertDoesNotExist()
    }

    // --- Visibility + source selection (screen wiring) ---

    @Test
    fun visibleInFollowModeWithGpsSpeed() {
        val input = speedWidgetInput(
            isNavigating = false,
            navCurrentSpeedKmH = Double.NaN,
            navMaxSpeedKmH = Double.NaN,
            followCurrentSpeedKmH = 48.0,
            followMaxSpeedKmH = 50.0,
            followMode = true
        )
        composeRule.setContent {
            if (input != null) {
                SpeedWidget(input.currentSpeedKmH, input.maxSpeedKmH)
            }
        }
        composeRule.onNodeWithTag("speedWidget").assertIsDisplayed()
        composeRule.onNodeWithText("48 km/h").assertIsDisplayed()
    }

    @Test
    fun visibleDuringNavigationWithEngineSpeed() {
        val input = speedWidgetInput(
            isNavigating = true,
            navCurrentSpeedKmH = 72.0,
            navMaxSpeedKmH = 80.0,
            followCurrentSpeedKmH = Double.NaN,
            followMaxSpeedKmH = Double.NaN,
            followMode = false
        )
        composeRule.setContent {
            if (input != null) {
                SpeedWidget(input.currentSpeedKmH, input.maxSpeedKmH)
            }
        }
        composeRule.onNodeWithTag("speedWidget").assertIsDisplayed()
        composeRule.onNodeWithText("72 km/h").assertIsDisplayed()
    }

    @Test
    fun hiddenWhileBrowsing() {
        val input = speedWidgetInput(
            isNavigating = false,
            navCurrentSpeedKmH = Double.NaN,
            navMaxSpeedKmH = Double.NaN,
            followCurrentSpeedKmH = 48.0,
            followMaxSpeedKmH = 50.0,
            followMode = false
        )
        composeRule.setContent {
            if (input != null) {
                SpeedWidget(input.currentSpeedKmH, input.maxSpeedKmH)
            }
        }
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
    }

    @Test
    fun hiddenInFollowModeWithoutSpeedData() {
        val input = speedWidgetInput(
            isNavigating = false,
            navCurrentSpeedKmH = Double.NaN,
            navMaxSpeedKmH = Double.NaN,
            followCurrentSpeedKmH = Double.NaN,
            followMaxSpeedKmH = Double.NaN,
            followMode = true
        )
        composeRule.setContent {
            if (input != null) {
                SpeedWidget(input.currentSpeedKmH, input.maxSpeedKmH)
            }
        }
        composeRule.onNodeWithTag("speedWidget").assertDoesNotExist()
    }

    @Test
    fun navigationSourceWinsWhileNavigating() {
        val input = speedWidgetInput(
            isNavigating = true,
            navCurrentSpeedKmH = 72.0,
            navMaxSpeedKmH = 80.0,
            followCurrentSpeedKmH = 48.0,
            followMaxSpeedKmH = 50.0,
            followMode = true
        )
        assertEquals(72.0, input!!.currentSpeedKmH, 1e-9)
        assertEquals(80.0, input.maxSpeedKmH, 1e-9)
    }

    // --- Driver-seat sizing (spec: map-speed-widget — minimum readable sizes) ---

    @Test
    fun badgeTextAtLeast24sp() {
        var style: TextStyle? = null
        composeRule.setContent { style = speedBadgeTextStyle() }
        composeRule.waitForIdle()
        assertNotNull(style)
        val size = style!!.fontSize.value
        assertTrue("badge text must be >= 24sp (was $size)", size >= 24f)
    }

    @Test
    fun limitSignAtLeast64dp() {
        composeRule.setContent {
            SpeedWidget(currentSpeedKmH = 48.0, maxSpeedKmH = 50.0)
        }
        val px = with(composeRule.density) { 64.dp.toPx() }
        val size = composeRule.onNodeWithTag("speedLimitSign").fetchSemanticsNode().size
        assertTrue(
            "sign must be >= 64dp (was ${size.width}px / ${size.height}px)",
            size.width >= px - 1f && size.height >= px - 1f
        )
    }

    @Test
    fun limitSignDigitsAtLeast28sp() {
        var style: TextStyle? = null
        composeRule.setContent { style = speedLimitDigitsStyle() }
        composeRule.waitForIdle()
        assertNotNull(style)
        val size = style!!.fontSize.value
        assertTrue("sign digits must be >= 28sp (was $size)", size >= 28f)
    }

    @Test
    fun placeholderMatchesSignFootprint() {
        composeRule.setContent {
            SpeedWidget(
                currentSpeedKmH = 48.0,
                maxSpeedKmH = Double.NaN,
                reserveLimitSpace = true
            )
        }
        val px = with(composeRule.density) { 64.dp.toPx() }
        val size = composeRule.onNodeWithTag("speedLimitPlaceholder").fetchSemanticsNode().size
        assertTrue(
            "placeholder must keep the 64dp sign footprint (was ${size.width}px)",
            size.width >= px - 1f && size.height >= px - 1f
        )
    }

    @Test
    fun badgeTextColorDarkOnLightCard() {
        var normal: Color? = null
        var overLimit: Color? = null
        composeRule.setContent {
            normal = speedBadgeTextColor(overLimit = false)
            overLimit = speedBadgeTextColor(overLimit = true)
        }
        composeRule.waitForIdle()
        assertNotNull(normal)
        assertNotNull(overLimit)
        // Normal state must be DARK text on the light card — never white
        // (regression: white-on-light was invisible).
        assertTrue(
            "normal badge text must be dark on the light card (was $normal)",
            normal!!.luminance() < 0.5f
        )
        // Overspeed must differ (warning color) and stay readable on the card.
        assertTrue(
            "overspeed color must differ from the normal text color",
            normal != overLimit
        )
        // Overspeed state = white text on the red warning background
        // (spec: map-speed-widget — Overspeed warning color: red bg, white text).
        assertTrue(
            "overspeed text must be white on the red warning background (was $overLimit)",
            overLimit!!.luminance() > 0.9f
        )
    }

    @Test
    fun badgeBackgroundIsThemeCardNotFixedDark() {
        var color: Color? = null
        composeRule.setContent { color = speedBadgeContainerColor(overLimit = false) }
        composeRule.waitForIdle()
        assertNotNull(color)
        assertTrue(
            "badge background must be the theme surface card, not the fixed dark 0x1C1B1F " +
                "(was $color)",
            color != Color(0xFF1C1B1F)
        )
        assertEquals(
            "badge background must use the theme surface at 0.92 alpha",
            0.92f,
            color!!.alpha,
            1e-2f
        )
    }

    @Test
    fun overLimitBadgeRedBackgroundWithWhiteText() {
        var normal: Color? = null
        var overLimit: Color? = null
        var white: Color? = null
        composeRule.setContent {
            normal = speedBadgeContainerColor(overLimit = false)
            overLimit = speedBadgeContainerColor(overLimit = true)
            white = speedBadgeTextColor(overLimit = true)
        }
        composeRule.waitForIdle()
        assertNotNull(normal)
        assertNotNull(overLimit)
        assertNotNull(white)
        // Warning state = fixed red-600 at the same 0.92 alpha as the normal
        // card (spec: map-speed-widget — Overspeed warning color, Warning
        // background stays semi-transparent).
        assertEquals(
            "overspeed container must be red-600 at 0.92 alpha (was $overLimit)",
            Color(0xFFE53935).copy(alpha = 0.92f),
            overLimit
        )
        assertTrue(
            "overspeed container must differ from the normal card container",
            normal != overLimit
        )
        // White text on the warning fill (badgeTextColorDarkOnLightCard keeps
        // the normal-state contract — both resolver contracts covered here).
        assertEquals(Color.White, white)
    }
}
