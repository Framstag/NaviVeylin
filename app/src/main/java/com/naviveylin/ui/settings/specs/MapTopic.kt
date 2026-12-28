package com.naviveylin.ui.settings.specs

import com.naviveylin.R
import com.naviveylin.core.runtime.BundledMapStyles
import com.naviveylin.data.AmbientLightSensitivity
import com.naviveylin.settings.AppSettings
import com.naviveylin.settings.DarkModePreference
import com.naviveylin.ui.settings.SettingChoice
import com.naviveylin.ui.settings.SettingControl
import com.naviveylin.ui.settings.SettingControlPayload
import com.naviveylin.ui.settings.SettingScope
import com.naviveylin.ui.settings.SettingSpec
import com.naviveylin.ui.settings.SettingsSection
import com.naviveylin.ui.settings.SettingsTopic

/** The rows that decide what the map draws (spec: `map-styles`). */
internal val mapPresentationSection =
    SettingsSection(SettingsTopic.MAP, R.string.settings_section_map_presentation)

/**
 * The rows that decide how the map behaves while the user moves: the long press the map waits for,
 * and the two values the quick sheet shows live (spec: `map-long-press-timeout`, spec:
 * `compass-settings`).
 */
internal val mapInteractionSection =
    SettingsSection(SettingsTopic.MAP, R.string.settings_section_interaction)

/**
 * The orientation values, named as the quick sheet and the compass button name them.
 *
 * The key says what the stored orientation means, not the boolean the settings file holds: a reader
 * that echoed `true`/`false` would name neither of the two modes the user picks
 * (spec: `compass-settings` — Per-mode orientation setting).
 */
private const val ORIENTATION_NORTH_UP = "north-up"

/** Free-form mode's follow-direction value: the browse map turns with the device. */
private const val ORIENTATION_FREE_ROTATION = "free-rotation"

/** Navigation mode's follow-direction value: the guided map turns with the driving direction. */
private const val ORIENTATION_FOLLOW_DIRECTION = "follow-direction"

/**
 * The options of a value with two to four stored values, keyed by what the settings file holds so a
 * row never renames a persisted value (spec: `settings-taxonomy` — "A setting appears once").
 */
private val darkModeChoices = listOf(
    SettingChoice(key = DarkModePreference.ON.name, labelRes = R.string.on),
    SettingChoice(key = DarkModePreference.OFF.name, labelRes = R.string.off),
    SettingChoice(key = DarkModePreference.AUTOMATIC.name, labelRes = R.string.automatic)
)

private val ambientSensitivityChoices = listOf(
    SettingChoice(key = AmbientLightSensitivity.OFF.name, labelRes = R.string.off),
    SettingChoice(key = AmbientLightSensitivity.HIGH.name, labelRes = R.string.sensitivity_high),
    SettingChoice(key = AmbientLightSensitivity.MEDIUM.name, labelRes = R.string.sensitivity_medium),
    SettingChoice(key = AmbientLightSensitivity.LOW.name, labelRes = R.string.sensitivity_low)
)


/**
 * The colours a user can choose for the active route's fill, per presentation. The empty key is the
 * stylesheet's own default; every other key is a stylesheet hex, so the stored value is the colour
 * itself and the renderer's ColorFeature reads it directly. Both presentations share the list; the
 * guard refuses a colour that is unreadable in the presentation it is offered for (spec:
 * `route-appearance`).
 */
private val routeColourChoices = listOf(
    SettingChoice(key = "", labelRes = R.string.route_colour_default),
    SettingChoice(key = "#ba68c8d9", labelRes = R.string.route_colour_violet),
    SettingChoice(key = "#1e88e5", labelRes = R.string.route_colour_blue),
    SettingChoice(key = "#00897b", labelRes = R.string.route_colour_teal),
    SettingChoice(key = "#43a047", labelRes = R.string.route_colour_green),
    SettingChoice(key = "#4a148c", labelRes = R.string.route_colour_deep_violet),
    SettingChoice(key = "#880e4f", labelRes = R.string.route_colour_magenta),
    SettingChoice(key = "#004d40", labelRes = R.string.route_colour_dark_teal),
    SettingChoice(key = "#1b5e20", labelRes = R.string.route_colour_dark_green),
    SettingChoice(key = "#37474f", labelRes = R.string.route_colour_slate),
    SettingChoice(key = "#fb8c00", labelRes = R.string.route_colour_orange)
)

