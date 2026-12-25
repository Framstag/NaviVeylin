package com.naviveylin.ui.settings

import com.naviveylin.settings.AppSettings
import com.naviveylin.settings.RenderMode
import com.naviveylin.ui.settings.specs.advancedTopicRows
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The "Erweitert" topic's own rows (spec: `settings-taxonomy`, spec: `settings-surface`).
 *
 * The topic holds the rendering trade-off and nothing else: the row that chooses between a cached
 * tile and a direct redraw sits here rather than under "Karte" because the style decides what the
 * map looks like and this value decides what it costs to draw (guidelines/MapRendering.md §1b). It
 * is `SHARED`, so the car reads the same stored value — the assertion that would otherwise be lost
 * when a row changes topic.
 */
class AdvancedTopicTest {

    /**
     * The topic declares exactly the rendering row, and the car still receives it: a row that moved
     * between topics must not leave the projection the car reads (spec: `settings-taxonomy` — "A
     * shared row carries one value").
     */
    @Test
    fun theTopicHoldsOnlyTheRenderingRow() {
        assertEquals(
            "the Erweitert topic declares the rendering row alone",
            listOf("render-mode"),
            advancedTopicRows.map { it.key }
        )
        assertEquals(
            "the row belongs to the Erweitert topic",
            SettingsTopic.ADVANCED,
            advancedTopicRows.single().topic
        )
        assertEquals(
            "the car is offered the shared rendering row",
            listOf("render-mode"),
            SettingsRegistry.rowsFor(SettingScope.CAR, advancedTopicRows).map { it.key }
        )
        assertNull(
            "a shared row carries no surface mark",
            advancedTopicRows.single().surfaceContentDescriptionRes
        )
    }

    /**
     * The row offers both stored values, reads the one in force and writes the key the settings file
     * holds, so a pick survives the round trip (spec: `settings-surface` — "A finite value set is
     * presented as options, never only by cycling").
     */
    @Test
    fun theRenderingRowOffersBothValuesAndRoundTrips() {
        val row = advancedTopicRows.single()
        val defaults = AppSettings()

        assertEquals(
            "rendering offers the tile cache and the direct path",
            listOf(RenderMode.TILES.name, RenderMode.DIRECT.name),
            choicesOf(row)
        )
        assertEquals("the row reads the value in force", RenderMode.TILES.name, row.read(defaults))

        val direct = row.write(defaults, RenderMode.DIRECT.name)
        assertEquals("a pick writes the option's key", RenderMode.DIRECT, direct.renderMode)
        assertEquals(
            "and changes nothing else",
            defaults.copy(renderMode = RenderMode.DIRECT),
            direct
        )
        assertEquals("the row reads the written key back", RenderMode.DIRECT.name, row.read(direct))
    }

    /**
     * A hand-edited or restored settings file can hold a value the row does not offer; the write falls
     * back to the setting's default rather than throwing away the document the user is editing.
     */
    @Test
    fun anUnknownStoredValueFallsBackToTheDefault() {
        assertEquals(
            RenderMode.TILES,
            advancedTopicRows.single().write(AppSettings(), "NotAValue").renderMode
        )
    }

    /** The row is a `CHOICE`, so the surface lists its options instead of cycling them on tap. */
    @Test
    fun theRenderingRowIsAChoiceNotACycle() {
        val row = advancedTopicRows.single()
        assertEquals(SettingControl.CHOICE, row.control)
        assertTrue(
            "the row carries its options as a payload",
            row.payload is SettingControlPayload.Choice
        )
    }

    private fun choicesOf(row: SettingSpec): List<String> =
        (row.payload as SettingControlPayload.Choice).choices.map { it.key }
}
