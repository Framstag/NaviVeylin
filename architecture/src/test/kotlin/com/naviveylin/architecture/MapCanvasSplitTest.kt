package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1662 (change `fix-map-canvas-leaves-platform-map`): the canvas half of `com.naviveylin.platform.map`
 * leaves for its own declared package, `com.naviveylin.mapcanvas`, and the structure check stays green on the
 * tree it describes.
 */
class MapCanvasSplitTest {

    private val movedFiles = listOf(
        "MapCanvasScreen.kt",
        "MapCanvasScreenChromeBand.kt",
        "MapCanvasScreenContent.kt",
        "MapCanvasScreenModalBands.kt",
        "MapCanvasScreenParts.kt",
        "MapCanvasMapBand.kt",
        "MapCanvasFollowDisplay.kt",
        "MapCanvasDisplayActions.kt",
        "MapRenderer.kt",
        "MapRendererRenderPath.kt",
        "FollowBlitRules.kt",
        "FitVerification.kt",
        "MapDaylightApplier.kt",
        "TileCache.kt",
        "MiniMap.kt",
    )

    @Test
    fun mapCanvasHalfLeavesPlatformMapForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.mapcanvas")
        assertNotNull("the map-canvas half must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the map-canvas row is the platform half (Compose screen and render path)", "platform", row!!.kind)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/mapcanvas/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the map-canvas file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.mapcanvas",
                "com.naviveylin.mapcanvas",
                source!!.packageName,
            )
        }
        val staleMap = production.filter {
            it.packageName == "com.naviveylin.platform.map" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue("the fifteen map-canvas files must leave com.naviveylin.platform.map, found: $staleMap", staleMap.isEmpty())
        assertEquals(
            "the fifteen moved files must leave com.naviveylin.platform.map with five production files",
            5,
            production.count { it.packageName == "com.naviveylin.platform.map" },
        )
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
