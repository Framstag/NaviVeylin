# Tasks — the downloader starts the next data file when a slot frees

## 1. The red case exists on HEAD

- [x] 1.1 `FakeRepositoryFetcher` gains `holdDownloadOf` and `onDownloadStart`, so a test can hold one download open
      and observe when the next one starts.
      Verify: the fixture compiles in `:core` and the other test classes sharing it stay green.

- [x] 1.2 `RepositoryDownloadTest#aFreedSlotStartsTheNextFile` asserts that with one data file held open, a pending
      data file starts before the held one is released.
      Verify: the case fails on the base commit with `XML tests="13" skipped="0" failures="1" errors="0"` (evidence
      `evidence/red-RepositoryDownloadTest.xml`, `evidence/red-on-HEAD.log`).

## 2. The downloader refills a freed slot

- [x] 2.1 `DatabaseDownloader.download` replaces the `chunked(...).awaitAll()` batch barrier with a fixed pool of
      `maxConcurrentFiles` workers pulling indices from an `AtomicInteger` queue; the first failure or cancellation
      stops further pulls and deletes the target directory once the pool drains.
      Verify: `RepositoryDownloadTest#aFreedSlotStartsTheNextFile` and
      `RepositoryDownloadTest#theConcurrencyBoundCapsOpenTransfers` pass.

- [x] 2.2 The type configuration is still fetched serially after every data file, and cancellation/failure still
      delete the target directory.
      Verify: `RepositoryDownloadTest#theTypeConfigurationIsWrittenLast`,
      `RepositoryDownloadTest#cancelRemovesPartialDirectory`, `RepositoryDownloadTest#failureRemovesPartialDirectory`
      and the remaining `RepositoryDownloadTest` cases pass.

- [x] 2.3 The focused class is green after the fix: `XML tests="13" skipped="0" failures="0" errors="0"`
      (evidence `evidence/green-RepositoryDownloadTest.xml`, `evidence/green-run.log`).

## 3. The new guard is falsified by one mutation

- [x] 3.1 Restore the batch barrier as one mutation, run the focused class, confirm
      `aFreedSlotStartsTheNextFile` fails for the right reason, restore the fix, and confirm the class is green
      again.
      Verify: `evidence/red-RepositoryDownloadTest.xml` carries `tests="13" failures="1"`,
      `evidence/revert-check-red.log` and `evidence/revert-check-green.log` carry both runs.

## 4. The delta and its evidence are complete before the gate

- [x] 4.1 The `map-repository-source` delta's four scenarios each name one case:
      `filesAreFetchedConcurrently`, `theConcurrencyBoundCapsOpenTransfers`,
      `theTypeConfigurationIsWrittenLast`, `aFreedSlotStartsTheNextFile`.
      Verify: `bash tools/loop/evidence-check.sh openspec/changes/fix-the-downloader-starts-the-next-file --root .`
      reports no failure.

- [x] 4.2 The change's `evidence/` directory carries the red and green XMLs the report cites, and the
      `map-repository-source` row in `tools/feature-list/specs.json` already names the capability this delta
      modifies (no new capability id is introduced).
      Verify: the files exist and `tools/check-case-names.sh` resolves the four case names.

## 5. The module's own gate

- [x] 5.1 `./tools/loop/gate.sh` runs once over the change root and its tally is quoted in the report.
      Verify: the gate's last line begins `LOOP-GATE:` with `failures=0 errors=0`.
