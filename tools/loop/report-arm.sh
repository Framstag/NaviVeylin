#!/usr/bin/env bash
# report-arm.sh — the run's own record, the last phase and the cheapest (issue #1192).
#
# Sourced by the entry the way the other arms are. What lives here is what the run does when it ends: the report a
# caller reads (the state, the items, the totals — `report.sh` composes it from the state the run wrote as it went),
# the kept worktree, and the sweep of the branches the base already holds. The state write itself is the `loop_state`
# calls the run makes at every boundary; this arm is the last one, and it reads what they left rather than writing.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"

run_report_arm() {
  bash "$LOOP_DIR/report.sh"
  if [ "$clean_worktree" -eq 1 ]; then
    bash "$LOOP_DIR/worktree.sh" remove || true
  elif [ -n "${worktree:-}" ] && [ -d "$worktree" ]; then
    if [ "$reset_worktree" -eq 0 ]; then
      bash "$LOOP_DIR/worktree.sh" strip-scratch || true
    fi
    loop_emit worktree-kept worktree="$worktree"
  fi
  # The branches the loop made are the run's leftovers too, and the next reader should not have to run a command
  # to learn which are dead refs (issue #239): the run sweeps the ones whose patches the base already holds. It
  # runs after the worktree step, so `--clean-worktree` also releases the branch that tree held, and it is skipped
  # for a dry run and for a run that ended before the pre-screen (a budget of zero items writes nothing, so it
  # sweeps nothing either). A branch that still carries work, a branch a worktree holds, and a branch whose change
  # a reviewer refused are the sweep's refusals, not its work.
  if [ "$dry_run" -eq 0 ] && [ -n "${stage_dir:-}" ]; then
    bash "$LOOP_DIR/worktree.sh" prune-landed --apply || true
  fi
}
