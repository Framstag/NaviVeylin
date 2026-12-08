# Design — a refused commit is named, and the tree read as uncommitted

## Root cause

`end-item` is the run's only committer (`tools/loop/worktree.sh:506`), and its answer is a status and one line: on a
`pre-commit` hook the project owns it dies at `loop: end-item: could not commit the fix`
(`tools/loop/worktree.sh:521`, exit `LOOP_USAGE`). The run threw both away — `>/dev/null 2>&1 || true` on the base
commit's `tools/loop/run.sh:1611` — and printed `end-item returned — HEAD ${head_now:0:12} (base ${base:0:12})`
unconditionally. HEAD is the run's base after a refusal, because a commit that died moved no ref, so the tree reads
exactly like the one a child that wrote nothing leaves, and the arm that reads it (`tools/loop/run.sh:1865`) writes
`reported success but the tree is still at the base commit — nothing was committed`: true of the commit, false about
its cause, and silent about the work still standing in the tree.

## The single fix

One call block and the arm it feeds (`tools/loop/run.sh:1616`–`1632`, `tools/loop/run.sh:1865`):

1. the status is read, not discarded — `end_item_out=$(… 2>&1) || end_item_status=$?`
   (`tools/loop/run.sh:1623`), and the last line `end-item` printed is kept with it;
2. the step it writes is chosen by that status: `end-item returned — HEAD … (base …)` only at 0, and otherwise
   `end-item's commit was refused (status N): <its own line> — the tree stands uncommitted at HEAD <head> (base <base>)`;
3. `commit_refused` is the flag the outcome block reads. Where the tree is still at the base and the commit was
   refused, the note names the refusal, its status and the head it left, and says the tree is kept as the child left
   it; the arm's own words for a tree nothing was written to stay for that case only;
4. nothing is discarded and nothing is retried. The work stays staged, exactly as `end-item` left it (issue #173), and
   the hook stays the project's decision.

## Why not the alternatives

- **Retry the commit without the hook** (`git commit --no-verify`): the hook is the project's policy, and a run that
  bypasses it commits what a person configured git to refuse. The item's own bound says the change does not make a
  refused commit succeed.
- **Discard the tree and record the item empty**: it destroys the work the child did and still names no cause.
- **Read the status only in the step** and leave the arm alone: the item's note would then blame the item for an empty
  tree beside a step that names the hook — the reader the note is written for is the one who does not see the step.

## The other two call sites, named and not touched

`end-item` is also called by the change child that stopped at the diff (`tools/loop/run.sh:1198`) and by the rework
worker (`tools/loop/run.sh:2359`), and both keep the same `|| true`. They are left as they stand: #1187 lifts this arm
into a `commit` phase and changes no behaviour there, so whichever lands second rebases the other's lines, and this
item's own bound is one call block. The measurement this change makes possible — a refusal named in the item's
record — is what makes either site's failure readable once #1187 reaches it.

## What the case pins

`run#aRefusedEndItemCommitIsNamedByTheRun` (`tools/loop/tests/cases/run-8.sh:1163`, dispatched from
`tools/loop/tests/loop-case-index.sh:727`) builds a project whose worker installs a `pre-commit` hook that exits 1
and whose stub report claims a close, so `end-item` is reached with work to commit and both of its commits are
refused. It asserts:

- the run's own step contains `end-item's commit was refused (status 2)` — the status `loop_die` exits with;
- the step names `the tree stands uncommitted at HEAD <12 hex> (base <12 hex>)`;
- `end-item returned` appears nowhere: no arm reports the refused commit as one the run made;
- the item's note carries `end-item's commit was refused`;
- `demo-fix.txt` is still in the worktree's status, so the work the hook refused is the tree's and not dropped;
- the project's own tree is clean, so the case leaves no dirt of its own.

The mutation `1264.1` (`tools/loop/tests/loop-mutations.sh`) restores the discarded status, and the case goes red on
the arm's own words — `reported success but the tree is still at the base commit` — which is what the change is for.
