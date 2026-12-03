# Proposal: the-item-table-names-the-session-model

## Why

`report.sh` prints the role totals with the model each role ran in — one line, run-wide — and the per-item table
without one. The state already records the pair per item (`metrics.roleModels`, `role → {model: tokens}`), so the
figure is on disk and only the table's columns are missing. As it stands an item's 26 Mtok cannot be priced against
the model that spent it, and a run whose roles span three models reads as one budget.

- **Observed** ✗: in the run started 2026-11-18T22:18:25Z the worker role alone spanned **three models** —
  `deepseek-v4.1-flash` 128.5 Mtok, `mimo-v2.6-flash` 12.4 Mtok, `minimax-m3.1-flash` 9 Mtok — and the per-item
  table's nineteen columns name none of them. #916's worker spent 5.2 Mtok on one model and 0.54 Mtok on another;
  #950's 2.0 Mtok on the second. A reader comparing #931's 26.4 Mtok with #963's 16.3 Mtok is comparing models as
  well as items, and nothing on the row says so.
- **Measured** ⊨: the figure the row needs is already in the state — `tools/loop/state.sh:1122` freezes
  `roleModels` per item and the report's run-wide trend line reads the same object — so the column renders a number
  the report already trusts and measures nothing new. The run's figures above are quoted from the item's own text,
  not measured here, and nothing of this change rests on them.
- **Cheap** ⊕: one column, one function, no state change, no new key, no new child.

## What Changes

- **`tools/loop/state.sh`, in `cmd_report` — the table `report.sh` prints**: it gains a `model` column, printed
  from `metrics.roleModels` as the worker's
  model and the count of further models the item used (`deepseek-v4.1-flash`, `deepseek-v4.1-flash +1`), with `-`
  for an item whose state records none.
- **The roles block keeps its run-wide line** — the two readings are the same fact at two grains, and the item row is
  what a reader compares.
- **`tools/loop/tests/cases/report.sh`, with their rows in `tools/loop/tests/loop-case-index.sh`: two cases** —
  a state whose item carries two worker models prints the pair, and
  a state written before the field existed prints `-` rather than a guess.

## Evidence

- `tools/loop/state.sh:1122` is where an item's `metrics.roleModels` is frozen, and `tools/loop/state.sh:1711` reads it
  for the row; the field's own change is `openspec/changes/archive/2026-11-09-fix-a-role-tally-records-its-model/`.
- the table is built in one `jq` block, `cmd_report` in `tools/loop/state.sh`, which `report.sh` calls, so the
  column is one expression beside nineteen others.

surface: 2 cases added, 1 case rewritten (`report#wallTimeAndReasonInTheTable`, twenty separators → twenty-one),
1 guideline clause — `tools/look.sh 'modelcol' --path tools/loop/state.sh` (2 matches: the one column),
`tools/look.sh 'wallTimeAndReasonInTheTable' --files` (the case that keeps the row's shape) and
`tools/look.sh 'the column appended after' --path guidelines/Backlog.recipes.md` (2 matches: the clause added there).
