package com.naviveylin.platform.map

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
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
 * Compose UI tests for the map settings bottom sheet ([LocationOptionsOverlay]):
 * the gear button opens it, the sheet shows a mode header naming the current
 * state and that state's live options only, and there is no mode-switch control
 * (spec: location-options-ui — mode header without mode switch).
 *
 * The controls that moved to the settings surface are no longer this class's subject: their
 * rows are asserted on the surface (spec: `settings-surface`), and what the sheet still owns is
 * enumerated by `LocationOptionsSheetTest`.
 */
@RunWith(RobolectricTestRunner::class)
class LocationOptionsOverlayComposeTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    private fun openSheet(mode: MapMode = MapMode.BROWSE) {
        composeRule.setContent {
            LocationOptionsOverlay(state = QuickSheetState(mode = mode))
        }
        composeRule.onNodeWithContentDescription("Location options").performClick()
        composeRule.waitForIdle()
    }

    @Test
    fun browseHeaderShowsBrowseAndBrowseSection() {
        openSheet(mode = MapMode.BROWSE)

        composeRule.onNodeWithText("Browse").assertIsDisplayed()
        // Browse section: orientation with "Free rotation" (browse-specific).
        composeRule.onNodeWithText("Free rotation").performScrollTo().assertIsDisplayed()
        // Driving options must NOT appear in browse.
        composeRule.onNodeWithText("Auto zoom").assertDoesNotExist()
        composeRule.onNodeWithText("Follow direction").assertDoesNotExist()
    }

    @Test
    fun freeDriveHeaderShowsDrivingSection() {
        openSheet(mode = MapMode.FREE_DRIVE)

        composeRule.onNodeWithText("Free drive").assertIsDisplayed()
        // Driving section: auto-zoom + driving orientation.
        composeRule.onNodeWithText("Auto zoom").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Follow direction").performScrollTo().assertIsDisplayed()
        // Browse-specific option must NOT appear in driving.
        composeRule.onNodeWithText("Free rotation").assertDoesNotExist()
    }

    @Test
    fun navigationHeaderShowsDrivingSection() {
        openSheet(mode = MapMode.NAVIGATION)

        composeRule.onNodeWithText("Navigation").assertIsDisplayed()
        composeRule.onNodeWithText("Auto zoom").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Follow direction").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun sheetHasNoModeSwitchControl() {
        openSheet(mode = MapMode.BROWSE)

        // The old "Map follows position" toggle is gone; no mode switch exists.
        composeRule.onNodeWithText("Map follows position").assertDoesNotExist()
    }
}
