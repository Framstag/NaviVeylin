# Design — The sections one routing row names sum past every declared bound, and no row measures the cost of the row

## Root cause

`tools/sensors/metrics/doc-context.sh` derived one condition per (document, section) — the `routed-section` scope —
and the registry's other three rows bound the entry document and the normative documents. Nothing summed the
sections that stand beside each other in one row of `AGENTS.md`'s Documentation Map, so a row naming fourteen
sections is legal section by section and 50 437 bytes together (`guidelines/Backlog.md` §1, §3, §4, §5, §6 on the
2026-12-14 tree). The row is the unit a session is actually sent to; it was the one unit with no measurement.

## The fix

A fifth scope, `routed-row`, over the pairs the existing reading already produces: the row's first cell — the
question the table answers — is its identity, the sum of its sections' byte counts is its measurement, and one
registry row (`routed-row-size`, 20 000 bytes, `greater-than`, fingerprint `["row"]`, entry `AGENTS.md`) bounds it.
The scope also keeps the contract the section rows keep: a recorded row condition clears under its own identity once
the row is inside the bound, a condition for a row the table no longer names clears as outside scope, and a table
with nothing past the bound reports one table-level clear.

A route whose section the named document does not carry is named in the finding and left out of the sum, so the
figure is a floor and the reader is told which section it misses (the decision recorded on the item, 2026-12-14).
Guessing a cost for a section that does not exist would be the dangling route's defect reported twice.

## Blast radius

Six files beside this change: the metric, the registry, the sensor cases and their mutation set, the
guideline section that states the start-cost rows, and the sensor pipeline that selects the new row and covers its
declared minute (`.github/workflows/sensors.yml`) — a row no step's `--rows` selects has no record, and a minute
the tick does not fire is a row that never runs (`workflow#aRedRecordRunsNoRecordRow`,
`workflow#tickMinutesCoverTheRegistryCrons`). The new block is guarded by `[ "$scope" = "routed-row" ]`, and
the four existing rows' code paths are untouched, so every other row emits exactly what it emitted before.

## Rollback

Delete the `routed-row-size` row from `tools/sensors/sensors.json` and its id from the condition-rows step's
`--rows` list in `.github/workflows/sensors.yml`: no other row names the `routed-row` scope, so the block is
unreachable and the four existing rows behave as before. The cases and the guideline paragraph come out with it.

## Alternatives the evidence eliminated

- **Raise the section bound instead** — the item's own "not this item": only two sections violate 12 000 bytes
  today, and a row is past 20 000 with every one of its sections inside 12 000.
- **Sum the row in the guideline only** — a rule with no check is exactly the state this item reports; the
  guideline paragraph is stated as the row's own bound and cites the check that measures it.
- **Count the row from the issue body at filing time** — the body is a memory, not a measurement; the figure has
  to come from the tree the check reads.
