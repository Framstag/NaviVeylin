package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1661 (change `fix-map-state-leaves-platform-map`): the state half of `com.naviveylin.platform.map`
 * leaves for its own declared package, `com.naviveylin.mapstate`, and the structure check stays green on the
 * tree it describes.
 */
class MapStateSplitTest {

    private val movedFiles = listOf(
        "MapCanvasUiState.kt",
        "MapCanvasViewModel.kt",
        "MapCanvasViewModelCamera.kt",
        "MapCanvasViewModelFollow.kt",
        "MapCanvasViewModelFollowWiring.kt",
        "MapCanvasViewModelMapInit.kt",
        "MapCanvasViewModelPoi.kt",
        "MapCanvasViewModelRoute.kt",
        "MapCanvasViewModelSearch.kt",
        "MapCanvasViewModelSettings.kt",
    )

    @Test
    fun mapStateHalfLeavesPlatformMapForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.mapstate")
        assertNotNull("the map-state half must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the map-state row is the platform half (Android ViewModels and UI state)", "platform", row!!.kind)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/mapstate/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the map-state file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.mapstate",
                "com.naviveylin.mapstate",
                source!!.packageName,
            )
        }
        val staleMap = production.filter {
            it.packageName == "com.naviveylin.platform.map" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue("the ten map-state files must leave com.naviveylin.platform.map, found: $staleMap", staleMap.isEmpty())
        assertEquals(
            "the ten moved files must leave com.naviveylin.platform.map with thirty-four production files",
            34,
            production.count { it.packageName == "com.naviveylin.platform.map" },
        )
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
