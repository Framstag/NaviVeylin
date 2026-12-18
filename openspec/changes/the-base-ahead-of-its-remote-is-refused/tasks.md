# Tasks — A base that carries an unpublished landing is not refused before the first item, so the next reset drops it silently

## 1. The work

- [ ] 1.1 The change the item #1463 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `run#theBaseAheadOfItsRemoteIsRefused`
- [ ] 2.2 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate the-base-ahead-of-its-remote-is-refused --strict` passes.
