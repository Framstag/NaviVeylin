# Tasks

## 1. The record and the digest key (spec `agent-issue-loop`, "A suite prices the set it is asked for")

- [x] 1.1 Write the red case first, in `tools/loop/tests/cases/driver.sh`: a run of two cheap cases at a named pool,
      then an identical second run, whose log must carry a projection line before its first `PASS` — red on HEAD
      (no such line), with the log kept as `evidence/red-on-HEAD.log`; declare the files the case reads.
      Verification: `bash tools/loop/tests/loop-selftest.sh --case 'driver#theSetIsPricedBeforeItRuns'` fails on HEAD
      naming the missing projection.
- [x] 1.2 In `tools/loop/tests/loop-selftest.sh`, write one row per case the run measured into
      `$LOOP_TMP_DIR/selftest-costs.tsv` — `<case>\t<digest>\t<seconds>`, the digest being the one the declaration
      reader already computes over the case's declared file set — in the tail of a run that ran at least one case and
      holds the lock. A single named case reads the table and never writes it.
      Verification: `bash -n tools/loop/tests/loop-selftest.sh`; a run of two cases leaves two rows with the digest of
      each declaration; a `--case` run leaves the file untouched.
- [x] 1.3 Add `driver#aCaseWhoseInputsMovedIsUnpriced`: the case's own body (or a file its declaration names) is
      touched between two runs, and the second run names that case as unpriced rather than printing the stale figure.
      Verification: the case fails when the digest is replaced by the case id alone.
- [x] 1.4 Add `driver#theProjectionIsThePoolNotTheSum`: one figure set read at two pools prints two projections, the
      one at the wider pool smaller, each naming the pool it was computed for.
      Verification: the case fails when the projection is the sum of the figures.
- [x] 1.5 Print the projection line — projection, case count, pool assumed, ceiling read — before the first case's
      process group exists; a selection with no figure prints that it is unpriced and runs.
      Verification: task 1.1's case green; the unpriced path green on a fresh scratch root.

## 2. The bound and its refusal (spec `agent-issue-loop`, "A selection that cannot fit the ceiling is refused")

- [x] 2.1 Add `LOOP_SELFTEST_SET_MAX_SECONDS` to `tools/loop/loop.conf` with its derivation in the comment beside it —
      the gate's step bound as the default, the 2026-12-01 table and the quiet-host 883 s it is read against — and
      validate it like the profile's other bounds in `tools/loop/tests/loop-selftest.sh`.
      Verification: a non-numeric or zero value falls back to the default and says so; `driver#theCaseBoundScalesWithThePool`'s
      neighbour cases stay green.
- [x] 2.2 Red first: `driver#aSetOverItsBoundRunsNothing` — a figure set whose projection exceeds the bound, asserted
      to exit 2, to name the bound, the projection and the dearest cases, to start no case (`PASS`/`FAIL` count zero)
      and to create no case scratch tree.
      Verification: red on HEAD (the suite runs the cases), green after 2.3.
- [x] 2.3 Refuse the selection before the first case starts, at exit 2, with the figure, the bound, the pool it
      assumed and the dearest cases by figure; record the raised ceiling when the caller's own ceiling covers the
      projection. Verification: 2.2 green.
- [x] 2.4 Add `driver#aCeilingThatCoversTheSetIsRecorded` and `driver#theRefusalNamesThePoolItAssumed`: the first runs
      under a raised ceiling and quotes it; the second reads one refuse line at two pools and both figures with the
      pool each was computed for.
      Verification: both green; the second fails when the host-count comparison is dropped from the line.

## 3. The harness's own proof

- [x] 3.1 Revert-check per rule, `revert-check` discipline: drop the projection line (1.1 red), replace the digest by
      the case id (1.3 red), read the bound and ignore it (2.2 red); restore each file byte-for-byte and re-run green
      with `-PforceTests --no-build-cache` where the compiled suite is involved. Record all three pairs under
      `evidence/`.
- [x] 3.2 `bash tools/loop/tests/loop-selftest.sh --files tools/loop/tests/loop-selftest.sh tools/loop/tests/cases/driver.sh tools/loop/loop.conf`
      for the delta, then the whole suite once, and `bash tools/loop/tests/loop-mutations.sh --check`.
      Verification: green, with the run's own projection line as the first evidence that the rule works on its own
      set.
- [x] 3.3 `bash tools/check-portability.sh`, `bash tools/check-doc-routes.sh` and `bash tools/tests/check-doc-values.sh`
      — the delta touches `tools/loop/**` and `guidelines/`, so the structural checks its scope owes.
- [x] 3.4 Record the rule and the baseline table in `guidelines/BuildGate.md` §2c, and name `#1145` (the pool rule) and
      `#908` (the protocol's move to the core, which is what shortens `run#`) as the neighbours this change does not
      absorb.

## 4. Neighbours named, not absorbed

- [x] 4.1 Confirm the pool rule of `#1145` is untouched: `tools/loop/tests/loop-selftest.sh`'s `selftest_workers` and
      its acceptance of any positive `--jobs` are unchanged by this change, and the refusal line of 2.3 only *names*
      both pools. Verification: `git diff` over that function is empty.
