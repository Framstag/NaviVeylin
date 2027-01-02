package com.naviveylin.ui.settings

import com.naviveylin.R
import com.naviveylin.settings.AppSettings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The registry's own invariants (design D1; spec: `settings-taxonomy`).
 *
 * The tables are empty in the foundations group, so these cases assert two things at once: the rule
 * the rows will have to keep as they land (groups 3-6 add them one at a time), and — through the
 * fixture rows below — that the rule's check is not vacuous over a registry that has no rows yet.
 * A key that appears twice, a car row offered to the phone or a surface-specific row with no surface
 * description has to be a case failure rather than a divergence no page shows.
 */
class SettingsRegistryTest {

    /**
     * Every declared row is identified by one key, and that key is in one topic only (spec:
     * `settings-taxonomy` — "A setting appears once").
     */
    @Test
    fun everyKeyAppearsExactlyOnce() {
        assertEquals(
            "no key is declared twice in the registry",
            emptyList<String>(),
            duplicateKeys(SettingsRegistry.all)
        )
        assertEquals(
            "the registry holds every row of every topic table, and no other",
            SettingsRegistry.root.sumOf { it.rows.size },
            SettingsRegistry.all.size
        )
        assertEquals(
            "a topic's table is the list rowsOf returns for it",
            SettingsRegistry.root.flatMap { it.rows },
            SettingsRegistry.root.flatMap { SettingsRegistry.rowsOf(it.topic) }
        )
        // The check catches a duplicate rather than passing over it: an empty registry would
        // satisfy every assertion above without reading a single key.
        assertEquals(
            "two rows that share a key are reported",
            listOf("duplicate"),
            duplicateKeys(listOf(row("duplicate", SettingScope.SHARED), row("duplicate", SettingScope.CAR)))
        )
    }

    /**
     * A surface-specific row names its surface; a shared row names none (spec:
     * `settings-taxonomy` — "A surface-specific row is marked, a shared row is not").
     */
    @Test
    fun everySurfaceSpecificRowIsMarked() {
        assertEquals(
            "every surface-specific row carries a description and no shared row does",
            emptyList<String>(),
            scopeViolations(SettingsRegistry.all)
        )
        assertEquals(
            "a shared row names no surface",
            null,
            row("shared", SettingScope.SHARED).surfaceContentDescriptionRes
        )
        assertEquals(
            "a phone-only row names the phone",
            R.string.settings_scope_phone,
            row("phone", SettingScope.PHONE).surfaceContentDescriptionRes
        )
        assertEquals(
            "a car-only row names the car",
            R.string.settings_scope_car,
            row("car", SettingScope.CAR).surfaceContentDescriptionRes
        )
        assertEquals(
            "a car row without a surface description is reported",
            listOf("unmarked-car"),
            scopeViolations(listOf(row("unmarked-car", SettingScope.CAR, surfaceDescription = null)))
        )
        assertEquals(
            "a shared row marked with a surface is reported",
            listOf("marked-shared"),
            scopeViolations(
                listOf(row("marked-shared", SettingScope.SHARED, surfaceDescription = R.string.settings_scope_phone))
            )
        )
    }

    /**
     * One surface's projection holds its own rows and the shared ones, never the other surface's
     * (spec: `settings-taxonomy` — "A phone-only row is absent from the car").
     */
    @Test
    fun theCarOffersOnlySharedAndCarRows() {
        val car = SettingsRegistry.rowsFor(SettingScope.CAR)
        assertEquals(
            "the car is offered no phone-only row",
            emptyList<SettingSpec>(),
            car.filter { it.scope == SettingScope.PHONE }
        )
        assertEquals(
            "every row the car is offered is shared or car-only",
            true,
            car.all { it.scope == SettingScope.SHARED || it.scope == SettingScope.CAR }
        )
        assertEquals(
            "the phone is offered no car-only row",
            emptyList<SettingSpec>(),
            SettingsRegistry.rowsFor(SettingScope.PHONE).filter { it.scope == SettingScope.CAR }
        )
        // The projection filters, rather than returning every row or none of them.
        val fixture = listOf(
            row("shared", SettingScope.SHARED),
            row("phone", SettingScope.PHONE),
            row("car", SettingScope.CAR)
        )
        assertEquals(
            "the car's projection is the shared rows plus its own, in declaration order",
            listOf("shared", "car"),
            SettingsRegistry.rowsFor(SettingScope.CAR, fixture).map { it.key }
        )
        assertEquals(
            "the phone's projection is the shared rows plus its own, in declaration order",
            listOf("shared", "phone"),
            SettingsRegistry.rowsFor(SettingScope.PHONE, fixture).map { it.key }
        )
    }

