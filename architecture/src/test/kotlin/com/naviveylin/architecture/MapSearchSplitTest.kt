package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1663 (change `fix-map-search-leaves-platform-map`): the phone search surface of
 * `com.naviveylin.platform.map` leaves for its own declared package, `com.naviveylin.searchsurface`,
 * and the structure check stays green on the tree it describes.
 */
class MapSearchSplitTest {

    private val movedFiles = listOf(
        "SearchDialog.kt",
        "SearchDialogPoiResults.kt",
        "SearchRowIcon.kt",
        "SearchRowResolvers.kt",
        "CandidatePickerSheet.kt",
    )

    @Test
    fun mapSearchHalfLeavesPlatformMapForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.searchsurface")
        assertNotNull("the search surface must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the search surface row is Compose-bound (platform)", "platform", row!!.kind)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/searchsurface/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the search-surface file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.searchsurface",
                "com.naviveylin.searchsurface",
                source!!.packageName,
            )
        }
        val staleMap = production.filter {
            it.packageName == "com.naviveylin.platform.map" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue(
            "the five search-surface files must leave com.naviveylin.platform.map, found: $staleMap",
            staleMap.isEmpty(),
        )
        assertEquals(
            "the five moved files must leave com.naviveylin.platform.map with no production files",
            0,
            production.count { it.packageName == "com.naviveylin.platform.map" },
        )
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
