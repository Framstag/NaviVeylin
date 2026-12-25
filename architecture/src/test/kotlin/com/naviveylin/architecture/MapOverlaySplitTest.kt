package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1664 (change `fix-map-overlay-leaves-platform-map`): the overlay, control and input half of
 * `com.naviveylin.platform.map` leaves for its own declared package, `com.naviveylin.mapoverlay`, and the
 * structure check stays green on the tree it describes.
 */
class MapOverlaySplitTest {

    private val movedFiles = listOf(
        "LocationDetailsSheet.kt",
        "PreciseLocationRequiredDialog.kt",
        "LocationOptionsOverlay.kt",
        "LocationMarkerOverlay.kt",
        "RouteSegmentHighlightOverlay.kt",
        "CarSessionIndicator.kt",
        "CarSessionSurface.kt",
        "CompassButton.kt",
        "ZoomControls.kt",
        "SpeedWidget.kt",
        "StreetNamePill.kt",
        "DescriptionLabels.kt",
        "MapGestures.kt",
        "MapKeyShortcuts.kt",
    )

    @Test
    fun mapOverlayHalfLeavesPlatformMapForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.mapoverlay")
        assertNotNull("the overlay half must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the overlay row is the platform half (Compose overlays, controls and input)", "platform", row!!.kind)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/mapoverlay/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the overlay file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.mapoverlay",
                "com.naviveylin.mapoverlay",
                source!!.packageName,
            )
        }
        val staleMap = production.filter {
            it.packageName == "com.naviveylin.platform.map" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue("the fourteen overlay files must leave com.naviveylin.platform.map, found: $staleMap", staleMap.isEmpty())
        assertEquals(
            "the fourteen moved files must leave com.naviveylin.platform.map with twenty production files",
            20,
            production.count { it.packageName == "com.naviveylin.platform.map" },
        )
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
