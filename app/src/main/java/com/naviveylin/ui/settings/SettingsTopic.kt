package com.naviveylin.ui.settings

import androidx.annotation.StringRes
import com.naviveylin.R

/**
 * The five settings topics, in the order the root page shows them (spec: `settings-taxonomy` — "The
 * settings root holds five topics and no deeper level"). Declaration order *is* the root order, so a
 * topic is added by declaring it here and giving it a table in [SettingsRegistry], never by sorting
 * names at render time.
 *
 * A topic exists only while it owns a stored setting: the Map Manager screen and the About dialog are
 * surfaces of their own, reached from the map menu, and declaring a topic that only pointed at them
 * would be a page with nothing to set (spec: `settings-taxonomy` — "A topic that would hold no row is
 * not offered").
 */
enum class SettingsTopic(@param:StringRes val titleRes: Int) {
    MAP(R.string.settings_topic_map),
    NAVIGATION_AND_ROUTE(R.string.settings_topic_navigation),

    /** The stored vehicles and the editor of the default one (spec: `vehicle-profile`). */
    VEHICLE(R.string.settings_topic_vehicle),
    HINTS_AND_LANGUAGE(R.string.settings_topic_hints),
    ADVANCED(R.string.settings_topic_advanced)
}

/**
 * One titled group of rows on a topic page (spec: `settings-taxonomy` — "A new setting joins an
 * existing topic"): a topic whose rows outgrow one screen grows sections, never a page below the
 * root.
 */
data class SettingsSection(
    val topic: SettingsTopic,
    @param:StringRes val titleRes: Int
)
