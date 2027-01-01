# Tasks — The sections one routing row names sum past every declared bound, and no row measures the cost of the row

## 1. The work

- [x] 1.1 `tools/sensors/metrics/doc-context.sh` gains a fifth scope, `routed-row`: the sections one routing row
  names, summed, one condition per routing-table row, its row-identity clear and the table-level clear.
- [x] 1.2 `tools/sensors/sensors.json` declares the `routed-row-size` row — 20 000 bytes, `greater-than`,
  fingerprint `["row"]`, entry `AGENTS.md`, scope `routed-row`.
- [x] 1.3 `guidelines/BacklogTooling.recipes.md` §9 states the third start-cost row, its bound and its floor figure.
- [x] 1.4 `.github/workflows/sensors.yml` selects the new row in the condition-rows step's `--rows` list, and the
  row's declared minute is one the tick fires (`30 11 * * *` against `0,30 * * * *`) —
  `workflow#aRedRecordRunsNoRecordRow` and `workflow#tickMinutesCoverTheRegistryCrons` green, the latter red before
  the minute moved off `15`.

## 2. The cases

- [x] 2.1 `sensors#routedRowSizeRow` — red on the base (the registry declares no `routed-row-size` row), green on
  the change; it reads the summed figure, the row identity, the left-out route and the floor note.
- [x] 2.2 `sensors#routedRowSizeClearsWhenTheRowShrinks` — red on the base, green on the change; it reads the
  row-identity clear, the dropped-row clear and the table-level clear, and a missing entry document as an error.
- [x] 2.3 Revert-check: one mutation each (12.1, 12.2), the named case fails, restore, forced green.

## 3. Documents and evidence

- [x] 3.1 The guideline that owns the rule states it (`guidelines/BacklogTooling.recipes.md` §9).
- [x] 3.2 `openspec validate the-start-cost-is-bounded-per-row --strict` passes.

LOOP-ROUTE: guidelines/BacklogTooling.recipes.md §9
