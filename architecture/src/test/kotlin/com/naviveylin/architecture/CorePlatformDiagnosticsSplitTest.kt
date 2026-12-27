package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1747 (change `fix-core-platform-diagnostics-half-leaves`): the diagnostics concept's Android edge
 * leaves `com.naviveylin.core.platform` for its own declared package,
 * `com.naviveylin.core.diagnostics.platform`, and the structure check stays green on the tree it describes.
 */
class CorePlatformDiagnosticsSplitTest {

    private val movedFiles = listOf(
        "AndroidDiagnosticsPlatform.kt",
        "DiagnosticsLogInit.kt",
        "DiagnosticsShare.kt",
    )

    @Test
    fun diagnosticsHalfLeavesCorePlatformForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.core.diagnostics.platform")
        assertNotNull(
            "the diagnostics platform half must declare its own package row in $DECLARATION_PATH",
            row,
        )
        assertEquals(
            "the diagnostics row is the platform half of the concept (the Android edge)",
            "platform",
            row!!.kind,
        )

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "core/src/main/java/com/naviveylin/core/diagnostics/platform/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the diagnostics platform file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.core.diagnostics.platform",
                "com.naviveylin.core.diagnostics.platform",
                source!!.packageName,
            )
        }

        val staleCorePlatform = production.filter {
            it.packageName == "com.naviveylin.core.platform" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue(
            "the three diagnostics files must leave com.naviveylin.core.platform, found: $staleCorePlatform",
            staleCorePlatform.isEmpty(),
        )
        assertEquals(
            "the three moved files must leave com.naviveylin.core.platform with twelve production files",
            12,
            production.count { it.packageName == "com.naviveylin.core.platform" },
        )
        assertEquals(
            "the declaration must pass on the tree it describes",
            emptyList<StructureViolation>(),
            StructureCheck(declaration).violations(files),
        )
    }
}
