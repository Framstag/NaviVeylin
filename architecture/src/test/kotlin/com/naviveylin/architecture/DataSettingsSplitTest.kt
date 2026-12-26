package com.naviveylin.architecture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Item #1655 (change `fix-issue-1655-app-the-settings-domain-leaves`): the settings domain leaves
 * `com.naviveylin.data` for its own declared platform package, `com.naviveylin.settings`, and the
 * structure check stays green on the tree it describes.
 */
class DataSettingsSplitTest {

    private val movedFiles = listOf(
        "SettingsStorage.kt",
        "MapSourceSettings.kt",
        "AutoSettingsMapping.kt",
        "DarkModeController.kt",
        "VehicleMaxSpeed.kt",
    )

    @Test
    fun settingsDomainLeavesDataForItsOwnDeclaredPackage() {
        val declaration = StructureDeclaration.parse(ProjectRoot.declarationText())
        val row = declaration.rowFor("com.naviveylin.settings")
        assertNotNull("the settings domain must declare its own package row in $DECLARATION_PATH", row)
        assertEquals("the settings row is the platform half (Android and libosmscout)", "platform", row!!.kind)
        assertEquals("the settings row names no feature", "-", row.feature)

        val files = ProjectSources.sourceFiles()
        val production = files.filter { !it.isTestSource }
        for (name in movedFiles) {
            val path = "app/src/main/java/com/naviveylin/settings/$name"
            val source = production.firstOrNull { it.path == path }
            assertNotNull("the settings file must sit in its declared package: $path", source)
            assertEquals(
                "$path must declare package com.naviveylin.settings",
                "com.naviveylin.settings",
                source!!.packageName,
            )
        }
        val staleData = production.filter {
            it.packageName == "com.naviveylin.data" && it.path.substringAfterLast('/') in movedFiles
        }
        assertTrue(
            "the five settings files must leave com.naviveylin.data, found: $staleData",
            staleData.isEmpty(),
        )
        assertEquals(
            "the settings row holds exactly the five moved production files",
            movedFiles.size,
            production.count { it.packageName == "com.naviveylin.settings" },
        )
        assertEquals(
            "com.naviveylin.data must fall to 10 production files after the move",
            10,
            production.count { it.packageName == "com.naviveylin.data" },
        )
        val report = StructureReport.of(
            declaration,
            files,
            Baseline.parse(ProjectSources.baselineText()),
        )
        assertTrue(
            "the green structure report must pass on the tree the split describes: ${report.summary()}",
            report.passed,
        )
    }
}