/** The two orientations of the browse map, labelled as the quick sheet labels them
 * (spec: `compass-settings` — Per-mode orientation setting).
 */
private val browseOrientationChoices = listOf(
    SettingChoice(key = ORIENTATION_NORTH_UP, labelRes = R.string.north_up),
    SettingChoice(key = ORIENTATION_FREE_ROTATION, labelRes = R.string.free_rotation)
)

/** The two orientations of the guided map, labelled as the quick sheet labels them. */
private val navOrientationChoices = listOf(
    SettingChoice(key = ORIENTATION_NORTH_UP, labelRes = R.string.north_up),
    SettingChoice(key = ORIENTATION_FOLLOW_DIRECTION, labelRes = R.string.follow_direction)
)

/**
 * The rows of the "Karte" topic (spec: `settings-taxonomy`, spec: `map-styles`).
 *
 * Map style is more than four values, so it is a `SELECT` row: the surface opens its options on a
 * surface of their own and marks the current one (design D5). The options come from
 * [BundledMapStyles.USER_SELECTABLE], the stylesheets that carry `MODULE "include/route"` —
 * held to the packaged top-level `*.oss` files by `BundledMapStylesRouteCaseTest`, whose pair of
 * cases reddens when a style that draws no route is offered (spec: `map-styles` — "Only
 * route-capable styles are selectable"; task 3.1) — and each option's label is its own key, because a style's display name is its file
 * name without the postfix (spec: `map-styles` — "Style display name is file name without
 * postfix"). A new row joins this table rather than a composable of its own, so the surface renders
 * it from data (design D1; tasks.md 3.1).
 *
 * The two orientations and auto-zoom are the values the quick sheet shows live, and the sheet keeps
 * them: the surface is a third editor of the one stored value, never a second one — the compass long
 * press, the sheet and the row below all write the same field, and the map applies whichever of them
 * wrote it (spec: `compass-settings` — Per-mode orientation setting; tasks.md 3.3).
 */
