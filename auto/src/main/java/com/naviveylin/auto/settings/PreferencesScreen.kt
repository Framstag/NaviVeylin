package com.naviveylin.auto.settings

import android.util.Log
import androidx.annotation.StringRes
import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.model.Action
import androidx.car.app.model.Header
import androidx.car.app.model.ItemList
import androidx.car.app.model.ListTemplate
import androidx.car.app.model.Row
import com.naviveylin.auto.R
import com.naviveylin.auto.host.ChosenVehicle
import com.naviveylin.auto.host.ChosenVehicleRecord
import com.naviveylin.core.platform.AutoEntryPoint
import com.naviveylin.core.port.AutoSettings
import com.naviveylin.core.port.AutoSettingsProvider
import com.naviveylin.core.runtime.BundledMapStyles
import com.naviveylin.core.vehicle.SelectionSource
import dagger.hilt.android.EntryPointAccessors
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import com.naviveylin.auto.host.carScreenScope
import com.naviveylin.auto.host.enableBackNavigation
import com.naviveylin.auto.host.carListTemplate
import com.naviveylin.auto.host.armScreenPush

/**
 * Android Auto preferences root (spec: `auto/preferences` — "The car's preferences are grouped
 * into sub-screens"): the settings topics, each opening a [PreferencesTopicScreen] with its rows.
 * The root lists no setting row, so a driver never scrolls one long mixed list, and a topic is one
 * row list per screen (design D6).
 *
 * Changes are persisted through [AutoSettingsProvider] to the same settings storage the phone app
 * uses, and the topic screens read the same storage, so a value picked here and a value picked on
 * the phone are the same value.
 *
 * Uses [ListTemplate] (not [PaneTemplate]): PaneTemplate rows do not support
 * click listeners (car-app constraint `ROW_CONSTRAINTS_PANE`). ListTemplate is
 * the most broadly supported list template across hosts (projection and AAOS).
 */
