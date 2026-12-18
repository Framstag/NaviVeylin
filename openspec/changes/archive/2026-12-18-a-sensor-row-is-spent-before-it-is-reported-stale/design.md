# Design — The sensor tick reports a row it could not measure: the report is ungated, and no selector can spend a row's first exercise

## What this change is

The item #1467 states the finding and the shape; this file was rebuilt from it on 2026-12-18 after the emptying, and
carries the frame the readiness checker reads and nothing invented.

## The reading

The work is measured by the cases the item names, listed in `tasks.md`.

LOOP-ROUTE: guidelines/BacklogTooling.md §9

## Root cause

Two mechanisms share one observation. (1) The report step in `.github/workflows/sensors.yml` carries `if: always()`
with no record gate, while the row steps carry `if: steps.record.outputs.ready == 'true'`; a tick whose build record
was not published skips every row but still reports, counting sixteen never-selected rows stale and exiting 10.
(2) `tools/sensors/run.sh` can select a row only by cadence (`--due`), `--rows` or `--only`, and a scheduled tick
reports rather than spends a row with no measurement on record, so spending the sixteen needs a dispatch at each
row's own cadence minute (weekly for three of them).

## The single fix

Gate `Report the rows` on `steps.record.outputs.ready == 'true'` (keeping `always()` so a red row run still
reports), and add `run.sh --unmeasured`, which selects every row with no measurement on record regardless of
cadence; the workflow runs it in a dispatch-only step gated on the same record, per the recorded answer A on the
item. `guidelines/BacklogTooling.md` §9 states both.

## Blast radius and rollback

Touches `tools/sensors/run.sh` (selection only), `.github/workflows/sensors.yml` (one added step and one gate),
the guideline §9 rule, and adds two sensor-selftest cases and two mutations. Rollback is reverting those hunks; no
stored state or tracker migration is involved.

## Alternatives eliminated

Gating the report on the row steps' outcome would still leave a red build unable to report, and gating only the
report would leave the sixteen rows unspent until each cadence minute; the item's recorded decision (A) rejects an
ungated dispatch step.

## Open decisions

none
