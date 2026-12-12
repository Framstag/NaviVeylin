package com.naviveylin.ui.settings

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertHasClickAction
import androidx.compose.ui.test.assertHasNoClickAction
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isSelectable
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertRangeInfoEquals
import androidx.compose.ui.unit.dp
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.R
import com.naviveylin.core.runtime.BundledMapStyles
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.data.AppSettings
import com.naviveylin.data.DarkModePreference
import com.naviveylin.data.SettingsStorage
import com.naviveylin.data.routingProfileFor
import com.naviveylin.platform.map.CompassButton
import com.naviveylin.platform.map.GpsFixQuality
import com.naviveylin.platform.map.LocationOptionsOverlay
import com.naviveylin.platform.map.MapMode
import com.naviveylin.platform.map.QuickSheetState
import com.naviveylin.platform.map.applySurfaceWrite
import com.naviveylin.platform.map.onSetFreeFormOrientation
import com.naviveylin.platform.map.onToggleAutoZoom
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import kotlinx.coroutines.ExperimentalCoroutinesApi
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class SettingsSurfaceRowsTest : SettingsSurfaceTestBase() {
    // ---- the announcement rows (tasks.md 5.3, 5.4) ----

    /**
     * The overspeed row is a bounded slider over whole km/h, from 0 to 30, showing its value and
     * both endpoints, with the stored default of 5 (spec: `settings-surface` — "The overspeed delta
     * is a bounded slider"; tasks.md 5.3 `theOverspeedSliderOffersOneKilometreSteps`).
     */
    @Test
    fun theOverspeedSliderOffersOneKilometreSteps() {
        // The rows read the document the host loaded on its start path (design D2).
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.HINTS_AND_LANGUAGE)

        composeRule.onNodeWithText(label(R.string.overspeed_warning_delta)).performScrollTo()
            .assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.overspeed_delta_value).format(5)).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint).format(0)).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint).format(30)).assertIsDisplayed()

        val slider = composeRule.onNodeWithTag(SETTINGS_SLIDER_TAG_PREFIX + OVERSPEED_ROW)
        val range = slider.fetchSemanticsNode().config[SemanticsProperties.ProgressBarRangeInfo]
        assertEquals(0f, range.range.start, 0f)
        assertEquals(30f, range.range.endInclusive, 0f)
        assertEquals("one stop per km/h between the endpoints", 29, range.steps)
        assertEquals("the stored default", 5f, range.current, 0f)

        // Two whole values a pointer could land on, and both are written as they are: 7 km/h is not
        // rounded to a coarser step and the range's top is reachable.
        slider.performSemanticsAction(SemanticsActions.SetProgress) { it(7f) }
        awaitStored { settings -> settings.overspeedWarningDeltaKmh == 7 }
        composeRule.onNodeWithText(label(R.string.overspeed_delta_value).format(7)).assertIsDisplayed()

        slider.performSemanticsAction(SemanticsActions.SetProgress) { it(30f) }
        awaitStored { settings -> settings.overspeedWarningDeltaKmh == 30 }
    }

    /**
     * A row with a long help text offers it on a sheet of its own, and dismissing that sheet leaves
     * the value as it was (spec: `settings-taxonomy` — "A long explanation opens on its own surface";
     * tasks.md 5.4 `aLongHelpOpensWithoutChangingTheValue`).
     */
    @Test
    fun aLongHelpOpensWithoutChangingTheValue() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.HINTS_AND_LANGUAGE)
        val valueBefore = controller.settings.value.autoVoiceGuidanceEnabled

        composeRule.onNodeWithTag(SETTINGS_HELP_TAG_PREFIX + CAR_ROW).performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_LONG_HELP_TAG).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_help_voice_car_long)).assertIsDisplayed()
        // The short line stays on the row it belongs to; the long one is the sheet's only text.
        composeRule.onNodeWithText(label(R.string.settings_help_voice_car)).assertIsDisplayed()

        composeRule.onNodeWithText(label(R.string.settings_help_close)).performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_LONG_HELP_TAG).assertDoesNotExist()
        switchOf(CAR_ROW).assertIsOn()
        assertEquals(
            "reading a row's explanation changes no value",
            valueBefore,
            runBlocking { SettingsStorage(context).load() }.autoVoiceGuidanceEnabled
        )
    }

    // ---- the Karte topic's rows and the behaviour rules they follow (tasks.md 3.1, 3.5) ----

    /**
     * The map style row is a `SELECT`: its options live on a surface of their own, every style the
     * picker offers is listed with the current one marked, and picking one writes the style the map
     * loads (spec: `settings-surface` — "Map style opens a selection surface"; spec: `map-styles` —
     * "Only route-capable styles are selectable"; tasks.md 3.1 `theStyleRowOpensItsSelectionSurface`).
     */
    @Test
    fun theStyleRowOpensItsSelectionSurface() {
        runBlocking { controller.load() }
        launchSurface(topic = SettingsTopic.MAP)

        // Nothing of the options is on screen until the row is selected: the row is a sub-surface,
        // not an inline list.
        composeRule.onNodeWithTag(SETTINGS_SELECT_TAG).assertDoesNotExist()
        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + MAP_STYLE_ROW)
            .performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_SELECT_TAG).assertIsDisplayed()
        for (style in BundledMapStyles.USER_SELECTABLE) {
            composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + style).assertExists()
        }
        // The basemap's internal stylesheet is not a user-selectable style, so it is not an option.
        composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + BundledMapStyles.BASEMAP_STYLE_NAME)
            .assertDoesNotExist()
        composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + BundledMapStyles.DEFAULT_STYLE_NAME)
            .assertIsSelected()
        composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + "cycle")
            .assertIsNotSelected()

        composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + "cycle").performClick()
        awaitStored { settings -> settings.styleSheet == "cycle" }

        // Choosing writes the style and closes the options; the row now names the chosen style.
        composeRule.onNodeWithTag(SETTINGS_SELECT_TAG).assertDoesNotExist()
        composeRule.onNodeWithText("cycle").assertIsDisplayed()
    }

    /**
     * The long-press delay is a slider over its own range, showing its value and both endpoints,
     * and a change on the surface is written as it is made (spec: `map-long-press-timeout` —
     * "The long-press timeout is a persisted setting"; tasks.md 3.4
     * `SettingsSurfaceTest#longPressTimeoutSliderShowsAndWritesTheValue`).
     */
    @Test
    fun longPressTimeoutSliderShowsAndWritesTheValue() {
        setUpMap()
        composeRule.setContent {
            SettingsSurfaceHost(
                controller = viewModel.settingsController,
                onRowWritten = { viewModel.applySurfaceWrite(it) }
            )
        }
        composeRule.runOnIdle { viewModel.settingsController.openTopic(SettingsTopic.MAP) }
        composeRule.waitForIdle()

        composeRule.onNodeWithText(label(R.string.long_press_timeout)).performScrollTo()
            .assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint_ms).format(250))
            .performScrollTo()
            .assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint_ms).format(1000))
            .assertIsDisplayed()

        val slider = composeRule
            .onNodeWithTag(SETTINGS_SLIDER_TAG_PREFIX + "long-press-timeout")
            .performScrollTo()
        slider.performSemanticsAction(SemanticsActions.SetProgress) { it(600f) }
        awaitStored { settings -> settings.longPressTimeoutMs == 600 }
        composeRule.waitForIdle()
        assertTrue(
            "the surface write reaches the running map as it is made",
            viewModel.uiState.value.longPressTimeoutMs == 600
        )
        composeRule.onNodeWithText(label(R.string.long_press_timeout_value).format(600))
            .assertIsDisplayed()
    }

    /**
     * A switch toggles from the whole row, and the surface write reaches the running map as it is
     * made (spec: `settings-surface` — "A change applies immediately"; tasks.md 3.4
     * `SettingsSurfaceTest#keepScreenOnToggleReflectsItsState`).
     */
    @Test
    fun keepScreenOnToggleReflectsItsState() {
        setUpMap()
        composeRule.setContent {
            SettingsSurfaceHost(
                controller = viewModel.settingsController,
                onRowWritten = { viewModel.applySurfaceWrite(it) }
            )
        }
        composeRule.runOnIdle { viewModel.settingsController.openTopic(SettingsTopic.MAP) }
        composeRule.waitForIdle()

        switchOf("keep-screen-on").performScrollTo().assertIsOn()
        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + "keep-screen-on")
            .assertHasClickAction()
        composeRule.onNodeWithText(label(R.string.keep_screen_on)).performClick()
        awaitStored { settings -> !settings.keepScreenOn }
        composeRule.waitForIdle()
        assertFalse(
            "the surface write reaches the running map as it is made",
            viewModel.uiState.value.keepScreenOn
        )
        switchOf("keep-screen-on").assertIsOff()
    }

    /**
     * A slider shows both endpoints with the unit of its own value (spec: `settings-surface` —
     * "A numeric range is a slider with labelled endpoints"; tasks.md 3.5
     * `aSliderShowsBothEndpoints`).
     */
    @Test
    fun aSliderShowsBothEndpoints() {
        setUpMap()
        composeRule.setContent {
            SettingsSurfaceHost(
                controller = viewModel.settingsController,
            )
        }
        composeRule.runOnIdle { viewModel.settingsController.openTopic(SettingsTopic.MAP) }
        composeRule.waitForIdle()

        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint_ms).format(250))
            .performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_slider_endpoint_ms).format(1000))
            .assertIsDisplayed()
    }

    /**
     * A switch toggles from the whole row: the label is part of the control's target, not decoration
     * beside a small toggle (design D5; tasks.md 3.5 `aSwitchTogglesFromTheWholeRow`).
     */
    @Test
    fun aSwitchTogglesFromTheWholeRow() {
        val section = SettingsSection(SettingsTopic.MAP, android.R.string.ok)
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.MAP,
                    listOf(row(key = "poi", section = section))
                )
            ),
            topic = SettingsTopic.MAP
        )

        switchOf("poi").assertIsOn()
        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + "poi").assertHasClickAction()

        // The tap lands on the label column, not on the toggle: the row is the target.
        composeRule.onNodeWithText(label(android.R.string.copy)).performClick()
        awaitStored { settings -> !settings.keepScreenOn }

        switchOf("poi").assertIsOff()
    }

    /**
     * A change on the surface is written as it is made: there is no save action, and the value is in
     * the settings file while the surface is still open, which is what makes it survive a restart
     * (spec: `settings-surface` — "A change persists without a save action"; tasks.md 3.5
     * `aChangePersistsWithoutASaveAction`).
     */
    @Test
    fun aChangePersistsWithoutASaveAction() {
        // The switch starts on, so the case makes the change the scenario names: POI symbols off —
        // in the file before the map reads it on its start path.
        runBlocking { SettingsStorage(context).save(AppSettings(preferSymbolPoiIcons = true)) }
        val client = setUpMap()
        composeRule.setContent {
            SettingsSurfaceHost(
                controller = viewModel.settingsController,
            )
        }
        composeRule.runOnIdle { viewModel.settingsController.openTopic(SettingsTopic.MAP) }
        composeRule.waitForIdle()

        switchOf(POI_SYMBOLS_ROW).performScrollTo().assertIsOn()
        composeRule.onNodeWithText(label(R.string.prefer_symbol_icons)).performClick()
        awaitStored { settings -> !settings.preferSymbolPoiIcons }

        // One tap was the whole interaction, and the running map took it: the surface writes
        // through the one writer, so the map follows the document as it is made (no save action,
        // no restart). The wait drains the rule's scheduler between polls because the controller
        // publishes the document only once `SettingsStorage.update` returns — that continuation
        // resumes on this scheduler, while `awaitStored` above waits on the file it wrote, so the
        // two can land in either order.
        composeRule.waitUntil(timeoutMillis = 5_000) {
            mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
            !viewModel.uiState.value.preferSymbolPoiIcons
        }
        assertFalse(
            "the map's own state follows the surface as it is made",
            viewModel.uiState.value.preferSymbolPoiIcons
        )
        assertEquals(
            "the renderer is told the new value",
            false,
            client.preferSymbolIconsCalls.last()
        )
        // The row reads the document again and shows the new value, and the file holds it, which is
        // what a restart loads.
        switchOf(POI_SYMBOLS_ROW).assertIsOff()
        assertFalse(
            "a change on the surface is in the file with no save action",
            runBlocking { SettingsStorage(context).load() }.preferSymbolPoiIcons
        )
    }

    // ---- the Navigation & Route topic's rows (tasks.md group 4) ----

    /**
     * The Navigation & Route page carries the routing values, each as its own row: the three maximum
     * speeds, the three avoidance switches and the anchors for routing and free driving — the phone's
     * two and the car's own two (spec: `settings-surface` — "Navigation & Route carries routing
     * values", "The phone edits the settings Android Auto owns").
     */
    @Test
    fun theNavigationTopicCarriesTheRoutingValues() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        for (key in listOf(
            "car-max-speed",
            "bicycle-max-speed",
            "foot-max-speed",
            "avoid-tolls",
            "avoid-ferries",
            "avoid-unpaved",
            "routing-anchor",
            "free-driving-anchor",
            "car-routing-anchor",
            "car-free-driving-anchor"
        )) {
            composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + key)
                .performScrollTo()
                .assertIsDisplayed()
        }
    }

    /**
     * The three maximum-speed sliders are rows of the Navigation & Route topic, and each still covers
     * its vehicle's whole range: the range is read off the control, so a range that moved shows up as
     * a slider that cannot reach it (spec: `routing-max-speed` — A per-vehicle maximum speed is a
     * persisted setting; tasks.md 4.1 `theThreeSpeedSlidersKeepTheirRanges`).
     */
    @Test
    fun theThreeSpeedSlidersKeepTheirRanges() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        // The values are the settings' own defaults, which is what the surface renders before a write.
        assertSliderRange("car-max-speed", current = 120, min = 30, max = 160)
        assertSliderRange("bicycle-max-speed", current = 15, min = 5, max = 40)
        assertSliderRange("foot-max-speed", current = 5, min = 2, max = 15)
    }

    /**
     * A speed moved on the surface reaches the settings file, which is what a restart reads — the row
     * writes through the one writer rather than into a copy the file never sees (spec:
     * `routing-max-speed`; tasks.md 4.1 `aSliderChangePersistsAndSurvivesRestart`).
     */
    @Test
    fun aSliderChangePersistsAndSurvivesRestart() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        composeRule.onNodeWithTag(SETTINGS_SLIDER_TAG_PREFIX + "car-max-speed")
            .performScrollTo()
            .performSemanticsAction(SemanticsActions.SetProgress) { it(90f) }
        awaitStored { settings -> settings.carMaxSpeedKmh == 90 }

        assertEquals(
            "the row writes the value the user moved to",
            90,
            runBlocking { SettingsStorage(context).load() }.carMaxSpeedKmh
        )
        assertEquals(
            "the other vehicles' speeds are untouched",
            15,
            runBlocking { SettingsStorage(context).load() }.bicycleMaxSpeedKmh
        )
    }

    /**
     * The three avoidance switches stand on the same topic page as the speeds, after them, and still
     * feed the one routing-profile builder every calculation reads (spec: `routing-avoidance` — One
     * builder produces the profile, and the phone edits the choices; tasks.md 4.2
     * `theAvoidanceSwitchesSitBesideTheSpeeds`).
     */
    @Test
    fun theAvoidanceSwitchesSitBesideTheSpeeds() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        composeRule.onNodeWithText(label(R.string.max_speed_section))
            .performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.avoidance_section))
            .performScrollTo().assertIsDisplayed()

        // One page, one order: the three speed rows come first, the avoidance rows under them (read
        // off the page's own child order, so a section moved elsewhere fails here).
        val order = pageOrder()
        val lastSpeedRow = order.indexOf(SETTINGS_ROW_TAG_PREFIX + "foot-max-speed")
        val firstAvoidanceRow = order.indexOf(SETTINGS_ROW_TAG_PREFIX + "avoid-tolls")
        val lastAvoidanceRow = order.indexOf(SETTINGS_ROW_TAG_PREFIX + "avoid-unpaved")
        assertTrue(
            "the avoidance rows must follow the speed rows on the same page, order=$order",
            lastSpeedRow >= 0 && firstAvoidanceRow > lastSpeedRow &&
                lastAvoidanceRow > firstAvoidanceRow
        )

        // A switch shows the stored value, toggles it, and the shared builder carries the result.
        switchOf("avoid-ferries").assertIsOff().performClick()
        awaitStored { settings -> settings.avoidFerries }

        val stored = controller.settings.value
        assertEquals("the toggle reached the settings document", true, stored.avoidFerries)
        assertEquals(
            "the shared builder carries the choice every calculation reads",
            true,
            stored.routingProfileFor(Vehicle.CAR).avoidFerries
        )
    }

    /**
     * Each phone anchor row opens the 5×3 picker with the configured preset marked, and choosing a
     * cell writes that preset and returns to the topic (spec: `settings-surface` — "A finite value set
     * is presented as options"; tasks.md 4.3 `theAnchorPickerMarksTheConfiguredValue`).
     */
    @Test
    fun theAnchorPickerMarksTheConfiguredValue() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + "routing-anchor")
            .performScrollTo()
            .performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_SELECT_TAG).assertIsDisplayed()
        // The stored preset is the marked one, not the first cell: a picker that marked the default
        // would fail here.
        composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + VehicleAnchorPosition.CENTER.id)
            .assertIsSelected()
        composeRule.onNodeWithTag(
            SETTINGS_SELECT_OPTION_TAG_PREFIX + VehicleAnchorPosition.BOTTOM_RIGHT.id
        ).assertIsNotSelected()

        composeRule.onNodeWithTag(
            SETTINGS_SELECT_OPTION_TAG_PREFIX + VehicleAnchorPosition.BOTTOM_RIGHT.id
        ).performClick()
        awaitStored { settings -> settings.routingAnchorId == VehicleAnchorPosition.BOTTOM_RIGHT.id }

        // Choosing closes the picker: it is a sub-surface of the topic, not a place to be stranded in.
        composeRule.onNodeWithTag(SETTINGS_SELECT_TAG).assertDoesNotExist()
        composeRule.onNodeWithTag(SETTINGS_TOPIC_TAG).assertIsDisplayed()
    }

    /**
     * The picker's option texts are the shared enum's labels — the ones the car's own picker draws —
     * so the two surfaces name the same preset the same way (label parity; tasks.md 4.3
     * `theAnchorLabelsMatchTheCarPicker`).
     */
    @Test
    fun theAnchorLabelsMatchTheCarPicker() {
        launchSurface(topic = SettingsTopic.NAVIGATION_AND_ROUTE)

        composeRule.onNodeWithTag(SETTINGS_ROW_TAG_PREFIX + "free-driving-anchor")
            .performScrollTo()
            .performClick()
        composeRule.waitForIdle()

        // One option per preset, each carrying `VehicleAnchorPosition.label` — the literal the car's
        // `VehicleAnchorPickerScreen` draws for the same preset.
        for (anchor in VehicleAnchorPosition.entries) {
            // The merged cell node carries the label text, so a cell showing a key instead of the
            // preset's label fails here.
            composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + anchor.id)
                .assertIsDisplayed()
            composeRule.onNodeWithTag(SETTINGS_SELECT_OPTION_TAG_PREFIX + anchor.id)
                .assert(hasText(anchor.label))
        }
    }

    /**
     * The "Karte" page draws every row the topic declares, the three the quick sheet also shows live
     * included (spec: `settings-surface` — "Every persisted phone setting is editable from the
     * surface"): each row's label is reachable, a `CHOICE` row lists its options, the long-press row
     * is the bounded slider the setting documents, and the surface-specific rows carry the phone
     * mark.
     */
    @Test
    fun theKartePageRendersEveryRowItDeclares() {
        launchSurface(topic = SettingsTopic.MAP)

        val labels = listOf(
            R.string.map_style,
            R.string.prefer_symbol_icons,
            R.string.dark_mode,
            R.string.ambient_light_dark_mode,
            R.string.keep_screen_on,
            R.string.long_press_timeout,
            // The three rows the quick sheet also shows live (tasks.md 3.3): the two per-mode
            // orientations and auto-zoom.
            R.string.orientation_browse,
            R.string.orientation_navigation,
            R.string.auto_zoom
        )
        for (res in labels) {
            composeRule.onNodeWithText(label(res)).performScrollTo().assertIsDisplayed()
        }
        // The rendering row lives on the "Erweitert" page, so this page carries no second editor of
        // the one stored value: a row that stayed here after the move fails below.
        composeRule.onNodeWithText(label(R.string.rendering)).assertDoesNotExist()

        // A CHOICE row lists its options instead of cycling them on tap (design D5).
        assertEquals(
            "the dark-mode row offers its three values as options",
            3,
            composeRule.onAllNodes(
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode")) and isSelectable(),
                useUnmergedTree = false
            ).fetchSemanticsNodes().size
        )
        assertEquals(
            "the ambient-sensitivity row offers its four values as options",
            4,
            composeRule.onAllNodes(
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "ambient-sensitivity")) and
                    isSelectable(),
                useUnmergedTree = false
            ).fetchSemanticsNodes().size
        )
        // Each orientation row offers its own two modes — the browse row "Free rotation", the
        // navigation row "Follow direction" — so a row that cycled the boolean, or that offered the
        // other map mode's option, fails here (spec: `compass-settings` — Per-mode orientation setting).
        for (key in listOf("orientation-browse", "orientation-navigation")) {
            assertEquals(
                "the $key row offers its two values as options",
                2,
                composeRule.onAllNodes(
                    hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + key)) and isSelectable(),
                    useUnmergedTree = false
                ).fetchSemanticsNodes().size
            )
        }
        assertEquals(
            "the browse orientation row names the browse map's option",
            1,
            composeRule.onAllNodes(
                hasText(label(R.string.free_rotation)) and isSelectable() and
                    hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "orientation-browse")),
                useUnmergedTree = false
            ).fetchSemanticsNodes().size
        )
        assertEquals(
            "the navigation orientation row names the guided map's option",
            1,
            composeRule.onAllNodes(
                hasText(label(R.string.follow_direction)) and isSelectable() and
                    hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "orientation-navigation")),
                useUnmergedTree = false
            ).fetchSemanticsNodes().size
        )

        // The long-press row is the slider the setting documents: 250-1000 ms in 50 ms steps, the
        // stored default 500 ms in force (spec: `map-long-press-timeout`).
        val slider = composeRule
            .onNodeWithTag(SETTINGS_SLIDER_TAG_PREFIX + "long-press-timeout")
            .performScrollTo()
        slider.assertRangeInfoEquals(
            ProgressBarRangeInfo(
                AppSettings.LONG_PRESS_TIMEOUT_DEFAULT_MS.toFloat(),
                AppSettings.LONG_PRESS_TIMEOUT_MIN_MS.toFloat()..AppSettings.LONG_PRESS_TIMEOUT_MAX_MS.toFloat(),
                steps = (AppSettings.LONG_PRESS_TIMEOUT_MAX_MS - AppSettings.LONG_PRESS_TIMEOUT_MIN_MS) /
                    AppSettings.LONG_PRESS_TIMEOUT_STEP_MS - 1
            )
        )

        // The four phone rows carry the phone mark and none of the six shared rows carries the car's.
        composeRule.onAllNodes(hasContentDescription(label(R.string.settings_scope_phone)), useUnmergedTree = true)
            .assertCountEquals(4)
        composeRule.onAllNodes(hasContentDescription(label(R.string.settings_scope_car)), useUnmergedTree = true)
            .assertCountEquals(0)
    }

    /**
     * The "Erweitert" page draws the rendering row, its two values as options and its short help line,
     * and no row of another topic (spec: `settings-surface` — "Every persisted phone setting is
     * editable from the surface" / "Erweitert carries the rendering trade-off").
     *
     * The row moved here from "Karte", so the two halves this case holds are both new: the value is
     * offered where the topic says it is, and the Karte page no longer draws it. A row that moved in
     * the registry but stayed rendered under "Karte" fails the second half.
     */
    @Test
    fun theAdvancedPageRendersItsRow() {
        launchSurface(topic = SettingsTopic.ADVANCED)

        composeRule.onNodeWithText(label(R.string.rendering)).performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_help_render_mode)).assertIsDisplayed()
        assertEquals(
            "the rendering row offers its two values as options",
            2,
            composeRule.onAllNodes(
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "render-mode")) and isSelectable(),
                useUnmergedTree = false
            ).fetchSemanticsNodes().size
        )
        composeRule.onNodeWithText(label(R.string.map_style)).assertDoesNotExist()
        composeRule.onAllNodes(hasContentDescription(label(R.string.settings_scope_phone)), useUnmergedTree = true)
            .assertCountEquals(0)
    }

    /**
     * A `CHOICE` row names the option in force rather than the key the settings file stores, and a
     * pick persists exactly that option's key (spec: `settings-surface` — "A finite value set is
     * presented as options, never only by cycling").
     */
    @Test
    fun aChoiceRowNamesItsOptionAndPersistsThePick() {
        launchSurface(topic = SettingsTopic.MAP)

        // The stored default AUTOMATIC is named by its label and the key itself is shown nowhere:
        // the value line resolves the option instead of echoing what the settings file stores.
        composeRule.onAllNodes(hasText(DarkModePreference.AUTOMATIC.name)).assertCountEquals(0)
        composeRule.onAllNodes(
            hasText(label(R.string.automatic)) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).assertCountEquals(2)

        // Ambient light also offers "Off", so the dark-mode row's own option is the one clicked.
        composeRule.onNode(
            hasTestTag(SETTINGS_CHOICE_OPTION_TAG_PREFIX + DarkModePreference.OFF.name) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).performScrollTo().performClick()
        awaitStored { settings -> settings.darkMode == DarkModePreference.OFF }
        composeRule.waitForIdle()

        // The pick is the value in force: the row names it, and it is the marked option.
        composeRule.onNode(
            hasTestTag(SETTINGS_CHOICE_OPTION_TAG_PREFIX + DarkModePreference.OFF.name) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).assertIsSelected()
        composeRule.onAllNodes(
            hasText(label(R.string.automatic)) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).assertCountEquals(1)
        composeRule.onAllNodes(
            hasText(label(R.string.off)) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).assertCountEquals(2)
    }

    // ---- one stored value, three editors (tasks.md 3.3) ----

    /**
     * The orientation is one stored value with three editors, and each edit moves the other two
     * (spec: `compass-settings` — "Per-mode orientation setting"; tasks.md 3.3
     * `SettingsSurfaceTest#orientationStaysInSyncAcrossTheSheet`).
     *
     * The surface writes the document through [SettingsController], while the quick sheet and the
     * compass long press call the view model's setter — and neither may keep a copy of its own. So
     * this case walks one value through all three and reads it back both from the document and from
     * the state the compass needle and the sheet's marked option are drawn from.
     *
     * The three layers are the map screen's own: the compass of the chrome band, the sheet, and the
     * surface composed above them. Only the compass's dispatch is the test's — the expression
     * `MapCanvasScreen`'s `toggleOrientationAction` evaluates in browse — because the band needs the
     * whole chrome surface to compose; that the long press reaches this callback at all is
     * `CompassButtonComposeTest#longPressTriggersToggleOrientation`.
     */
    @Test
    fun orientationStaysInSyncAcrossTheSheet() {
        setUpMap()
        composeRule.setContent {
            val mapState by viewModel.uiState.collectAsState()
            Box(Modifier.fillMaxSize()) {
                CompassButton(
                    mapAngleRadians = mapState.viewport.angle,
                    gpsFixQuality = GpsFixQuality.GOOD,
                    isDarkPresentation = false,
                    onCenterClick = {},
                    onToggleOrientation = {
                        viewModel.onSetFreeFormOrientation(!mapState.freeFormNorthUp)
                    },
                    // Away from the sheet's own entry button, which this Box would otherwise lay over
                    // the compass: a gesture at the compass's coordinates would land on it instead.
                    modifier = Modifier.align(Alignment.TopEnd)
                )
                LocationOptionsOverlay(
                    state = QuickSheetState(
                        mode = MapMode.BROWSE,
                        freeFormNorthUp = mapState.freeFormNorthUp,
                        onSetFreeFormOrientation = { viewModel.onSetFreeFormOrientation(it) },
                        autoZoomEnabled = mapState.autoZoomEnabled,
                        onToggleAutoZoom = { viewModel.onToggleAutoZoom(it) }
                    )
                )
                SettingsSurfaceHost(
                    controller = viewModel.settingsController,
                    // The map screen's own wiring: the document a row writes is applied on the spot, so
                    // the map keeps the value live rather than waiting for the publish.
                    onRowWritten = { viewModel.applySurfaceWrite(it) }
                )
            }
        }
        composeRule.waitForIdle()
        assertTrue("the browse map starts north-up", viewModel.uiState.value.freeFormNorthUp)

        // 1. The surface's own row is an editor: its option writes the document and reaches the map.
        composeRule.runOnIdle { viewModel.settingsController.openTopic(SettingsTopic.MAP) }
        composeRule.waitForIdle()
        composeRule.onNode(
            hasTestTag(SETTINGS_CHOICE_OPTION_TAG_PREFIX + "free-rotation") and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "orientation-browse"))
        ).performScrollTo().performClick()
        awaitStored { settings -> !settings.freeFormNorthUp }
        composeRule.waitForIdle()
        assertFalse(
            "the surface's row reaches the running map, not only the file",
            viewModel.uiState.value.freeFormNorthUp
        )
        assertTrue(
            "the browse edit leaves the navigation mode's orientation alone",
            !viewModel.uiState.value.navNorthUp
        )
        assertTrue(
            "... and the navigation mode's stored value is untouched too",
            !runBlocking { SettingsStorage(context).load() }.navNorthUp
        )

        // 2. The compass long press is the second editor of the same value. The surface is closed
        // first: it is the topmost overlay while open, so a gesture at the compass's own coordinates
        // would land on the surface instead.
        composeRule.runOnIdle { viewModel.settingsController.close() }
        composeRule.waitForIdle()
        composeRule.onNodeWithContentDescription(label(R.string.compass))
            .performTouchInput { longClick() }
        awaitStored { settings -> settings.freeFormNorthUp }
        composeRule.waitForIdle()
        assertTrue(
            "the long press writes the value the surface's row wrote",
            viewModel.uiState.value.freeFormNorthUp
        )

        // 3. The quick sheet is the third, and it shows the value the other two left behind.
        composeRule.onNodeWithContentDescription("Location options").performClick()
        composeRule.waitForIdle()
        composeRule.onNodeWithText(label(R.string.north_up)).assertIsSelected()
        composeRule.onNodeWithText(label(R.string.free_rotation)).assertIsNotSelected()

        // ... and an edit made in the sheet moves the sheet as well as the map: the same value, drawn
        // from the same state, so the marked option and the map cannot disagree.
        composeRule.onNodeWithText(label(R.string.free_rotation)).performScrollTo().performClick()
        awaitStored { settings -> !settings.freeFormNorthUp }
        composeRule.waitForIdle()
        assertFalse(
            "the sheet's edit reaches the running map",
            viewModel.uiState.value.freeFormNorthUp
        )
        composeRule.onNodeWithText(label(R.string.free_rotation)).assertIsSelected()
    }

    /**
     * A topic page groups its rows under the section titles that own them, and a title is a heading
     * rather than a control (spec: `settings-surface` — "A topic page groups its rows under section
     * titles").
     */
    @Test
    fun theKartePageGroupsItsRowsUnderSectionTitles() {
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithText(label(R.string.settings_section_map_presentation))
            .performScrollTo()
            .assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_section_interaction))
            .performScrollTo()
            .assertIsDisplayed()
            .assertHasNoClickAction()
    }

    /**
     * The ambient-light row applies only while dark mode is Automatic, so the choice that makes it
     * inapplicable drops it instead of greying it (spec: `settings-surface` — "An inapplicable
     * section is omitted").
     */
    @Test
    fun anInapplicableRowIsOmitted() {
        launchSurface(topic = SettingsTopic.MAP)

        composeRule.onNodeWithText(label(R.string.ambient_light_dark_mode))
            .performScrollTo()
            .assertIsDisplayed()

        composeRule.onNode(
            hasTestTag(SETTINGS_CHOICE_OPTION_TAG_PREFIX + DarkModePreference.ON.name) and
                hasAnyAncestor(hasTestTag(SETTINGS_ROW_TAG_PREFIX + "dark-mode"))
        ).performScrollTo().performClick()
        awaitStored { settings -> settings.darkMode == DarkModePreference.ON }
        composeRule.waitForIdle()

        composeRule.onNodeWithText(label(R.string.ambient_light_dark_mode)).assertDoesNotExist()
    }

}
