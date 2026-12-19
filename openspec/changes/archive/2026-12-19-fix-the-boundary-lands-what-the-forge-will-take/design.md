# Design — the item boundary lands what the forge will take

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/run.sh:1043-1052` re-runs the pre-screen at the item boundary but never re-reads the open requests. The
ceiling is counted from `LOOP_OPEN_PRS_CMD` (`tools/loop/state-queue.sh:45-60`) and stops the tick when the count
reaches `LOOP_MAX_IN_FLIGHT` (`tools/loop/core/Tick.java:189-199`), while landing happens only inside an item's close
(`tools/loop/close-arm.sh:48`, `forge_merge_landing`). A request that became `MERGEABLE` between items keeps its slot
and stops the run on a ceiling the forge would take.

## The single fix

`boundary_land_requests` in `tools/loop/close-arm.sh` re-reads the open requests and each request's `mergeable` and
`checks` reading, calls the close's existing `forge_merge_landing` for a `MERGEABLE` request whose checks are not
failing or pending, and calls `forge_merge_recorded` for a request whose merge the base already carries. Both arms
advance the base (`state.sh set-base`) and record `pr-merged` with `landing=forge` when the base lacked the merge.
`tools/loop/run.sh` calls `boundary_land_requests` after `pre_screen_boundary` and before `loop_state tick`, so the
next tick counts only requests still in flight. A conflicted or waiting request is left alone; its recording is the
other child of the parent item.

## Blast radius

Two engine scripts (`close-arm.sh`, `run.sh`), two shared-name rows (`boundary_land_requests` added,
`loop_forge_reading` readers reconciled), four layout rows
(`close-arm.sh`, `run.sh`, `tests/cases/run-9.sh`, `tests/loop-case-index.sh`), one case and its index row, one
mutation record `1491.1`, and one paragraph in `guidelines/Backlog.recipes.md` section 7d.

## Rollback

Drop the `boundary_land_requests` call from `tools/loop/run.sh` and the two functions from `tools/loop/close-arm.sh`;
the boundary returns to re-reading only the pre-screen and the ceiling counts the snapshot again.

## Alternatives eliminated

- Re-implementing the landing in `run.sh`: the close arm already owns the forge merge, the base fast-forward, the
  `pr-merged` event and `set-base`, and a second copy would diverge on the pending-check and refusal paths.
- Only landing when the count is at the ceiling: the reading that frees a slot is the same reading that records an
  already-merged request, and the boundary has to take it before the tick can count.
- Recording a conflicting request here: that is the sibling child's recording, not this item's.

## Open decisions

none
