# Tasks — #1126, the take-back and the landing's reading carry a record each

No spec delta: the requirement text is unchanged (see `design.md`), so this change edits the declaration only.

## 1. The record for the round's take-back (`tools/loop/tests/loop-mutations.sh`)

- [x] 1.1 `1126.1` beside `1125.1`: the restore call at `tools/loop/child.sh:694` replaced by a no-op, its case
      `run#childWriteOutsideTheWorktreeIsNoted`. Verification: `bash tools/loop/tests/loop-mutations.sh --only
      1126.1` — `RED 1126.1 run#childWriteOutsideTheWorktreeIsNoted` quoting the case's tree/restored-line
      assertion, then `restore … green again`, and `not-noticed: 0`.
- [x] 1.2 The pattern applies to the line as it stands, so the harness does not report `MUTATION-DID-NOT-APPLY`.
      Verification: the same run's tally `red-when-mutated: 1 · not-noticed: 0 · restore-failures: 0`, and
      `bash tools/loop/tests/loop-mutations.sh --check --files tools/loop/child.sh` exits 0.

## 2. The record for the landing's reading (`tools/loop/tests/loop-mutations.sh`)

- [x] 2.1 `1126.2` beside `1099.1`: `landing_write_paths` emptied where it is normalised
      (`tools/loop/leftovers.sh:113`), so the landing is handed no recorded paths, its case
      `run#mergesOverADifferenceItCannotPlace`. Verification: `bash tools/loop/tests/loop-mutations.sh --only
      1126.2` — `RED 1126.2 run#mergesOverADifferenceItCannotPlace` on "the landing records the difference it
      merged over", then `restore … green again`.
- [x] 2.2 The record applies to the line as it stands. Verification:
      `bash tools/loop/tests/loop-mutations.sh --check --files tools/loop/leftovers.sh` exits 0.

## 3. Structural checks instead of a build

No compiled file changes: the delta is one shell declaration file and three change documents, so the checks the
pathspec owes stand in for a build.

- [x] 3.1 `bash tools/loop/tests/loop-mutations.sh --check` over the whole declared set names no stale record.
      Verification: `evidence/mutations-check.log` exits 0.
- [x] 3.2 `bash tools/loop/tests/loop-mutations-selftest.sh` passes — the declared set still lists what it declares
      and the file scope still selects exactly the records whose file it names. Verification:
      `evidence/loop-mutations-selftest.log` — `all 40 cases passed`, exit 0.
- [x] 3.3 `bash tools/loop/evidence-check.sh openspec/changes/fix-the-take-back-and-the-landing-carry-a-record
      --root .` resolves the artifacts this change cites. Verification: `evidence/evidence-check.log`.

## 4. Evidence and gate

- [x] 4.1 Copy the logs and XMLs the checks produce into `evidence/` as they are produced, and into the item's own
      directory. Verification: `evidence-check.log` lists every artifact this change cites.
- [x] 4.2 Archive the change with the delta it merges — `openspec archive --yes` — before the gate, so the tree the
      gate measures is the tree a round reads.
- [x] 4.3 One `./tools/loop/gate.sh` run, detached and polled, its `LOOP-GATE:` line quoted and not repaired.
      Verification: `evidence/gate.log`.
