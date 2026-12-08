package com.naviveylin.data

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.naviveylin.core.runtime.BundledMapStyles
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * Guard for the style picker's offered set (spec: `map-styles` — "Only route-capable styles are
 * selectable").
 *
 * Why this test exists: `stylesheets/include/route.oss` is the only definition site of the route
 * line, the `_route_start`/`_route_end` pins, the `_track` GPX track and the `_favorite` /
 * `_search_selected` markers, and only the stylesheets that carry `MODULE "include/route"` draw
 * them. A style offered in the picker without that module is a style in which the user navigates
 * without seeing the route at all.
 *
 * Both cases read the merged assets (what the APK ships, i.e. the libosmscout submodule state), so
 * they compare the offered set with the stylesheets themselves rather than with a second list of
 * names. The pair is what catches the sixth style that ships without the route rule: adding one to
 * `USER_SELECTABLE` reddens the first case, leaving it offered while it has no module reddens the
 * second, and a submodule bump that drops the module from an offered style reddens the first.
 */
@RunWith(RobolectricTestRunner::class)
class BundledMapStylesRouteCaseTest {

    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
    }

    @Test
    fun everySelectableStyleIncludesTheRouteModule() {
        val withoutRoute = BundledMapStyles.USER_SELECTABLE.filterNot { style ->
            stylesheet(style).contains(ROUTE_MODULE)
        }

        assertTrue(
            "selectable style(s) whose stylesheet never includes include/route.oss, so the map " +
                "draws no route line, no start/end pin, no GPX track and no favourite marker " +
                "while one of them is selected: $withoutRoute",
            withoutRoute.isEmpty()
        )
    }

    @Test
    fun everyBundledStyleWithoutTheRouteModuleIsNotSelectable() {
        val offeredWithoutRoute = BundledMapStyles.ALL
            .filterNot { it == BundledMapStyles.BASEMAP_STYLE_NAME }
            .filterNot { stylesheet(it).contains(ROUTE_MODULE) }
            .filter { it in BundledMapStyles.USER_SELECTABLE }

        assertTrue(
            "bundled style(s) that carry no include/route module are still offered in the " +
                "picker: $offeredWithoutRoute",
            offeredWithoutRoute.isEmpty()
        )
    }

    private fun stylesheet(style: String): String =
        context.assets.open("stylesheets/$style.oss").use { it.readBytes().decodeToString() }

    private companion object {
        /** The include that defines every route, track and marker rule. */
        const val ROUTE_MODULE = "MODULE \"include/route\""
    }
}
