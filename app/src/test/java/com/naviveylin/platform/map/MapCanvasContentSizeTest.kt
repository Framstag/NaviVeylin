package com.naviveylin.platform.map

import java.io.File
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The map canvas content file's own size, asserted against the `source-size` row's bound (requirement:
 * `map-canvas-screen` — The map canvas content file holds one concern per file; issue #1303).
 *
 * The bound is read from `tools/sensors/sensors.json` rather than repeated here: the row owns it, and a second copy
 * would go stale the moment the row is retuned. The paths are relative to the `app` module's directory, which is the
 * unit test's working directory — the same convention `MapMenuBackOrderComposeTest` reads a source file by.
 */
class MapCanvasContentSizeTest {

    private val sources = File("src/main/java/com/naviveylin/platform/map")

    @Test
    fun theContentFileStaysUnderTheSourceBound() {
        val content = File(sources, "MapCanvasScreenContent.kt")
        assertTrue("the content file must exist: $content", content.isFile)
        val lines = content.readText().lines().let { if (it.last().isEmpty()) it.size - 1 else it.size }
        val bound = sourceSizeBound()
        assertTrue(
            "MapCanvasScreenContent.kt is $lines lines, past the source-size bound of $bound " +
                "(tools/sensors/sensors.json): move one concern into its own file",
            lines <= bound
        )
    }

    @Test
    fun theDisplayActionsLiveInTheirOwnFile() {
        val content = File(sources, "MapCanvasScreenContent.kt").readText()
        val display = File(sources, "MapCanvasDisplayActions.kt")
        assertTrue("the display holders' file must exist: $display", display.isFile)
        val displaySource = display.readText()

        assertFalse(
            "the content file must not declare the display holders; they belong to MapCanvasDisplayActions.kt",
            content.contains("class MapDisplayStates") || content.contains("class MapDisplayActions")
        )
        assertTrue(
            "MapCanvasDisplayActions.kt must declare the display state holders",
            displaySource.contains("class MapDisplayStates")
        )
        assertTrue(
            "MapCanvasDisplayActions.kt must declare the display actions",
            displaySource.contains("class MapDisplayActions")
        )
    }

    /** The `source-size` row's threshold, read from the registry that owns it. */
    private fun sourceSizeBound(): Int {
        val registry = File("../tools/sensors/sensors.json")
        assertTrue("the sensor registry must be readable: $registry", registry.isFile)
        val row = registry.readText().substringAfter("\"id\": \"source-size\"")
        val threshold = Regex("\"threshold\"\\s*:\\s*(\\d+)").find(row)
        assertTrue("the source-size row must declare a threshold", threshold != null)
        return threshold!!.groupValues[1].toInt()
    }
}
