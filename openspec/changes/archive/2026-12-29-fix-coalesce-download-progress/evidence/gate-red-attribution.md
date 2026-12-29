# gate-red attribution — item #1797, phase F (tail worker), written after the gate, before the verdict.

## GATE LINE (run once, never re-run by the tail)

tests=67 failures=0 errors=1 (17 steps, run 3259113) — failing: bash tools/check-gate-coverage.sh.
All other 16 steps green, including ./gradlew test -PforceTests -PjvmTestsOnly (476 s, step errors=0,
BUILD SUCCESSFUL) and evidence-check PASS.

## THE FAILING STEP — bash tools/check-gate-coverage.sh, errors=1

- evidence/gate-step-check-gate-coverage.sh.xml (copy of app/build/test-results/loop-gate/
  bash_tools_check-gate-coverage.sh.xml): errors="1", system-out ends
  `LOOP-GATE-COVERAGE: tracked=19457 named=19255 allowlisted=180 unnamed=22`.
- gate.log lines 9–31 print LOOP-GATE-COVERAGE-UNNAMED for 23 lines / 22 unique paths:
  16 root dotfiles (.one-case.out, .one-case2.out, .s44.txt, .s48.txt, .s4888.txt, .s88.txt,
  .shard-run-1.out, .shard-run-2.out, .shard-run-3.out, .shard-run-3c.out, .shard-run-48.out,
  .shard-run-88.out, .shard3-declared.txt, .shard3-list.txt, .shard3-passed.txt twice) and 6 tool paths
  (tools/check-device-attached.sh, tools/check-gate-coverage.sh, tools/check-store-metadata.sh,
  tools/gate-coverage-allow.txt, tools/gen-layout-table.sh, tools/store/link-play-graphics.sh,
  tools/store/publish-automotive-screenshots.sh).
- gate.log line 34: `LOOP-GATE-BASERED-UNMEASURED: bash tools/check-gate-coverage.sh — no clean tree at
  3a54da2c9ef5 to measure it in, so its red stays with the item` — the run had no clean base tree, so this
  attribution is the tail's to write.

## WHY THE RED IS OUTSIDE THE PATHS THIS CHANGE EDITS

- The whole diff of this change against base 3a54da2c9ef5fb9136887e58016c748340efdca6
  (`git diff --name-only 3a54da2…` plus untracked) is exactly:
  - modified: app/src/main/java/com/naviveylin/platform/mapmanager/BasemapViewModel.kt,
    MapManagerViewModel.kt, MapManagerViewModelUpdates.kt,
    openspec/specs/map-download-infrastructure/spec.md
  - added: app/src/main/java/com/naviveylin/platform/mapmanager/ProgressPublishThrottle.kt,
    app/src/test/java/com/naviveylin/platform/mapmanager/DownloadProgressCoalescingTest.kt,
    openspec/changes/archive/2026-12-29-fix-coalesce-download-progress/
  None of the 22 unnamed paths is among them, and the diff does not touch either of the census's inputs:
  the glob table tools/loop/loop.conf and the allowlist tools/gate-coverage-allow.txt are unchanged.
- Every one of the 22 unnamed paths is already tracked at base:
  `git ls-tree -r --name-only 3a54da2… -- <all 22 paths>` returns all 22 (run in the change root).
- The census reads only git ls-files, loop.conf's literal assignment lines and the allowlist — inputs
  identical at base and at head — so the base census flags the same 22 paths: red before this work,
  established by construction because the run records (gate.log line 34) that no clean tree existed to
  measure it in.
- Stays red after: the gate's own run over the archived change prints the identical 22-path list with
  unnamed=22 (gate.log lines 9–31 and the step XML copy above). The step XML lives in this directory;
  gate.log itself is carried at the item (…/issue-loop/items/1797/gate.log).

## WHAT THIS CHANGE ANSWERS FOR — GREEN

- Gradle step: evidence/gate-step-gradlew_test_-PforceTests_-PjvmTestsOnly_--no-build-cache.xml —
  BUILD SUCCESSFUL in 7 m 55 s, errors=0; gate tally tests=67 failures=0.
- The change's own red→green pair, both carried in this directory and byte-identical to the item's copies
  (sha256 red 742489c7c79ab90b…, green 34aad118a0780de1…):
  - red-TEST-DownloadProgressCoalescingTest.xml — tests=3 failures=3, 2026-12-29T19:08:38.627Z
  - green-TEST-DownloadProgressCoalescingTest.xml — tests=3 failures=0, 2026-12-29T19:09:52.934Z
- The gate run itself executed the test green in both flavors (app/build/test-results/
  testMobileDebugUnitTest and testAutomotiveDebugUnitTest,
  TEST-com.naviveylin.platform.mapmanager.DownloadProgressCoalescingTest.xml, tests=3 failures=0,
  2026-12-29T19:15:24.358Z / 2026-12-29T19:19:04.278Z).

## CONCLUSION

The gate's one red step counts paths this change does not touch and could not have changed →
close with LOOP-GATE-WAIVED (this file) and LOOP-GATE-WAIVED-SUITE: bash tools/check-gate-coverage.sh,
no LOOP-DECISION.
