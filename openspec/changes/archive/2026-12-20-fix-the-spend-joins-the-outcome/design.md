# Design — the spend joins the outcome

## Root cause

`tools/loop-spend.py:273` `read_items()` walked `.pi/issue-loop/items/*/events.jsonl` and never opened the run's
own state records, so `read_items` rows carried tokens only and the report had no outcome to group by.

## The single fix

- `read_outcomes(items_dir)` reads `runs/*.json` (sorted) and the live `run.json` beside `items/`, and for each
  record under `items[]` that carries both `issue` and `result` counts one attempt and lets the record with the
  latest `at` answer `result` and `verdict` (`tools/loop-spend.py:247`). A reworked item's earlier record says
  what it was before the rework, so the latest record wins.
- `read_items` joins `result`, `verdict` and `attempts` onto each row; an item no record names is `unknown` with
  `0` attempts.
- `measure` folds `by_outcome` (`items`, `attempts`, `fresh`, `billed`) where fresh is `input + output` and billed
  is `fresh + cacheRead`; `--json` carries `byOutcome` and `perItem` fields; `report` prints one
  `LOOP-SPEND-OUTCOME` line and one `Per outcome` table row per result.
- The study `docs/2026-12-20-fresh-share-quality-analysis.md` and the paragraph in `guidelines/Backlog.recipes.md`
  section 7b record the archive's answer and its limits.

## Blast radius

Only the measurement tool: `tools/loop-spend.py`, its selftest, the `loop-spend` skill, the `Build.md` routing
table and section 7b of `Backlog.recipes.md`, plus the new study. No engine script (`tools/loop/*.sh`), no prompt, no
compiled file and no app source changes; fixtures with no `runs/` beside them read as `unknown` with `0` attempts,
so the older cases' arithmetic does not move.

## Rollback

Revert this change's commit: the tool returns to tokens-only output, the three new cases are removed with the
selftest hunk, and the spec delta is undone by reverting the archive merge. No data file or state format changes,
so no migration is owed.

## Alternatives eliminated

- **Deriving the outcome from `events.jsonl` verdict lines.** Eliminated: the event streams carry usage and tool
  calls, not the run's `result` or `verdict`, and the run's recorded state is the authority the requirement names.
- **A new sidecar file under `items/<id>/`.** Eliminated: the state records already exist in `runs/*.json` and
  `run.json`; a second writer would duplicate a record the run owns and could disagree with it.
- **Counting attempts from the item's sessions or rounds.** Eliminated: the selftest fixture has one session and
  two run records for item `500`, so session-counting reads `1` where the records say `2`; an attempt is a run
  record that carries a result.
