# Design — A conflicting standing request is rebased at the item boundary before the ceiling is read

- LOOP-ROUTE: guidelines/Backlog.recipes.md §7d

## Root cause

`rebase_onto_base` (`tools/loop/leftovers.sh`) had a single caller, `open_pull_request`, so a standing request was
rebased only when it was created. `tools/loop/run.sh`'s item boundary called `poll.sh` and `loop_state tick`
without offering standing requests to the rebase; a landing on the base therefore left other open requests
`CONFLICTING` and the in-flight ceiling read them as unlandable forever.

## The single fix

`tools/loop/leftovers.sh` gains `rebase_conflicting_requests`: it reads the owner's login (`gh api user --jq .login`),
lists the owner's open requests (`gh pr list --json number,mergeable,headRefName,baseRefName,author`), and offers each
request the forge answers `CONFLICTING` to `rebase_onto_base`. A branch that already carries the base is skipped, so a
second call at the same boundary is a no-op. A forge that cannot answer writes nothing.

`tools/loop/run.sh` calls `rebase_conflicting_requests` before `poll.sh` and `loop_state tick` (the ceiling read),
except on a dry run. `tools/loop/prescreen.sh` calls it under the write guard before the candidate list, so the
pre-screen's branch-state read sees a branch the pass repaired; a dry run skips the pass and writes nothing.
`tools/loop/worktree.sh`'s `rebase-onto` now checks out the named standing branch in the run's worktree before
replaying and restores the previous head afterwards, because the worktree is not necessarily standing on the branch
the boundary is repairing.

## Blast radius

Four engine scripts (`leftovers.sh`, `worktree.sh`, `prescreen.sh`, `run.sh`), one shared-name row
(`rebase_conflicting_requests`), seven layout rows, two new shell cases (`run#...` and `prescreen#...`) with their
index arms, one mutation record (`1497.1`), and one paragraph in `guidelines/Backlog.recipes.md` section 7d. The
request-creation path is unchanged except that `rebase_onto_base`'s conflict record is written only when a report path
exists, so the pre-screen can call it without a report file.

## Rollback

Revert the change: remove `rebase_conflicting_requests` and its two call sites, revert `cmd_rebase_onto`'s checkout
and restore, remove the two cases, their index arms, mutation `1497.1`, and the guideline paragraph. No state or
on-disk format changes; a rebased branch is an ordinary git branch and `worktree.sh rebase-onto` remains the same
mechanical verb.

## Alternatives eliminated

- **Rebase only when `open_pull_request` runs** (rejected): that is the defect; a standing request created before
  the landing has no later request-creation call.
- **List requests from the tracker rather than the forge** (rejected): the forge is the only reader that answers
  `mergeable`; the tracker has no such field.
- **Rebase in the pre-screen only** (rejected): the item boundary after a landing also has to repair the standing
  requests before the tick reads the ceiling.
- **Republish and re-read the forge after the rebase** (rejected here): the sibling child of the parent owns
  republishing a clean rebase and recording its outcome; this child owns the offer, so it calls `rebase_onto_base`
  and leaves the branch's publication to that sibling.

## Open decisions

none
