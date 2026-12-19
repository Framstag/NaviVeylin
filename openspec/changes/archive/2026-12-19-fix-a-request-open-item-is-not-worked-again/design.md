# Design — a waiting request is a record, not a second attempt

## Root cause

The close arm already records a request whose required check is still running as `landed: request-open` with the
request's number and check (`tools/loop/state-item.sh:473`, written from `tools/loop/close-arm.sh:56`), but the
closure that follows still closes the item (`tools/loop/close-arm.sh:269` before this change) and the pre-screen
never reads that record, so the next boundary offers the finished item to a child again instead of offering the
waiting request.

## The single fix

`close_write_closure` leaves `closure` at `skipped` when `landing_state` is `request-open`, so the close label
transition is not written and the item keeps its in-progress mark; `close_merge` already leaves the branch in place
when the forge answers a pending check. The pre-screen reads the run's record once at start
(`.items[] | select(.landed.state == "request-open")`), names the request number in the item's verdict `request-open`
and in its `request` field, and `state-queue.sh` carries that field into the exclusion. The item is therefore absent
from the queue and the boundary reads the request number beside the verdict; another eligible item is still queued.

## Blast radius

Three production files (`tools/loop/close-arm.sh`, `tools/loop/prescreen.sh`, `tools/loop/state-queue.sh`), one case
(`tools/loop/tests/cases/land.sh`), its index row (`tools/loop/tests/loop-case-index.sh`), mutation 1485.1
(`tools/loop/tests/loop-mutations.sh`), the restated bounds in `tools/loop/layout.tsv`, and one paragraph in
`guidelines/Backlog.recipes.md` section 7d. No compiled file changes, so the structural checks and the shell suite
stand in for the build gate.

## Alternatives eliminated

- **Closing the item on `request-open`** was the old behaviour and is wrong: it removes the in-progress mark while the
  forge has still to take the branch, so the next start sees work to do and duplicates the branch.
- **Recording the item `blocked`** turns a check that is still running into a verdict about the work, which the item
  explicitly rejects.
- **Re-reading the forge inside the pre-screen** is the sibling item's question (#1484); this change only remembers
  the close arm's record and offers the request to the boundary.

## Open decisions

none
