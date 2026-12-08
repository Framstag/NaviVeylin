package com.naviveylin.core.guidance

/**
 * Resolves the device's wording: a manoeuvre label by its [ManoeuvreLabel] key, or a string resource id with
 * optional format arguments. Implemented by callers against their own `Context` (Compose `LocalContext`,
 * Car App Library `carContext`, or a test fake).
 *
 * This is the seam every localized label goes through: `:core` builds the wording ([ManoeuvreLabels]) without
 * owning a `Context`, and each surface supplies one. The label half is [ManoeuvreLabelText], so a row is composed
 * from keys the concept owns and the id that carries each key stays here — the map from key to `R.string` is the
 * device implementation's (`com.naviveylin.core.platform.ContextStringResolver`), which is what lets the concept
 * name no resource at all (issue #1278).
 *
 * The interface is a concept: it names no Android type (item #1050). The one step that needs a `Context` — the
 * extension that adapts one — is `com.naviveylin.core.platform.ContextStringResolver`.
 */
fun interface StringResolver : ManoeuvreLabelText {

    /** The text [resId] carries, with [args] applied to its format placeholders. */
    fun get(resId: Int, vararg args: Any): String

    /**
     * A resolver that maps no manoeuvre label says so: the device implementation
     * (`com.naviveylin.core.platform.ContextStringResolver`) overrides this with the key-to-`R.string` table, and
     * a fake that composes no row never reaches it. The default keeps this a `fun interface` — one abstract
     * method — so a caller's lambda still builds one and the seam stays a named function type.
     */
    override fun get(label: ManoeuvreLabel, vararg args: Any): String =
        throw UnsupportedOperationException("this resolver carries no wording for $label")
}

/**
 * A resolver built from two lookups, for a caller that has no `Context`: the id lookup, and the label lookup —
 * which defaults to a refusal, so a fake that composes no row says so instead of returning an empty word.
 */
fun stringResolver(
    byLabel: (ManoeuvreLabel, Array<out Any>) -> String = { label, _ ->
        throw UnsupportedOperationException("this resolver carries no wording for $label")
    },
    byId: (Int, Array<out Any>) -> String,
): StringResolver = object : StringResolver {
    override fun get(resId: Int, vararg args: Any): String = byId(resId, args)

    override fun get(label: ManoeuvreLabel, vararg args: Any): String = byLabel(label, args)
}
