package com.naviveylin.platform.mapmanager

import com.naviveylin.core.diagnostics.EngineTimeSource

/**
 * Coalesces download progress reporting (issue #1797): UI-state updates follow a percent change or
 * one elapsed second, and foreground-service updates are forwarded at most once per second whatever
 * the percent. The shared home keeps the provider and repository paths on one rule
 * (`guidelines/Design.md` §12 — single source of truth).
 */
internal class ProgressPublishThrottle(
    private val timeSource: EngineTimeSource = EngineTimeSource.System,
    private val intervalMillis: Long = 1000L
) {
    private data class StateMark(val percent: Int, val millis: Long)

    private var lastServiceUpdateMillis: Long? = null
    private val lastState = mutableMapOf<String, StateMark>()

    /** Whether a foreground-service update is due now; records the time when it is. */
    @Synchronized
    fun shouldUpdateService(): Boolean {
        val now = timeSource.nowMillis()
        val last = lastServiceUpdateMillis
        if (last != null && now - last < intervalMillis) return false
        lastServiceUpdateMillis = now
        return true
    }

    /** Whether [key]'s progress belongs in UI state: a new percent or a second since the last one. */
    @Synchronized
    fun shouldPublishState(key: String, percent: Int): Boolean {
        val now = timeSource.nowMillis()
        val last = lastState[key]
        if (last != null && last.percent == percent && now - last.millis < intervalMillis) return false
        lastState[key] = StateMark(percent, now)
        return true
    }
}
