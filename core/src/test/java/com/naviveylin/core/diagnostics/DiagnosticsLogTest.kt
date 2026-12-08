package com.naviveylin.core.diagnostics

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import java.io.File
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.diagnostics.EngineTimeSource

/**
 * Tests for [DiagnosticsLog] — append/read, rotation, timing, export cap,
 * share intent, and the crash handler. Default Robolectric sandbox, no
 * @Config (per AGENTS.md classloader rule).
 */
@RunWith(RobolectricTestRunner::class)
class DiagnosticsLogTest {

    private lateinit var logFile: File

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        logFile = File(context.filesDir, "diagnostics/test.log")
        logFile.parentFile?.mkdirs()
        logFile.delete()
        File(logFile.parentFile, DiagnosticsLog.ROTATED_FILE).delete()
        DiagnosticsLog.initForTest(logFile)
    }

    @After
    fun tearDown() {
        DiagnosticsLog.maxBytes = DiagnosticsLog.MAX_BYTES
        DiagnosticsLog.reset()
        logFile.delete()
        File(logFile.parentFile, DiagnosticsLog.ROTATED_FILE).delete()
    }


    @Test
    fun installPlatformReceivesTheMirroredLine() {
        val mirrored = mutableListOf<String>()
        DiagnosticsLog.installPlatform { tag, message, throwable ->
            mirrored += "$tag $message ${throwable?.message ?: ""}"
        }
        try {
            DiagnosticsLog.log("TEST", "mirror me")
            DiagnosticsLog.logThrowable("TEST", "boom", IllegalStateException("nope"))

            assertTrue(
                "a plain line reaches the platform with the Diag prefix: $mirrored",
                mirrored.any { it.startsWith("Diag/TEST mirror me") }
            )
            assertTrue(
                "an exception reaches the platform with its throwable: $mirrored",
                mirrored.any { it.contains("nope") }
            )
        } finally {
            DiagnosticsLog.installPlatform(null)
        }
    }

    @Test
    fun appendAndRead() {
        DiagnosticsLog.log("TEST", "hello")
        DiagnosticsLog.logThrowable("TEST", "boom", IllegalStateException("nope"))

        val entries = DiagnosticsLog.readEntries()
        assertEquals(2, entries.size)
        assertTrue(entries[0].contains("TEST hello"))
        assertTrue(entries[1].contains("IllegalStateException: nope"))
    }

    /**
     * The file is read line by line ([DiagnosticsLog.readEntries] returns `file.readLines()`) and the
     * retention pass ages a line by its leading timestamp, removing a line it cannot parse (spec:
     * `auto-diagnostics` — Entries older than the retention window are removed). A message that carries
     * newlines therefore must not become several entries: its continuation lines have no timestamp, so the
     * pass deletes them and the head line survives alone. A car screen that reads the file then shows the
     * fragments as separate rows, pushing the entries the user cares about out of its first page — the red
     * `StartupScreensTest#diagnosticsScreenShowsNewestFirst` hit in CI when the screen's own capacity line
     * carried a multi-line exception (issue #1048).
     */
    @Test
    fun aMessageThatSpansLinesIsOneEntry() {
        DiagnosticsLog.log("TEST", "first\nsecond\r\nthird")

        val entries = DiagnosticsLog.readEntries()
        assertEquals("one logged message is one entry: $entries", 1, entries.size)
        assertTrue("the first part is kept: ${entries[0]}", entries[0].contains("first"))
        assertTrue("the second part is kept: ${entries[0]}", entries[0].contains("second"))
        assertTrue("the third part is kept: ${entries[0]}", entries[0].contains("third"))
    }

    @Test
    fun rotationKeepsNewest() {
        DiagnosticsLog.maxBytes = 200
        try {
            repeat(50) { DiagnosticsLog.log("TEST", "line $it") }
            val entries = DiagnosticsLog.readEntries()
            assertTrue("expected entries after rotation", entries.isNotEmpty())
            assertTrue(entries.last().contains("line 49"))
        } finally {
            DiagnosticsLog.maxBytes = DiagnosticsLog.MAX_BYTES
        }
    }

    @Test
    fun timeHelperLogsDuration() {
        // The measured duration comes from the injected clock, so the case moves time instead of sleeping
        // inside the measured block (spec `unit-test-suite-runtime` — Injected time instead of a real
        // clock).
        var fakeNow = 1_000L
        DiagnosticsLog.timeSource = EngineTimeSource { fakeNow }
        try {
            DiagnosticsLog.time("do work") { fakeNow += 5 }
            assertTrue(
                "the logged duration is the controlled one: ${DiagnosticsLog.readEntries().last()}",
                DiagnosticsLog.readEntries().last().contains("do work took 5ms")
            )
        } finally {
            DiagnosticsLog.timeSource = EngineTimeSource.System
        }
    }

    @Test
    fun exportTextIsCapped() {
        DiagnosticsLog.log("TEST", "x".repeat(60_000))
        val exported = DiagnosticsLog.exportText()
        assertTrue(exported.length <= DiagnosticsLog.MAX_SHARE_CHARS + 128)
    }

    @Test
    fun crashHandlerWritesEntryAndChains() {
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        var chained = false
        Thread.setDefaultUncaughtExceptionHandler { _, _ -> chained = true }
        try {
            DiagnosticsLog.installCrashHandler()
            val t = Thread { throw IllegalStateException("fatal test crash") }
            t.start()
            t.join()

            assertTrue(chained)
            assertTrue(
                DiagnosticsLog.readEntries().any {
                    it.contains(DiagnosticsLog.CRASH_TAG) && it.contains("fatal test crash")
                }
            )
        } finally {
            Thread.setDefaultUncaughtExceptionHandler(previous)
        }
    }
}
