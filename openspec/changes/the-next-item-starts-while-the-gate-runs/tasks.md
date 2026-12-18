# Tasks — A run holds its only slot through every wait, so a gate, a review round and a merge poll idle the whole loop

## 1. The work

- [ ] 1.1 The change the item #1402 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `state#aSecondSlotsRunIsNotRefusedByTheFirstsLock`
- [ ] 2.2 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate the-next-item-starts-while-the-gate-runs --strict` passes.
