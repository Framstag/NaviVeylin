# Tasks — the run re-reads the tracker and its requests

## 1. The boundary

- [ ] 1.1 `run.sh`'s item loop re-runs the pre-screen at each boundary (the entry keeps the site, the arm
      `prescreen-arm.sh` performs the call), and replaces the queue with the new reading.
- [ ] 1.2 The same boundary re-reads the open requests (`LOOP_OPEN_PRS_CMD` and, per request, `mergeable`/`checks`) and
      lands, records or sets aside what it finds.
- [ ] 1.3 The record names the boundary an item was offered at, so a start says which reading offered it.
- [ ] 1.4 A boundary whose reading cannot be taken keeps the queue it holds and records the failure.
- [ ] 1.5 An item in flight is not re-planned by a boundary: the change is read at its next start.

## 2. The cost

- [ ] 2.1 `loop.conf` records the pre-screen's per-boundary cost beside the item floor, and the boundary is the floor
      rule's first step (a run that cannot pay it does not start one).

## 3. The cases

- [ ] 3.1 `run#anItemAnsweredMidRunIsWorkedByTheSameRun`.
- [ ] 3.2 `run#aBoundaryLandsWhatTheForgeWillTake`.
- [ ] 3.3 `run#aBoundaryDoesNotReplanAnItemInFlight`.
- [ ] 3.4 `run#aBoundaryWithoutAReadingKeepsItsQueue`.
- [ ] 3.5 Revert-check: a boundary that skips the pre-screen fails 3.1.

## 4. Documents and evidence

- [ ] 4.1 `guidelines/Backlog.md` §7 states the boundary's two readings; §5's queue paragraph names what a re-reading may
      and may not change.
- [ ] 4.2 `openspec validate the-run-re-reads-the-tracker-and-its-requests --strict` passes.
- [ ] 4.3 S.1 One night's boundary readings and what each changed, in the archive's `evidence/`.
