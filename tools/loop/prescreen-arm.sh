#!/usr/bin/env bash
# prescreen-arm.sh — the entry's pre-screen arm: the item selection a run pays before its worktree exists — the
# dry-run switch the pre-screen is started with, the call itself, the adoption a previous attempt's branch owes, the
# base that adoption moves, and the refusal arms that end a run whose pre-screen reached no verdict (issue #1184, the
# pre-screen unit of #1164's chain).
#
# Fifth in the engine's order (`layout.tsv`): it reads `lib.sh` and `leftovers.sh`, and it ends a run through the
# entry's own `end_run`, `stop_run` and `escalate_prescreen_decisions`, which stay in `run.sh` because the entry is
# what decides how a run stops. A file that is only functions, so `phases.tsv` names it behind the two pre-screen rows
# and a case can call the arm without the entry paying a phase before it.
#
# The two `progress pre-screen` lines stay in the entry: the arm performs the phase and the entry reports it, which is
# the shape `phases.tsv` is read for (`phases_sites` scans the entry), so `pre_screen` streams the call and hands its
# status back, and `pre_screen_verdict` takes that status as its argument.
#
# Sourced by `run.sh`; the guard below makes a second read side-effect free.
[ -n "${LOOP_PRESCREEN_ARM_SH:-}" ] && return 0
LOOP_PRESCREEN_ARM_SH=1

# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/leftovers.sh
source "$here/leftovers.sh"

pre_screen() { # <the log the pre-screen's own output is kept in> → the pre-screen's exit status
  local prescreen_args log=$1 prescreen_status
  # A live change that lost its files is refused before the pre-screen reads anything (issue #1530): a
  # directory under the change family holding its `.openspec.yaml` and no other file has lost every artifact,
  # so the arm names it `change-empty=<path>` and returns LOOP_REFUSE instead of letting the run work on and
  # report ok. `archive` is not a live change.
  local family change_dir change_name other emptied=1
  family=$(loop_change_family)
  if [ -d "$LOOP_ROOT/$family" ]; then
    for change_dir in "$LOOP_ROOT/$family"/*/; do
      [ -d "$change_dir" ] && [ -f "$change_dir/.openspec.yaml" ] || continue
      change_name=$(basename "$change_dir")
      [ "$change_name" = "archive" ] && continue
      other=$(find "$change_dir" -type f ! -name '.openspec.yaml' -print -quit 2>/dev/null)
      if [ -z "$other" ]; then
        loop_emit change-empty change="$family/$change_name" --stderr
        emptied=0
      fi
    done
  fi
  [ "$emptied" -eq 0 ] && return "$LOOP_REFUSE"
  # A dry run writes no label (D6): the pre-screen's refusal labels are skipped on it, so "what would
  # happen" stays a statement about the run and not about the tracker.
  prescreen_args=()
  [ "$dry_run" -eq 0 ] || prescreen_args+=(--dry-run)
  # Streamed, not captured and replayed (issue #191): the text reaches the terminal while the call runs, and the
  # same bytes are kept for a path that has to read them afterwards instead of watching. `pipefail` inside the
  # subshell makes the pipeline's status the pre-screen's own, so the verdict below reads what it always read.
  prescreen_status=0
  (
    set -o pipefail
    bash "$LOOP_DIR/prescreen.sh" "${prescreen_args[@]}" 2>&1 | tee "$log"
  ) || prescreen_status=$?
  return "$prescreen_status"
}

pre_screen_boundary() { # <log> — the item boundary's reading: 0 when taken, the run stopped when it could not be
  local log=$1 prescreen_status=0
  pre_screen "$log" || prescreen_status=$?
  case "$prescreen_status" in
    # A taken reading that found nothing eligible is the pre-screen's own answer, not a failed reading.
    0|"$LOOP_STOP") return 0 ;;
  esac
  # A reading that could not be taken is not an empty queue (issue #1472): the queue the run holds is kept, the
  # failure and its status are recorded on the run, and the stop names the boundary rather than "queue empty".
  loop_state prescreen-failed "$prescreen_status" >/dev/null 2>&1 || true
  stop_run "the pre-screen at the item boundary ended with exit $prescreen_status — the reading could not be taken and the queue the run held is kept"
  return 1
}

pre_screen_verdict() { # <the pre-screen's exit status> → the adoption, the base it moves, or the exit the run owes
  local prescreen_status=$1
  # A previous attempt's branch is decided by what it carries *before* it is escalated as a decision: a finished
  # attempt is merged and its item closed, and only what is left is the owner's.
  adopt_finished_exclusions
  # The adoption ran in the loop above, so the base it recorded in the state file is the *new* one: the run's own
  # base variable is read here again, because a merge that landed before the worktree exists moves the base every
  # later item descends from — a stale base would put the merged change into the next item's diff.
  base=$(loop_state get run.base)
  # The pre-screen's own decision verdicts (a previous attempt's branch) reach the tracker here, so the
  # decision is visible before any item is picked — including when the run then finds nothing else to work.
  escalate_prescreen_decisions
  case "$prescreen_status" in
    0) ;;
    3)
      loop_emit nothing-eligible-queue
      end_run
      exit "$LOOP_OK"
      ;;
    *)
      # A pre-screen that could not reach a verdict ends the run, and the run says why. Without this arm's reason the
      # exit was bare: the lock came off through the EXIT trap while `run.stop` stayed empty, so the next reader was
      # told the process "is gone — it recorded no reason", which is the shape of a crash rather than of a refusal
      # (measured 2026-10-27: a run died 30 s in at exit 2 and the state blamed nobody).
      stop_run "the pre-screen ended with exit $prescreen_status before an item was picked — no work was started"
      exit "$prescreen_status"
      ;;
  esac

  if [ "$dry_run" -eq 1 ]; then
    loop_emit dry-run-head
    jq -r '.queue[] | "  rank \(.rank)\(if .pinned then " pinned" else "" end) · #\(.issue) [\(.class)/\(.category)] \(.title)"' "$LOOP_STATE_FILE"
    jq -r '.excluded[] | "  excluded #\(.issue) \(.verdict): \(.reason)"' "$LOOP_STATE_FILE"
    bash "$LOOP_DIR/report.sh"
    loop_emit dry-run-end
    exit "$LOOP_OK"
  fi
}
