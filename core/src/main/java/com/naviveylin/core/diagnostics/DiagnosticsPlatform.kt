package com.naviveylin.core.diagnostics

/**
 * The device edge of [DiagnosticsLog] (`android.util.Log`), supplied by the surface that owns the
 * process.
 *
 * `DiagnosticsLog` is a concept and names no Android type (item #1050): the buffer, the worker, the
 * rotation and the retention pass are all plain JVM work, and the one thing a concept cannot do is
 * write to Logcat. A surface installs an implementation with [DiagnosticsLog.installPlatform]; until
 * it does, [DiagnosticsLog] mirrors nothing and behaviour is otherwise unchanged.
 */
fun interface DiagnosticsPlatform {

    /**
     * Mirror one line to Logcat.
     *
     * @param throwable the exception whose stack belongs to the line, or null for a plain line
     */
    fun logcat(tag: String, message: String, throwable: Throwable?)
}