# Design — the phases table is a declaration the suite reads in both directions

- LOOP-ROUTE: guidelines/Backlog.md §7

## The root cause

`tools/loop/layout.tsv` and `tools/loop/shared.tsv` are declarations because a person editing the engine needs them
before the edit, and the suite reads each one in both directions. The entry's phase list is the same kind of fact and
has no declaration: the eleven `progress` sites in `tools/loop/run.sh` (750, 759, 807, 1220, 1346, 1473, 1625, 2034,
2038, 2110, 2157) are the only place the phases, their order and the file behind each one are written down.

## The single fix

`tools/loop/phases.tsv`, six columns, eleven rows (the item's recorded decision, Option 1), and five readers in
`tools/loop/tests/loop-cases.sh` beside the `layout_*` readers:

- `phases_rows` drops the comment lines and the header, as `layout_rows` does for `layout.tsv`.
- `phases_sites` reads the entry's `progress` sites as `order<TAB>kind`, `note` excluded — the one scan the three cases
  share, so "the entry's own lines" is read once and by one reader.
- `phases_row_refusals` — the row count against that scan, and each row's owner against the engine's scripts and the
  layout table, refusing an owner the engine does not have, an owner `layout.tsv` does not carry, and an owner that is
  the entry itself. Read by `driver#everyEngineScriptIsInTheTable`.
- `phases_owner_refusals` — each row's owner against the `owns` cell of its layout row, refusing an owner that holds no
  function of its own. Read by `driver#anOwnedFunctionIsInItsOwnersFile`.
- `phases_order_refusals` — each row's `order` against its own position and its `name` against the kind the entry
  prints at that position. Read by `driver#theSourceOrderIsDeclared`.

## What the owner column can and cannot be read for

The entry reaches `child.sh` and `gate.sh` indirectly — `run_child` is called from the entry, but the gate is started by
the child and its body is `gate.sh`'s `run_wave` — so "the entry names its owner in the block that reports the phase"
is not a claim a static read can make: measured on the base, the block that prints `progress gate`
(`run.sh:2090-2110`) names no function `gate.sh` defines. The case therefore refuses an owner the engine does not have,
that the layout table does not carry, that is the entry, or that holds no function at all — and states the reach it
does *not* check. A reviewer looking for "the entry calls the owner here" would be asking for a fact the entry's own
shape denies.

## Blast radius

- `tools/loop/phases.tsv` — new, 36 lines, read by the three cases only; nothing in the run sources it.
- `tools/loop/tests/loop-cases.sh` — 5 readers, 74 lines; bound raised 3813 → 3907 in `layout.tsv`.
- `tools/loop/tests/cases/driver.sh` — 3 case bodies extended, 3 `# files:` lines widened; bound raised 2260 → 2320.
- `tools/loop/tests/loop-mutations.sh` — 3 records, one per structural case; no bound (an engine's tests that are not
  cases files carry none).
- `tools/loop/layout.tsv` — the two bound raises, each with its reason in the row's `note`.

## Rollback

Delete `tools/loop/phases.tsv`, the five readers, the three case extensions and the three records; the two bounds go
back to 3813 and 2260. No engine file is touched, so a rollback cannot change what a run does.

## Alternatives the evidence eliminated

1. **Five rows, one per boundary kind** (the item's Option 2) — `order` and the row count stop being literal: the
   `statuses` cell would have to collect several kinds and `order` would point at a phase's first crossing. Measured:
   `item` prints at three sites and `commit` at four, so five rows put four rows' worth of sites in one cell.
2. **Ten rows pinned by hand** (Option 3) — resolving eleven sites to ten requires declaring one of them not a
   boundary, which the entry contradicts.
3. **Policing the owner by what the entry calls** — refused above: `gate.sh` is reached through the child, not the
   entry, and `run.sh:2090-2110` names none of its functions.
4. **A `layout.tsv` row for `phases.tsv`** — refused by that table's own cases: a row carries a bound, a source
   order, the functions the file owns and the kinds it prints, and a data table has none of the four, so
   `driver#aFileWithoutABoundIsRefused` would refuse the row it was given.
