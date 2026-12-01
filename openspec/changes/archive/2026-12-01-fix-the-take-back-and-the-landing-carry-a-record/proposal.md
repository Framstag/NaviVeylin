# Fix: the take-back and the landing's reading carry a mutation record each

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7c

## Why

**Observed.** Issue #1124 gave the round two arms and #1125 gave the round start one case; the declaration
`tools/loop/tests/loop-mutations.sh` carries no record for either arm, so each is guarded by a case alone and a
change that removes one passes the suite:

- the take-back — `restore_project_difference "$2" "$before" "$after" "$outside_write_patch" || true` at
  `tools/loop/child.sh:694`, the call that removes every path a round wrote outside the worktree — is named by no
  record, while the *recording* beside it (12.3) and the ignored record directory (1099.1) are;
- the landing's reading of the item's record — `land_args+=(--outside-write-recorded "$landing_write_paths")` at
  `tools/loop/leftovers.sh:114`, handed the paths the round took back because none of them is left in the tree the
  landing merges into — is named by no record either.

**Red on HEAD**, base `530507deedb2b74c0dc0bf7671bf712378a39313` (`evidence/red-on-head.log`):

```
$ bash tools/loop/tests/loop-mutations.sh --only '1126.1 1126.2' --list
loop-mutations: the selection names no record of the 476 declared — a run that mutates nothing would report
success, so this is a refusal (--list shows what each record owns)
exit=2
```

The two arms are asserted by cases — `run#childWriteOutsideTheWorktreeIsNoted` at
`tools/loop/tests/cases/run.sh:3397-3400` (the paths still standing, and the `LOOP-OUTSIDE-WRITE-RESTORED:` line) and
`run#mergesOverADifferenceItCannotPlace` at `:3481-3483` (the landing's note naming the path it read) — but nothing
proves those cases notice the arm they assert, which is what `revert-check` owes a change and what the declared set of
records is for (`tools/loop/tests/loop-mutations.sh:5`; 476 of them before this change, 478 after it).

The two records that named `run#doesNotCloseOnAMergeTheBaseCannotTake` (`58.2`, `883.4`) are gone with #1124; a record
whose case no longer reaches the arm it mutates goes green on a mutation that landed, so those two left the set with
no record for what replaced them.

**Root cause, in one sentence:** the declaration names every invariant of the loop's shell engine except the two
arms #1124 added — the round's take-back and the landing's reading of the item's record — so removing either arm
reddens no case in the set.

## What Changes

Two records in the declaration `tools/loop/tests/loop-mutations.sh`, in the file's own shape, each naming its case,
its file and the arm it mutates — and no other file in the tree:

- `1126.1` — `tools/loop/child.sh`, `run#childWriteOutsideTheWorktreeIsNoted`: the restore call replaced by a no-op,
  so the case fails on the paths still standing in the project's own tree and on the transcript line it owes;
- `1126.2` — `tools/loop/leftovers.sh`, `run#mergesOverADifferenceItCannotPlace`: the recorded paths emptied where
  the landing hands them to `merge-item`, so the case fails on a landing that merges over nothing and records
  nothing.

**Surface.** `surface: 2 mutation records added, 1 comment block — ./tools/look.sh
'restore_project_difference|outside-write-recorded' (19 matches in 10 files); ./tools/loop/tests/loop-mutations.sh
--list --files tools/loop/child.sh (28 of 476 records), --files tools/loop/leftovers.sh (7 of 476)`

**Bound it does not claim.** It invents no mutation for the two arms #1125 exercises (`LOOP-OUTSIDE-WRITE-NOT-OURS:`,
`-KEPT:`) and touches no record for any other item. It adds no production code and no case: the requirement the two
arms carry is unchanged in `openspec/specs/agent-issue-loop/spec.md`, so the delta owes no spec change.

**Split out of**: #1098, whose worker reached the 200-turn bound with nothing merged.
