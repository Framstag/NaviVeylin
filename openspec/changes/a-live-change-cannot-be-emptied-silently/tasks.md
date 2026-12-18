# Tasks — Every live change lost its files in four seconds and nothing reported it: the set is ignored, so any tidy-up empties it

## 1. The work

- [ ] 1.1 The change the item #1466 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `change-readiness#aHuskIsNamedAsAHusk`
- [ ] 2.2 `change-readiness#theWholeSetIsReadInOneCommand`
- [ ] 2.3 `sensors#aHuskIsOneIssue`
- [ ] 2.4 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate a-live-change-cannot-be-emptied-silently --strict` passes.
