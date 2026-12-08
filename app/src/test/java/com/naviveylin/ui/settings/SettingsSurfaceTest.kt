package com.naviveylin.ui.settings

import android.Manifest
import android.app.Application
import android.content.Context
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.SemanticsNodeInteraction
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertHasClickAction
import androidx.compose.ui.test.assertHasNoClickAction
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotSelected
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isSelectable
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertRangeInfoEquals
import androidx.compose.ui.test.onChildren
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.height
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.LocationEntry
import com.framstag.libosmscout.client.RouteEntry
import com.framstag.libosmscout.client.Vehicle
import com.naviveylin.R
import com.naviveylin.core.runtime.BasemapReloadNotifier
import com.naviveylin.core.runtime.BundledMapStyles
import com.naviveylin.core.geometry.VehicleAnchorPosition
import com.naviveylin.data.AppSettings
import com.naviveylin.data.AssetCopier
import com.naviveylin.data.DarkModeController
import com.naviveylin.data.DarkModePreference
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.data.SearchHistoryRepository
import com.naviveylin.data.SettingsStorage
import com.naviveylin.data.ViewportStorage
import com.naviveylin.data.routingProfileFor
import com.naviveylin.location.LocationService
import com.naviveylin.navigation.NavigationViewModel
import com.naviveylin.test.ComposeSandboxRule
import com.naviveylin.test.MainDispatcherRule
import com.naviveylin.test.engineUnderTest
import com.naviveylin.ui.MainScreen
import com.naviveylin.platform.map.CompassButton
import com.naviveylin.platform.map.GpsFixQuality
import com.naviveylin.platform.map.LocationOptionsOverlay
import com.naviveylin.platform.map.MapCanvasViewModel
import com.naviveylin.platform.map.MapMenu
import com.naviveylin.platform.map.MapMode
import com.naviveylin.platform.map.QuickSheetState
import com.naviveylin.platform.map.applySurfaceWrite
import com.naviveylin.platform.map.enterFreeDrive
import com.naviveylin.platform.map.onSetFreeFormOrientation
import com.naviveylin.platform.map.onToggleAutoZoom
import com.naviveylin.platform.map.openRoutePanelWithStart
import com.naviveylin.platform.map.setNavigationViewModel
import com.naviveylin.platform.map.setRoutePanelViewModel
import com.naviveylin.ui.route.RouteOverlayAnchor
import com.naviveylin.ui.route.RoutePanelViewModel
import com.naviveylin.ui.route.RouteSessionState
import java.io.File
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf

