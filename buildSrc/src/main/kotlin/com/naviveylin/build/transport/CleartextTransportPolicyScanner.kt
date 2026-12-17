package com.naviveylin.build.transport

/** One violation of the shipped transport policy. */
data class CleartextTransportPolicyFinding(
    /** Path as reported to the build (repo-relative). */
    val path: String,
    /** What is wrong, phrased as the edit that fixes it. */
    val reason: String
)

/**
 * Build gate for the shipped transport policy (spec `basemap-download` — "A repository is fetched over
 * an authenticated transport"; change `the-repository-transport-is-https-only`).
 *
 * The shipped build permits no cleartext transport, and this scanner asserts the facts a later edit
 * could drop while the build stays green:
 *
 *  1. the network security config exists at the shipping path;
 *  2. it sits in the **shared** source set (`src/main/res`), so both distribution flavours — mobile
 *     and automotive — inherit one policy instead of one flavour permitting cleartext on its own;
 *  3. its `<base-config>` states the refusal itself (`cleartextTrafficPermitted="false"`) rather than
 *     leaving it to the platform default, and **no** element in the file permits cleartext: a
 *     `<domain-config>` permitting one host is the permission coming back through the back door;
 *  4. the main manifest references the config. Without `android:networkSecurityConfig` no config
 *     applies at all, and `android:usesCleartextTraffic` would then decide the policy.
 *
 * There is **no allowlist**, deliberately: a site that wants an exception asks for a policy change,
 * not for a name in a gate. The scanner proves the *sources*; the merged release manifest is a
 * separate, build-output question.
 *
 * Pure and dependency-free, so it is unit-tested in `buildSrc` alongside the license, i18n and
 * coordinate logic; the Gradle task only points it at the two files.
 */
object CleartextTransportPolicyScanner {

    /** Repo-relative path of the shipping network security config. */
    const val CONFIG_PATH = "app/src/main/res/xml/network_security_config.xml"

    /** Repo-relative path of the main manifest. */
    const val MANIFEST_PATH = "app/src/main/AndroidManifest.xml"

    /** The manifest attribute that makes the config apply, exactly as it must read. */
    const val MANIFEST_REFERENCE =
        "android:networkSecurityConfig=\"@xml/network_security_config\""

    /** A `<base-config …>` opener; XML attribute values cannot contain `>`, so `[^>]*` is the body. */
    private val BASE_CONFIG = Regex("""<base-config\b([^>]*)>""")

    private val PERMITTED = Regex("""cleartextTrafficPermitted\s*=\s*['\"]true['\"]""")

    private val DENIED = Regex("""cleartextTrafficPermitted\s*=\s*['\"]false['\"]""")

    /**
     * An XML comment.
     *
     * Removed before anything is matched: this file's own header explains the refusal and names the
     * attribute while doing so, and a doc comment is not a declaration.
     */
    private val XML_COMMENT = Regex("""<!--.*?-->""", RegexOption.DOT_MATCHES_ALL)

    /** Source-set fragment every shipping resource path carries. */
    private const val SHARED_SOURCE_SET = "/src/main/res/"

    /**
     * Check the policy against the two files.
     *
     * @param manifestSource the main manifest's text
     * @param configSource the config's text, or null when the file is absent
     * @param configPath the config's path as read, so a flavour-local copy is refused
     * @param manifestPath the manifest's path as read
     */
    fun check(
        manifestSource: String,
        configSource: String?,
        configPath: String = CONFIG_PATH,
        manifestPath: String = MANIFEST_PATH
    ): List<CleartextTransportPolicyFinding> {
        val findings = mutableListOf<CleartextTransportPolicyFinding>()
        if (!configPath.replace('\\', '/').contains(SHARED_SOURCE_SET)) {
            findings += CleartextTransportPolicyFinding(
                configPath,
                "the config is not in the shared source set: move it under $SHARED_SOURCE_SET so " +
                    "every distribution flavour inherits the same transport policy"
            )
        }
        if (!manifestSource.contains(MANIFEST_REFERENCE)) {
            findings += CleartextTransportPolicyFinding(
                manifestPath,
                "the application element does not reference the network security config, so no " +
                    "policy applies: add $MANIFEST_REFERENCE"
            )
        }
        if (configSource == null) {
            findings += CleartextTransportPolicyFinding(
                configPath,
                "the shipping network security config is missing"
            )
            return findings
        }
        val policy = XML_COMMENT.replace(configSource, "")
        if (PERMITTED.containsMatchIn(policy)) {
            findings += CleartextTransportPolicyFinding(
                configPath,
                "the config permits cleartext (cleartextTrafficPermitted=\"true\"): a shipped " +
                    "build permits no cleartext transport, so remove the permission and keep the " +
                    "refusal on the <base-config>"
            )
            return findings
        }
        val baseConfig = BASE_CONFIG.find(policy)?.groupValues?.get(1)
        when {
            baseConfig == null -> findings += CleartextTransportPolicyFinding(
                configPath,
                "no <base-config> element: the shipped policy states the refusal itself as " +
                    "<base-config cleartextTrafficPermitted=\"false\">"
            )
            DENIED.containsMatchIn(baseConfig) -> Unit
            else -> findings += CleartextTransportPolicyFinding(
                configPath,
                "the <base-config> does not state that cleartext is refused: set " +
                    "cleartextTrafficPermitted=\"false\""
            )
        }
        return findings
    }

    /** Human-readable report for a Gradle failure. */
    fun report(findings: List<CleartextTransportPolicyFinding>): String = buildString {
        append("The shipping build must permit no cleartext transport\n")
        append("spec: basemap-download — \"A repository is fetched over an authenticated transport\";\n")
        append("change the-repository-transport-is-https-only.\n")
        append("A plain-HTTP repository sends its declared size and CRC-32 inside the same\n")
        append("unauthenticated stream as the data, so the download's verification verifies\n")
        append("whatever the network handed it.\n")
        append("If this failure is intentional, change the decision in the spec as well.\n\n")
        findings.forEach { append("${it.path}: ${it.reason}\n") }
    }
}
