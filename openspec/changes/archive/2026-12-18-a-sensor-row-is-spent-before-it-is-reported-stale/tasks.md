# Tasks — The sensor tick reports a row it could not measure: the report is ungated, and no selector can spend a row's first exercise

## 1. The work

- [x] 1.1 The change the item #1467 names is implemented as its body states it.
- [x] 1.2 The cases below are added and red before 1.1.

## 2. The cases

- [x] 2.1 `run#unmeasuredSelectsTheRowsWithNoRecord`
- [x] 2.2 `workflow#theReportIsGatedOnTheRecord`
- [x] 2.3 Revert-check: one mutation each (11.1, 11.2), the named case fails, restore, forced green.

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it (`guidelines/BacklogTooling.md` §9).
- [x] 3.2 `openspec validate a-sensor-row-is-spent-before-it-is-reported-stale --strict` passes.
