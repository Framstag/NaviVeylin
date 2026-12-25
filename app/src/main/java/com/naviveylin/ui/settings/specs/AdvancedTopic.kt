package com.naviveylin.ui.settings.specs

import com.naviveylin.R
import com.naviveylin.settings.RenderMode
import com.naviveylin.ui.settings.SettingChoice
import com.naviveylin.ui.settings.SettingControl
import com.naviveylin.ui.settings.SettingControlPayload
import com.naviveylin.ui.settings.SettingScope
import com.naviveylin.ui.settings.SettingSpec
import com.naviveylin.ui.settings.SettingsSection
import com.naviveylin.ui.settings.SettingsTopic

/** The one section of the "Erweitert" page. */
private val advancedSection = SettingsSection(SettingsTopic.ADVANCED, R.string.settings_section_map_presentation)

/** The two paths the renderer can draw by, keyed by what the settings file holds. */
private val renderModeChoices = listOf(
    SettingChoice(key = RenderMode.TILES.name, labelRes = R.string.tile_cache),
    SettingChoice(key = RenderMode.DIRECT.name, labelRes = R.string.direct)
)

/**
 * The rows of the "Erweitert" topic (spec: `settings-taxonomy`).
 *
 * The rendering row is the registry's one performance switch: it chooses between drawing a cached tile
 * and redrawing the frame directly, which is the trade-off `guidelines/MapRendering.md` §1b describes,
 * and it is the value the car reads from the same document. It sits here rather than under "Karte"
 * because the style decides what the map looks like and this row decides what it costs to draw
 * (spec: `settings-surface` — "Erweitert carries the rendering trade-off").
 *
 * A row that fits no subject topic joins this table; the topic holds no row another topic owns, and it
 * is not a second home for a setting declared elsewhere (`SettingsRegistryTest` refuses a key that
 * appears twice).
 */
internal val advancedTopicRows: List<SettingSpec> = listOf(
    SettingSpec(
        key = "render-mode",
        topic = SettingsTopic.ADVANCED,
        section = advancedSection,
        scope = SettingScope.SHARED,
        labelRes = R.string.rendering,
        helpShortRes = R.string.settings_help_render_mode,
        control = SettingControl.CHOICE,
        payload = SettingControlPayload.Choice(choices = renderModeChoices),
        read = { settings -> settings.renderMode.name },
        write = { settings, value -> settings.copy(renderMode = renderModeOf(value)) }
    )
)

/**
 * An unknown stored value falls back to the default rather than failing the write: a hand-edited or
 * restored settings file must not stop the row from saving the value the user just picked.
 */
private fun renderModeOf(value: String): RenderMode =
    RenderMode.entries.firstOrNull { it.name == value } ?: RenderMode.TILES
