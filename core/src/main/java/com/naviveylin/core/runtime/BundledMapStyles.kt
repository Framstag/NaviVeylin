package com.naviveylin.core.runtime

/**
 * The top-level `*.oss` stylesheets bundled from the libosmscout submodule at
 * build time (sorted, no `.oss` postfix). This is the single source for:
 * - the fallback style list when the live native enumeration
 *   ([OSMScoutClient.getAvailableStyleSheets]) is unavailable,
 * - the expected packaged set asserted by the bundling guard tests.
 *
 * Keep in sync with the top-level `*.oss` files of
 * `app/src/main/cpp/libosmscout/stylesheets/` (the `AssetCopierTest` guard
 * fails the build when they drift).
 */
object BundledMapStyles {
    /**
     * The default map style, used when the user has never chosen one and as the
     * startup fallback when a persisted style cannot be loaded (spec:
     * map-styles — "Persisted style fails at startup").
     */
    const val DEFAULT_STYLE_NAME = "standard"

    /**
     * The basemap's internal stylesheet (basemap-render.oss). Loaded by the
     * native client for the basemap database; never offered as a
     * user-selectable map style (spec: map-styles).
     */
    const val BASEMAP_STYLE_NAME = "basemap-render"

    val ALL: List<String> = listOf(
        "basemap-render", "boundaries", "coastlines", "cycle", "motorways",
        "public-transport", "railways", "standard", "winter-sports"
    )

    /**
     * Styles offered in the map style picker: the bundled stylesheets that carry
     * `MODULE "include/route"`, which is the only definition site of the route line,
     * the `_route_start`/`_route_end` pins, the `_track` GPX track and the `_favorite`
     * / `_search_selected` markers. A bundled style without that module draws no
     * navigation at all, so it is bundled but never offered (spec: map-styles —
     * "Only route-capable styles are selectable").
     *
     * Kept honest by [selectable] for a live list and by
     * `BundledMapStylesRouteCaseTest` for this literal: adding a style that ships
     * without the module reddens the first case, and leaving one offered reddens the
     * second.
     */
    val USER_SELECTABLE: List<String> = listOf("cycle", "standard", "winter-sports")

    /**
     * Cuts a style list read from the device at run time to [USER_SELECTABLE], so a
     * surface that enumerates the stylesheets on the device offers exactly the styles
     * that can draw the route (and never the basemap's internal stylesheet, which is
     * not in the set).
     */
    fun selectable(available: List<String>): List<String> =
        available.filter { it in USER_SELECTABLE }
}
