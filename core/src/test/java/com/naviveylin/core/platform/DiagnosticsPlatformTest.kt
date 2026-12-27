package com.naviveylin.core.platform

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.diagnostics.DiagnosticsLog
import com.naviveylin.core.diagnostics.platform.configureDiagnosticsLog
import com.naviveylin.core.diagnostics.platform.diagnosticsShareIntent
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.After
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * The device edge of [DiagnosticsLog] — the Android half split off in item #1050.
 *
 * These cases are here, not in the concept test package, because a concept-package source may not
 * import `com.naviveylin.core.platform`: the test package is judged like any other declaration.
 */
@RunWith(RobolectricTestRunner::class)
class DiagnosticsPlatformTest {

    @After
    fun tearDown() {
        DiagnosticsLog.reset()
    }

    @Test
    fun configureRepointsWhenConfiguredFileIsStale() {
        // Simulate the app-onCreate path after a previous test left the
        // singleton pointing at a file whose parent dir no longer exists
        // (Robolectric per-test temp dir in the shared classloader).
        DiagnosticsLog.reset()
        val staleDir = File(System.getProperty("java.io.tmpdir"), "diag-stale-" + System.nanoTime())
        val staleFile = File(staleDir, DiagnosticsLog.LOG_FILE)
        staleDir.mkdirs()
        DiagnosticsLog.initForTest(staleFile)
        staleDir.delete()

        val context = ApplicationProvider.getApplicationContext<Context>()
        context.configureDiagnosticsLog()

        val target = File(context.filesDir, "diagnostics/${DiagnosticsLog.LOG_FILE}")
        DiagnosticsLog.log("TEST", "stale-repoint")
        assertTrue("the entry reaches the worker's file", DiagnosticsLog.flushNow())
        assertTrue("log must be re-pointed to the app file", target.exists())
        assertTrue(target.readText().contains("stale-repoint"))
    }

    @Test
    fun shareIntentCarriesLogText() {
        DiagnosticsLog.initForTest(
            File(
                ApplicationProvider.getApplicationContext<Context>().filesDir,
                "diagnostics/share.log"
            )
        )
        DiagnosticsLog.log("TEST", "share me")
        val intent = diagnosticsShareIntent(DiagnosticsLog.exportText())
        assertEquals(android.content.Intent.ACTION_SEND, intent.action)
        assertEquals("text/plain", intent.type)
        assertTrue(
            intent.getStringExtra(android.content.Intent.EXTRA_TEXT)!!.contains("share me")
        )
    }
}