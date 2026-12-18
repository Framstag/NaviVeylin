# Tasks — A standing request is never rebased: the branch goes conflicting after the next landing and the item stays out of the run for good

## 1. The work

- [ ] 1.1 The change the item #1459 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `run#aConflictingStandingRequestIsRebasedAtTheBoundary`
- [ ] 2.2 `run#aRebaseThatConflictsLeavesTheBranchAsItStood`
- [ ] 2.3 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate a-standing-request-is-rebased-at-the-boundary --strict` passes.
