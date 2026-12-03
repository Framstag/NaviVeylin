# Design: the-item-table-names-the-session-model

LOOP-ROUTE: guidelines/Backlog.recipes.md §7e

## Context

`state.sh` freezes `metrics.roleModels` per item while the run is live: for each role, the model the child ran in and
the tokens that model spent (`{"worker": {"deepseek-v4.1-flash": 6294288}}`). `report.sh` reads the same object for its
run-wide `roles:` line and ignores it for the table, whose `tokens` column is the item's whole spend.

The models differ because the role's model is chosen per child (the decision model for a repair, the configured model
for a fresh phase), so two items of one run can share neither their model nor their price. A column is the smallest
rendering that makes the table read honestly, and it is the column a reader comparing two item costs needs first.

## Decision 1 — the row shows the item's worker model and its fan-out

`worker` is the role that spends the item's own work, so its model leads the cell; a second model on the same role is
shown as `+1` rather than listed, because the table's row is one line and the full split stays in `roleModels`, one
`jq` away. An item with no recorded model prints `-`, which is the report's existing spelling for "not measured".

## Decision 2 — no state field, no new key

Everything the column needs is already frozen. The change is one expression in the table's builder and its header,
which is why it is filed as a report-only change: one function, one case, no run contract touched.

## Decision 3 — what was rejected

- **A `model` block per item.** The table is nineteen columns before this change and this change spends the
  twentieth on the model; a per-role model block belongs in the JSON (`--json` already emits `items`), not in a printed
  row.
- **A model column per role.** Five roles across twenty columns is a second table, and the row's question is what
  the item cost and on which model's budget.
- **Printing the model only in the trend block.** It is there today, run-wide, and it is what makes #931 and #963
  look comparable when they are not.

## The owning rule

`guidelines/Backlog.recipes.md`'s section 7e is where the report's per-item columns are enumerated, clause by clause,
each
with the issue that appended it. A column added to that table is a clause added there, so this change appends one —
the model the item's worker ran in, `+N` for the further models, `-` where none is recorded — and the route line
above names that section.

## The falsification

Both cases are red with the column out: mutations `972.1` and `972.2` take it out of `cmd_report`'s row builder, and
each case then reads `''` where `+1` and `-` are asserted (`evidence/mutations-972.stdout`), both green again on the
restore. The second case is the one that keeps the change honest about a state written before the field existed — a
dash is not a zero.

## Open decisions

none