    /**
     * The root is the five topics, in the order the spec names them, with no fifth level (spec:
     * `settings-taxonomy` — "The settings root holds five topics and no deeper level").
     */
    @Test
    fun theRootHoldsFiveTopicsInOrder() {
        assertEquals(
            "the root is Karte, Navigation & Route, Fahrzeug, Hinweise & Sprache, Erweitert",
            listOf(
                SettingsTopic.MAP,
                SettingsTopic.NAVIGATION_AND_ROUTE,
                SettingsTopic.VEHICLE,
                SettingsTopic.HINTS_AND_LANGUAGE,
                SettingsTopic.ADVANCED
            ),
            SettingsRegistry.root.map { it.topic }
        )
        assertEquals(
            "the root shows every declared topic exactly once",
            SettingsTopic.values().toList(),
            SettingsRegistry.root.map { it.topic }
        )
    }

    /**
     * Every topic the root offers opens onto at least one row (spec: `settings-surface` — "Every topic
     * the root offers opens onto a row"; spec: `settings-taxonomy` — "A topic that would hold no row is
     * not offered").
     *
     * The root is the surface's only navigation, so a topic whose table is empty renders a title bar
     * over an empty column and the tap that reached it bought no setting. Three tables were
     * `emptyList()` while no case read this, and neither neighbour can see it: the order case above
     * reads the topic list rather than a table, and the coverage case below is keyed on a row key,
     * which a row outside the blank topics keeps green.
     */
    @Test
    fun everyTopicTheRootOffersHoldsARow() {
        val empty = SettingsRegistry.root.filter { it.rows.isEmpty() }.map { it.topic }
        assertEquals(
            "every topic the root offers holds at least one row; these open an empty page: $empty",
            emptyList<SettingsTopic>(),
            empty
        )
    }

    /**
     * Every persisted setting is either edited by a declared row or named as a value no surface
     * edits, and the eleven the quick sheet drops and the three it keeps live each keep a row that a
     * topic page renders (#1118; spec: `settings-surface` — "Every persisted phone setting is
     * editable from the surface").
     *
     * The registry's keys and [AppSettings]' fields are two lists with no declared relation, so a
     * row that loses its home — the first sign #903's own decision names — fails no case and only
     * the on-device check would notice. The mapping below is that relation: every field names the
     * row that edits it, or is one of the values no surface edits, so a new field has to be
     * classified rather than silently left without an editor.
     */
    @Test
    fun everySheetDroppedSettingHasARowAndAPage() {
        assertEquals(
            "every AppSettings field is named — as a row, or as a value no surface edits",
            appSettingsFields(),
            sheetDroppedRows.keys + sheetKeptRows.keys + otherRows.keys + fieldsWithoutARow
        )

        val rowsByKey = SettingsRegistry.all.associateBy { it.key }
        for ((field, key) in sheetDroppedRows + sheetKeptRows) {
            val row = rowsByKey[key]
            assertNotNull("the row that edits $field is still declared: $key", row)
            assertTrue(
                "the $key row is rendered on its phone topic page, so $field stays reachable",
                SettingsRegistry
                    .rowsFor(SettingScope.PHONE, SettingsRegistry.rowsOf(row!!.topic))
                    .any { it.key == key }
            )
        }
    }

    // ---- the table harness: the rule, and the fixtures that show it is not vacuous ----

    /**
     * The eleven settings the quick sheet drops, each with the registry row that edits it (spec:
     * `settings-surface` — "The quick sheet holds only the current mode's live controls").
     */
    private val sheetDroppedRows: Map<String, String> = mapOf(
        "keepScreenOn" to "keep-screen-on",
        "laneHintsEnabled" to "lane-hints",
        "voiceGuidanceEnabled" to "voice-guidance-phone",
        "announceGpsState" to "gps-announcements",
        "overspeedWarningDeltaKmh" to "overspeed-warning",
        "longPressTimeoutMs" to "long-press-timeout",
        "darkMode" to "dark-mode",
        "ambientLightSensitivity" to "ambient-sensitivity",
        "renderMode" to "render-mode",
        "styleSheet" to "map-style",
        "preferSymbolPoiIcons" to "poi-symbols"
    )