internal val mapTopicRows: List<SettingSpec> = listOf(
    SettingSpec(
        key = "map-style",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.map_style,
        helpShortRes = R.string.settings_help_map_style,
        control = SettingControl.SELECT,
        payload = SettingControlPayload.Select(
            choices = BundledMapStyles.USER_SELECTABLE.map { style -> SettingChoice(key = style) }
        ),
        read = { settings -> settings.styleSheet },
        write = { settings, value -> settings.copy(styleSheet = value) }
    ),
    SettingSpec(
        key = "poi-symbols",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.prefer_symbol_icons,
        helpShortRes = R.string.settings_help_poi_symbols,
        control = SettingControl.SWITCH,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        read = { settings -> if (settings.preferSymbolPoiIcons) "on" else "off" },
        write = { settings, value -> settings.copy(preferSymbolPoiIcons = value == "on") }
    ),
    SettingSpec(
        key = "dark-mode",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.dark_mode,
        helpShortRes = R.string.settings_help_dark_mode,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(choices = darkModeChoices),
        read = { settings -> settings.darkMode.name },
        write = { settings, value ->
            settings.copy(darkMode = darkModeOf(value))
        }
    ),
    SettingSpec(
        key = "ambient-sensitivity",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.ambient_light_dark_mode,
        helpShortRes = R.string.settings_help_ambient_sensitivity,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(choices = ambientSensitivityChoices),
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        // The sensitivity is what dark mode falls back to, so it applies only while dark mode is
        // Automatic: under Off or On the row is dropped rather than greyed, and a section it leaves
        // empty goes with it (spec: `settings-surface` — "An inapplicable section is omitted").
        enabled = { settings -> settings.darkMode == DarkModePreference.AUTOMATIC },
        read = { settings -> settings.ambientLightSensitivity.name },
        write = { settings, value ->
            settings.copy(ambientLightSensitivity = sensitivityOf(value))
        }
    ),
    SettingSpec(
        key = "route-colour-day",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.route_colour_day,
        helpShortRes = R.string.settings_help_route_colour,
        control = SettingControl.COLOR,
        payload = SettingControlPayload.ColorPicker(choices = routeColourChoices, dark = false),
        read = { settings -> settings.routeColourDay ?: "" },
        write = { settings, value -> settings.copy(routeColourDay = value.ifEmpty { null }) }
    ),
    SettingSpec(
        key = "route-colour-night",
        topic = SettingsTopic.MAP,
        section = mapPresentationSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.route_colour_night,
        helpShortRes = R.string.settings_help_route_colour,
        control = SettingControl.COLOR,
        payload = SettingControlPayload.ColorPicker(choices = routeColourChoices, dark = true),
        read = { settings -> settings.routeColourNight ?: "" },
        write = { settings, value -> settings.copy(routeColourNight = value.ifEmpty { null }) }
    ),
    SettingSpec(
        key = "orientation-browse",
        topic = SettingsTopic.MAP,
        section = mapInteractionSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.orientation_browse,
        helpShortRes = R.string.settings_help_orientation_browse,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(choices = browseOrientationChoices),
        read = { settings ->
            if (settings.freeFormNorthUp) ORIENTATION_NORTH_UP else ORIENTATION_FREE_ROTATION
        },
        write = { settings, value ->
            settings.copy(freeFormNorthUp = value == ORIENTATION_NORTH_UP)
        }
    ),
    SettingSpec(
        key = "orientation-navigation",
        topic = SettingsTopic.MAP,
        section = mapInteractionSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.orientation_navigation,
        helpShortRes = R.string.settings_help_orientation_navigation,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(choices = navOrientationChoices),
        read = { settings -> if (settings.navNorthUp) ORIENTATION_NORTH_UP else ORIENTATION_FOLLOW_DIRECTION },
        write = { settings, value -> settings.copy(navNorthUp = value == ORIENTATION_NORTH_UP) }
    ),
    SettingSpec(
        key = "auto-zoom",
        topic = SettingsTopic.MAP,
        section = mapInteractionSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.auto_zoom,
        helpShortRes = R.string.settings_help_auto_zoom,
        control = SettingControl.SWITCH,
        read = { settings -> if (settings.autoZoomEnabled) "on" else "off" },
        write = { settings, value -> settings.copy(autoZoomEnabled = value == "on") }
    ),
    SettingSpec(
        key = "keep-screen-on",
        topic = SettingsTopic.MAP,
        section = mapInteractionSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.keep_screen_on,
        helpShortRes = R.string.settings_help_keep_screen_on,
        control = SettingControl.SWITCH,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        read = { settings -> if (settings.keepScreenOn) "on" else "off" },
        write = { settings, value -> settings.copy(keepScreenOn = value == "on") }
    ),
    SettingSpec(
        key = "long-press-timeout",
        topic = SettingsTopic.MAP,
        section = mapInteractionSection,
        scope = SettingScope.PHONE,
        labelRes = R.string.long_press_timeout,
        helpShortRes = R.string.settings_help_long_press,
        control = SettingControl.SLIDER,
        // 250-1000 ms in 50 ms steps, the range and default the setting carries (spec:
        // `map-long-press-timeout` — "The long-press timeout is a persisted setting").
        payload = SettingControlPayload.Slider(
            min = AppSettings.LONG_PRESS_TIMEOUT_MIN_MS,
            max = AppSettings.LONG_PRESS_TIMEOUT_MAX_MS,
            step = AppSettings.LONG_PRESS_TIMEOUT_STEP_MS,
            endpointFormatRes = R.string.settings_slider_endpoint_ms
        ),
        valueFormatRes = R.string.long_press_timeout_value,
        surfaceContentDescriptionRes = R.string.settings_scope_phone,
        // A hand-edited file can hold a value outside the range; the reader clamps it, so the row
        // shows the duration the gesture really uses.
        read = { settings -> settings.effectiveLongPressTimeoutMs.toString() },
        write = { settings, value ->
            settings.copy(
                longPressTimeoutMs = value.toIntOrNull()
                    ?.coerceIn(AppSettings.LONG_PRESS_TIMEOUT_MIN_MS, AppSettings.LONG_PRESS_TIMEOUT_MAX_MS)
                    ?: settings.longPressTimeoutMs
            )
        }
    )
)

/**
 * An unknown stored value falls back to the default rather than failing the write: a hand-edited or
 * restored settings file must not stop the row from saving the value the user just picked.
 */
private fun darkModeOf(value: String): DarkModePreference =
    DarkModePreference.entries.firstOrNull { it.name == value } ?: DarkModePreference.AUTOMATIC

private fun sensitivityOf(value: String): AmbientLightSensitivity =
    AmbientLightSensitivity.entries.firstOrNull { it.name == value } ?: AmbientLightSensitivity.OFF

