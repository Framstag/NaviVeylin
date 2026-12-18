# Tasks — The item boundary re-runs the pre-screen, so an item answered or filed mid-run waits for the next run

## 1. The work

- [ ] 1.1 The change the item #1461 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `run#aBoundaryDoesNotReplanAnItemInFlight`
- [ ] 2.2 `run#aBoundaryWithoutAReadingKeepsItsQueue`
- [ ] 2.3 `run#anItemAnsweredMidRunIsWorkedByTheSameRun`
- [ ] 2.4 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate the-item-boundary-re-runs-the-pre-screen --strict` passes.
