package com.naviveylin.auto

import android.content.Context
import android.content.res.Configuration
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.diagnostics.DiagnosticsLog
import java.io.File
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import com.naviveylin.auto.host.SessionLog
import com.naviveylin.auto.navigation.isNightUiMode
import com.naviveylin.auto.navigation.resolveCarDark

/**
 * Tests the host day/night mapping and logging of [NavigationSession]'s
 * [NavigationSession.onCarConfigurationChanged] path. The session itself
 * needs a host-provided CarContext and cannot be constructed in Robolectric,
 * so the pure mapping ([isNightUiMode]) and the log facade ([SessionLog])
 * are tested directly — the same pattern as [SessionLogTest].
 */
@RunWith(RobolectricTestRunner::class)
class NavigationSessionDarkModeTest {

    private lateinit var logFile: File

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        logFile = File(context.filesDir, "diagnostics/session-dark-test.log")
        logFile.parentFile?.mkdirs()
        logFile.delete()
        DiagnosticsLog.initForTest(logFile)
    }

    @After
    fun tearDown() {
        DiagnosticsLog.reset()
        logFile.delete()
    }

    @Test
    fun nightUiModeMapsToDark() {
        val config = Configuration().apply {
            uiMode = Configuration.UI_MODE_NIGHT_YES or Configuration.UI_MODE_TYPE_NORMAL
        }
        assertTrue(isNightUiMode(config))
    }

    @Test
    fun dayUiModeMapsToLight() {
        val config = Configuration().apply {
            uiMode = Configuration.UI_MODE_NIGHT_NO or Configuration.UI_MODE_TYPE_NORMAL
        }
        assertFalse(isNightUiMode(config))
    }

    @Test
    fun unknownUiModeMapsToLight() {
        val config = Configuration().apply {
            uiMode = Configuration.UI_MODE_TYPE_NORMAL
        }
        assertFalse(isNightUiMode(config))
    }

    @Test
    fun hostDarkChangeIsLogged() {
        SessionLog.hostDarkChanged(true)
        SessionLog.hostDarkChanged(false)
        val entries = DiagnosticsLog.readEntries()
        assertTrue(entries.any { it.contains("Host dark mode changed to true") })
        assertTrue(entries.any { it.contains("Host dark mode changed to false") })
    }

    // --- resolveCarDark: shared dark mode preference x host signal ---

    @Test
    fun automaticFollowsHostDark() {
        assertTrue(resolveCarDark("AUTOMATIC", hostDark = true))
        assertFalse(resolveCarDark("AUTOMATIC", hostDark = false))
    }

    @Test
    fun onForcesDarkRegardlessOfHost() {
        assertTrue(resolveCarDark("ON", hostDark = false))
        assertTrue(resolveCarDark("ON", hostDark = true))
    }

    @Test
    fun offForcesLightRegardlessOfHost() {
        assertFalse(resolveCarDark("OFF", hostDark = true))
        assertFalse(resolveCarDark("OFF", hostDark = false))
    }

    @Test
    fun unknownPreferenceFallsBackToHost() {
        // Defensive: any unrecognized persisted value behaves like AUTOMATIC.
        assertTrue(resolveCarDark("WEIRD", hostDark = true))
        assertFalse(resolveCarDark("WEIRD", hostDark = false))
    }
}
