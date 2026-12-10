package com.naviveylin.core.diagnostics

import java.io.File
import java.text.SimpleDateFormat
import java.util.ArrayDeque
import java.util.Date
import java.util.Locale
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock
import kotlin.concurrent.withLock
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * File-backed diagnostic log shared by [:app] and [:auto].
 *
 * Captures Android Auto session events, template failures, and fatal crashes
 * to `filesDir/diagnostics/app.log` so head-unit failures can be analyzed
 * without adb access. Bounded by size cap + rotation (keeps newest).
 *
 * **The caller never touches the filesystem** (spec: auto-diagnostics — Logging
 * never blocks the caller). [log]/[logThrowable] mirror the line to logcat on
 * the calling thread and hand it to a bounded in-memory buffer; one daemon worker
 * thread owns the file (size check, append, rotation). That matters because the
 * car host calls some of these paths on the app's main thread — a template build
 * (`MapScreen.onGetTemplate`), a surface callback, the host navigation calls, a
 * notification post — and the car-app library treats a host callback that does
 * not answer promptly as a host problem.
 *
 * Bounds and delays (spec: auto-diagnostics — The in-memory diagnostic buffer is
 * bounded, Buffered entries reach the file within a bounded delay):
 * [MAX_PENDING_ENTRIES]/[MAX_PENDING_CHARS] cap the buffer (oldest entries are
 * dropped, and dropping is recorded once with a marker line), the worker flushes
 * at least every [FLUSH_INTERVAL_MS] and immediately at a high-water mark. A hard
 * process kill therefore loses at most the last flush interval, while an
 * uncaught exception is written **synchronously** ([installCrashHandler]) so its
 * trace always lands.
 *
 * Null-safe: before [initForTest] (or the surface's `configureDiagnosticsLog`) every call is a no-op —
 * no buffer, no worker — so host-JVM unit tests and stub builds keep working. The Logcat mirror is the
 * one edge that needs Android and is installed by the surface ([installPlatform]).
 */
object DiagnosticsLog {

    /** The surface's Logcat edge; null until a surface installs one (host-JVM tests keep it null). */
    private var platform: DiagnosticsPlatform? = null

    /**
     * Install the surface's [DiagnosticsPlatform], i.e. the Logcat edge. Null-safe: without one every
     * line still reaches the file and only the mirror is silent.
     */
    fun installPlatform(platform: DiagnosticsPlatform?) {
        this.platform = platform
    }

    /** Mirror one line to Logcat through the installed platform; a no-op when none is installed. */
    private fun logcat(tag: String, message: String, throwable: Throwable?) {
        platform?.logcat("Diag/$tag", message, throwable)
    }

    const val DIR_NAME = "diagnostics"
    const val LOG_FILE = "app.log"
    const val ROTATED_FILE = "app.log.1"
    const val MAX_BYTES = 256 * 1024
    const val MAX_SHARE_CHARS = 50 * 1024

    /** Flush deadline: a pending entry reaches the file within this bound. */
    const val FLUSH_INTERVAL_MS = 250L

    /** Pending-buffer capacity in entries. */
    const val MAX_PENDING_ENTRIES = 512

    /** Pending-buffer capacity in characters, so long lines cannot grow the heap. */
    const val MAX_PENDING_CHARS = 64 * 1024

    /** How long a reader waits for the worker to drain before reading the file. */
    const val READ_DRAIN_TIMEOUT_MS = 1_000L

    /**
     * Age bound for the on-device copy: entries older than this are removed by the
     * worker (spec: auto-diagnostics — Log storage is bounded in size **and** age).
     * The file is personal data at rest, so it must not accumulate indefinitely. Age
     * is not the only reason a line goes: the same pass drops a line that carries a
     * device position, whatever its age (`LogLineCoordinates`, `TODO.md` §88).
     */
    const val RETENTION_MS = 7L * 24L * 60L * 60L * 1000L

    private const val TAG = "DiagnosticsLog"
    private const val WORKER_THREAD_NAME = "DiagnosticsLog-worker"
    private const val WORKER_STOP_TIMEOUT_MS = 2_000L
    private const val DROP_MARKER = "pending buffer full — dropped older entries"

    @Volatile
    private var logFile: File? = null

    @Volatile
    private var previousHandler: Thread.UncaughtExceptionHandler? = null

    /** Protects the pending buffer, the drop bookkeeping and the worker handle. */
    private val bufferLock = ReentrantLock()
    private val bufferChanged = bufferLock.newCondition()

    /** Protects [logFile] and every file operation (append, rotate, direct crash write, read). */
    private val fileLock = ReentrantLock()

    /** Guards [timestampFormat] (SimpleDateFormat is not thread-safe). */
    private val formatLock = Any()

    private val pending = ArrayDeque<String>()
    private var pendingChars = 0
    private var droppedEntries = 0L

    /** True when the buffer has dropped entries that no flushed marker reports yet. */
    private var droppedSinceFlush = false

    /** Target the current batch was drained for — set under [bufferLock], read under [fileLock]. */
    @Volatile
    private var batchTarget: File? = null

    private var worker: Thread? = null

    /** True while the worker is moving a drained batch to the file. */
    private var flushing = false

    /**
     * Batches the worker has written to the file. Monotonic, published under [bufferLock], and the state a
     * case awaits when it needs "a flush has happened": a count is true of the moment it is read and cannot
     * describe a moment that has passed (spec `unit-test-suite-runtime` — "A published work state is true
     * when it is read"). The worker being *parked* is not that state: while work is pending it is not
     * parked at all, and its tail may still wait for the flush deadline.
     */
    private var flushedBatches = 0L

    /**
     * True while the worker is waiting for work rather than draining or flushing. Published under
     * [bufferLock], and *true of the moment it is read*: queuing an entry takes the worker out of it, so a
     * caller cannot be told about a moment that has passed (spec `unit-test-suite-runtime` — "A published
     * work state is true when it is read"). Clearing it in the worker's own `finally` alone is not enough:
     * the window between a caller's signal and the worker resuming is a scheduling delay, and a reader
     * inside it saw the pre-flush file (TODO §148 case 5, issue #93).
     */
    private var workerWaiting = false

    /** Overridable in tests to exercise rotation without writing 256 KB. */
    @Volatile
    internal var maxBytes: Int = MAX_BYTES

    /** Overridable in tests so the flush deadline can be checked quickly. */
    @Volatile
    internal var flushIntervalMs: Long = FLUSH_INTERVAL_MS

    /** Overridable in tests to exercise the buffer bound without 512 entries. */
    @Volatile
    internal var maxPendingEntries: Int = MAX_PENDING_ENTRIES

    /** Overridable in tests to exercise the buffer bound with short lines. */
    @Volatile
    internal var maxPendingChars: Int = MAX_PENDING_CHARS

    /** Overridable in tests to exercise the age bound without waiting 7 days. */
    @Volatile
    internal var retentionMs: Long = RETENTION_MS

    /** True once the retention pass has run in this process. */
    private var prunedSinceStart = false

    /** Epoch day of the last retention pass, so a long-running app prunes once a day. */
    private var lastPruneEpochDay = Long.MIN_VALUE

    private val timestampFormat = SimpleDateFormat("yyyy-MM-dd HH:mm:ss.SSS", Locale.US)

    /** Strict parser for the same format, so a malformed line is not silently aged. */
    private val parseFormat = SimpleDateFormat("yyyy-MM-dd HH:mm:ss.SSS", Locale.US).apply {
        isLenient = false
    }

    /** Test hook: point the log at an explicit file, no Android Context needed. */
    fun initForTest(file: File) {
        configureFile(file)
    }

    /**
     * Point the log at [file] (creating its parent when missing). This is the surface's seam: the
     * device decides where the file lives, and plain file work is all that follows.
     */
    fun configureFile(file: File) {
        configureTarget(file, file.parentFile)
    }

    /**
     * Test hook: forget the configured file and stop the worker (leaves any prior
     * file on disk). Returns the seam to its uninitialised state, so the next
     * [log] behaves like the first one in a fresh process. The retired worker is
     * joined (bounded), so no stale worker can flush another target's entries.
     */
    fun reset() {
        configureTarget(null, null)
        val stale = bufferLock.withLock {
            val current = worker
            worker = null
            // A retired worker's parked state must not outlive it: the next awaitParked would
            // otherwise see a stale `true` for a worker that no longer exists.
            workerWaiting = false
            current
        }
        if (stale != null) {
            stale.interrupt()
            try {
                stale.join(WORKER_STOP_TIMEOUT_MS)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
        }
    }

    /**
     * Point the log at [target] (creating [dir] when missing) and drop anything
     * still buffered: the file is the only write target, so lines queued for a
     * previous target must never land in the new one.
     */
    private fun configureTarget(target: File?, dir: File?) {
        if (target != null && dir != null && !dir.exists()) {
            dir.mkdirs()
        }
        fileLock.withLock { logFile = target }
        bufferLock.withLock {
            pending.clear()
            pendingChars = 0
            droppedEntries = 0L
            droppedSinceFlush = false
            batchTarget = null
            prunedSinceStart = false
            lastPruneEpochDay = Long.MIN_VALUE
        }
    }

    /** Append a tagged, timestamped log line (also mirrored to logcat). */
    fun log(tag: String, message: String) {
        logcat(tag, message, null)
        enqueue("$tag $message")
    }

    /** Append a tagged exception as a single log line (truncated stack). */
    fun logThrowable(tag: String, message: String, throwable: Throwable) {
        logcat(tag, message, throwable)
        enqueue("$tag $message: $throwable${stackDetail(throwable)}")
    }

    /** Log the wall-clock duration of [block] under the [WARMUP] tag. */
    /**
     * The clock [time] measures with (spec `unit-test-suite-runtime` — Injected time instead of a real
     * clock; change `speed-up-test-iteration`, task 5.1). Production reads the wall clock; a case moves it
     * so a measured duration is decided by controlled time instead of by a sleep inside the measured block.
     */
    internal var timeSource: EngineTimeSource = EngineTimeSource.System

    fun time(label: String, block: () -> Unit) {
        val start = timeSource.nowMillis()
        try {
            block()
        } finally {
            val elapsed = timeSource.nowMillis() - start
            log(WARMUP_TAG, "$label took ${elapsed}ms")
        }
    }

    /**
     * All log lines in file order (oldest first). Empty when uninitialized.
     *
     * Waits (bounded by [READ_DRAIN_TIMEOUT_MS]) for the worker to move already
     * logged entries to the file and then reads it, so the caller sees a
     * consistent snapshot. A wait that expires is not an empty log: the expiry is
     * recorded on this class's own tag (identity only, no coordinate —
     * `guidelines/Logging.md` §3) and the drain is retried once through
     * [flushNow], because an entry the worker still holds reaches the file
     * milliseconds later and a reader that treated the miss as final published an
     * empty window for the life of the screen (spec: auto-diagnostics — A read
     * that misses its drain is retried and recorded; issue #701). Reads the file,
     * so call it off the main thread — see [readEntriesAsync].
     */
    fun readEntries(): List<String> {
        if (!awaitDrained()) {
            log(TAG, "read drain expired after ${READ_DRAIN_TIMEOUT_MS}ms — retrying once")
            if (!flushNow()) {
                log(
                    TAG,
                    "read drain expired again after ${READ_DRAIN_TIMEOUT_MS}ms — reading the file as it stands"
                )
            }
        }
        val file = currentFile() ?: return emptyList()
        return fileLock.withLock {
            try {
                file.readLines()
            } catch (e: Exception) {
                logcat(TAG, "read failed", e)
                emptyList()
            }
        }
    }

    /**
     * [readEntries] on [Dispatchers.IO]: use this from UI/Compose code so a log
     * read never blocks the thread that renders (spec: auto-diagnostics — Reading
     * diagnostics does not block the UI).
     */
    suspend fun readEntriesAsync(): List<String> = withContext(Dispatchers.IO) { readEntries() }

    /** Newest entries first, capped at [MAX_SHARE_CHARS] — for share sheets. */
    fun exportText(): String {
        return readEntries().joinToString("\n").takeLast(MAX_SHARE_CHARS)
    }

    /** [exportText] on [Dispatchers.IO] — the share path must not block the UI. */
    suspend fun exportTextAsync(): String = withContext(Dispatchers.IO) { exportText() }

    /**
     * Install a default uncaught-exception handler that records the fatal
     * stack trace to the log, then delegates to the previous handler (which
     * on Android kills the process — preserved behavior).
     *
     * This write is deliberately **synchronous** (spec: auto-diagnostics — Crash
     * capture does not depend on the logging worker): the process is dying, so a
     * queued entry may never be flushed. It takes the file lock for one append, so
     * at worst it waits for one flush in flight.
     */
    fun installCrashHandler() {
        previousHandler = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, throwable ->
            try {
                logThrowableDirect(CRASH_TAG, "Uncaught exception on thread ${thread.name}", throwable)
            } catch (_: Exception) {
                // Never let logging itself mask the crash
            }
            previousHandler?.uncaughtException(thread, throwable)
        }
    }

    /**
     * Ask the worker to flush the pending buffer now and wait for it (bounded by
     * [timeoutMs]). Returns false when the entries are still buffered.
     */
    internal fun flushNow(timeoutMs: Long = READ_DRAIN_TIMEOUT_MS): Boolean {
        bufferLock.withLock { bufferChanged.signalAll() }
        return awaitDrained(timeoutMs)
    }

    /**
     * Wait until the worker is waiting for work rather than draining or flushing. Returns false when
     * [timeoutMs] elapsed first (no worker yet, or a worker still busy).
     *
     * [awaitDrained] is not a substitute: it returns as soon as the ring is empty and nothing is being
     * flushed, a state the worker reaches *before* it waits again — a burst produced after that return
     * can therefore be drained mid-burst. Exposed beyond the module for the same reason [awaitDrained]
     * is (spec `unit-test-suite-runtime` — "A case awaits the state it needs, not a proxy of it").
     */
    internal fun awaitParked(timeoutMs: Long = READ_DRAIN_TIMEOUT_MS): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        bufferLock.withLock {
            while (!workerWaiting) {
                val remaining = deadline - System.currentTimeMillis()
                if (remaining <= 0) return false
                bufferChanged.await(remaining, TimeUnit.MILLISECONDS)
            }
            return true
        }
    }

    /**
     * Number of entries dropped because the pending buffer was full — 0 on a
     * healthy run. Exposed so a reader (and the tests) can tell a truncated log
     * from a complete one.
     */
    internal fun droppedEntryCount(): Long = bufferLock.withLock { droppedEntries }

    /** The worker thread, or null while nothing has been logged yet (test hook). */
    internal fun workerThreadOrNull(): Thread? = bufferLock.withLock { worker }

    /**
     * Wait until the worker has moved every buffered entry to the file. Returns
     * false when [timeoutMs] elapsed first (the entry is still buffered, not lost).
     *
     * Exposed beyond the module (it is the seam a test uses to await the worker instead of polling the
     * file on the wall clock, spec `unit-test-suite-runtime` — Awaiting state, not a deadline).
     */
    fun awaitDrained(timeoutMs: Long = READ_DRAIN_TIMEOUT_MS): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        bufferLock.withLock {
            while (pending.isNotEmpty() || flushing) {
                val remaining = deadline - System.currentTimeMillis()
                if (remaining <= 0) return false
                bufferChanged.await(remaining, TimeUnit.MILLISECONDS)
            }
            return true
        }
    }

    /**
     * Wait until the worker has finished more than [batches] batches, i.e. until a flush has happened. The
     * seam for a case that must know a flush is *done* before it reads the file: the worker being parked is
     * not that state (work may be pending), and an empty ring is also true before the batch is taken up
     * (spec `unit-test-suite-runtime` — "A published work state is true when it is read").
     */
    internal fun awaitFlushedBatchAbove(batches: Long, timeoutMs: Long = READ_DRAIN_TIMEOUT_MS): Boolean {
        val deadline = System.currentTimeMillis() + timeoutMs
        bufferLock.withLock {
            while (flushedBatches <= batches) {
                val remaining = deadline - System.currentTimeMillis()
                if (remaining <= 0) return false
                bufferChanged.await(remaining, TimeUnit.MILLISECONDS)
            }
            return true
        }
    }

    /** Batches the worker has finished writing (test seam, see [awaitFlushedBatchAbove]). */
    internal fun flushedBatchCount(): Long = bufferLock.withLock { flushedBatches }

    // ── caller-thread path (memory only) ──

    /**
     * Buffer one line. Never touches the filesystem: this is the only work any
     * logging caller does (spec: auto-diagnostics — Logging never blocks the caller).
     */
    private fun enqueue(line: String) {
        if (currentFile() == null) return
        val stamped = timestamped(line)
        bufferLock.withLock {
            ensureWorkerLocked()
            pending.addLast(stamped)
            pendingChars += stamped.length
            // The worker is no longer waiting the moment it has work: it will either be woken by the signal
            // below or drain on its deadline. Leaving this set until the worker is scheduled to resume
            // publishes a state of a past moment — `awaitParked` then answers "parked" for a worker that
            // already holds this entry, and a caller that reads the file on that answer reads the pre-flush
            // file (TODO §148 case 5, issue #93: 3 of 24 loaded aggregate runs, twice in `main`'s CI).
            workerWaiting = false
            var dropped = false
            while (pending.size > maxPendingEntries || pendingChars > maxPendingChars) {
                val removed = pending.removeFirst()
                pendingChars -= removed.length
                droppedEntries++
                dropped = true
            }
            if (dropped) {
                // The marker travels with the DRAIN, never as a ring entry: an entry
                // would be evicted by the very bound it reports, and this ring stays
                // exactly at its capacity. One marker per flush that dropped lines.
                droppedSinceFlush = true
            }
            if (pendingChars >= maxPendingChars / 2) {
                bufferChanged.signalAll()
            }
        }
    }

    /** The crash path: logcat plus a direct write on the dying thread. */
    private fun logThrowableDirect(tag: String, message: String, throwable: Throwable) {
        logcat(tag, message, throwable)
        appendToFile(timestamped("$tag $message: $throwable${stackDetail(throwable)}"))
    }
    private fun stackDetail(throwable: Throwable): String {
        val frames = throwable.stackTrace
            .take(MAX_STACK_FRAMES)
            .joinToString(" | ") { it.toString() }
        return if (frames.isEmpty()) "" else " | $frames"
    }

    // ── worker path (filesystem) ──

    private fun workerLoop() {
        while (true) {
            // Retention runs before the first wait, so a process that logs nothing still
            // drops expired entries at startup (spec: auto-diagnostics — Entries older
            // than the retention window are removed).
            pruneIfDue()
            var drained: List<String>? = null
            try {
                drained = bufferLock.withLock { drainPendingLocked() }
            } catch (_: InterruptedException) {
                // reset() retired this worker: exit without leaving the flag set.
                return
            }
            val batch = drained ?: continue
            writeBatch(batch)
        }
    }

    /**
     * Wait for a buffered entry — or the flush interval — and take the batch it belongs to. Called under
     * [bufferLock]; null means nothing was buffered.
     */
    private fun drainPendingLocked(): List<String>? {
        if (pending.isEmpty()) {
            // Publish "parked" under the lock a waiting caller holds, so it can await the
            // worker being idle instead of inferring it from an empty ring (spec
            // `unit-test-suite-runtime` — "A case awaits the state it needs, not a proxy of
            // it"). The signal reaches a waiting awaitParked, never this worker: it is sent
            // before the await below.
            workerWaiting = true
            bufferChanged.signalAll()
            try {
                bufferChanged.await(flushIntervalMs, TimeUnit.MILLISECONDS)
            } finally {
                workerWaiting = false
            }
        }
        if (pending.isEmpty()) return null
        val buffered = ArrayList(pending)
        pending.clear()
        pendingChars = 0
        batchTarget = currentFile()
        flushing = true
        return if (droppedSinceFlush) {
            // The gap sits before the oldest buffered entry.
            droppedSinceFlush = false
            ArrayList<String>(buffered.size + 1).apply {
                add(timestamped("$TAG $DROP_MARKER"))
                addAll(buffered)
            }
        } else {
            buffered
        }
    }

    /** Write one drained batch, then publish that the worker is no longer flushing. */
    private fun writeBatch(batch: List<String>) {
        var wrote = false
        try {
            fileLock.withLock {
                // A batch belongs to the target it was drained for: if the target
                // was repointed meanwhile (init/reset), the batch is dropped
                // instead of being written into another file.
                val target = batchTarget
                if (target != null && target === currentFile()) {
                    batch.forEach { line -> appendLineLocked(target, line) }
                    wrote = true
                }
            }
        } finally {
            bufferLock.withLock {
                flushing = false
                if (wrote) flushedBatches++
                bufferChanged.signalAll()
            }
        }
    }

    private fun appendToFile(stamped: String) {
        val file = currentFile() ?: return
        fileLock.withLock { appendLineLocked(file, stamped) }
    }

    private fun appendLineLocked(file: File, stamped: String) {
        try {
            if (file.length() + stamped.length + 1 > maxBytes) {
                rotateLocked(file)
            }
            file.appendText(stamped + "\n")
        } catch (e: Exception) {
            logcat(TAG, "append failed", e)
        }
    }

    private fun rotateLocked(file: File) {
        try {
            val rotated = File(file.parentFile, ROTATED_FILE)
            if (rotated.exists()) {
                rotated.delete()
            }
            if (file.exists()) {
                file.renameTo(rotated)
            }
        } catch (e: Exception) {
            logcat(TAG, "rotate failed", e)
        }
    }

    private fun ensureWorkerLocked() {
        if (worker != null) return
        worker = Thread({ workerLoop() }, WORKER_THREAD_NAME).apply {
            // Daemon: the log must never keep a (test) JVM alive.
            isDaemon = true
            start()
        }
    }

    private fun currentFile(): File? = logFile

    /**
     * Bound the on-device copy: drop every entry older than [retentionMs], every line whose
     * timestamp cannot be parsed (a line that cannot be aged must not defeat the bound), and every
     * line that carries a device position — whatever its age, because the window is not the only
     * reason a line may go and an entry an earlier build wrote is younger than the window (spec:
     * auto-diagnostics — Log storage is bounded; Coordinate-carrying entries do not survive the
     * retention pass; `TODO.md` §88). Runs on the worker for the active file and the rotated one; a
     * file is rewritten only when something was dropped, and the drop is reported once — aged count
     * and coordinate count — so a reader can tell a pruned log from a complete one. Main-thread-free
     * by construction: only the worker calls this, under [fileLock].
     */
    private fun pruneExpiredLocked(file: File) {
        val cutoff = System.currentTimeMillis() - retentionMs
        var aged = 0
        var coordinates = 0
        var oldestKept: Long? = null

        val targets = listOf(file, File(file.parentFile, ROTATED_FILE))
        targets.forEach { target ->
            if (!target.exists()) return@forEach
            val pass = pruneTarget(target, cutoff)
            aged += pass.aged
            coordinates += pass.coordinates
            oldestKept = earlierOf(oldestKept, pass.oldestKept)
            if (pass.kept != null && pass.dropped > 0) {
                rewriteLocked(target, pass.kept)
            }
        }

        if (aged + coordinates > 0) {
            val oldest = oldestKept?.let { synchronized(formatLock) { timestampFormat.format(Date(it)) } }
            appendLineLocked(file, timestamped(retentionReport(aged, coordinates, oldest)))
        }
    }

    /**
     * What one file's retention pass read, kept and dropped.
     *
     * [kept] is null when the file could not be read: the counts gathered before the failure still stand, but
     * the file is left alone rather than rewritten from a partial read.
     */
    private class RetentionPass(
        val kept: List<String>?,
        val dropped: Int,
        val aged: Int,
        val coordinates: Int,
        val oldestKept: Long?
    )

    /**
     * Age one file's lines: keep the entries inside the window, and drop a position-carrying line whatever
     * its age.
     *
     * @param target the file being read
     * @param cutoff the oldest timestamp the window still holds, in ms since epoch
     */
    private fun pruneTarget(target: File, cutoff: Long): RetentionPass {
        val kept = ArrayList<String>()
        var dropped = 0
        var aged = 0
        var coordinates = 0
        var oldestKept: Long? = null
        try {
            target.forEachLine { line ->
                val stamped = parseTimestamp(line)
                when {
                    LogLineCoordinates.carriesPosition(line) -> {
                        dropped++
                        coordinates++
                    }
                    stamped != null && stamped >= cutoff -> {
                        kept.add(line)
                        if (oldestKept == null || stamped < oldestKept!!) oldestKept = stamped
                    }
                    else -> {
                        dropped++
                        aged++
                    }
                }
            }
        } catch (e: Exception) {
            logcat(TAG, "retention read failed", e)
            return RetentionPass(null, dropped, aged, coordinates, oldestKept)
        }
        return RetentionPass(kept, dropped, aged, coordinates, oldestKept)
    }

    /** The earlier of two timestamps, either of which may be unknown. */
    private fun earlierOf(a: Long?, b: Long?): Long? = when {
        a == null -> b
        b == null -> a
        else -> minOf(a, b)
    }

    /**
     * The single report line of a retention pass. Counts only — a report that quoted a dropped line
     * would re-introduce the position the pass just removed. Greppable for `retention: dropped` and
     * for `coordinate-carrying`.
     */
    private fun retentionReport(aged: Int, coordinates: Int, oldestKept: String?): String {
        val agedPart = if (aged > 0) {
            "$aged entr" + (if (aged == 1) "y" else "ies") + " older than ${retentionMs / 3_600_000L}h"
        } else {
            ""
        }
        val coordinatePart = if (coordinates > 0) "$coordinates coordinate-carrying" else ""
        val dropped = listOf(agedPart, coordinatePart).filter { it.isNotEmpty() }.joinToString(", ")
        return "$TAG retention: dropped $dropped (oldest kept: ${oldestKept ?: "none"})"
    }

    /**
     * Replace [target] with [kept] through a temp file + rename, so a process death in
     * the middle of a retention pass cannot truncate the log it is pruning.
     */
    private fun rewriteLocked(target: File, kept: List<String>) {
        try {
            if (kept.isEmpty()) {
                target.delete()
                return
            }
            val tmp = File(target.parentFile, target.name + ".tmp")
            tmp.writeText(kept.joinToString(separator = "\n", postfix = "\n"))
            if (!tmp.renameTo(target)) {
                target.writeText(kept.joinToString(separator = "\n", postfix = "\n"))
                tmp.delete()
            }
        } catch (e: Exception) {
            logcat(TAG, "retention rewrite failed", e)
        }
    }

    /**
     * Run the retention pass when it is due: once per process, then once per day, so a
     * long-running app never keeps an expired entry just because it logged a lot.
     */
    private fun pruneIfDue() {
        val file = currentFile() ?: return
        val today = System.currentTimeMillis() / 86_400_000L
        if (prunedSinceStart && lastPruneEpochDay == today) return
        fileLock.withLock { pruneExpiredLocked(file) }
        prunedSinceStart = true
        lastPruneEpochDay = today
    }

    /** The epoch-millis of a line's `[timestamp]` prefix, or null when unparseable. */
    private fun parseTimestamp(line: String): Long? {
        if (!line.startsWith("[")) return null
        val end = line.indexOf(']')
        if (end <= 1) return null
        val stamp = line.substring(1, end)
        return synchronized(formatLock) {
            try {
                parseFormat.parse(stamp)?.time
            } catch (_: Exception) {
                null
            }
        }
    }

    /**
     * The line as the file holds it: stamped with its timestamp and folded to one line.
     *
     * The file is read line by line ([readEntries] returns `file.readLines()`) and the retention pass ages a
     * line by its leading timestamp, dropping a line it cannot parse (spec: `auto-diagnostics` — Entries older
     * than the retention window are removed). A message that carries newlines must therefore not become
     * several entries: its continuation lines have no timestamp, so the pass deletes them and the head line
     * survives alone, and a reader that shows the file (the car diagnostics screen) shows the fragments as
     * separate rows. Newlines are folded into the same ` | ` [stackDetail] uses between stack frames, so a
     * multi-line message stays one entry (issue #1048).
     */
    private fun timestamped(line: String): String =
        synchronized(formatLock) { "[${timestampFormat.format(Date())}] ${oneLine(line)}" }

    /** [line] with each run of newlines, and the indentation around it, folded into ` | `. */
    private fun oneLine(line: String): String = line.replace(NEWLINE_RUN, " | ")

    /** A run of newlines with the surrounding whitespace, the shape a multi-line message carries. */
    private val NEWLINE_RUN = Regex("\\s*[\\r\\n]+\\s*")

    private const val MAX_STACK_FRAMES = 20

    const val CRASH_TAG = "CRASH"
    const val WARMUP_TAG = "WARMUP"
    const val SESSION_TAG = "SESSION"
    const val CAR_APP_TAG = "CARAPP"
    const val TEMPLATE_TAG = "TEMPLATE"

    /**
     * Route analysis measurements of the phone's calculated route: the per-step values it lists and
     * what they add up to against the route's own totals (spec: `route-analysis` — Step values
     * describe the step's own leg). Numbers only, never a coordinate (spec: `auto-diagnostics`).
     */
    const val ROUTE_TAG = "ROUTE"
}
