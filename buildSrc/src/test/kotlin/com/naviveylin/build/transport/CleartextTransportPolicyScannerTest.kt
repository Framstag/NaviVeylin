package com.naviveylin.build.transport

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Tests for the shipped transport gate (spec `basemap-download` — "A repository is fetched over an
 * authenticated transport"; change `the-repository-transport-is-https-only`).
 *
 * The fixtures are the real shapes of the two files, plus the ways the refusal can silently stop
 * being effective: the config moving out of the shared source set, the manifest reference
 * disappearing, the permission coming back on a `<domain-config>`, and the value flipping to `true`
 * (the mutation the change's revert-check performs). The last case reads the two shipped files, so a
 * green suite is a statement about this tree rather than about a fixture.
 */
class CleartextTransportPolicyScannerTest {

    private val manifest = """
        <manifest xmlns:android="http://schemas.android.com/apk/res/android">
            <application
                android:name=".NaviVeylinApp"
                android:networkSecurityConfig="@xml/network_security_config"
                android:theme="@style/Theme.NaviVeylin">
            </application>
        </manifest>
    """.trimIndent()

    private val config = """
        <network-security-config>
            <base-config cleartextTrafficPermitted="false">
                <trust-anchors>
                    <certificates src="system" />
                </trust-anchors>
            </base-config>
        </network-security-config>
    """.trimIndent()

    @Test
    fun acceptsTheShippedPolicy() {
        assertEquals(emptyList<CleartextTransportPolicyFinding>(), check())
    }

    @Test
    fun refusesAPermittedBaseConfiguration() {
        val findings = check(config = config.replace("false", "true"))

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("permits cleartext"))
        assertEquals(CleartextTransportPolicyScanner.CONFIG_PATH, findings.single().path)
    }

    @Test
    fun refusesAPermissionCarriedByADomainConfig() {
        val findings = check(
            config = """
                <network-security-config>
                    <base-config cleartextTrafficPermitted="false" />
                    <domain-config cleartextTrafficPermitted="true">
                        <domain includeSubdomains="true">10.0.2.2</domain>
                    </domain-config>
                </network-security-config>
            """.trimIndent()
        )

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("permits cleartext"))
    }

    @Test
    fun refusesABaseConfigurationWithoutTheAttribute() {
        val findings = check(config = config.replace(" cleartextTrafficPermitted=\"false\"", ""))

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("does not state that cleartext is refused"))
    }

    @Test
    fun refusesAMissingConfig() {
        val findings = check(config = null)

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("is missing"))
    }

    @Test
    fun refusesAManifestWithoutTheReference() {
        val findings = check(
            manifest = manifest.replace(
                CleartextTransportPolicyScanner.MANIFEST_REFERENCE,
                "android:theme=\"@style/Theme.NaviVeylin\""
            )
        )

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("does not reference the network security config"))
    }

    @Test
    fun refusesAFlavourLocalConfig() {
        val findings = check(configPath = "app/src/automotive/res/xml/network_security_config.xml")

        assertEquals(1, findings.size)
        assertTrue(findings.single().reason.contains("shared source set"))
    }

    @Test
    fun reportNamesEveryViolationAndTheRule() {
        val report = CleartextTransportPolicyScanner.report(check(config = config.replace("false", "true")))

        assertTrue(report.contains("permits no cleartext transport"))
        assertTrue(report.contains(CleartextTransportPolicyScanner.CONFIG_PATH))
        assertTrue(report.contains("permits cleartext"))
    }

    @Test
    fun theShippedConfigDeniesCleartext() {
        val root = repoRoot()
        val findings = CleartextTransportPolicyScanner.check(
            manifestSource = File(root, CleartextTransportPolicyScanner.MANIFEST_PATH).readText(),
            configSource = File(root, CleartextTransportPolicyScanner.CONFIG_PATH).readText()
        )

        assertEquals(emptyList<CleartextTransportPolicyFinding>(), findings)
    }

    private fun check(
        manifest: String = this.manifest,
        config: String? = this.config,
        configPath: String = CleartextTransportPolicyScanner.CONFIG_PATH
    ): List<CleartextTransportPolicyFinding> = CleartextTransportPolicyScanner.check(
        manifestSource = manifest,
        configSource = config,
        configPath = configPath
    )

    /** The repository root above this build, found by the shipped config's own path. */
    private fun repoRoot(): File {
        var dir: File? = File(System.getProperty("user.dir")).absoluteFile
        repeat(6) {
            val candidate = dir!!
            if (File(candidate, CleartextTransportPolicyScanner.CONFIG_PATH).isFile) return candidate
            dir = candidate.parentFile
        }
        throw AssertionError("no repository root above ${System.getProperty("user.dir")}")
    }
}
