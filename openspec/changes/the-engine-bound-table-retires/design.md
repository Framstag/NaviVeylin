# Design — growth is a sensor's finding, not a suite refusal

## Context

`layout.tsv`'s bound is size + 25 %, raised by a one-line diff with a prose reason. The sensors already measure the
same property (`source-size` and `hotspot` rows in `tools/sensors/sensors.json`, 8 open findings on 2026-12-31).
Constraints:

- The engine script behaviour, command lines and exit codes are untouched.
- The inventory check (`driver#everyEngineScriptIsInTheTable`) must keep passing, so the table is not deleted whole.
- The sibling change `the-loop-tables-derive-from-the-source` removes the derived columns (`owns`, `order`,
  `kinds`); this change removes the human columns, and the order between the two is the implementer's.

## Goals / Non-Goals

**Goals:** no one-line bound raise in a change's diff; growth appears as a measured tracker item naming path and
count; the suite's `driver` group runs faster with one less file-reading guard.

**Non-Goals:** changing sensor thresholds; removing `layout.tsv`'s inventory row; changing the engine's file split
(that is a design decision, not this bound).

## Decisions

### D1 — Delete the bound column; keep the inventory

Alternatives:

- **Keep the bound and auto-raise it** (rejected): still a checked-in number a change edits, and a ratchet that only
  records the last size.
- **Delete `layout.tsv` entirely** (rejected): the inventory check still catches a script no row names; that is a
  real one-per-file property.

Chosen: delete `bound` and `note`, keep `file` and whatever the sibling change leaves.

### D2 — The sensor is the growth signal, at its recorded threshold

Alternatives:

- **Move the bound into `sensors.json` and keep the suite check** (rejected): two enforcement points for one measure;
  the sensor already files items asynchronously.
- **No growth signal at all** (rejected): unmeasured growth is how `run.sh` reached 2 743 lines unremarked.

Chosen: `source-size` and `hotspot` own the measure and the finding; the suite asserts the growth path once in a
sensor case.

### D3 — Remove the mutation record in the same diff

Alternatives:

- **Leave the record and let `--check` report it stale** (rejected): a stale record is the failure mode this
  project fixes repeatedly (#1857).
- **Re-point the record to another case** (rejected): no invariant remains to mutate.

Chosen: remove the record, its label, and prove the harness reports no stale record.

## Risks / Trade-offs

- **A file grows unchecked between sensor runs** → the sensors run on their cadence and file tracker items; the
  proposal's own measurement is that the bound never prevented growth anyway.
- **A second reader of the `bound` column exists** → a `grep` over `tools/` is part of task 1 and its result is
  recorded; the change removes every reader.
- **The sibling change lands first and removes the columns** → tasks state an order-independent target: the final row
  carries only `file` and the derived view lives in the core.

## Migration Plan

1. Remove the comparator case and the mutation record; update `driver` cases to the inventory-only check.
2. Delete the `bound`/`note` columns; update the docs.
3. Run the driver group, the sensor selftest, and the full loop suite once.

Rollback: revert the commit; columns, note, case and record return.

## Verification

- `tools/loop/tests/loop-selftest.sh --group driver` green; the full suite once.
- `tools/sensors/tests/sensor-selftest.sh` green, including the added `hotspot#sourceSizeFilesTheGrownEngineFile`.
- One revert-check: temporarily lengthen an engine file past the old bound and confirm the loop suite stays green and
  the sensor reports the file; restore.
- No visual requirement and no device surface; no Gradle-compiled target changes.

## Open decisions

none