    /**
     * The three settings the quick sheet keeps live and the surface edits as well — the two per-mode
     * orientations and auto-zoom. They are the one case where a value has two editors on purpose, so
     * the row that would otherwise look like a second home for it is the intended one (spec:
     * `settings-surface` — "The quick sheet holds only the current mode's live controls"; tasks.md
     * 3.3).
     */
    private val sheetKeptRows: Map<String, String> = mapOf(
        "autoZoomEnabled" to "auto-zoom",
        "freeFormNorthUp" to "orientation-browse",
        "navNorthUp" to "orientation-navigation"
    )

    /** The rows that already live on another topic's page, with the same field-to-key relation. */
    private val otherRows: Map<String, String> = mapOf(
        "routeColourDay" to "route-colour-day",
        "routeColourNight" to "route-colour-night",
        "carMaxSpeedKmh" to "car-max-speed",
        "bicycleMaxSpeedKmh" to "bicycle-max-speed",
        "footMaxSpeedKmh" to "foot-max-speed",
        "avoidTolls" to "avoid-tolls",
        "avoidFerries" to "avoid-ferries",
        "avoidUnpaved" to "avoid-unpaved",
        "routingAnchorId" to "routing-anchor",
        "freeDrivingAnchorId" to "free-driving-anchor",
        "autoRoutingAnchorId" to "car-routing-anchor",
        "autoFreeDrivingAnchorId" to "car-free-driving-anchor",
        "autoVoiceGuidanceEnabled" to "voice-guidance-car",
        // The stored vehicle list, default id, device bindings and auto-create flags ride one field
        // (spec: `vehicle-profile` — "The vehicle list round-trips through the settings file").
        "vehicleStore" to "vehicle-list"
    )

    /**
     * [AppSettings] fields no settings surface edits — the follow state, the map source bookkeeping
     * and the persisted update state. Named so the coverage case demands no editor for a value nobody
     * edits.
     */
    private val fieldsWithoutARow: Set<String> = setOf(
        "followMode",
        "mapSourceKind",
        "mapRepositoryUrl",
        "lastMapPath",
        "mapUpdateCheckAt",
        "mapUpdates"
    )

    /**
     * The backing fields of [AppSettings], one per persisted value. The companion and every
     * compiler-added static (the serializer, its `\$stable` flag) are dropped, so the set is the
     * 31 constructor properties and nothing else.
     */
    private fun appSettingsFields(): Set<String> =
        AppSettings::class.java.declaredFields
            .filterNot { java.lang.reflect.Modifier.isStatic(it.modifiers) }
            .filterNot { it.isSynthetic }
            .map { it.name }
            .toSet()

    /**
     * One row, with the surface description its scope owes unless a case overrides it. The label and
     * section resources are the platform's own: nothing renders a fixture row, and the app's real
     * labels land with the rows (tasks.md groups 3-6).
     */
    private fun row(
        key: String,
        scope: SettingScope,
        topic: SettingsTopic = SettingsTopic.MAP,
        surfaceDescription: Int? = when (scope) {
            SettingScope.SHARED -> null
            SettingScope.PHONE -> R.string.settings_scope_phone
            SettingScope.CAR -> R.string.settings_scope_car
        }
    ): SettingSpec = SettingSpec(
        key = key,
        topic = topic,
        section = SettingsSection(topic, titleRes = android.R.string.ok),
        scope = scope,
        labelRes = android.R.string.ok,
        control = SettingControl.SWITCH,
        surfaceContentDescriptionRes = surfaceDescription,
        read = { settings: AppSettings -> if (settings.keepScreenOn) "on" else "off" },
        write = { settings, value -> settings.copy(keepScreenOn = value == "on") }
    )

    /** The keys that appear in more than one row, in one order so a failure names them. */
    private fun duplicateKeys(rows: List<SettingSpec>): List<String> =
        rows.groupBy { it.key }
            .filterValues { it.size > 1 }
            .keys
            .sorted()

    /** The keys whose surface field disagrees with their scope, in declaration order. */
    private fun scopeViolations(rows: List<SettingSpec>): List<String> =
        rows.filter { row ->
            when (row.scope) {
                SettingScope.SHARED -> row.surfaceContentDescriptionRes != null
                SettingScope.PHONE -> row.surfaceContentDescriptionRes == null
                SettingScope.CAR -> row.surfaceContentDescriptionRes != R.string.settings_scope_car
            }
        }.map { it.key }
}
