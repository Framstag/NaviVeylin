#!/usr/bin/env bash
# close-arm.sh — the close phase's arm, sourced by the entry the way `review-arm.sh` and `gate-arm.sh` are.
#
# What lives here is what the *entry* does to put an item's work in the tree and to write the closure it leaves: the
# merge onto the base (issue #229), the release of the branch that merge consumed, and — in the unit beside this one —
# the closure's own prose and label projection.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"
# shellcheck source=tools/loop/leftovers.sh
source "$here/leftovers.sh"


# ── the merge onto the base (issue #229, lifted by #1299) ───────────────────────────────────────────────────
#
# A finished item is not closed until the fix is in the tree: the branch the run committed on is merged onto the base,
# and a merge the run cannot take leaves the item blocked with its branch rather than closing it on work nobody has.
# The branch is then the run's own leftover — the work is in the base — so it is released, and the deletion is git's
# safe one, which refuses a branch whose work is not in the base.
close_merge() { # <issue> <branch> → merges and releases; sets $merged_branch, $merged_commits and $merged_sha
  local issue="$1" branch="$2"
  merge_committed_branch "$issue" "$branch" || {
    block unmergeable "the branch $branch could not be merged onto the base, so the item is not closed on work that is not in the tree"
  }
  [ "$outcome" = "closed" ] || return 0
  bash "$LOOP_DIR/worktree.sh" release-branch "$branch" >&2 || true
  return 0
}
