# Tasks — #1154, a full disk is not a red case

## 1. The red case, on the base, before any engine change

- [x] 1.1 `driver#aRootUnderTheRecordedFloorIsRefused` and `driver#aCaseThatCouldNotWriteIsTheHostsFailure` are written
      into `tools/loop/tests/cases/driver.sh`, declared and dispatched in `tools/loop/tests/loop-case-index.sh` (two
      rows, two arms), and each one *runs* the suite — a copied tree and a copied configuration, the shape
      `driver#aSetOverItsBoundRunsNothing` uses — rather than calling the readers the run is built from.
      Verification: with the base's own `tools/loop/tests/loop-selftest.sh` (`075b26b1`) in the tree, both cases fail
      on what the base *does*, not on a missing symbol: case A gets `PASS stub#ownsGate: expected '2', got '0'` from a
      nested run that went ahead under its floor, and case B gets `FAIL stub#couldNotWrite` and `expected '2', got '1'`
      from a nested run that blamed the change — logs `evidence/red-theFloor.log` and `evidence/red-theLine.log`,
      tallies `evidence/red-theFloor.xml` and `evidence/red-theLine.xml` (`tests="1" failures="1"`). With the change's
      suite restored, both are green: `evidence/green-theFloor.log`, `evidence/green-theLine.log` and their XMLs
      (`tests="1" failures="0"`).

## 2. The recorded floor and its derivation

- [x] 2.1 `tools/loop/loop.conf` records `LOOP_SELFTEST_DISK_FLOOR_KB=65536`, with the measurement beside it.
      Verification: log `evidence/floor-derivation.log` — `bash tools/loop/tests/loop-selftest.sh --list` prints 612 ids
      on this tree, `grep -n 'head -c 102400' tools/loop/tests/cases/worktree.sh` names the 102 400 B fixture at `:568`,
      and 610 × 100 KB = 61 MB rounds to 64 MB.
- [x] 2.2 The suite reads it once, before its first case's process group exists: `selftest_free_kb` reads `df -Pk` under
      `LOOP_TMP_DIR`, `selftest_floor_refusal` answers the line and the status, and the call that leaves by `exit 2`
      stands before `mktemp`, beside the scratch-tree refusal that already leaves by the same status.
      Verification: `driver#aRootUnderTheRecordedFloorIsRefused`, which drives four configurations through a nested
      suite: a floor above the reading (exit 2, the line, and no case's process group started), a floor the host is
      inside (the selected case runs and passes), `0` (refuses nothing), and a root whose reading cannot be taken.
- [x] 2.3 The reading that cannot be taken is the same refusal, and `0` is no floor.
      Verification: the same case, which asserts the unreadable root's exit 2 and its line, and that a floor of `0`
      refuses nothing.

## 3. The failure that belongs to the host

- [x] 3.1 `selftest_write_error` reads the case's own text, and the answer is taken in `finish_case` while the slot
      directory still exists — a flag, `case_last_write_error`, because the caller that classifies the failure reads it
      after the slot is removed. The pool prints `FAIL <case> (environment: write error)`, `selftest_environment_clause`
      counts the host's failures apart on the summary line, and the run leaves by (2) when every failure was the host's
      and by (1) when one was the case's own.
      Verification: `driver#aCaseThatCouldNotWriteIsTheHostsFailure`, one nested suite of three stub cases: a run whose
      only failure is a fixture's German write error (exit 2, the case's line, `1 of 1 cases failed — 1 of them
      environment (write error), not this change`); then a run of all three, where the same failure written in English
      is the host's too, the ordinary assertion keeps the plain line it had, and the run leaves by (1) with
      `2 of them environment`.

## 4. The rule the delta owes

- [x] 4.1 `guidelines/BuildGate.md` §2c carries the rule with its measurement, and the change's own markdown carries the
      same `LOOP-ROUTE:` line the report prints.
      Verification: `bash tools/loop/evidence-check.sh openspec/changes/fix-a-full-disk-is-not-a-red-case --root .`
      reports no `FAIL`.

## 5. The suite the delta owes

- [x] 5.1 The group the two cases were added to is green, and the whole set is measured by the gate once.
      Verification: `bash tools/loop/tests/loop-selftest.sh --group driver` — 66 of 66 passed,
      `evidence/green-driver-group.xml` (`tests="66" failures="0"`); the gate's own line is quoted in the report.
- [x] 5.2 The item's cost owes one mutation record per half, and neither case is green because it never ran: the floor
      comparison removed from the call that reads it (`|| exit 2` → `|| true`) leaves `driver#aRootUnderTheRecorded…`
      red, and the classification flag left at `0` leaves `driver#aCaseThatCouldNotWrite…` red — `evidence/mutation-a-
      floor-not-compared.log`, `evidence/mutation-b-environment-not-named.log`. Each mutation was restored byte for byte
      and both cases ran green again (`evidence/green-theFloor.log`, `evidence/green-theLine.log`).
