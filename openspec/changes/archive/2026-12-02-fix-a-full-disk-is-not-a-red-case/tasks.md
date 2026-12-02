# Tasks — #1154, a full disk is not a red case

## 1. The red case, on the base, before any engine change

- [x] 1.1 `driver#aRootUnderTheRecordedFloorIsRefused` and `driver#aCaseThatCouldNotWriteIsTheHostsFailure` are written
      into `tools/loop/tests/cases/driver.sh`, declared and dispatched in `tools/loop/tests/loop-case-index.sh:68-69`
      and `:714-715`.
      Verification: with the base's own `tools/loop/tests/loop-selftest.sh` (`075b26b1`) in the tree, both cases fail
      with `selftest_floor_refusal: Kommando nicht gefunden` / `selftest_write_error: Kommando nicht gefunden` — log
      `evidence/red-on-head.log`, tallies `evidence/red-theFloor.xml` and `evidence/red-theLine.xml` (`tests="1"
      failures="1"`), and the restored tree runs both green (`evidence/green-theFloor.xml`,
      `evidence/green-theLine.xml`, `tests="1" failures="0"`).

## 2. The recorded floor and its derivation

- [x] 2.1 `tools/loop/loop.conf` records `LOOP_SELFTEST_DISK_FLOOR_KB=65536`, with the measurement beside it.
      Verification: log `evidence/floor-derivation.log` — `bash tools/loop/tests/loop-selftest.sh --list` prints 612 ids
      on this tree, `grep -n 'head -c 102400' tools/loop/tests/cases/worktree.sh` names the 102 400 B fixture at `:568`,
      and 610 × 100 KB = 61 MB rounds to 64 MB.
- [x] 2.2 The suite reads it: `selftest_free_kb` (`tools/loop/tests/loop-selftest.sh:312`), `selftest_floor_refusal`
      (`:337`) and `selftest_scratch_floor` (`:355`), called before `mktemp` (`:365`).
      Verification: `driver#aRootUnderTheRecordedFloorIsRefused`.
- [x] 2.3 The reading that cannot be taken is the same refusal, and `0` is no floor.
      Verification: the same case, which asserts both.

## 3. The failure that belongs to the host

- [x] 3.1 `selftest_write_error` (`:315`) reads both languages, `finish_case` (`:991`) records the answer per slot
      (`case_slot_env`, `:391`), `selftest_failure_line` (`:319`) prints it and `selftest_failure_status` (`:328`) is the
      status the run leaves by.
      Verification: `driver#aCaseThatCouldNotWriteIsTheHostsFailure`.

## 4. The rule the delta owes

- [x] 4.1 `guidelines/BuildGate.md` §2c carries the rule with its measurement, and the change's own markdown carries the
      same `LOOP-ROUTE:` line the report prints.
      Verification: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-full-disk-is-not-a-red-case --root .`
      reports no `FAIL`.

## 5. The suite the delta owes

- [x] 5.1 The group the two cases were added to is green, and the whole set is measured by the gate once.
      Verification: `bash tools/loop/tests/loop-selftest.sh --group driver` — 66 of 66 passed,
      `evidence/green-driver-group.xml` (`tests="66" failures="0"`); the gate's own line is quoted in the report.
