package com.naviveylin.core.guidance

/**
 * Resolves a string resource with optional format arguments.
 * Implemented by callers against their own `Context` (Compose
 * `LocalContext`, Car App Library `carContext`, or a test fake).
 *
 * This is the seam every localized label goes through: `:core` builds the wording
 * ([ManoeuvreLabels]) without owning a `Context`, and each surface supplies one.
 *
 * The interface is a concept: it names no Android type (item #1050). The one step that needs a
 * `Context` — the extension that adapts one — is `com.naviveylin.core.platform.ContextStringResolver`.
 */
fun interface StringResolver {
    fun get(resId: Int, vararg args: Any): String
}