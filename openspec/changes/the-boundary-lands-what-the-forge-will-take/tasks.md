# Tasks — The item boundary lands or records what the forge will take, so the ceiling counts only requests still in flight

## 1. The work

- [ ] 1.1 The change the item #1462 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `run#aBoundaryLandsWhatTheForgeWillTake`
- [ ] 2.2 `run#aConflictedRequestAtTheBoundaryIsNotCounted`
- [ ] 2.3 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate the-boundary-lands-what-the-forge-will-take --strict` passes.
