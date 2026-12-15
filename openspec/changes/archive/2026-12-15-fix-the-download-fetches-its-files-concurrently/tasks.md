# Tasks — the download fetches its files concurrently

## 1. The red case exists on HEAD

- [x] 1.1 `FakeRepositoryFetcher` records the largest number of open `download` calls (`maxConcurrent`) and suspends
  between chunks, so a test can observe concurrency at all.
  Verify: the fixture compiles in `:core` and the other four test classes that share it stay green.

- [x] 1.2 `RepositoryDownloadTest#filesAreFetchedConcurrently` asserts that a four-data-file plan keeps more than one
  transfer open.
  Verify: the case fails on the base commit with `XML tests="12" skipped="0" failures="1" errors="0"`
  (evidence `evidence/red-RepositoryDownloadTest.xml`).

## 2. The downloader keeps four transfers open

- [x] 2.1 `DatabaseDownloader` gains `MAX_CONCURRENT_FILES = 4` and a `maxConcurrentFiles` constructor parameter
  defaulting to it.
  Verify: `DatabaseDownloader.MAX_CONCURRENT_FILES` is readable from the test module.

- [x] 2.2 `download` splits the plan into data files and the type configuration, runs the data files in batches of
  `maxConcurrentFiles` through `coroutineScope { async { … }.awaitAll() }`, and fetches the type configuration after
  them.
  Verify: `RepositoryDownloadTest#filesAreFetchedConcurrently` and
  `RepositoryDownloadTest#theConcurrencyBoundCapsOpenTransfers` pass.

- [x] 2.3 Progress is one `AtomicLong` of bytes written, incremented per chunk and reported under a lock, so a
  report never goes backwards and the last report is the plan's total.
  Verify: `RepositoryDownloadTest#progressIsReportedPerFile` passes.

- [x] 2.4 Cancellation and failure still delete the target directory and still abort in-flight files.
  Verify: `RepositoryDownloadTest#cancelRemovesPartialDirectory`,
  `RepositoryDownloadTest#failureRemovesPartialDirectory`,
  `RepositoryDownloadTest#transportFailureFailsTheDownloadAndRemovesTheDirectory`,
  `RepositoryDownloadTest#aBodyThatDoesNotMatchItsChecksumFailsTheDownload` and
  `RepositoryDownloadTest#aStaleDirectoryIsReplacedFromScratch` pass.

## 3. The two order assertions are restated

- [x] 3.1 `requestsExactlyTheInventoriesNames` asserts the set of requested URLs plus that each file is requested
  once, not the request order the concurrency removes.
  Verify: the case passes, and a plan naming one extra file would fail it.

- [x] 3.2 `theTypeConfigurationIsWrittenLast` asserts that the type configuration is the last file requested — the
  observable form of "installed last" once data files are concurrent.
  Verify: the case passes.

## 4. The delta and its evidence are complete before the gate

- [x] 4.1 The delta spec's three scenarios each name one case: `filesAreFetchedConcurrently`,
  `theConcurrencyBoundCapsOpenTransfers`, `theTypeConfigurationIsWrittenLast`.
  Verify: `bash tools/loop/evidence-check.sh openspec/changes/<name> --root .` reports no failure.

- [x] 4.2 The change's `evidence/` directory carries the red XML and the green XML the report cites.
  Verify: `ls openspec/changes/<name>/evidence` names both files.

## 5. The module's own gate

- [x] 5.1 `./tools/loop/gate.sh` runs once over the change root and its tally is quoted in the report.
  Verify: the gate's last line begins `LOOP-GATE:` with `failures=0 errors=0`.
