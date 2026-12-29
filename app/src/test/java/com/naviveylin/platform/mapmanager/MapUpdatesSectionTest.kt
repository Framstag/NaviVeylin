package com.naviveylin.platform.mapmanager

import com.naviveylin.feature.mapmanager.UpdateTransferState

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.naviveylin.core.mapsource.port.MapUpdateItem
import com.naviveylin.core.mapsource.port.MapUpdateKind
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.UpdateState
import com.naviveylin.mapsource.MapCheckReport
import com.naviveylin.mapsource.MapUpdatesState
import com.naviveylin.test.ComposeSandboxRule
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/**
 * Compose UI tests for the updates section itself: what it states when there is nothing to update, what it
 * lists when there is, and which action each control dispatches.
 *
 * Whether the section is *present* at all is the map manager screen's rule (the active source), so that half
 * is asserted in `MapManagerScreenOrderingTest`, which renders the screen.
 *
 * Spec: map-updates — "The updates section belongs to the repository source" / "The updates section lists
 * what can be updated" / "The user can run the check on demand".
 */
@RunWith(RobolectricTestRunner::class)
class MapUpdatesSectionTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    private val berlin = MapUpdateItem(
        kind = MapUpdateKind.REGION,
        directoryName = "europe-germany-berlin",
        displayName = "Berlin",
        idPath = listOf("europe", "germany", "berlin"),
        state = UpdateState.UpdateAvailable(48L * 1024L * 1024L)
    )
    private val basemap = MapUpdateItem(
        kind = MapUpdateKind.BASEMAP,
        directoryName = "basemap",
        displayName = null,
        idPath = null,
        state = UpdateState.UpdateAvailable(1024L * 1024L * 1024L)
    )

    @Test
    fun noCheckHasRunYetIsStated() {
        show(MapUpdatesState(report = MapCheckReport.NeverChecked))

        composeRule.onNodeWithTag("map-updates-section").assertIsDisplayed()
        composeRule.onNodeWithTag("map-updates-status").assertIsDisplayed()
        composeRule.onNodeWithText("No update check has run yet").assertIsDisplayed()
        composeRule.onNodeWithTag("check-for-updates").assertIsDisplayed()
    }

    @Test
    fun nothingToUpdateIsStatedNotLeftBlank() {
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = emptyList())
            )
        )

        composeRule.onNodeWithText("No updates available", substring = true).assertIsDisplayed()
        composeRule.onNodeWithTag("map-updates-count").assertDoesNotExist()
        composeRule.onNodeWithTag("update-all").assertDoesNotExist()
    }

    @Test
    fun everyUpdatableItemIsListed() {
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin, basemap))
            )
        )

        composeRule.onNodeWithText("2 updates available").assertIsDisplayed()
        composeRule.onNodeWithTag("update-row-europe-germany-berlin").assertIsDisplayed()
        composeRule.onNodeWithTag("update-row-basemap").assertIsDisplayed()
        composeRule.onNodeWithText("Berlin").assertIsDisplayed()
        composeRule.onNodeWithText("World Basemap · 1024.0 MB").assertIsDisplayed()
        composeRule.onNodeWithTag("update-all").assertIsDisplayed()
    }

    @Test
    fun theRowActionsDispatchTheirOwnItem() {
        val updated = mutableListOf<MapUpdateItem>()
        var updateAllCalls = 0
        var checkCalls = 0
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin, basemap))
            ),
            onUpdate = { updated += it },
            onUpdateAll = { updateAllCalls++ },
            onCheck = { checkCalls++ }
        )

        composeRule.onNodeWithTag("update-europe-germany-berlin").performClick()
        composeRule.onNodeWithTag("update-all").performClick()
        composeRule.onNodeWithTag("check-for-updates").performClick()

        assertEquals(listOf(berlin), updated)
        assertEquals(1, updateAllCalls)
        assertEquals(1, checkCalls)
    }

    @Test
    fun aRunningTransferIsStatedAndCancellable() {
        val cancelled = mutableListOf<String>()
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin))
            ),
            transfers = mapOf(berlin.directoryName to UpdateTransferState.Transferring(42)),
            onCancel = { cancelled += it }
        )

        composeRule.onNodeWithText("Updating…").assertIsDisplayed()
        composeRule.onNodeWithTag("cancel-europe-germany-berlin").assertIsDisplayed()
        composeRule.onNodeWithTag("update-europe-germany-berlin").assertDoesNotExist()

        composeRule.onNodeWithTag("cancel-europe-germany-berlin").performClick()
        assertEquals(listOf(berlin.directoryName), cancelled)
    }

    @Test
    fun aFailedTransferIsStatedAndDismissed() {
        val dismissed = mutableListOf<String>()
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin))
            ),
            transfers = mapOf(
                berlin.directoryName to UpdateTransferState.Failed(
                    "The update could not be installed — the map you had is unchanged"
                )
            ),
            onDismissError = { dismissed += it }
        )

        composeRule.onNodeWithText("The update could not be installed — the map you had is unchanged")
            .assertIsDisplayed()
        composeRule.onNodeWithTag("ok-europe-germany-berlin").performClick()

        assertEquals(listOf(berlin.directoryName), dismissed)
    }

    @Test
    fun aCheckThatDidNotCompleteIsStated() {
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin)),
                lastAttemptFailure = RepositoryFailure.TransportFailed("offline")
            )
        )

        composeRule.onNodeWithTag("map-updates-check-failed").assertIsDisplayed()
        composeRule.onNodeWithTag("update-row-europe-germany-berlin").assertIsDisplayed()
    }

    @Test
    fun aCheckFailureStatesEachRepositoryFailuresLocalizedReason() {
        val cases = listOf(
            RepositoryFailure.CleartextBlocked to
                "The update check did not complete: the repository is served over unencrypted HTTP, " +
                "which this build refuses — use an https URL instead",
            RepositoryFailure.MalformedUrl to
                "The update check did not complete: the repository address is not usable — " +
                "enter it as https://host or https://host:port",
            RepositoryFailure.HttpStatus(503) to
                "The update check did not complete: the server answered with error 503",
            RepositoryFailure.TransportFailed("offline") to
                "The update check did not complete: the repository could not be reached (offline)",
            RepositoryFailure.UnsupportedSchema(7) to
                "The update check did not complete: the repository serves index version 7, " +
                "which is not supported"
        )
        var failure by mutableStateOf<RepositoryFailure>(cases.first().first)
        composeRule.setContent {
            androidx.compose.material3.MaterialTheme {
                MapUpdatesSection(
                    state = MapUpdatesState(
                        report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin)),
                        lastAttemptFailure = failure
                    ),
                    transfers = emptyMap(),
                    isUpdating = false,
                    onCheck = {},
                    onUpdate = {},
                    onUpdateAll = {},
                    onCancel = {},
                    onDismissError = {}
                )
            }
        }

        cases.forEach { (case, expected) ->
            composeRule.runOnIdle { failure = case }
            composeRule.onNodeWithText(expected).assertIsDisplayed()
            composeRule.onNodeWithText(case.javaClass.simpleName).assertDoesNotExist()
        }
    }

    @Test
    fun anUnmappedCheckFailureFallsBackToTheGenericMessage() {
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin)),
                lastAttemptFailure = RepositoryFailure.InstallFailed
            )
        )

        composeRule.onNodeWithText("The update check did not complete").assertIsDisplayed()
        composeRule.onNodeWithText("InstallFailed").assertDoesNotExist()
    }

    @Test
    fun aSingleUpdateHeaderKeepsItsActionsOnOneLine() {
        RuntimeEnvironment.setQualifiers("w411dp-h891dp")
        show(
            MapUpdatesState(
                report = MapCheckReport.Completed(checkedAtEpochMs = 0L, updates = listOf(berlin))
            )
        )

        val section = composeRule.onNodeWithTag("map-updates-section").getBoundsInRoot()
        val title = composeRule.onNodeWithText("Updates").getBoundsInRoot()
        val updateAll = composeRule.onNodeWithTag("update-all").getBoundsInRoot()
        val check = composeRule.onNodeWithTag("check-for-updates").getBoundsInRoot()
        val updateAllHeight = updateAll.bottom.value - updateAll.top.value
        val checkHeight = check.bottom.value - check.top.value

        assertTrue(
            "title/count sits above update-all: title=$title updateAll=$updateAll",
            title.bottom <= updateAll.top
        )
        assertTrue(
            "title/count sits above the check control: title=$title check=$check",
            title.bottom <= check.top
        )
        assertTrue(
            "check control is one line like update-all: updateAllHeight=$updateAllHeight checkHeight=$checkHeight check=$check",
            checkHeight <= updateAllHeight
        )
        assertTrue(
            "actions stay inside the section: check=$check section=$section",
            check.right <= section.right
        )
    }

    private fun show(
        state: MapUpdatesState,
        transfers: Map<String, UpdateTransferState> = emptyMap(),
        isUpdating: Boolean = false,
        onCheck: () -> Unit = {},
        onUpdate: (MapUpdateItem) -> Unit = {},
        onUpdateAll: () -> Unit = {},
        onCancel: (String) -> Unit = {},
        onDismissError: (String) -> Unit = {}
    ) {
        composeRule.setContent {
            androidx.compose.material3.MaterialTheme {
                MapUpdatesSection(
                    state = state,
                    transfers = transfers,
                    isUpdating = isUpdating,
                    onCheck = onCheck,
                    onUpdate = onUpdate,
                    onUpdateAll = onUpdateAll,
                    onCancel = onCancel,
                    onDismissError = onDismissError
                )
            }
        }
    }
}
