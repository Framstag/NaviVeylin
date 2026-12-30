# Tasks — fix repository HTTP connection reuse

LOOP-ROUTE: guidelines/DesignStack.md §9

## 1. Red cases on the old behavior

- [x] 1.1 Add `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection`,
      `HttpUrlFetcherTest#aCompletedDownloadDoesNotDisconnectItsConnection`,
      `HttpUrlFetcherTest#aFailedRequestDisconnectsItsConnection`, and
      `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer`.
      Verify: focused run against the old behavior reports XML `tests="12" failures="3" errors="0"`
      (`timestamp="2026-12-30T12:45:26.440Z"`); failures name the two unwanted disconnects and
      `expected:<65536> but was:<8192>`.

## 2. Connection lifetime and buffer

- [x] 2.1 In `HttpUrlFetcher.text` and `HttpUrlFetcher.download`, disconnect failed or cancelled
      requests but leave completed connections undisconnected; close fully-read response streams.
- [x] 2.2 Raise `HttpUrlFetcher.BUFFER_BYTES` from 8 KiB to 64 KiB.
- [x] 2.3 Run `./gradlew :app:testMobileDebugUnitTest --tests
      "com.naviveylin.data.HttpUrlFetcherTest" --rerun-tasks`. Verify: BUILD SUCCESSFUL and XML
      `tests="12" failures="0" errors="0"`, retained as
      `evidence/green-mobile-TEST-com.naviveylin.data.HttpUrlFetcherTest.xml`.

## 3. Falsification

- [ ] 3.1 Revert-check: restore unconditional `disconnect()` on the successful text path and verify
      `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection` fails for that reason;
      restore and rerun green.
- [ ] 3.2 Revert-check: restore `BUFFER_BYTES = 8 * 1024` and verify
      `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer` fails with
      `expected:<65536> but was:<8192>`; restore and rerun green.

## 4. Evidence and archive before the gate

- [ ] 4.1 Copy cited XMLs into `evidence/` and the item evidence directory; run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-repository-http-connection-reuse --root .`.
- [ ] 4.2 Confirm `tools/feature-list/specs.json` already classifies
      `map-download-infrastructure`; this change introduces no new capability id.
- [ ] 4.3 Run `openspec archive --yes fix-repository-http-connection-reuse` and retain the archived
      change, including evidence, in the measured tree.
