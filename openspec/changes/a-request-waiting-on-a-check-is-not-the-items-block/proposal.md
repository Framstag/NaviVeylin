<!-- reconstructed: 2026-12-18 from issue #1469, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The close arm calls a running required check the item's block: four items ended blocked today with their work finished and a request open

## Why

- **Observed** ✗: the close arm asks the forge to merge and reads its refusal as the item's verdict, so a request that is merely waiting for a required check to finish ends the item `blocked` although the work is done and the request is open.

- **Evidence** ⊨: 2026-12-18, twice in one run — `#1427` opened `#1460` reading `checks none, mergeable MERGEABLE, 3 open` and was refused (`merge-refused`); `#1432` opened `#1468` reading `mergeable UNKNOWN, 3 open` and was refused in the same second. `#1460` merged cleanly by hand minutes later; at 17:55 `#1468` read `BLOCKED` with every loop check `SUCCESS` and only `Build debug APK (all ABIs)`

- **The wait is too short for the check** ⊨: `LOOP_PR_MERGE_WAIT_SECONDS` is 900 s (`loop.conf:53`, chosen for the 2026-12-14 failure of four immediate refusals); the required APK build on this repository runs longer than fifteen minutes, so the wait expires while the check is still running.

- **The change**: `openspec/changes/a-request-waiting-on-a-check-is-not-the-items-block/` — `LOOP-CHANGE-READY: ok`, the three readings design D1 names (`DIRTY`, a failing check, a pending check), the record `landed: request-open`, and the two cases `land#aRequestWaitingOnACheckIsNotABlock` and `land#aConflictingBaseIsStillABlock`.
<!-- fingerprint: 5b050a4c8fe931f14ee3a805e7fc17fd0c66ae79408e88c64588193c935b7d00 -->
<!-- tier: b -->
<!-- change: a-request-waiting-on-a-check-is-not-the-items-block -->

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1469 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/a-request-waiting-on-a-check-is-not-the-items-block`.
