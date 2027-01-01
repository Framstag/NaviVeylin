# Rework round — the two workflow reds the first gate named

The first gate (2027-01-01, `evidence/gate-red.log`) came back red in three steps, and two of them were this
change's own wiring of the new row:

- `workflow#tickMinutesCoverTheRegistryCrons` — the registry row declared `cron: 15 11 * * *` and
  `.github/workflows/sensors.yml` ticks `0,30 * * * *`, so the row's minute was one no tick fires. The row's
  minute moved to `30 11 * * *` (`tools/sensors/sensors.json`).
- `workflow#aRedRecordRunsNoRecordRow` — no step's `--rows` selected `routed-row-size`, so the row had no record
  to read. The id is in the condition-rows step's list (`.github/workflows/sensors.yml`, the step that runs for
  any ready record), and the step's own comment enumerates the documentation-context rows it names.

The third failing step of that gate, `values#proseMatchesTheProfile`, was pre-existing drift
(`LOOP-CHILD-TURNS-MAX: worker-tail prose 65 config 120`) and is green on the rebased base; `check-gate-coverage.sh`
and `check-doc-values-selftest.sh` are green here too.

## Focused runs after the repair (rebased onto `176bcfe78`)

| command | result |
|---|---|
| `bash tools/tests/build-inputs-selftest.sh` | 16 cases, 0 failed (was 1: `workflow#tickMinutesCoverTheRegistryCrons`) |
| `bash tools/sensors/tests/sensor-selftest.sh --case workflow#aRedRecordRunsNoRecordRow` | PASS |
| `bash tools/check-doc-values.sh` | 6 roles, prose matches config |
| `bash tools/tests/check-doc-values-selftest.sh` | 5 cases passed |
| `bash tools/check-gate-coverage.sh` | `unnamed=0` |

Full logs: `evidence/rework-round.log`; the gate's own run is `evidence/gate.log`.