class PreferencesScreen private constructor(
    carContext: CarContext,
    private val settingsProvider: AutoSettingsProvider,
    private val stylesLoader: () -> List<String>,
    private val onDarkModeChanged: (String) -> Unit = {},
    /** The live session's vehicle, named by the read-only row the root carries (design D9). */
    private val chosenVehicle: StateFlow<ChosenVehicle?> = ChosenVehicleRecord.chosen
) : Screen(carContext) {

    /** Production path: resolve the provider and the live style list via Hilt. */
    constructor(carContext: CarContext, onDarkModeChanged: (String) -> Unit = {}) : this(
        carContext,
        settingsProviderFor(carContext),
        stylesLoaderFor(carContext),
        onDarkModeChanged
    )

    /** Test path: injected provider, the bundled fallback style list and an injected chosen vehicle. */
    constructor(
        carContext: CarContext,
        settingsProvider: AutoSettingsProvider,
        onDarkModeChanged: (String) -> Unit = {},
        chosenVehicle: StateFlow<ChosenVehicle?> = ChosenVehicleRecord.chosen
    ) : this(
        carContext,
        settingsProvider,
        { BundledMapStyles.USER_SELECTABLE },
        onDarkModeChanged,
        chosenVehicle
    )

    private val scope = carScreenScope("PreferencesScreen")

    private var settings: AutoSettings? = null
    private var loaded = false

    /**
     * Render-recovery for the async settings load (spec: auto/preferences —
     * "Settings screens never wedge on a loading placeholder"): watchdog
     * re-invalidate, guarded invalidate, capped recovery ending in the error
     * row, re-render on re-visibility.
     */
    private val guard = SettingsLoadGuard(
        scope = scope,
        invalidate = { invalidate() },
        contentLoaded = { loaded && settings != null }
    )

    init {
        enableBackNavigation()
        loadSettings()
        // Re-read on re-visibility: the topics depend on the settings document, and a value changed
        // on a topic screen must not leave the root showing a stale set of topics
        // (spec: auto/preferences — "Screen reflects saved value").
        observeSettingsLifecycle(scope, guard, onReVisible = ::loadSettings)
    }

    private fun loadSettings() {
        guard.onLoadStarted()
        scope.launch {
            val result = runCatching { settingsProvider.load() }
            settings = result.getOrNull()
            loaded = result.isSuccess
            if (result.isFailure) {
                Log.w(TAG, "settings load failed", result.exceptionOrNull())
                guard.onLoadFailed()
            } else {
                guard.onLoadSucceeded()
            }
        }
    }

    /** Error-row Retry action: start a fresh load cycle (guard resets its budget). */
    internal fun onRetry() = loadSettings()

    override fun onGetTemplate(): ListTemplate = carListTemplate(carContext, ::buildTemplate)

    /** Template body; guarded by [carListTemplate] (spec: car-host-fault-isolation). */
    private fun buildTemplate(): ListTemplate {
        val current = settings
        val itemList = if (guard.failed) {
            // Recovery exhausted (or the load itself failed): explicit error
            // row with Retry instead of an inert infinite placeholder.
            ItemList.Builder()
                .addItem(Row.Builder().setTitle(carContext.getString(R.string.settings_unavailable)).build())
                .addItem(
                    Row.Builder()
                        .setTitle(carContext.getString(R.string.retry))
                        .setOnClickListener { onRetry() }
                        .build()
                )
                .build()
        } else if (!loaded || current == null) {
            ItemList.Builder()
                .addItem(Row.Builder().setTitle(carContext.getString(R.string.loading)).build())
                .build()
        } else {
            val builder = ItemList.Builder()
            PreferencesScreenMapper.topics(current, stylesLoader()).forEach { topic ->
                builder.addItem(
                    Row.Builder()
                        .setTitle(carContext.getString(topic.titleRes))
                        .setOnClickListener { onOpenTopic(topic) }
                        .build()
                )
            }
            chosenVehicleRow()?.let { builder.addItem(it) }
            builder.build()
        }

        return ListTemplate.Builder()
            .setHeader(
                Header.Builder()
                    .setTitle(carContext.getString(R.string.preferences))
                    .setStartHeaderAction(Action.BACK)
                    .build()
            )
            .setSingleList(itemList)
            .build()
    }

    /**
     * The read-only row naming the live session's vehicle and how it was chosen (spec: `vehicle-profile` —
     * "The car's preferences root names the chosen vehicle"), or null while no session has chosen one. It
     * is read-only on purpose: editing a plug while driving is not a driver-safe interaction (design D9).
     */
    private fun chosenVehicleRow(): Row? {
        val chosen = chosenVehicle.value ?: return null
        return Row.Builder()
            .setTitle(carContext.getString(R.string.chosen_vehicle, chosen.label))
            .addText(carContext.getString(chosenVehicleSourceRes(chosen.source)))
            .build()
    }

    /** The driver-facing name of a selection's source; one word per source of design D9. */
    @StringRes
    private fun chosenVehicleSourceRes(source: SelectionSource): Int = when (source) {
        SelectionSource.MODEL_MATCH -> R.string.chosen_vehicle_source_model_match
        SelectionSource.THIS_HEAD_UNIT -> R.string.chosen_vehicle_source_this_head_unit
        SelectionSource.CREATED -> R.string.chosen_vehicle_source_created
        SelectionSource.DEFAULT -> R.string.chosen_vehicle_source_default
        // A session that chose no vehicle records none, so this word is on no row today; the mapping stays
        // total because the source set is the selection's, not this screen's.
        SelectionSource.NONE -> R.string.chosen_vehicle_source_none
    }

    /** Open [topic]'s rows; back from there returns to this list, not to the map. */
    internal fun onOpenTopic(topic: PreferenceTopic) {
        armScreenPush(carContext, scope, "PreferencesTopicScreen (${topic.name})") {
            PreferencesTopicScreen(
                carContext = carContext,
                topic = topic,
                settingsProvider = settingsProvider,
                stylesLoader = stylesLoader,
                onDarkModeChanged = onDarkModeChanged
            )
        }
    }

    private companion object {
        private const val TAG = "PreferencesScreen"

        fun settingsProviderFor(carContext: CarContext): AutoSettingsProvider =
            EntryPointAccessors.fromApplication(
                carContext.applicationContext,
                AutoEntryPoint::class.java
            ).autoSettingsProvider()

        /** Live style list from the device stylesheet dir, cut to the route-capable set; that set on failure. */
        fun stylesLoaderFor(carContext: CarContext): () -> List<String> = {
            val entryPoint = EntryPointAccessors.fromApplication(
                carContext.applicationContext,
                AutoEntryPoint::class.java
            )
            runCatching {
                BundledMapStyles.selectable(
                    entryPoint.autoClientProvider().client().getAvailableStyleSheets()
                )
            }.getOrDefault(BundledMapStyles.USER_SELECTABLE)
        }
    }
}