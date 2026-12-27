package com.naviveylin.core.diagnostics.platform

import android.util.Log
import com.naviveylin.core.diagnostics.DiagnosticsPlatform

/**
 * The Logcat edge of `DiagnosticsLog`, backed by `android.util.Log`.
 *
 * `DiagnosticsLog` itself is a concept (item #1050); this is the one class that names the Android
 * logger, and the process owner installs it on start (`NaviVeylinApp.onCreate`). Until it is
 * installed the mirror is silent and the file path is unaffected.
 */
class AndroidDiagnosticsPlatform : DiagnosticsPlatform {

    override fun logcat(tag: String, message: String, throwable: Throwable?) {
        if (throwable == null) {
            Log.d(tag, message)
        } else {
            Log.e(tag, message, throwable)
        }
    }
}