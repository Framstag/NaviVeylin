package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1656 (change `fix-app-mapsource-domain-package`): the map-source domain leaves `com.naviveylin.data`
 * for its own declared package, `com.naviveylin.mapsource`, and the structure check stays green on the tree it
 * describes.
 */
class DataMapsourceSplitTest {

    private val movedFiles = listOf(
        "MapSourceRegistry.kt",
        "MapSourceSwitcher.kt",
        "MapSourceSwitchUseCase.kt",
        "MapStorageManager.kt",
        "MapUpdates.kt",
        "StoredMapUpdate.kt",
        "MapDataRegistrar.kt",
        "BasemapRegistrar.kt",
        "BasemapDataFormat.kt",
    )

    @Test
    fun mapsourceDomainLeavesDataForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.mapsource")
        assertNotNull("the map-source domain must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the map-source row is the platform half (Android and libosmscout)", "platform", row!!.kind)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/mapsource/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the map-source file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.mapsource",
                "com.naviveylin.mapsource",
                source!!.packageName,
            )
        }
        val staleData = production.filter {
            it.packageName == "com.naviveylin.data" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue("the nine map-source files must leave com.naviveylin.data, found: $staleData", staleData.isEmpty())
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
