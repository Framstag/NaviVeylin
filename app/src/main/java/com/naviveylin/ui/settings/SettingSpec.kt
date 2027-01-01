package com.naviveylin.ui.settings

import androidx.annotation.StringRes
import com.naviveylin.settings.AppSettings

/**
 * Which surface a settings row belongs to (design D1; spec: `settings-taxonomy` — "Every row
 * declares the surface it belongs to"). [SHARED] is one stored value that both surfaces read and
 * either may edit; [PHONE] and [CAR] are values only their own surface shows.
 */
enum class SettingScope {
    SHARED,
    PHONE,
    CAR
}

/**
 * How a row presents and edits its value (design D5). Cycling a value by repeated taps is not a
 * control kind: a value with more than one option is a [CHOICE] inline or a [SELECT] sub-surface.
 */
enum class SettingControl {
    SWITCH,
    SLIDER,
    CHOICE,
    SELECT,
    COLOR,

    /**
     * A free-text value: the vehicle topic's label is the one setting the user types, so the row shows a
     * text input whose write is the text as it stands (spec: `vehicle-profile` — the profile editor's
     * label). Nothing else in the registry uses it today.
     */
    TEXT
}

/** One value a [SettingControl.CHOICE] or [SettingControl.SELECT] row offers. */
data class SettingChoice(
    /** The value as it is persisted, so a row never renames what the settings file holds. */
    val key: String,
    /**
     * The option's label, or null for a value that carries its own name: a map style's display name
     * is its stylesheet's file name without the postfix (spec: `map-styles` — "Style display name is
     * file name without postfix"), so a style option shows its key rather than a translated string.
     */
    @param:StringRes val labelRes: Int? = null,
    /**
     * The option's text when the value carries it: the vehicle anchors' labels come from
     * [com.naviveylin.core.geometry.VehicleAnchorPosition.label], the same source the car's picker reads, so
     * the two pickers cannot drift (spec: `settings-surface` — "The phone edits the settings Android
     * Auto owns").
     */
    val label: String? = null,
    /**
     * The mark this option carries while it is the chosen one of its kind: the vehicle topic's list marks
     * the default vehicle and the session vehicle on their own options (spec: `vehicle-profile` — "The
     * vehicle topic marks default and session vehicle"). Null for every other option.
     */
    @param:StringRes val markRes: Int? = null
)

/** The payload a control kind needs beside its key; [SettingControl.SWITCH] carries none. */
sealed interface SettingControlPayload {
    /** A slider's endpoints and step, in the value's own unit; [endpointFormatRes] names the unit. */
    data class Slider(val min: Int, val max: Int, val step: Int, val endpointFormatRes: Int? = null) : SettingControlPayload

    /** The ≤ 4 inline options of a [SettingControl.CHOICE] row. */
    data class Choice(val choices: List<SettingChoice>) : SettingControlPayload

    /**
     * The options a [SettingControl.SELECT] row lists on its own sub-surface, in [columns] columns:
     * one is a list, five reproduces the vehicle anchors' 5×3 grid (design D5; spec:
     * `settings-surface` — "A finite value set is presented as options, never only by cycling").
     */
    data class Select(val choices: List<SettingChoice>, val columns: Int = 1) : SettingControlPayload

    /**
     * The options of a [SettingControl.COLOR] row: colours the user may pick for a route
     * presentation, plus the empty key for "the stylesheet's own default". The surface opens its own
     * sheet, shows each option's measured text/edge/hue values and refuses an unreadable pick with
     * the measurement that failed (spec: `route-appearance`).
     */
    data class ColorPicker(val choices: List<SettingChoice>, val dark: Boolean) : SettingControlPayload
}

/**
 * One settings row, declared once and rendered by both surfaces (design D1; spec:
 * `settings-taxonomy`). A row reads and writes [AppSettings], so it never touches a ViewModel and
 * the two renderers cannot drift: adding a setting is one entry in a topic table, not a composable
 * plus two call-site edits.
 *
 * @property key the stable identity of the row, unique across the whole registry
 *   ([SettingsRegistry]).
 * @property scope the one surface the row belongs to; [surfaceContentDescriptionRes] names that
 *   surface for a screen reader and is null exactly when [scope] is [SettingScope.SHARED] (spec:
 *   `settings-taxonomy` — "A surface-specific row is marked, a shared row is not").
 * @property read the row's value as the setting stores it, derived from the whole document; the
 *   surface's number-shaped controls ([SettingControl.SLIDER]) read the numeric form and format it
 *   with [valueFormatRes].
 * @property valueFormatRes the resource that turns a [SettingControl.SLIDER]'s numeric value into
 *   the line shown beside its label, with the value as its `%1$d`; null renders [read] as it stands.
 *   A value's unit is a string resource, never composed in code (guidelines/UI.md §10).
 * @property write the transform a [SettingControl] applies; no row carries a null write, because a
 *   row that edits nothing is not a setting.
 * @property enabled false when the row does not apply to the current document (design D1,
 *   conditional rows); a disabled row is omitted from its section rather than shown greyed.
 */
data class SettingSpec(
    val key: String,
    val topic: SettingsTopic,
    val section: SettingsSection,
    val scope: SettingScope,
    @param:StringRes val labelRes: Int,
    @param:StringRes val helpShortRes: Int? = null,
    @param:StringRes val helpLongRes: Int? = null,
    val control: SettingControl,
    val payload: SettingControlPayload? = null,
    /**
     * The options of a [SettingControl.SELECT] or [SettingControl.CHOICE] row whose set is stored rather
     * than declared: the vehicle topic lists the profiles the document holds, so its options are read out
     * of the settings on every render instead of being fixed here (spec: `vehicle-profile` — the profile
     * list). Null for every row whose options the [payload] already names.
     */
    val choicesOf: ((AppSettings) -> List<SettingChoice>)? = null,
    @param:StringRes val valueFormatRes: Int? = null,
    @param:StringRes val surfaceContentDescriptionRes: Int? = null,
    val enabled: (AppSettings) -> Boolean = { true },
    val read: (AppSettings) -> String,
    val write: (AppSettings, String) -> AppSettings
)
