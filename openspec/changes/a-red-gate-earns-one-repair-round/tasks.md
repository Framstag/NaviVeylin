# Tasks — A red gate ends the item while a reviewer's refusal buys a rework round, so a finished change with one structural error is blocked instead of repaired

## 1. The work

- [ ] 1.1 The change the item #1457 names is implemented as its body states it.
- [ ] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [ ] 2.1 `run#aCloseOverARedGateIsWaivedOrBlocked`
- [ ] 2.2 `run#aRedGateIsBlockedByTheTail`
- [ ] 2.3 `run#claimedGateWithoutEvidenceIsBlocked`
- [ ] 2.4 Revert-check: one mutation each, the named case fails, restore, forced green.

## 3. Documents and evidence

- [ ] 3.1 The guideline that owns the rule states it.
- [ ] 3.2 `openspec validate a-red-gate-earns-one-repair-round --strict` passes.
