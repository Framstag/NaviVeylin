# Design — the pipeline's bound is the ceiling the run declares

## Root cause

One quantity, "how many change requests the pipeline holds at once", was declared twice: the registry's
`pr-open-count` row carried `"threshold": 5` and `tools/loop/loop.conf:45` carries
`LOOP_MAX_IN_FLIGHT="${LOOP_MAX_IN_FLIGHT:-20}"`. The engine can only compare a row against its own numeric field
(`tools/sensors/run.sh:202` passes it in, `tools/sensors/conditions/pipeline.sh:21` refuses a non-numeric one), so
the alarm followed the stale copy: 19 open requests were reported as a violation against 5 while the run itself
treated 20 as authorised.

## The single fix

The row's `cmd` is `tools/pr-open-count.sh`. It reads `LOOP_MAX_IN_FLIGHT` from the profile (`LOOP_CONF`, the seam
`tools/loop/loop.conf:10-11` names and the loop self-test uses), validates it as a number, and runs
`tools/sensors/conditions/pipeline.sh` with `SENSORS_THRESHOLD` set to that ceiling. Everything else stays in the
engine: the same condition script compares, fingerprints and claims, so there is one mechanism, not two.

The bound the reading compared travels with the finding (`sensors_emit`'s optional eighth argument, absent from
every other row's output), and `tools/sensors/run.sh`'s `sensors_issue_body` prints it in the `- **Bound**:` line
instead of the registry's numeric field. Without that half, the item a reading files would name 5 (or the row's
field, whatever it is) beside a claim naming the ceiling — the same divergence the item reports, moved from the
verdict to the record.

The registry keeps a numeric `threshold` because the engine requires one of every row; the row's comment says it is
never compared. `0` is the declared value on purpose: a row bound that is zero can never mask a growing pipe if a
future reader ever compared it again — it would fire on every reading, loudly, rather than pass silently.

## Blast radius

- One row's bound (`pr-open-count`); the other two pipeline rows are untouched and still compare their own
  `threshold` through the same script.
- `sensors_emit` gains an optional argument: no existing caller passes it, and the JSON key is emitted only when it
  is given, so every other finding, report line and issue body is byte-for-byte what it was.
- `sensors_issue_body` prefers the finding's bound, falling back to the row's field.
- The reader is a new file outside the three directories `tools/check-portability.sh` scans.

## Rollback

Reverting the commit restores `cmd: tools/sensors/conditions/pipeline.sh` and `threshold: 5` and leaves the reader
unused; no data or state is migrated.

## Alternatives the evidence eliminated

- **Edit the row's bound 5 → 20** (the owner's option E): the next ceiling change re-opens exactly this divergence.
  The recorded decision rejects it; the reader is what removes the second declaration instead of re-syncing it.
- **Delete the row** (option D): it removes the watch rather than repairing it, and nothing would catch a growing
  pipe. Rejected by the recorded decision.
- **Lower the ceiling 20 → 5** (option B): reverses the operator's measured 2026-12-18 raise while #1494 is open; a
  request the forge records as `CONFLICTING` is not counted, so the ceiling is not what the row measures. Rejected
  by the recorded decision.
- **The reader under `tools/sensors/`** (or reading the ceiling inside `pipeline.sh`): `tools/check-portability.sh`
  scans `tools/issues`, `tools/sensors` and `tools/loop` whole, and reading `loop.conf` there would make an engine
  file name a project key and a project path. Not merely discouraged: refused by the check.
- **Comparing in the reader and emitting the finding from it**: duplicates `emit_clear_or_violation`, the
  fingerprint and the claim text, and puts the row's outcome in two places. The reader hands a threshold over; one
  mechanism stays.

## Open decisions

none

The item's `ITEM_DECISION` block records option A — the row's bound reads the run's ceiling — and names the
mechanism, the files and the red case. Nothing the work met in the tree reopens it: the registry's numeric
`threshold`, which the engine requires of every row, is the one field that could not be removed, and the finding's
`bound` keeps it out of the record a reading files.

## Verification
- `sensors#thePipelineBoundIsTheRunsCeiling` — the profile's ceiling is read (a violation at 6 against 5, clear
  against 7, `no-numeric-ceiling` for a non-number), and the finding carries the figure it compared.
- `sensors#thePipelineConditionsReadTheForge` — each of the three rows declares the command the registry gives it,
  so the two rows that still compare their own bound keep doing so.
- The whole sensor self-test (124 cases) as the gate's own suite.
