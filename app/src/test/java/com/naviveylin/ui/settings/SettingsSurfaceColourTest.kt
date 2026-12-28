package com.naviveylin.ui.settings

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.naviveylin.R
import com.naviveylin.settings.SettingsStorage
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The active route's colour rows and picker (spec: `route-appearance`; issue #1353): the row opens
 * a sheet of colours with their measured text/edge/hue values, an unreadable colour is refused with
 * the measurement it missed and leaves the stored value unchanged, and an admissible choice is
 * stored and shown on the row.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class SettingsSurfaceColourTest : SettingsSurfaceTestBase() {

    @Test
    fun theColourRowOpensItsPickerWithMeasuredOptions() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithTag(SETTINGS_COLOR_SHEET_TAG).assertDoesNotExist()
        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + DAY_ROW).performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_COLOR_SHEET_TAG).assertIsDisplayed()
        composeRule.onNodeWithTag(SETTINGS_COLOR_OPTION_TAG_PREFIX + "default").assertExists()
        composeRule.onNodeWithTag(SETTINGS_COLOR_OPTION_TAG_PREFIX + "#1e88e5").assertExists()
        // The daytime blue measures 5.71:1 against the black way label on the daylight palette.
        composeRule.onNodeWithText("Text 5.71:1", substring = true).assertExists()
    }

    @Test
    fun anUnreadableDaytimeColourIsRefusedWithItsMeasuredHueAndStoresNothing() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + DAY_ROW).performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_COLOR_OPTION_TAG_PREFIX + "#fb8c00").performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_COLOR_REFUSAL_TAG).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Refused: hue", substring = true).assertExists()
        assertNull(
            "a refused colour leaves the stored daylight colour unchanged",
            runBlocking { SettingsStorage(context).load() }.routeColourDay
        )
    }

    @Test
    fun anUnreadableNightColourIsRefusedWithItsMeasuredTextContrastAndStoresNothing() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + NIGHT_ROW).performScrollTo().performClick()
        composeRule.waitForIdle()

        // The daylight blue is too light for the night way label (#cccccc): 2.29:1 against 4.5:1.
        composeRule.onNodeWithTag(SETTINGS_COLOR_OPTION_TAG_PREFIX + "#1e88e5").performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_COLOR_REFUSAL_TAG).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Refused: text contrast", substring = true).assertExists()
        assertNull(
            "a refused colour leaves the stored night colour unchanged",
            runBlocking { SettingsStorage(context).load() }.routeColourNight
        )
    }

    @Test
    fun anAdmissibleColourIsStoredAndShownOnTheRow() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + DAY_ROW).performScrollTo().performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithTag(SETTINGS_COLOR_OPTION_TAG_PREFIX + "#1e88e5").performScrollTo().performClick()

        awaitStored { settings -> settings.routeColourDay == "#1e88e5" }
        composeRule.onNodeWithText(label(R.string.route_colour_blue)).assertIsDisplayed()
        assertEquals(
            "#1e88e5",
            runBlocking { SettingsStorage(context).load() }.routeColourDay
        )
    }

    private companion object {
        const val DAY_ROW = "route-colour-day"
        const val NIGHT_ROW = "route-colour-night"
    }
}
