# Evidence — a stale branch is a row

Every file here was produced by a command run from the repository root of this change.

## `red-without-the-reader.log`

`sensors#aKeptBranchPastTheBoundIsARow` with `tools/sensors/conditions/stale-branch.sh` moved out of the tree:

```
bash tools/sensors/tests/sensor-selftest.sh --case 'sensors#aKeptBranchPastTheBoundIsARow'
```

exit `1`, `FAIL`. That is the red on HEAD: the reader the row declares does not exist, so the case cannot pass on the
base at all.

## `green-with-the-reader.log`

The same command after restoring the reader: `PASS`, exit `0`.

## `dry-run-2026-12-17.jsonl`

```
SENSORS_ROOT=. SENSORS_THRESHOLD=7 SENSORS_NOW="$(date +%s)" SENSORS_CONDITIONS='[]' \
  bash tools/sensors/conditions/stale-branch.sh
```

2 findings, both `violation`, one of them a branch whose name carries no item number. The population behind those
numbers, from `git for-each-ref` plus `loop_unlanded_commits` on 2026-12-17: 56 branches the base does not carry (ages
0–14 days), 17 whose patch had landed (ages 0–6 days), 11 of the 56 unattributed.
