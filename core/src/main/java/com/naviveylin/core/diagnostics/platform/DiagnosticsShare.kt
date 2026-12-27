package com.naviveylin.core.diagnostics.platform

import android.content.Intent

/**
 * Build the share intent carrying exported diagnostics text.
 *
 * The old `DiagnosticsLog.shareIntent` needed `android.content.Intent`, so it lives in the platform
 * half of the concept split (item #1050). Building the intent is the whole Android part; starting the
 * chooser stays with the calling surface, which owns its own Activity.
 */
fun diagnosticsShareIntent(logText: String): Intent {
    return Intent(Intent.ACTION_SEND).apply {
        type = "text/plain"
        putExtra(Intent.EXTRA_SUBJECT, "NaviVeylin diagnostics log")
        putExtra(Intent.EXTRA_TEXT, logText)
    }
}