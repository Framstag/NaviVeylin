# Proposal — the engine's file-line bound leaves the layout table and the sensors own growth

## Why

**Measured 2026-12-31 on the committed tree.** `tools/loop/layout.tsv` carries a per-file line bound (the file's
length plus a quarter, rounded up) and a prose `note` recording every raise. The bound no longer buys anything the
tree's sensors do not already measure, and it has become a tax on every edit:

- **220 commits touched `layout.tsv` in December 2026**; most move a bound and append "raised to N by issue #…" to a
  note that is now hundreds of characters long (e.g. the `run.sh` row's note records 18 successive raises).
- The bound only refuses growth past the *last* raise: it is a one-line-diff ratchet, so it changes no design and
  files no issue. The files still grew: `run.sh` 2 743, `lib.sh` 1 632, `child.sh` 1 541, `worktree.sh` 1 659.
- The same growth is already measured by the declared sensors `source-size` and `hotspot` (`tools/sensors/sensors.json`),
  and those file tracker items (`#1598`–`#1606` are eight open hotspot findings today).
- The comparator case `driver#noEngineFileExceedsItsBound` makes a change red for a number a person chose, while the
  actual repair (`the-loop-tables-derive-from-the-source`) removes the shadow tables and the same row's derived cells.

`#1762` shows the cost: a red `driver` leg for a missing row and an invented order cell, not for any behaviour.

## What Changes

- **Remove the `bound` and `note` columns from `layout.tsv`** (and with them the whole row's human copy once
  `the-loop-tables-derive-from-the-source` lands). `driver#noEngineFileExceedsItsBound` and its mutation record are
  removed; the table still names every engine script so the inventory case stays.
- **Growth is a sensor's finding, not a suite refusal**: `source-size` and `hotspot` measure bytes/lines over the
  tracked tree and file items that name the path and count; their thresholds stay the recorded numbers in
  `tools/sensors/sensors.json`.
- **Scope**: `tools/loop/layout.tsv`, `tools/loop/tests/cases/driver.sh`, `tools/loop/tests/loop-mutations.sh`, the
  guideline paragraphs describing the bound (`guidelines/Backlog.md` §7, `guidelines/BuildGate.md` §2a). No engine
  script behaviour changes; no command line, exit code or human output changes; no device.
- **Breaking to the table's columns and the suite's refusal**: a file may grow without a declaration edit. Rollback:
  revert the commit; the bounds, notes and comparator case return.

## Capabilities

### New Capabilities

none.

### Modified Capabilities

- `agent-issue-loop`: one ADDED requirement — engine file growth is measured by the sensors, not a second bound
  table; plus one MODIFIED requirement replacing the bound clause of `driver#noEngineFileExceedsItsBound`'s
  requirement, repeating its unchanged scenarios verbatim.

## Impact

- `tools/loop/layout.tsv` — `bound` and `note` columns removed (with derived cells per the sibling change).
- `tools/loop/tests/cases/driver.sh` — `driver#noEngineFileExceedsItsBound` removed; its scenario replaced by
  `driver#noEngineFileBoundIsChecked` and `driver#theInventoryStillNamesEveryScript`.
- `tools/loop/tests/loop-mutations.sh` — the bound's mutation record and its label removed (recorded in the
  change's evidence with its id).
- `tools/sensors/sensors.json` — unchanged thresholds; a `sensor#`/`hotspot#` case proves the growth path files.
- `guidelines/Backlog.md` §7, `guidelines/BuildGate.md` §2a — state the sensor ownership of growth.
- Gate: `tools/loop/tests/loop-selftest.sh --group driver` and `tools/sensors/tests/sensor-selftest.sh` (focused),
  then the full loop suite once. No Gradle build and no device check are owed.

surface: 1 table with 2 columns over 88 rows and 1 comparator case; counted with
`grep -cP '^[^#].*\t[0-9]+\t' tools/loop/layout.tsv && grep -n 'noEngineFileExceedsItsBound' tools/loop/tests/cases/driver.sh | wc -l`
