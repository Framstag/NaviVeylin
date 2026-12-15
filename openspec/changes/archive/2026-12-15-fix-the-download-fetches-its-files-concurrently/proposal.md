# The database download keeps four file transfers open instead of one

## Why

`DatabaseDownloader.download` walks the plan and awaits one fetch inside the loop body, so exactly one HTTP stream
is open at any moment and an installation costs the sum of its files at single-stream speed:

- `core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt:42` — `for (file in plan.files) {`, with
  `fetcher.download(file.url) { … }` at `DatabaseDownloader.kt:59` awaited inside the body and the loop advanced
  only after that file has been verified and moved into place.

On the real repository (Baden-Württemberg v27: 24 files, 662 075 960 bytes, largest `areas.dat` 217 800 232 B) that
path measures 0.41-0.66 MB/s, i.e. 17-27 min for the region; the same path with four streams measures 1.73 MB/s
(~6.5 min) and twelve streams measure 1.55 MB/s, so the aggregate plateaus at ~1.5-1.7 MB/s and four streams capture
nearly all of it.

- **Root cause**: the file loop awaits each transfer before starting the next, so the download's throughput is one
  stream's throughput no matter how much of the repository's aggregate capacity is free.
- **Red test**: `RepositoryDownloadTest#filesAreFetchedConcurrently` — four data files and a type configuration, and
  the assertion that more than one of those files' requests is open at the same moment. On the base commit the
  downloader is serial, so the case fails at that assertion:
  `XML tests="12" skipped="0" failures="1" errors="0"` (2026-12-15T00:50:11Z, evidence
  `evidence/red-RepositoryDownloadTest.xml`), the one failure being `filesAreFetchedConcurrently`.
- **Green run**: the same class after the fix is `XML tests="12" skipped="0" failures="0" errors="0"`
  (2026-12-15T00:52:06Z, evidence `evidence/green-RepositoryDownloadTest.xml`).
- **Guard falsification**: `theConcurrencyBoundCapsOpenTransfers` fails for the right reason when the batch bound is
  replaced by "every data file at once" (`maxConcurrent` = 7 > 4), and passes again once it is restored —
  `evidence/revert-check.log`.
- **Owning requirement**: `map-repository-source`, "Download follows the metadata's file inventory and verifies every
  file" — its scenarios bound *which* files are requested and that the type configuration is installed last; none of
  them bounds how many transfers are open, so the requirement gains that bound.
- **Owning guideline section**: `guidelines/Design.md` §4 "Threading" — the downloader is a suspend function that
  blocks on file I/O, and the change makes it own several concurrent workers instead of one, which is the section
  that states where that work runs.

**Surface** — `tools/look.sh 'DatabaseDownloader|downloadInto' --files` names one engine file and two callers
(`SlotInstall.kt`, `RepositoryDatabaseInstaller.kt`), and `tools/look.sh 'fetcher\.requested|maxConcurrent' --files`
names five test classes sharing the fixture:

    surface: 2 cases added, 2 rewritten, 1 fixture realigned — tools/look.sh 'fetcher\.requested|maxConcurrent' --files

## What Changes

- `DatabaseDownloader` fetches the plan's data files in batches of `MAX_CONCURRENT_FILES` (= 4) through
  `coroutineScope { async { … }.awaitAll() }`, and fetches the type configuration only after every data file has been
  installed, so the "type configuration is installed last" invariant survives.
- Progress becomes one `AtomicLong` of bytes written, reported under a lock, so a report is monotonic and the last
  report of a completed download is the plan's total.
- Cancellation and failure behaviour is unchanged in kind: each worker polls `isCancelled()` between chunks, a
  cancelled transfer aborts all in-flight files, and any failure or cancellation still deletes the target directory.
- `FakeRepositoryFetcher` records `maxConcurrent` and suspends between chunks, so a test can observe how many
  transfers are open; `RepositoryDownloadTest` restates its two request-order assertions as the set of requests plus
  the one ordering constraint the protocol keeps (the type configuration last).

## Impact

- **Affected files**: `core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt`,
  `core/src/test/java/com/naviveylin/core/mapsource/FakeRepositoryFetcher.kt`,
  `core/src/test/java/com/naviveylin/core/mapsource/RepositoryDownloadTest.kt`; the delta
  `openspec/changes/fix-the-download-fetches-its-files-concurrently/specs/map-repository-source/spec.md`.
- **Modules**: `:core` only. No manifest, resource or Gradle change.
- **Additive or breaking**: additive — the public signature of `download` is unchanged, `MAX_CONCURRENT_FILES` is a
  new public constant, and the plan's file list, verification and install-last protocol are untouched.
- **Rollback**: revert the three files; the downloader returns to the serial loop and the restated cases to their
  order assertions.
- **Previous specifications changed**: `map-repository-source` gains one requirement and modifies none.
- **Guidelines affected**: `guidelines/Design.md` §4 "Threading" (see Route). The section's rules are about
  *where* blocking work runs and are not contradicted by this change, so it carries no edit; this change states
  that instead of claiming no section owns the rule.

## Route

LOOP-ROUTE: guidelines/Design.md §4
