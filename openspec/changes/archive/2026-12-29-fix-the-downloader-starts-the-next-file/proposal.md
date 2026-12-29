# The downloader starts the next data file when a slot frees

## Why

**Root cause.** `DatabaseDownloader.download` splits the data files into batches of `maxConcurrentFiles` and awaits
each whole batch (`core/src/main/java/com/naviveylin/core/mapsource/DatabaseDownloader.kt:67-81` on the base commit):
`for (batch in dataFiles.chunked(maxConcurrentFiles)) { coroutineScope { batch.map { async { … } }.awaitAll() } }`.
When the quick files of a batch finish, their slots stay idle until the slowest file of that batch finishes, so a
five-data-file plan with one slow file never starts the fifth file while the slow one is open.

- **Red test**: `RepositoryDownloadTest#aFreedSlotStartsTheNextFile` — a five-data-file plan holds `file1.dat`
  open, then asserts `file5.dat` starts before `file1.dat` is released. With the batch barrier in place it fails at
  that assertion: `XML tests="13" skipped="0" failures="1" errors="0"` (2026-12-29T19:41:33.207Z, evidence
  `evidence/red-RepositoryDownloadTest.xml`; the same case failed on the base commit at 2026-12-29T19:39:46.772Z,
  `evidence/red-on-HEAD.log`).
- **Green run**: the same class after the fix is `XML tests="13" skipped="0" failures="0" errors="0"`
  (2026-12-29T19:42:27.344Z, evidence `evidence/green-RepositoryDownloadTest.xml`).
- **Guard falsification**: restoring the batch barrier as one mutation makes
  `aFreedSlotStartsTheNextFile` fail for the right reason (`evidence/revert-check-red.log`), and the restored tree
  is green again (`evidence/revert-check-green.log`).
- **Owning requirement**: `map-repository-source`, "A database download keeps several file transfers open" — the
  requirement bounds the open transfers at four and requires the type configuration installed last; it gains the
  explicit refill scenario so a freed slot cannot stay idle while a data file is pending.
- **Owning guideline section**: `guidelines/Design.md` §4 "Threading" — the downloader is a suspend function that
  blocks on file I/O and owns several concurrent workers inside the caller's background dispatcher.

LOOP-ROUTE: guidelines/Design.md §4

**Surface** — `tools/look.sh 'chunked\(maxConcurrentFiles|MAX_CONCURRENT_FILES|holdDownloadOf|onDownloadStart' --files`
prints `LOOK: 13 matches in 6 files` (2 archived docs, 2 test files, 1 fixture, 1 engine file):

    surface: 1 case added, 1 fixture extended, 1 engine file — tools/look.sh 'chunked\(maxConcurrentFiles|MAX_CONCURRENT_FILES|holdDownloadOf|onDownloadStart' --files

## What Changes

- `DatabaseDownloader` replaces the per-batch `awaitAll()` barrier with a fixed pool of `maxConcurrentFiles` (= 4)
  workers pulling the next data-file index from an `AtomicInteger` queue; a worker that finishes a file starts the
  next pending one immediately.
- The first failure or cancellation is recorded in an `AtomicReference` and stops workers from pulling further
  files; the target directory is deleted once the pool drains, as before.
- The type configuration is still fetched serially only after every data file has been installed.
- `FakeRepositoryFetcher` gains `holdDownloadOf` and `onDownloadStart` so a test can hold one download open and
  observe when the next one starts.
- `RepositoryDownloadTest#aFreedSlotStartsTheNextFile` asserts a freed slot starts the next data file while the slow
  file is still open.

## Impact

Three files in `:core`: one engine file, one test fixture, one test class, plus the `map-repository-source` delta.
`SlotInstall.downloadInto` and `RepositoryDatabaseInstaller` call `download` unchanged. The change is additive:
the bound stays four streams, the plan's file inventory and the installed directory layout are unchanged.
Rollback: revert the three files and the delta; the downloader returns to the batch barrier.
