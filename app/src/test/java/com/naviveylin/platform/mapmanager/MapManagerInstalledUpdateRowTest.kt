package com.naviveylin.platform.mapmanager

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertTextContains
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import com.framstag.libosmscout.client.AvailableMapEntry
import com.framstag.libosmscout.client.MapProvider
import com.naviveylin.core.mapsource.port.MapSource
import com.naviveylin.core.mapsource.port.MapSourceKind
import com.naviveylin.core.mapsource.port.MapUpdateItem
import com.naviveylin.core.mapsource.port.MapUpdateKind
import com.naviveylin.core.mapsource.port.UpdateState
import com.naviveylin.feature.mapmanager.UpdateTransferState
import com.naviveylin.mapsource.MapCheckReport
import com.naviveylin.mapsource.MapUpdatesState
import com.naviveylin.test.ComposeSandboxRule
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.mockito.kotlin.any
import org.mockito.kotlin.mock
import org.mockito.kotlin.whenever
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/**
 * Compose tests for the update state an installed map's own tree row carries.
 *
 * Spec: `map-updates` — "An installed map row reflects its available update and transfer".
 *
 * The row is rendered through the whole screen, because the state is joined at the call site: a case
 * checking only `MapUpdatesState` would pass while the installed row showed neither the update nor the
 * running transfer (issue #1792).
 */
@RunWith(RobolectricTestRunner::class)
class MapManagerInstalledUpdateRowTest {

    @get:Rule(order = 0)
    val composeSandbox = ComposeSandboxRule()

    @get:Rule
    val composeRule = createComposeRule()

    private val directoryName = "europe-germany-nordrhein-westfalen"
    private val displayName = "Nordrhein-Westfalen"
    private val provider = MapProvider("test", "http://127.0.0.1:1", "")

    private fun entry(name: String) =
        AvailableMapEntry(name, emptyList(), "desc", provider, 0L, "", 0L, -1)

    private fun repositorySource(): MapSource =
        MapSource(MapSourceKind.REPOSITORY, "http://127.0.0.1:1")

    private fun updateItem(): MapUpdateItem = MapUpdateItem(
        kind = MapUpdateKind.REGION,
        directoryName = directoryName,
        displayName = displayName,
        idPath = listOf("europe", "germany", "nordrhein-westfalen"),
        state = UpdateState.UpdateAvailable(48L * 1024L * 1024L)
    )

    private fun installedScreen(transfer: UpdateTransferState? = null): MapManagerViewModel {
        val mapEntry = entry(directoryName)
        val vm = mock<MapManagerViewModel>()
        val uiState = MapManagerUiState(
            availableEntries = listOf(mapEntry),
            installedMapPaths = setOf("/maps/$directoryName"),
            activeSource = repositorySource(),
            updateTransfers = if (transfer == null) emptyMap() else mapOf(directoryName to transfer)
        )
        whenever(vm.uiState).thenReturn(MutableStateFlow(uiState))
        whenever(vm.updates).thenReturn(
            MutableStateFlow(
                MapUpdatesState(
                    report = MapCheckReport.Completed(
                        checkedAtEpochMs = 1_756_000_000_000L,
                        updates = listOf(updateItem())
                    )
                )
            )
        )
        whenever(vm.getMapPath(mapEntry.name)).thenReturn("/maps/$directoryName")
        whenever(vm.installedMapSourceName(any())).thenReturn("karry.cz")
        whenever(vm.isMapInstalled(any())).thenReturn(true)
        whenever(vm.isMapDownloading(any())).thenReturn(false)
        whenever(vm.getDownloadState(any())).thenReturn(null)

        val basemap = mock<BasemapViewModel>()
        whenever(basemap.uiState).thenReturn(MutableStateFlow(BasemapUiState()))
        RuntimeEnvironment.setQualifiers("w411dp-h1200dp")
        composeRule.setContent {
            MapManagerScreen(onBack = {}, viewModel = vm, basemapViewModel = basemap)
        }
        composeRule.waitForIdle()
        return vm
    }

    @Test
    fun installedRowShowsLocalizedNameAndUpdateBadge() {
        installedScreen()

        val row = composeRule.onNodeWithTag("installed-row-$directoryName")
        row.assertIsDisplayed()
        row.assertTextContains(displayName)
        row.assertTextContains("Update available · 48.0 MB")
    }

    @Test
    fun installedRowShowsLiveProgressAndCancels() {
        val vm = installedScreen(UpdateTransferState.Transferring(42))
        val cancelled = mutableSetOf<String>()
        whenever(vm.cancelledUpdates).thenReturn(cancelled)

        val row = composeRule.onNodeWithTag("installed-row-$directoryName")
        row.assertIsDisplayed()
        row.assertTextContains("42%")
        composeRule.onNodeWithTag("installed-row-$directoryName-cancel").performClick()

        assertEquals(setOf(directoryName), cancelled)
    }

    @Test
    fun activeDownloadNamesTheLocalizedMapName() {
        installedScreen(UpdateTransferState.Transferring(42))

        composeRule.onNode(
            hasText(displayName) and hasAnyAncestor(hasTestTag("update-download-$directoryName"))
        ).assertIsDisplayed()
        composeRule.onNode(
            hasText(directoryName) and hasAnyAncestor(hasTestTag("update-download-$directoryName"))
        ).assertDoesNotExist()
    }

    @Test
    fun updatesSectionShowsTransferPercent() {
        installedScreen(UpdateTransferState.Transferring(42))

        composeRule.onNode(
            hasText("42%") and hasAnyAncestor(hasTestTag("update-row-$directoryName"))
        ).assertIsDisplayed()
    }
}
