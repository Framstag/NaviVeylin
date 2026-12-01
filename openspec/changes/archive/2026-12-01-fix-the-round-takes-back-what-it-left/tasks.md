# Tasks — #1124, the round takes back the difference it wrote

## 1. The restore (`tools/loop/leftovers.sh`, `tools/loop/child.sh`)

- [x] 1.1 `restore_project_difference <report> <before> <after> [kept patch]` collects the paths of the difference from
      the round's own patch (`outside_write_patch_of`) and, with none, from the two readings (`project_state_diff`);
      the patch is the caller's, because its file is keyed by the phase and not by the transcript. Verification:
      `run#childWriteOutsideTheWorktreeIsNoted` reads the `LOOP-OUTSIDE-WRITE-RESTORED:` line it appends.
- [x] 1.2 tracked or not is asked of the index (`git ls-files --error-unmatch`), a tracked path restored with
      `git checkout --`, any other removed (`git clean`, and `rm` for a path the project ignores). Verification: the
      same case's `git apply --check` of the kept patch, which fails while an ignored path is left standing.
- [x] 1.3 two paths are excluded and named: the run's own state directory, and a path the caller had already changed
      before the round began (`LOOP-OUTSIDE-WRITE-NOT-OURS:`); a difference still read afterwards is
      `LOOP-OUTSIDE-WRITE-KEPT:` and the function returns 1. Verification: the case's kept-patch and closure
      assertions; the clause is printed where it fires (`run#aStopThatNamesAChildReadsThatChildsOwnWrite`).
- [x] 1.4 `run_child` calls it after the record, the note and the patch are written, and `|| true` keeps the child's
      own exit status. Verification: the record's `demo-owned.txt` clause and the tree's clean reading in the same
      case.

## 2. The landing reads the record (`tools/loop/worktree.sh`, `tools/loop/leftovers.sh`)

- [x] 2.1 `landing_args` takes `--outside-write-recorded <paths>`, one path a line; `landing_refuses_the_dirt` became
      `landing_reads_the_difference` and reads the recorded paths beside the live dirts, both call sites changed.
      Verification: `worktree#theRefusalNamesThePathsTheRecordCarries`, `worktree#theLandingDecidesByTheReadingItIsHanded`.
- [x] 2.2 `merge_committed_branch` hands `merge-item` every `LOOP-OUTSIDE-WRITE-RESTORED:` path of the item, deduped.
      Verification: `run#mergesOverADifferenceItCannotPlace` reads `demo-owned.txt` back out of the landing's record
      although the tree no longer carries it.

## 3. The suite (`tools/loop/tests/**`)

- [x] 3.1 the case index, the dispatch arm and the body of every case this change moves or removes are one set;
      `run#doesNotCloseOnAMergeTheBaseCannotTake` is removed with mutation records 58.2 and 883.4, and
      `worktree#theRefusalNamesThePathsTheRecordCarries` is added. Verification:
      `driver#everyCaseDeclaresTheFilesItCanReach`, `tools/loop/tests/loop-mutations.sh --check`.
- [x] 3.2 `run#childWriteOutsideTheWorktreeIsNoted` adapts its reviewer stub arm (the round that ran used to write
      nothing the run could not see) and asserts the tree is back, the transcript names what was taken back, and each
      round that wrote keeps one patch. Verification: the case itself, three reads.
- [x] 3.3 `run#mergesOverADifferenceItCannotPlace` asserts the path is not left in the tree the landing merged into.
      Verification: the case itself.
- [x] 3.4 `tools/loop/layout.tsv` carries `leftovers.sh` 528 → 598, the new function in its own row, and
      `worktree.sh`'s row renamed; `tools/loop/shared.tsv` carries `restore_project_difference leftovers.sh child.sh`.
      Verification: `driver#everyTableRowNamesAFile`, `driver#everyFunctionIsInOnePlace`.

## 4. The evidence

- [x] 4.1 `evidence/green-on-change.log` — the three cases this change moves, green on the change.
- [x] 4.2 `evidence/mutations-check.log` — `tools/loop/tests/loop-mutations.sh --check`, 475 records applied.
- [x] 4.3 `evidence/evidence-check.log` — `bash tools/loop/evidence-check.sh <change> --root .`.
- [x] 4.4 the gate's own tally is printed in the run's report and kept beside the item
      (`LOOP-GATE:` in the item's `gate.log`), not written into this change after it was measured.
