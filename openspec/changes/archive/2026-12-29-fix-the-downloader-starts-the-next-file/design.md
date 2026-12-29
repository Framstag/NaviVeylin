# Design — the downloader starts the next data file when a slot frees

## Root cause

`DatabaseDownloader.download` runs the data files in `chunked(maxConcurrentFiles)` batches and awaits each batch with
`awaitAll()` (`core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt:67-81` on the base commit).
The barrier is the bound: when three of four files in a batch finish, their concurrency slots wait for the fourth
file instead of taking the next pending data file.

## The single fix

Replace the batch barrier with a fixed worker pool of `maxConcurrentFiles` workers inside the same `coroutineScope`:

- an `AtomicInteger` hands out the next index into `dataFiles`; each worker loops until the queue is exhausted;
- an `AtomicBoolean` stop flag and an `AtomicReference<DownloadOutcome?>` record the first failure/cancellation and
  stop workers from pulling further files; in-flight files stop at their next cancellation check;
- after the pool drains, a non-null outcome deletes the target directory and returns, as the batch loop did;
- the type configuration is still fetched serially only after every data file has been installed;
- progress remains one `AtomicLong` incremented per chunk and reported under a lock, so reports stay monotonic.

The bound stays `MAX_CONCURRENT_FILES = 4`: the archived measurement (repository aggregate throughput plateaus at
~1.5-1.7 MB/s, four streams reaching 1.73 MB/s, twelve 1.55 MB/s) is the only measurement in this tree, and no new
server measurement is available offline; changing the constant without one would be a guess.

## Invariants this change must not break

- **The type configuration is installed last** (`map-repository-source`). It is fetched only after every data file
  has been moved into place.
- **Nothing partial survives**: any failed or cancelled file ends the download, which deletes the target directory —
  including files other workers completed.
- **Each file is requested once**, from the metadata's own version slot.
- **No more than the bound is open**: the pool has `min(maxConcurrentFiles, dataFiles.size)` workers, so at most four
  transfers are open at once.

## Threading model

`download` remains a suspend function called from a background dispatcher (`guidelines/Design.md` §4); the worker
pool runs inside its `coroutineScope` on the caller's dispatcher, and no new dispatcher, thread or main-thread work
is introduced. All file I/O stays on the caller's background dispatcher.

## Blast radius

One engine file, one test fixture and one test class in `:core`, plus the delta spec. Callers
`SlotInstall.downloadInto` and `RepositoryDatabaseInstaller` call `download` unchanged. Other test classes sharing
`FakeRepositoryFetcher` are unaffected: the new fixture hooks default to null and change nothing unless set.

## Alternatives the evidence eliminated

- **Keeping the batch barrier**: eliminated by the red case — its slots go idle while a pending data file exists.
- **One coroutine per data file (unbounded concurrency)**: eliminated by the existing bound requirement and case —
  it would exceed four open streams and open one socket per file.
- **Raising the stream bound above four**: eliminated by the archived throughput measurement (four streams 1.73 MB/s
  against twelve 1.55 MB/s); no new server measurement justifies a different constant.
- **A semaphore around unbounded `async` calls**: equivalent observable behaviour to the fixed pool, but the fixed
  pool needs no extra dependency and keeps the failure/stop state explicit.

## Rollback

Revert the three files and the delta spec. The downloader returns to the batch barrier, the fixture hooks disappear
and the new case is removed.

## Verification

Focused unit suite `./gradlew :core:testDebugUnitTest --tests "com.naviveylin.core.mapsource.RepositoryDownloadTest"`
covers the new case plus the existing concurrency, bound, type-configuration-last, progress, cancellation and failure
cases; the project's gate runs once over the change root.
