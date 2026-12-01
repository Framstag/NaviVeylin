# Design — the round takes back what it left

## D1 The restore runs where the record is written, and after it

`run_child` writes the outside-write line, the note and the kept patch, and only then calls
`restore_project_difference "$2" "$before" "$after" "$outside_write_patch"` (`tools/loop/child.sh:694`). The order is
the record's: the item still carries what the round took back, so a person acts on a line rather than on a diff that no
longer exists. The call ends `|| true` — a restore that could not finish is a `LOOP-OUTSIDE-WRITE-KEPT:` clause (D4),
never the child's exit status, because the child's outcome is its own work.

## D2 The paths come from the round's own patch, else from the two readings

`outside_write_patch_of <phase>` already keeps the phase's difference beside the item (a `git diff HEAD` plus a
`diff -u` per untracked path, and the walk of the ignored change records, #1092/#1099), so the restore reads the paths
out of the two headers `git diff` writes for a file. That is the only reading that names a write under a gitignored
directory — the status comparison cannot see one — and it is why the caller hands the patch in rather than the restore
re-deriving a name: the file is keyed by the phase (`worker-prompt.patch`), not by the transcript it sits beside. With no
patch the two readings decide, which is `project_state_diff`'s own list.

Tracked or not is asked of the index (`git ls-files --error-unmatch`), not of the status reading: an ignored path
appears in no `git status` line at all, and `git clean` leaves it standing, so a restore that read the status named the
path and left it — measured, the kept patch then failed to apply to the tree the run started on.

## D3 Every path goes, placed or not — two exclusions are not a judgement

The measured writes all read `attributed=none` (a worker's own shell in the project is deliberately unplaced), so a
removal limited to placed differences would remove none of them. Two paths stay: the run's own state directory, which
this process wrote (`run.sh:649-654`), and a path the caller had already changed before the round began, which
`checkout --` would discard with the child's (that tree is what the start-time refusal still owes a reader, #988). Both
are named on the transcript.

## D4 What cannot be taken back is named, not assumed clean

`project_state` is read again after the restore; a difference it still shows is written as
`LOOP-OUTSIDE-WRITE-KEPT: <clause>` and the function returns 1. The next round's start-time check reads that same
reading, so the tree is never called clean on the strength of the attempt.

## D5 The landing reads the item's record, not the live tree

`leftovers.sh`'s `merge_committed_branch` collects every `LOOP-OUTSIDE-WRITE-RESTORED:` path from the item's
transcripts and hands them to `merge-item` as `--outside-write-recorded`; `landing_args` splits them one per line, and
`landing_reads_the_difference` reads the live dirts beside them. The refusal therefore still names the paths a person
must place, though no `git status` line carries them any more, and `run.sh` still reads its recorded paths back out of
the `onto the base:` list (#883).

## D6 What the removal costs the suite

`run#mergesOverADifferenceItCannotPlace` keeps its subject (the landing merges over a difference it cannot place) and
loses the assertion that the path stayed standing. `run#doesNotCloseOnAMergeTheBaseCannotTake` measured a refusal whose
paths were exactly that standing difference: it is removed with its mutation records 58.2 and 883.4, and the refusal it
drove is measured where it is decided, in `worktree#theRefusalNamesThePathsTheRecordCarries`.
`run#childWriteOutsideTheWorktreeIsNoted` gains the restore's three readings — clean tree, `LOOP-OUTSIDE-WRITE-RESTORED:`
on the transcript, one kept patch per round that wrote — and its reviewer stub arm writes its own path, because the
difference the worker used to leave for it is gone by the time it runs.

## D7 The bound the table carries

`tools/loop/layout.tsv`: `leftovers.sh` 528 → 598 with the restore's own lines, and its function list gains
`restore_project_difference`; `worktree.sh`'s row names `landing_reads_the_difference` where it named
`landing_refuses_the_dirt`.
