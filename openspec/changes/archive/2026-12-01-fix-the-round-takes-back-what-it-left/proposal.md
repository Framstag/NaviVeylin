# Fix: the round takes back the difference it wrote, and the landing reads the record instead of the live tree

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7a

## Why

**Observed.** `run_child` compared `before` (`tools/loop/child.sh:667`) with `after` and, when they differed, appended
one transcript line (`:684`), built the note (`:686-690`) and returned (`:692`) — no branch acted on the difference, and
`tools/loop/leftovers.sh` held no removal for the caller's tree (the only discard, `discard_kept_worktree`, acts on
`$LOOP_WORKTREE`). The next round's start-time check reads that same tree and refuses on a path it cannot place
(`tools/loop/run.sh:655-662`), which was measured four times in two days on the parent item #1098.

**What the item delivers.** The round that made a difference takes it back, and the landing step is handed the reading
it decided on:

- `restore_project_difference` in `tools/loop/leftovers.sh`, called from `run_child` after the record is written:
  tracked paths with `git checkout --`, untracked ones removed — named by the phase's patch
  (`tools/loop/leftovers.sh:268`, `outside_write_patch_of`) or, where there is none, by the two readings
  (`project_state_diff`). Every path the record carries is removed, placed or not (the owner's decision of 2026-11-26
  on #1098), because the writes this was measured on all read `attributed=none`. Two exclusions are not a judgement
  about the write: the run's own state directory (`run.sh:649-654`'s mirror) and a path the caller had already changed
  before the round began, which is left standing and named `LOOP-OUTSIDE-WRITE-NOT-OURS:`. What the tree still reads
  as a difference afterwards is named `LOOP-OUTSIDE-WRITE-KEPT:`, never assumed clean.
- The landing decides on the recorded difference, not the live tree: `landing_refuses_the_dirt`
  (`tools/loop/worktree.sh:768`) became `landing_reads_the_difference`, `landing_args` (`:746`) takes
  `--outside-write-recorded`, and the two call sites (`:847` adopt, `:890` merge-item) record and merge over the paths
  the call was handed as well as the ones the tree still shows — one path per line, the shape `run.sh` parses.

## What it does not claim

It does not grade the work or decide the item — the work is kept in the patch and graded by the next round — and the
refusal at `run.sh:662` stays for a tree that was already dirty when the round began, which is #988.

## Guard

`run#childWriteOutsideTheWorktreeIsNoted`: after three rounds that wrote, the project's tree carries none of the paths
they wrote, the transcript names what each round took back (`LOOP-OUTSIDE-WRITE-RESTORED:`), and the kept patch of each
round still carries its path and applies to the tree the run started on. The landing's half is
`worktree#theRefusalNamesThePathsTheRecordCarries` (exit 5, the `onto the base:` list, one path a line) and
`run#mergesOverADifferenceItCannotPlace`, whose path is now gone from the tree the landing merged into.

The run-level case `run#doesNotCloseOnAMergeTheBaseCannotTake` is removed with its two mutation records (58.2, 883.4):
it measured a refusal whose paths were still standing in the tree, which this change is what ends.
