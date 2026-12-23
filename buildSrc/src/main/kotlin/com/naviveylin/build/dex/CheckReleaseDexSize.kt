package com.naviveylin.build.dex

import org.gradle.api.DefaultTask
import org.gradle.api.GradleException
import org.gradle.api.file.RegularFileProperty
import org.gradle.api.provider.Property
import org.gradle.api.tasks.Input
import org.gradle.api.tasks.InputFile
import org.gradle.api.tasks.PathSensitive
import org.gradle.api.tasks.PathSensitivity
import org.gradle.api.tasks.TaskAction

/**
 * `:app:checkDexSize<Flavor>Release` — the release target's packaged-DEX gate
 * (spec: `release-dex-requirement` — Release bundles refuse DEX above the Play threshold).
 *
 * Reads the assembled AAB as a zip, sums the uncompressed `*.dex` entry sizes, records the
 * measured byte count for the flavor, and fails the release when that flavor exceeds the
 * Play 10,000,000-byte threshold or carries no DEX entry at all.
 */
abstract class CheckReleaseDexSize : DefaultTask() {

    /** The assembled release bundle for this flavor. */
    @get:InputFile
    @get:PathSensitive(PathSensitivity.RELATIVE)
    abstract val bundle: RegularFileProperty

    /** The flavor this bundle belongs to (`mobile`, `automotive`). */
    @get:Input
    abstract val flavor: Property<String>

    /** The byte bound the bundle is compared against. */
    @get:Input
    abstract val threshold: Property<Long>

    init {
        group = "verification"
        description = "Fails when a release AAB packages more DEX bytes than the Play threshold"
    }

    @TaskAction
    fun check() {
        val measured = try {
            DexSizeGate.check(flavor.get(), bundle.get().asFile, threshold.get())
        } catch (e: IllegalArgumentException) {
            throw GradleException(e.message ?: "Release DEX check failed", e)
        }
        logger.lifecycle(
            "Release DEX size [${measured.flavor}]: ${measured.dexBytes} bytes " +
                "(threshold ${threshold.get()} bytes)"
        )
    }
}