/**
 * The settings surface as the phone draws it (spec: `settings-surface`, spec: `settings-taxonomy`).
 *
 * Two fixtures stand behind these cases and the difference between them is the point:
 *
 * - the **registry** (`SettingsRegistry.root`) is the real root the app renders — six topics and, in
 *   this group, no rows at all (the topic tables fill in tasks.md groups 3-5);
 * - a **fixture table** feeds the topic page, because a page's sections, help lines, scope marks and
 *   link rows have to be asserted before the rows that carry them land. `SettingsRegistryTest` reads
 *   its rules the same way, and neither fixture row is ever declared in the registry.
 *
 * The frame verdict over a rendered map — does the surface leave the renderer drawing — is the
 * device step (`pixel-check`); what is asserted here is what a host test can see: the map band keeps
 * its size and the map's own state (mode, follow, route session) is untouched by the surface
 * (`MapLayerStackComposeTest` splits the same way).
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class SettingsSurfaceTest : SettingsSurfaceTestBase() {


    // ---- the root and a topic page (tasks.md 2.1) ----

    /**
     * The root is the six topics and nothing else (spec: `settings-taxonomy` — "Root lists the six
     * topics"; tasks.md 2.1 `theRootShowsSixTopicsAndNoSettingRow`).
     */
    @Test
    fun theRootShowsSixTopicsAndNoSettingRow() {
        launchSurface()
        composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).assertIsDisplayed()
        composeRule.onNodeWithTag(SETTINGS_ROOT_TAG).assertIsDisplayed()
        for (topic in SettingsTopic.values()) {
            composeRule.onNodeWithText(context.getString(topic.titleRes)).assertIsDisplayed()
        }
        // No setting row is on the root: a row would be a control, and the root holds none.
        composeRule.onAllNodes(isToggleable(), useUnmergedTree = true).assertCountEquals(0)
    }

    /**
     * A topic page is one column of rows under section titles, and a section title is not a control
     * (spec: `settings-surface` — "A topic page groups its rows under section titles"; tasks.md 2.1
     * `aTopicPageShowsSections`).
     */
    @Test
    fun aTopicPageShowsSections() {
        val presentation = SettingsSection(SettingsTopic.MAP, android.R.string.ok)
        val handling = SettingsSection(SettingsTopic.MAP, android.R.string.cancel)
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.MAP,
                    listOf(
                        row(key = "style", section = presentation, labelRes = R.string.settings_scope_phone),
                        row(key = "poi", section = presentation, labelRes = R.string.settings_scope_car),
                        row(key = "long-press", section = handling, labelRes = R.string.settings_open_surface)
                    )
                )
            ),
            topic = SettingsTopic.MAP
        )

        composeRule.onNodeWithTag(SETTINGS_TOPIC_TAG).assertIsDisplayed()
        composeRule.onNodeWithText(label(android.R.string.ok)).assertIsDisplayed().assertHasNoClickAction()
        composeRule.onNodeWithText(label(android.R.string.cancel)).assertIsDisplayed().assertHasNoClickAction()
        composeRule.onNodeWithText(label(R.string.settings_scope_phone)).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_scope_car)).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_open_surface)).assertIsDisplayed()
        // The title sits above the rows it owns, not after them.
        val title = composeRule.onNodeWithText(label(android.R.string.ok)).getBoundsInRoot()
        val firstRow = composeRule.onNodeWithText(label(R.string.settings_scope_phone)).getBoundsInRoot()
        assertTrue(
            "the section title must sit above its first row, title=$title row=$firstRow",
            title.bottom <= firstRow.top
        )
    }

    /**
     * A row's short help line renders beneath its label in the supporting style, and a row without
     * help text stays single-line (spec: `settings-taxonomy` — "A short help line sits under the
     * label"; tasks.md 2.1 `aShortHelpLineSitsUnderTheLabel`).
     */
    @Test
    fun aShortHelpLineSitsUnderTheLabel() {
        val section = SettingsSection(SettingsTopic.MAP, android.R.string.ok)
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.MAP,
                    listOf(
                        row(
                            key = "with-help",
                            section = section,
                            labelRes = android.R.string.copy,
                            helpShortRes = android.R.string.cancel
                        ),
                        row(key = "without-help", section = section, labelRes = android.R.string.yes)
                    )
                )
            ),
            topic = SettingsTopic.MAP
        )

        composeRule.onNodeWithText("Copy").assertIsDisplayed()
        // A row is one control (its switch toggles from the whole row), so its merged node carries
        // both texts and the same bounds: the two lines are measured on the unmerged tree, where
        // each keeps its own place under the row's label.
        val label = composeRule.onNodeWithText("Copy", useUnmergedTree = true).getBoundsInRoot()
        val help = composeRule.onNodeWithText("Cancel", useUnmergedTree = true).getBoundsInRoot()
        assertTrue(
            "the help line must render beneath its label, label=$label help=$help",
            label.bottom <= help.top
        )
        // The row that declares no help text carries none: one help line, not two.
        composeRule.onAllNodes(hasText("Cancel")).assertCountEquals(1)
    }

    /**
     * A surface-specific row carries a surface icon whose content description names the surface; a
     * shared row carries none (spec: `settings-taxonomy` — "A car-only row is marked for the car" and
     * "A shared row carries no mark"; tasks.md 2.1 `aSharedRowCarriesNoSurfaceIcon`).
     */
    @Test
    fun aSharedRowCarriesNoSurfaceIcon() {
        val section = SettingsSection(SettingsTopic.HINTS_AND_LANGUAGE, android.R.string.ok)
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.HINTS_AND_LANGUAGE,
                    listOf(
                        row(key = "shared", section = section, labelRes = android.R.string.copy),
                        row(
                            key = "phone-only",
                            section = section,
                            labelRes = android.R.string.yes,
                            scope = SettingScope.PHONE,
                            surfaceContentDescriptionRes = R.string.settings_scope_phone
                        ),
                        row(
                            key = "car-only",
                            section = section,
                            labelRes = android.R.string.no,
                            scope = SettingScope.CAR,
                            surfaceContentDescriptionRes = R.string.settings_scope_car
                        )
                    )
                )
            ),
            topic = SettingsTopic.HINTS_AND_LANGUAGE
        )

        composeRule.onNodeWithContentDescription("Phone only").assertIsDisplayed()
        composeRule.onNodeWithContentDescription("Android Auto").assertIsDisplayed()
        // Exactly the two surface-specific rows carry a mark; the shared row carries none.
        composeRule.onAllNodes(
            hasContentDescription("Phone only") or hasContentDescription("Android Auto"),
            useUnmergedTree = true
        ).assertCountEquals(2)
    }

    /**
     * A section whose rows do not apply to the current document is omitted, not greyed (spec:
     * `settings-surface` — "An inapplicable section is omitted"; tasks.md 2.5
     * `anInapplicableSectionIsOmitted`).
     */
    @Test
    fun anInapplicableSectionIsOmitted() {
        val always = SettingsSection(SettingsTopic.MAP, android.R.string.ok)
        val conditional = SettingsSection(SettingsTopic.MAP, android.R.string.cancel)
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.MAP,
                    listOf(
                        row(key = "always", section = always, labelRes = R.string.settings_scope_phone),
                        row(
                            key = "conditional",
                            section = conditional,
                            labelRes = R.string.settings_scope_car,
                            enabled = { false }
                        )
                    )
                )
            ),
            topic = SettingsTopic.MAP
        )

        composeRule.onNodeWithText(label(android.R.string.ok)).assertIsDisplayed()
        composeRule.onNodeWithText(label(R.string.settings_scope_phone)).assertIsDisplayed()
        // The section whose only row does not apply is omitted with it.
        composeRule.onNodeWithText(label(android.R.string.cancel)).assertDoesNotExist()
        composeRule.onNodeWithText(label(R.string.settings_scope_car)).assertDoesNotExist()
    }

    /**
     * A link row leaves the surface instead of editing a value (spec: `settings-taxonomy` — "A link
     * row leaves the surface"; tasks.md 2.5 `theMapManagerRowOpensTheMapManager`).
     */
    @Test
    fun theMapManagerRowOpensTheMapManager() {
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.MAPS_AND_DATA,
                    listOf(
                        row(
                            key = "map-manager",
                            section = SettingsSection(SettingsTopic.MAPS_AND_DATA, android.R.string.ok),
                            labelRes = android.R.string.copy,
                            control = SettingControl.LINK,
                            // A link row carries its destination rather than a write, so the row
                            // leaves the surface for the screen its payload names.
                            payload = SettingControlPayload.Open(SettingsLinkTarget.MAP_MANAGER),
                            write = null
                        )
                    )
                )
            ),
            topic = SettingsTopic.MAPS_AND_DATA
        )

        composeRule.onNodeWithText("Copy").performClick()

        assertEquals("the link row must open the map manager", 1, mapManagerOpened)
        composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).assertIsDisplayed()
    }

    /**
     * The About row opens the dialog the app already owns (spec: `settings-surface`; tasks.md 2.5
     * `theAboutRowOpensTheDialog`).
     */
    @Test
    fun theAboutRowOpensTheDialog() {
        launchSurface(
            root = listOf(
                SettingsTopicTable(
                    SettingsTopic.ABOUT,
                    listOf(
                        row(
                            key = "about",
                            section = SettingsSection(SettingsTopic.ABOUT, android.R.string.ok),
                            labelRes = android.R.string.copy,
                            control = SettingControl.LINK,
                            payload = SettingControlPayload.Open(SettingsLinkTarget.ABOUT),
                            write = null
                        )
                    )
                )
            ),
            topic = SettingsTopic.ABOUT
        )

        composeRule.onNodeWithText("Copy").performClick()

        assertEquals("the About row must open the existing dialog", 1, aboutOpened)
    }

    // ---- the three entry points (tasks.md 2.3) ----

    /**
     * The map menu's Settings entry opens the surface at its root, above the map (spec:
     * `settings-surface` — "The map menu opens the surface"; spec: `map-menu` — "Settings entry";
     * tasks.md 2.3 `theMapMenuOpensTheRoot`).
     */
    @Test
    fun theMapMenuOpensTheRoot() {
        composeRule.setContent {
            Box(Modifier.fillMaxSize()) {
                MapMenu(
                    expanded = true,
                    onDismiss = {},
                    onDownloadMaps = {},
                    onOpenFavorites = {},
                    onOpenSearch = {},
                    onOpenSettings = { controller.openRoot() },
                    onOpenAbout = {},
                    toasterTopPadding = 4.dp
                )
                SettingsSurfaceHost(
                    controller = controller,
                    onOpenMapManager = { mapManagerOpened++ },
                    onOpenAbout = { aboutOpened++ }
                )
            }
        }

        composeRule.onNodeWithText("Settings").performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_ROOT_TAG).assertIsDisplayed()
        composeRule.onNodeWithText(context.getString(SettingsTopic.MAP.titleRes)).assertIsDisplayed()
    }

    /**
     * The start screen's menu opens the same surface at its root, so the no-map screen has the
     * settings path it never had (spec: `settings-surface` — "The start screen menu opens the
     * surface"; tasks.md 2.3 `theStartScreenMenuOpensTheRoot`).
     */
    @Test
    fun theStartScreenMenuOpensTheRoot() {
        composeRule.setContent {
            MainScreen(
                onNavigateToMapManager = {},
                settingsViewModel = SettingsViewModel(controller)
            )
        }

        composeRule.onNodeWithContentDescription("Menu").performClick()
        composeRule.onNodeWithText("Settings").performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_ROOT_TAG).assertIsDisplayed()
        composeRule.onNodeWithText(context.getString(SettingsTopic.MAP.titleRes)).assertIsDisplayed()
    }

    /**
     * The quick sheet's last row closes the sheet and opens the surface, so the two are never open at
     * once (spec: `settings-surface` — "The sheet's entry row opens the surface"; tasks.md 2.3
     * `theSheetRowClosesTheSheetAndOpensTheSurface`).
     */
    @Test
    fun theSheetRowClosesTheSheetAndOpensTheSurface() {
        composeRule.setContent {
            Box(Modifier.fillMaxSize()) {
                LocationOptionsOverlay(
                    // BROWSE is enough: this case needs none of the mode-live controls, only the
                    // entry row the sheet puts last in every map state.
                    state = QuickSheetState(mode = MapMode.BROWSE),
                    onOpenSettings = { controller.openRoot() }
                )
                SettingsSurfaceHost(
                    controller = controller,
                    onOpenMapManager = { mapManagerOpened++ },
                    onOpenAbout = { aboutOpened++ }
                )
            }
        }

        composeRule.onNodeWithContentDescription("Location options").performClick()
        composeRule.waitForIdle()
        // The sheet scrolls: its last row is reached the way a user reaches it.
        composeRule.onNodeWithText("All settings").performScrollTo().performClick()
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_ROOT_TAG).assertIsDisplayed()
        // The sheet is gone: its last row is not on screen any more.
        composeRule.onNodeWithText("All settings").assertDoesNotExist()
    }

    // ---- the map behind the surface (tasks.md 2.2) ----

    private lateinit var viewModel: MapCanvasViewModel
    private lateinit var routePanelViewModel: RoutePanelViewModel

    /**
     * The surface is an overlay in the map screen's modal band: the map band keeps its size, follow
     * mode stays engaged and a calculated route survives the surface (spec: `settings-surface` — "The
     * map keeps running behind the surface"; tasks.md 2.2
     * `theMapKeepsRenderingWhileTheSurfaceIsOpen`).
     */
    @Test
    fun theMapKeepsRenderingWhileTheSurfaceIsOpen() {
        val client = setUpMap()
        openSessionOnRoute()
        viewModel.enterFreeDrive()
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        var mapSize = IntSize.Zero
        composeRule.setContent {
            Box(Modifier.fillMaxSize()) {
                Box(
                    Modifier
                        .fillMaxSize()
                        .testTag("map-frame")
                        .onSizeChanged { mapSize = it }
                )
                SettingsSurfaceHost(
                    controller = viewModel.settingsController,
                    onOpenMapManager = { mapManagerOpened++ },
                    onOpenAbout = { aboutOpened++ }
                )
            }
        }
        composeRule.waitForIdle()
        val sizeBefore = mapSize
        assertTrue("the map band measures before the surface opens", sizeBefore.height > 0)

        composeRule.runOnIdle { viewModel.settingsController.openRoot() }
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).assertIsDisplayed()
        // It fills the screen height, not a band of it: the surface's bounds are the root's
        // (spec: `settings-surface` — "The surface covers the full height").
        val surfaceHeight = composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).getBoundsInRoot().height
        val rootHeight = composeRule.onRoot().getBoundsInRoot().height
        assertEquals(
            "the surface fills the screen height",
            rootHeight.value,
            surfaceHeight.value,
            0.5f
        )
        assertEquals("the map band keeps its size while the surface is open", sizeBefore, mapSize)
        assertTrue(
            "the map's own state is untouched: follow mode stays engaged",
            viewModel.uiState.value.followMode
        )
        assertEquals(
            "the route session is still in progress while the surface is open",
            RouteSessionState.REVIEWING,
            routePanelViewModel.sessionState.value
        )
        assertEquals(
            "the surface reads the same client the map renders with",
            client,
            viewModel.osmscoutClient
        )
    }

    /**
     * Dismissing the surface returns the map it was opened over (spec: `settings-surface` —
     * "Dismissing returns the untouched map"; tasks.md 2.2 `dismissingReturnsTheUntouchedMap`).
     */
    @Test
    fun dismissingReturnsTheUntouchedMap() {
        setUpMap()
        viewModel.enterFreeDrive()
        mainDispatcherRule.dispatcher.scheduler.advanceUntilIdle()
        composeRule.setContent {
            Box(Modifier.fillMaxSize()) {
                Box(Modifier.fillMaxSize().testTag("map-frame"))
                SettingsSurfaceHost(
                    controller = viewModel.settingsController,
                    onOpenMapManager = { mapManagerOpened++ },
                    onOpenAbout = { aboutOpened++ }
                )
            }
        }
        composeRule.waitForIdle()
        val modeBefore = viewModel.mode
        val followBefore = viewModel.uiState.value.followMode
        val viewportBefore = viewModel.uiState.value.viewport
        assertTrue("free driving follows the vehicle", followBefore)

        composeRule.runOnIdle { viewModel.settingsController.openRoot() }
        composeRule.waitForIdle()
        composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).assertIsDisplayed()

        composeRule.runOnIdle { viewModel.settingsController.close() }
        composeRule.waitForIdle()

        composeRule.onNodeWithTag(SETTINGS_SURFACE_TAG).assertDoesNotExist()
        assertEquals("the mode is the one the surface was opened over", modeBefore, viewModel.mode)
        assertEquals(
            "follow mode is the one the surface was opened over",
            followBefore,
            viewModel.uiState.value.followMode
        )
        assertEquals(
            "the camera is the one the surface was opened over",
            viewportBefore,
            viewModel.uiState.value.viewport
        )
    }

}
