# Tasks — each arm of the restore is asserted

## 1. The case drives the three arms (`tools/loop/tests/cases/run-3.sh`)

- [x] 1.1 The fixture carries a tracked path of the caller's own in a directory of its own (`caller/demo-theirs.txt`),
      committed before the run, so a round can leave it in a state the restore cannot put back. Verification: `bash
      tools/loop/tests/loop-selftest.sh --case run#childWriteOutsideTheWorktreeIsNoted` is green
      (`evidence/green-on-change.log`, XML `tests="1" failures="0"`), and the new `KEPT` assertion is the one that
      reads it.
- [x] 1.2 The worker phase removes `caller/demo-theirs.txt` and makes its directory read-only; the assertion reads
      `LOOP-OUTSIDE-WRITE-KEPT:  D caller/demo-theirs.txt` from its own transcript. Verification: the case green, and
      red under the mutation that removes the `KEPT` block (`tools/loop/leftovers.sh:561-565`) —
      `evidence/mutation-1-kept-arm.log`, XML `tests="1" failures="1"`, and the assertion that reddens is this one.
- [x] 1.3 The review round's transcript carries `LOOP-OUTSIDE-WRITE-NOT-OURS: caller/demo-theirs.txt` and the deletion
      still stands in the tree (`git status --porcelain -- caller/demo-theirs.txt` is ` D caller/demo-theirs.txt`).
      Verification: the case green, and red under the mutation that drops the before-reading branch
      (`tools/loop/leftovers.sh:541-542`) — `evidence/mutation-2-not-ours-arm.log`, XML `tests="1" failures="1"`, the
      `NOT-OURS` assertion the one that reddens.
- [x] 1.4 The worker's `LOOP-OUTSIDE-WRITE-RESTORED:` line names `openspec/changes/demo/x.md` and the path is absent
      from the tree. Verification: the case green, and red under the mutation that takes the path list from the two
      readings instead of the patch (`tools/loop/leftovers.sh:528`) — `evidence/mutation-3-patch-arm.log`, XML
      `tests="1" failures="1"`. That mutation is read by two assertions: the landing's own note (which fires first)
      and this one, which reads the `RESTORED` line the arm prints.

## 2. Evidence

- [x] 2.1 The three mutation runs are copied into the change's `evidence/` directory with the case run that each one
      reddened, and `bash tools/loop/evidence-check.sh openspec/changes/fix-each-restore-arm-is-asserted --root .` is
      run from the change root and green (`evidence/evidence-check.log`).
- [x] 2.2 The spec this change's delta adds its requirement to (`agent-issue-loop`) is classified in
      `tools/feature-list/specs.json`, as it already was: the diff adds no id and moves no classification, and the gate
      reports `unclassified: 0`.
- [x] 2.3 The cases that share the restore run green on the change beside this one
      (`evidence/regression.log`): `run#theRoundAfterAWriteStarts`, `run#anEmptyTreeWithAnOutsideWriteNamesThePaths`,
      `run#strictOutsideWriteBlocksTheItem`, `run#strictOutsideWriteDiscardsTheReviewRound`,
      `run#treeOfACapEndedChildIsKeptAsAPatch`.
