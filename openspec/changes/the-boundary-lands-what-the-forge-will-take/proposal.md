<!-- reconstructed: 2026-12-18 from issue #1462, after every file under openspec/changes/*/ was emptied at 16:11:46 -->

# The item boundary lands or records what the forge will take, so the ceiling counts only requests still in flight

## Why

- **Observed** ✗: a request that becomes `MERGEABLE` while a run is between items still counts against `LOOP_MAX_IN_FLIGHT` until an item's close lands it; the run stops with the ceiling reached although the forge would take the request now.

- **Evidence** ⊨: two runs of 2026-12-16 stopped on `LOOP_MAX_IN_FLIGHT` counting four requests that were `MERGEABLE` a second after the arm read them (#1419 fixed the mergeability read; the snapshot at the boundary is this half — #1426).

- **Mechanism** ⊨: `tools/loop/state.sh:425-438` reads `LOOP_OPEN_PRS_CMD` as a live count on each tick (`tools/loop/state.sh:461`), and `tools/loop/core/Tick.java:183-190` stops when `openPrs >= inFlightMax`; landing happens only inside an item's close (`tools/loop/close-arm.sh:48`, called from `tools/loop/run.sh:2070-2091`), while the item boundary (`tools/loop/run.sh:1014-1036`) calls `poll.sh`

- **Shape** ⊨: at the boundary the run re-reads the open requests, lands a `MERGEABLE` one or records an already-merged one, sets a conflicted one aside, and lets the in-flight count drop before the next item starts. `openspec/changes/the-boundary-lands-what-the-forge-will-take/` owns scenario 2; this child is the requests half, and the tracker re-screen is the sibling child under #1426.
<!-- fingerprint: cddbe2bfb1c7ac457582740ef8ec6650f837e47fbd7bca1744a87f5e63a1eda0 -->
<!-- tier: a -->


## The reshaping (2026-12-18)

This item was **too wide** for one loop child: the verdict was `too-wide: the item wants splitting into children`, and the continuation ended at the 200 000-token context bound (`LOOP_ITEM_CONTEXT_MAX`) at 204 948 tokens. It is now a container for two tier-A children:

- #1474 — the landing/recording half: the item boundary re-reads the open requests, lands a `MERGEABLE` request or records one the forge already merged from the close's arms, and counts in-flight requests from that second read (`tools/loop/run.sh:1051`, `tools/loop/close-arm.sh:48`, case `run#aBoundaryLandsWhatTheForgeWillTake`).
- #1475 — the conflict/count half: a request that still reads `CONFLICTING` after #1470's boundary rebase is recorded and set aside, not counted against `LOOP_MAX_IN_FLIGHT` (`tools/loop/state.sh:441`, `tools/loop/lib.sh:1255-1266`, case `run#aConflictedRequestAtTheBoundaryIsNotCounted`), after #1474.

The prepared change `openspec/changes/the-boundary-lands-what-the-forge-will-take/` is split across the two children: scenario 1 and case 2.1 to #1474, scenario 2 and cases 2.2–2.3 to #1475. Task 3.1's doc target needs restating: `guidelines/Backlog.md` §5 and `guidelines/BuildGate.md` §2a carry no ceiling paragraph today.

## What changes

The work this item names, as its record states it. The artifacts beside this file were rebuilt from the item after the
2026-12-18 emptying (issue #1466); the item's body is the authority for the detail they summarise.

surface: the reading the item's record names — `gh issue view 1462 --json body` and
`bash tools/check-change-readiness.sh openspec/changes/the-boundary-lands-what-the-forge-will-take`.
