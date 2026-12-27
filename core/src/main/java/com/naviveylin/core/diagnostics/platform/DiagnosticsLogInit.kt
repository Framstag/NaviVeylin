package com.naviveylin.core.diagnostics.platform

import android.content.Context
import com.naviveylin.core.diagnostics.DiagnosticsLog
import java.io.File

/**
 * Point `DiagnosticsLog` at the canonical app log file under [Context.filesDir].
 *
 * This is the `Context` half of the old `DiagnosticsLog.init`; the target itself is plain file work,
 * so a concept keeps it and the device hands it the directory. Safe to call multiple times.
 *
 * Always re-points: the app's `onCreate` must own this path. Without this, a leftover pointer from an
 * earlier process/classloader (e.g. a previous test's `initForTest`) makes `onCreate` silently write
 * to the wrong file, and the app's own log never appears.
 */
fun Context.configureDiagnosticsLog() {
    val dir = File(filesDir, DiagnosticsLog.DIR_NAME)
    DiagnosticsLog.configureFile(File(dir, DiagnosticsLog.LOG_FILE))
}