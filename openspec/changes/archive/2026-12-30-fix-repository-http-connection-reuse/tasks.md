# Tasks — fix repository HTTP connection reuse

LOOP-ROUTE: guidelines/DesignStack.md §9

## 1. Red cases on the old behavior

- [x] 1.1 Add `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection`,
      `HttpUrlFetcherTest#aCompletedDownloadDoesNotDisconnectItsConnection`,
      `HttpUrlFetcherTest#aFailedRequestDisconnectsItsConnection`, and
      `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer`.
      Verify: focused run against the old behavior reports XML `tests="12" failures="3" errors="0"`
      (`timestamp="2026-12-30T12:53:39.897Z"`); failures name the two unwanted disconnects and
      `expected:<65536> but was:<8192>`.

## 2. Connection lifetime and buffer

- [x] 2.1 In `HttpUrlFetcher.text` and `HttpUrlFetcher.download`, disconnect failed or cancelled
      requests but leave completed connections undisconnected; close fully-read response streams.
- [x] 2.2 Raise `HttpUrlFetcher.BUFFER_BYTES` from 8 KiB to 64 KiB.
- [x] 2.3 Run `./gradlew :app:testMobileDebugUnitTest --tests
      "com.naviveylin.data.HttpUrlFetcherTest" --rerun-tasks`. Verify: BUILD SUCCESSFUL and XML
      `tests="12" failures="0" errors="0"` at `timestamp="2026-12-30T18:46:21.913Z"`, retained as
      `evidence/green-mobile-TEST-com.naviveylin.data.HttpUrlFetcherTest.xml`.

## 3. Falsification

- [x] 3.1 Revert-check: restore unconditional `disconnect()` on the successful text path and verify
      `HttpUrlFetcherTest#aCompletedTextRequestDoesNotDisconnectItsConnection` fails for that reason;
      restore and rerun green.
      — ran 2026-12-30: with unconditional disconnect, the case failed
      (`NeverWantedButInvoked`, XML `tests="1" failures="1" errors="0"`, BUILD FAILED,
      122 actionable tasks: 122 executed); restored, verified the mutation marker count was 0, and
      re-ran with `--rerun-tasks` → XML `tests="1" failures="0" errors="0"`,
      `timestamp="2026-12-30T18:39:08.444Z"`, 122 actionable tasks: 122 executed.
- [x] 3.2 Revert-check: restore `BUFFER_BYTES = 8 * 1024` and verify
      `HttpUrlFetcherTest#theDownloadReadsWithA64KbBuffer` fails with
      `expected:<65536> but was:<8192>`; restore and rerun green.
      — ran 2026-12-30: with the 8 KiB buffer, the case failed
      (`expected:<65536> but was:<8192>`, XML `tests="1" failures="1" errors="0"`, BUILD FAILED,
      122 actionable tasks: 122 executed); restored, verified the mutation marker count was 0, and
      re-ran with `--rerun-tasks` → XML `tests="1" failures="0" errors="0"`,
      `timestamp="2026-12-30T18:44:57.481Z"`, 122 actionable tasks: 122 executed.
- [x] 3.3 Revert-check: restore unconditional `disconnect()` on the successful download path and
      verify `HttpUrlFetcherTest#aCompletedDownloadDoesNotDisconnectItsConnection` fails for that
      reason; restore and rerun green.
      — ran 2026-12-30: with unconditional disconnect, the case failed
      (`NeverWantedButInvoked`, XML `tests="1" failures="1" errors="0"`, BUILD FAILED,
      122 actionable tasks: 122 executed); restored, verified the mutation marker count was 0, and
      re-ran with `--rerun-tasks` → XML `tests="1" failures="0" errors="0"`,
      `timestamp="2026-12-30T18:42:06.075Z"`, 122 actionable tasks: 122 executed.

## 4. Evidence and archive before the gate

- [x] 4.1 Copy cited XMLs into `evidence/` and the item evidence directory; run
      `bash tools/loop/evidence-check.sh openspec/changes/fix-repository-http-connection-reuse --root .`.
      Verify: `evidence-check: PASS` (C1 1 reference, C2 9 XML pairs, C4 0 mutation markers,
      C5 218 file:line references, C6 3 of 3 routes resolved).
- [x] 4.2 Confirm `tools/feature-list/specs.json` already classifies
      `map-download-infrastructure`; this change introduces no new capability id.
      Verify: `tools/feature-list/specs.json:730` classifies `map-download-infrastructure` as
      `area: offline-maps`, `userVisible: false`; this delta modifies that existing capability only.
- [x] 4.3 Run `openspec archive --yes fix-repository-http-connection-reuse` and retain the archived
      change, including evidence, in the measured tree.
