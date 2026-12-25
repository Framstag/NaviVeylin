package com.naviveylin.platform.map

import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.naviveylin.test.ComposeSandboxRule
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.mapstate.MapMode
import com.naviveylin.mapoverlay.LocationOptionsOverlay
import com.naviveylin.mapoverlay.QuickSheetState

/**
 * What the quick sheet is allowed to hold (spec: `settings-surface` — "The quick sheet holds only
 * the current mode's live controls"): in the driving states auto-zoom and the orientation choice,
 * in browse the orientation choice alone, and in every state the entry row that opens the settings
 * surface. Every other setting lives on the surface, so nothing else may appear here — the sheet
 * carries one switch at most and none of the rows that moved.
 */
@RunWith(RobolectricTestRunner::class)
class LocationOptionsSheetTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    private fun openSheet(mode: MapMode) {
        composeRule.setContent {
            LocationOptionsOverlay(state = QuickSheetState(mode = mode))
        }
        composeRule.onNodeWithContentDescription("Location options").performClick()
        composeRule.waitForIdle()
    }

    @Test
    fun theSheetHoldsOnlyAutoZoomOrientationAndTheEntryRow() {
        openSheet(mode = MapMode.FREE_DRIVE)

        composeRule.onNodeWithText("Free drive").assertIsDisplayed()
        composeRule.onNodeWithText("Auto zoom").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Follow direction").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("North up").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithTag("openSettingsSurfaceRow").performScrollTo().assertIsDisplayed()

        // Auto-zoom is the sheet's only switch: every other setting is a row of the surface.
        composeRule.onAllNodes(isToggleable()).assertCountEquals(1)

        // The rows that moved to the surface are not in the sheet at any scroll position.
        composeRule.onNodeWithTag("overspeedDeltaSlider").assertDoesNotExist()
        composeRule.onNodeWithTag("longPressTimeoutSlider").assertDoesNotExist()
        composeRule.onNodeWithTag("ambientLightSensitivity").assertDoesNotExist()
        composeRule.onNodeWithTag("preferSymbolIconsToggle").assertDoesNotExist()
    }

    @Test
    fun browseShowsOrientationOnly() {
        openSheet(mode = MapMode.BROWSE)

        composeRule.onNodeWithText("Browse").assertIsDisplayed()
        composeRule.onNodeWithText("North up").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Free rotation").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithTag("openSettingsSurfaceRow").performScrollTo().assertIsDisplayed()

        // Browse shows no auto-zoom switch and no other setting control.
        composeRule.onNodeWithText("Auto zoom").assertDoesNotExist()
        composeRule.onAllNodes(isToggleable()).assertCountEquals(0)
    }

    @Test
    fun nothingElseLeaksIntoTheSheet() {
        openSheet(mode = MapMode.NAVIGATION)

        // The driving state's live controls are all the sheet offers: one switch, one choice, one row.
        composeRule.onNodeWithText("Auto zoom").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("North up").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithTag("openSettingsSurfaceRow").performScrollTo().assertIsDisplayed()
        composeRule.onAllNodes(isToggleable()).assertCountEquals(1)

        // Every label the surface's own rows carry is absent here: the sheet is not a second settings
        // screen. A row that moves back into the sheet fails this list.
        listOf(
            "Keep screen on",
            "Dark mode",
            "Ambient light sensitivity",
            "Render mode",
            "Map style",
            "POI symbols",
            "Maximum speed",
            "Avoid tolls",
            "Avoid ferries",
            "Avoid unpaved roads",
            "Voice guidance",
            "GPS announcements",
            "Lane hints",
            "Overspeed warning",
            "Long press"
        ).forEach { label ->
            composeRule.onNodeWithText(label, substring = true).assertDoesNotExist()
        }
    }
}
