package com.naviveylin.platform.map
import com.naviveylin.core.runtime.BasemapReloadNotifier

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.framstag.libosmscout.client.DescriptionEntry
import com.framstag.libosmscout.client.FakeOSMScoutClient
import com.framstag.libosmscout.client.ObjectDescription
import com.naviveylin.data.AssetCopier
import com.naviveylin.settings.DarkModeController
import com.naviveylin.data.FavoriteRepository
import com.naviveylin.searchaddress.SearchHistoryRepository
import com.naviveylin.settings.SettingsStorage
import com.naviveylin.ui.settings.SettingsController
import com.naviveylin.data.ViewportStorage
import com.naviveylin.location.LocationService
import com.naviveylin.feature.share.SharedLocationHandler
import com.naviveylin.test.MainDispatcherRule
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.Locale
import com.naviveylin.mapstate.MapCanvasViewModel
import com.naviveylin.mapstate.cancelScopeForTest
import com.naviveylin.mapstate.dismissCandidatePicker
import com.naviveylin.mapstate.onCandidateSelected
import com.naviveylin.mapstate.onLongPress

/**
 * Candidate-picker flow (spec: long-press-candidate-picker): long-press with
 * multiple objects shows the picker instead of details; selecting a candidate
 * opens details with the marker on the object; dismissing clears everything.
 * No @Config — must run in the default Robolectric sandbox so the
 * FakeOSMScoutClient JNI stub loads correctly.
 */
@OptIn(ExperimentalCoroutinesApi::class)
@RunWith(RobolectricTestRunner::class)
class MapCanvasViewModelCandidatePickerTest {

    private lateinit var context: Context
    private lateinit var client: FakeOSMScoutClient
    private var viewModel: MapCanvasViewModel? = null

