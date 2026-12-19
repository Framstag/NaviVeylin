# Design — a conflicted request at the boundary is recorded

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`tools/loop/run.sh:1044-1053` re-runs the pre-screen at the item boundary and then asks the tick for the next item,
but the boundary never reads the open requests' `mergeable` state. A request that the base moved under reads
`CONFLICTING` and is named only by an item's own close ask (`tools/loop/close-arm.sh:171`, `forge-merge-refused`), so
a standing conflicting request stays out of the run's record.

## The single fix

`boundary_record_conflicted_requests` in `tools/loop/close-arm.sh` reads the open requests once and emits
`pr-conflicted` with the request's number, head branch, base and `mergeable` reading for every request that reads
`CONFLICTING`; a request that reads `MERGEABLE` is left alone. `tools/loop/run.sh` calls it at the item boundary
after `pre_screen_boundary`, which is where the boundary's rebase offer (the sibling child, not present on this
base) will stand when it lands. A forge that cannot answer writes nothing.

## Blast radius

Two engine scripts (`close-arm.sh`, `run.sh`), one event row (`pr-conflicted` in `events.tsv`), one shared-name row
(`boundary_record_conflicted_requests`), four layout rows (`close-arm.sh`, `run.sh`, `tests/cases/run-9.sh`,
`tests/loop-case-index.sh`), one case and its index row, one mutation record `1493.1` plus the realigned `892.1`,
and one paragraph in `guidelines/Backlog.recipes.md` section 7d.

## Rollback

Drop the `boundary_record_conflicted_requests` call from `tools/loop/run.sh` and the function from
`tools/loop/close-arm.sh`; the boundary returns to writing nothing about the standing requests' conflict state.

## Open decisions

none

