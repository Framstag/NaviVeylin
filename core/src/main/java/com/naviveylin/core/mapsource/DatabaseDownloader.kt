package com.naviveylin.core.mapsource

import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import java.io.OutputStream
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.StandardCopyOption
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import java.util.zip.CRC32
import com.naviveylin.core.mapsource.port.DatabaseFile
import com.naviveylin.core.mapsource.port.DownloadOutcome
import com.naviveylin.core.mapsource.port.DownloadPlanResult
import com.naviveylin.core.mapsource.port.PlannedFile
import com.naviveylin.core.mapsource.port.RepositoryFailure
import com.naviveylin.core.mapsource.port.RepositoryFetcher
import com.naviveylin.core.mapsource.port.RepositoryTransferCancelled

/**
 * Executes a database download: writes each planned file, checks it against its declared size and
 * CRC-32 while the bytes arrive, and leaves the directory either complete or absent (spec
 * `map-repository-source` — "Verified download completes" / "A corrupt file fails the download" /
 * "Cancelling or failing a repository download leaves no partial data").
 *
 * The caller owns the threading: this is a suspend function that blocks on file I/O, so it is
 * invoked from a background dispatcher (`guidelines/Design.md` §4), never from the main thread.
 */
class DatabaseDownloader(
    private val fetcher: RepositoryFetcher,
    private val maxConcurrentFiles: Int = MAX_CONCURRENT_FILES
) {

    /**
     * Download [plan] into [targetDirectory], replacing whatever is there.
     *
     * @param plan the files to fetch, in write order (the type configuration last)
     * @param metadataDocument the database's metadata document, stored into the installed directory
     * @param targetDirectory the directory to install into
     * @param isCancelled polled between chunks and between files
     * @param onProgress reported with (bytes done, bytes planned)
     * @return whether the directory is complete, cancelled, or was removed after a failure
     */
    suspend fun download(
        plan: DownloadPlanResult.Planned,
        metadataDocument: String,
        targetDirectory: Path,
        isCancelled: () -> Boolean = { false },
        onProgress: (bytesDone: Long, bytesPlanned: Long) -> Unit = { _, _ -> }
    ): DownloadOutcome {
        deleteRecursively(targetDirectory)
        Files.createDirectories(targetDirectory)

        val progress = AtomicLong(0L)
        val progressLock = Any()
        val report: (Long) -> Unit = { done ->
            synchronized(progressLock) { onProgress(done, plan.totalBytes) }
        }
        report(0L)

        val isTypeConfiguration = { file: PlannedFile ->
            file.name == DatabaseMetadataParser.TYPE_CONFIGURATION_FILE_NAME
        }
        val dataFiles = plan.files.filterNot(isTypeConfiguration)
        val typeConfiguration = plan.files.filter(isTypeConfiguration)

        val failure = AtomicReference<DownloadOutcome?>()
        if (dataFiles.isNotEmpty()) {
            val workerCount = minOf(maxConcurrentFiles.coerceAtLeast(1), dataFiles.size)
            val nextFile = AtomicInteger(0)
            val stop = AtomicBoolean(false)
            coroutineScope {
                repeat(workerCount) {
                    launch {
                        while (!stop.get()) {
                            val index = nextFile.getAndIncrement()
                            if (index >= dataFiles.size) break
                            val outcome = downloadFile(
                                dataFiles[index], targetDirectory, progress, report, isCancelled
                            )
                            if (outcome != null) {
                                failure.compareAndSet(null, outcome)
                                stop.set(true)
                                break
                            }
                        }
                    }
                }
            }
            failure.get()?.let {
                deleteRecursively(targetDirectory)
                return it
            }
            if (isCancelled()) {
                deleteRecursively(targetDirectory)
                return DownloadOutcome.Cancelled
            }
        }

        // The type configuration is fetched only once every data file is installed, so the directory
        // never holds a complete set of data files without it (spec `map-repository-source` — "The type
        // configuration is installed last").
        for (file in typeConfiguration) {
            val outcome = downloadFile(file, targetDirectory, progress, report, isCancelled)
            if (outcome != null) {
                deleteRecursively(targetDirectory)
                return outcome
            }
        }

        if (isCancelled()) {
            deleteRecursively(targetDirectory)
            return DownloadOutcome.Cancelled
        }

        writeMetadata(targetDirectory, metadataDocument)
        return DownloadOutcome.Completed
    }

    /**
     * Fetch one planned file into [targetDirectory], verifying it against its declared size and
     * CRC-32 as its bytes arrive, and moving it into place under its real name once it matches.
     *
     * [progress] counts the bytes every worker has written, so a concurrent batch reports one
     * monotonic number rather than one per file.
     *
     * @return null when the file was installed, or the outcome that ends the whole download
     */
    private suspend fun downloadFile(
        file: PlannedFile,
        targetDirectory: Path,
        progress: AtomicLong,
        report: (Long) -> Unit,
        isCancelled: () -> Boolean
    ): DownloadOutcome? {
        if (isCancelled()) {
            return DownloadOutcome.Cancelled
        }

        val tempFile = targetDirectory.resolve(file.name + TEMP_SUFFIX)
        val finalFile = targetDirectory.resolve(file.name)
        Files.createDirectories(finalFile.parent ?: targetDirectory)

        val verifier = FileVerifier(DatabaseFile(file.name, file.sizeBytes, file.crc32))
        val failure = try {
            Files.newOutputStream(
                tempFile,
                java.nio.file.StandardOpenOption.CREATE,
                java.nio.file.StandardOpenOption.TRUNCATE_EXISTING
            ).use { out ->
                fetcher.download(file.url) { buffer, length ->
                    if (isCancelled()) {
                        throw RepositoryTransferCancelled()
                    }
                    out.write(buffer, 0, length)
                    verifier.update(buffer, length)
                    report(progress.addAndGet(length.toLong()))
                }
            }
        } catch (cancelled: RepositoryTransferCancelled) {
            return DownloadOutcome.Cancelled
        }

        if (failure != null) {
            return DownloadOutcome.Failed(failure)
        }
        verifier.verify()?.let { verificationFailure ->
            return DownloadOutcome.Failed(verificationFailure)
        }

        Files.move(tempFile, finalFile, StandardCopyOption.REPLACE_EXISTING)
        return null
    }

    /**
     * Store the metadata document inside the installed directory, so the installation is
     * self-describing (which database version it is) without another request.
     */
    private fun writeMetadata(targetDirectory: Path, metadataDocument: String) {
        val metadataFile = targetDirectory.resolve(DatabaseMetadataParser.METADATA_FILE_NAME)
        Files.newOutputStream(
            metadataFile,
            java.nio.file.StandardOpenOption.CREATE,
            java.nio.file.StandardOpenOption.TRUNCATE_EXISTING
        ).use { out: OutputStream -> out.write(metadataDocument.toByteArray()) }
    }

    /** Remove [directory] and everything below it; a missing directory is not an error. */
    private fun deleteRecursively(directory: Path) {
        if (!Files.exists(directory)) {
            return
        }
        Files.walk(directory).sorted(Comparator.reverseOrder()).forEach { path ->
            runCatching { Files.deleteIfExists(path) }
        }
    }

    /** Thrown inside the byte callback to abort a transfer that was cancelled mid-file. */
    companion object {
        /**
         * How many file transfers a download keeps open at once.
         *
         * Four, not more: the repository's aggregate throughput plateaus at ~1.5-1.7 MB/s, which four
         * streams already reach (issue #1321), and the useful concurrency does not depend on the plan's
         * file count.
         */
        const val MAX_CONCURRENT_FILES = 4

        /** Suffix of a file that is still being written, so a partial file is never mistaken for one. */
        private const val TEMP_SUFFIX = ".download"
    }
}