    @get:Rule
    val mainDispatcherRule = MainDispatcherRule()

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        client = FakeOSMScoutClient()
    }

    @After
    fun tearDown() {
        viewModel?.cancelScopeForTest()
        viewModel = null
    }

    private fun createViewModel(): MapCanvasViewModel {
        val vm = MapCanvasViewModel(
            viewportStorage = ViewportStorage(context),
            settingsController = SettingsController(SettingsStorage(context)),
            assetCopier = AssetCopier(context),
            client = client,
            favoriteRepository = FavoriteRepository(client),
            searchHistoryRepository = SearchHistoryRepository(context).also { it.defaultDispatcher = mainDispatcherRule.dispatcher },
            locationService = LocationService(context),
            darkModeController = DarkModeController(SettingsStorage(context)),
            sharedLocationHandler = SharedLocationHandler(),
            basemapReloadNotifier = BasemapReloadNotifier(),
            context = context
        )
        vm.defaultDispatcher = mainDispatcherRule.dispatcher
        viewModel = vm
        return vm
    }

    private fun candidate(
        name: String,
        type: String,
        lat: Double = Double.NaN,
        lon: Double = Double.NaN,
        offset: Long = 0L
    ): ObjectDescription {
        val entries = mutableListOf<DescriptionEntry>()
        if (name.isNotEmpty()) {
            entries.add(DescriptionEntry().apply {
                sectionKey = "General"
                labelKey = "Name"
                value = name
            })
        }
        entries.add(DescriptionEntry().apply {
            sectionKey = "General"
            labelKey = "Type"
            value = type
        })
        return ObjectDescription(entries, lat, lon, "area", type, offset)
    }

    @Test
    fun `long press with candidates shows picker not details`() = runTest(mainDispatcherRule.dispatcher) {
        val vm = createViewModel()
        client.nextCandidateDescriptions = listOf(
            candidate("Hotel Central", "tourism_hotel", 51.51, 7.41, 100L),
            candidate("Cafe", "amenity_cafe", 51.52, 7.42, 200L)
        )

        vm.onLongPress(51.5, 7.4)
        vm.uiState.first { it.showCandidatePicker }

        val s = vm.uiState.value
        assertTrue(s.showCandidatePicker)
        assertFalse(s.showDetailsSheet)
        assertEquals(2, s.candidateDescriptions.size)
        assertEquals("tourism_hotel", s.candidateDescriptions[0].objectTypeName)
        assertNull(s.objectDescription)
    }

    @Test
    fun `long press with no candidates shows no picker`() = runTest(mainDispatcherRule.dispatcher) {
        val vm = createViewModel()
        client.nextCandidateDescriptions = emptyList()

        vm.onLongPress(51.5, 7.4)
        advanceUntilIdle()

        val s = vm.uiState.value
        assertFalse(s.showCandidatePicker)
        assertFalse(s.showDetailsSheet)
        assertTrue(s.candidateDescriptions.isEmpty())
        assertNull(s.objectDescription)
        // Coordinate entry still selected (existing "no objects" behavior).
        assertEquals(51.5, s.selectedLocation?.lat ?: Double.NaN, 1e-9)
    }

    @Test
    fun `selecting candidate opens details with marker on object`() = runTest(mainDispatcherRule.dispatcher) {
        val vm = createViewModel()
        client.nextCandidateDescriptions = listOf(
            candidate("Hotel Central", "tourism_hotel", 51.51, 7.41, 100L)
        )

        vm.onLongPress(51.5, 7.4)
        vm.uiState.first { it.showCandidatePicker }

        val desc = vm.uiState.value.candidateDescriptions.first()
        vm.onCandidateSelected(desc)

        val s = vm.uiState.value
        assertFalse(s.showCandidatePicker)
        assertTrue(s.showDetailsSheet)
        assertTrue(s.isLongPress)
        assertEquals(desc, s.objectDescription)
        // Marker on the object center, not the press point.
        assertEquals(51.51, s.selectedLocation?.lat ?: Double.NaN, 1e-9)
        assertEquals(7.41, s.selectedLocation?.lon ?: Double.NaN, 1e-9)
    }

    @Test
    fun `selecting candidate without object coords falls back to press point`() = runTest(mainDispatcherRule.dispatcher) {
        val vm = createViewModel()
        client.nextCandidateDescriptions = listOf(
            candidate("Unnamed Building", "building", offset = 300L)
        )

        vm.onLongPress(51.5, 7.4)
        vm.uiState.first { it.showCandidatePicker }

        val desc = vm.uiState.value.candidateDescriptions.first()
        vm.onCandidateSelected(desc)

        val s = vm.uiState.value
        assertTrue(s.showDetailsSheet)
        assertEquals(51.5, s.selectedLocation?.lat ?: Double.NaN, 1e-9)
        assertEquals(7.4, s.selectedLocation?.lon ?: Double.NaN, 1e-9)
    }

    @Test
    fun `long press coordinate label is locale stable on a comma decimal device`() =
        runTest(mainDispatcherRule.dispatcher) {
            val previous = Locale.getDefault()
            try {
                Locale.setDefault(Locale.GERMANY)
                val vm = createViewModel()
                client.nextCandidateDescriptions = emptyList()

                vm.onLongPress(51.5, 7.4)
                advanceUntilIdle()

                // Locale-stable pair (spec: i18n-l10n — Coordinate string is
                // locale-stable): never "51,50000, 7,40000". The label is what
                // DetailsResolver's coordinate detector has to recognise.
                assertEquals("51.50000, 7.40000", vm.uiState.value.selectedLocation?.label)
            } finally {
                Locale.setDefault(previous)
            }
        }

    @Test
    fun `dismissing picker clears candidates and opens no details`() = runTest(mainDispatcherRule.dispatcher) {
        val vm = createViewModel()
        client.nextCandidateDescriptions = listOf(
            candidate("Hotel Central", "tourism_hotel", 51.51, 7.41, 100L)
        )

        vm.onLongPress(51.5, 7.4)
        vm.uiState.first { it.showCandidatePicker }

        vm.dismissCandidatePicker()

        val s = vm.uiState.value
        assertFalse(s.showCandidatePicker)
        assertFalse(s.showDetailsSheet)
        assertTrue(s.candidateDescriptions.isEmpty())
        assertNull(s.objectDescription)
        assertFalse(s.isLongPress)
    }
}