/**
 * Verifies one downloaded file against the size and checksum its metadata declares, while the bytes
 * are written — one read pass, no second pass over the file (design D2).
 *
 * CRC-32 here is the IEEE 802.3 table-based CRC-32, the same value `libosmscout`'s
 * `osmscout::ComputeFileCrc32` and the metadata's `crc32` field carry
 * (`Documentation/MapRepository.md` §3). A file is never installed unverified (spec
 * `map-repository-source` — "Download follows the metadata's file inventory and verifies every
 * file").
 */
class FileVerifier(private val expected: DatabaseFile) {

    private val crc32 = CRC32()
    private var writtenBytes = 0L

    /**
     * Feed the next chunk of the file.
     *
     * @param buffer the bytes read
     * @param length how many of [buffer]'s first bytes belong to the file
     */
    fun update(buffer: ByteArray, length: Int) {
        crc32.update(buffer, 0, length)
        writtenBytes += length
    }

    /** @return the number of bytes written so far */
    fun writtenBytes(): Long = writtenBytes

    /**
     * @return null when the file matched its declared size and checksum, otherwise the failure to
     *         report — naming the file, so the message can name what to fetch again
     */
    fun verify(): RepositoryFailure? {
        val declaredSize = expected.sizeBytes
        if (declaredSize != null && writtenBytes != declaredSize) {
            return RepositoryFailure.VerificationFailed(expected.name)
        }
        val declaredCrc = expected.crc32
        if (declaredCrc == null || crc32.value != declaredCrc) {
            return RepositoryFailure.VerificationFailed(expected.name)
        }
        return null
    }
}
