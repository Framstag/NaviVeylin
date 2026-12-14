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
close_merge() { # <issue> <branch> [number] → lands through the forge; sets $merged_* from its merge
  local issue="$1" branch="$2" number="${3:-}"
  # The forge is the only road in (issue #1350): the run no longer merges its own branch into the base, because the
  # tree the base receives must be the tree the required check validated. A forge that will not merge is the item's
  # block, named with its branch — the refusal a merge the run could not take earned before. The run's own merge is
  # deliberately not kept as a fallback: a fallback is the bypass this change removes.
  if ! forge_merge_landing "$issue" "$number" "$branch"; then
    step_classify unmergeable close-merge branch="$branch"
    return 0
  fi
  [ "$outcome" = "closed" ] || return 0
  bash "$LOOP_DIR/worktree.sh" release-branch "$branch" "${forge_landing:-local}" >&2 || true
  return 0
}

# ── the forge's landing, beside the run's own (issue #1349) ───────────────────────────────────────────────────
#
# `main` is protected and requires the build's check (`tools/check-branch-protection.sh`), so a request onto it cannot
# merge while that check is red: the head CI validated is the one the merge takes. The step asks the forge to merge the
# request `open_pull_request` opened — on the number that step recorded — reads the merge commit the forge answers,
# fetches the base and compares the fetched tip with it. Neither a refusal nor a run that opened no request costs the
# item anything: the local landing already earned the closure, and which of the two landings the base carries is what
# the record says.
forge_merge_landing() { # <issue> <number> <branch> → 0 the base carries the forge's merge (sets $merged_*); 1 it does not
#   $forge_landing is `forge` on success and `local` on every refusal, which is the word the report prints.
  local issue="$1" number="$2" branch="${3:-}" base method commit
  forge_landing="local"
  case "$number" in
    ''|*[!0-9]*)
      # Nothing to ask the forge about: a run that was not asked for a request, or one whose opening left no number.
      loop_emit forge-merge-skipped issue="$issue" why=no-request
      return 1
      ;;
  esac
  base=$(loop_base_ref)
  method="${LOOP_PR_MERGE_METHOD:---squash}"
  if ! gh pr merge "$number" "$method" >/dev/null 2>&1; then
    loop_emit forge-merge-refused issue="$issue" number="$number" why=merge-refused
    return 1
  fi
  commit=$(gh pr view "$number" --json mergeCommit --jq '.mergeCommit.oid' 2>/dev/null)
  if [ -z "$commit" ] || [ "$commit" = "null" ]; then
    loop_emit forge-merge-refused issue="$issue" number="$number" why=no-commit
    return 1
  fi
  # The base is fetched into its remote-tracking ref by an explicit refspec: `git fetch origin <branch>` answers in
  # `FETCH_HEAD` alone, and the ref this compares is the one the branch's name maps to.
  if ! git -C "$LOOP_ROOT" fetch --quiet origin "+refs/heads/$base:refs/remotes/origin/$base" >/dev/null 2>&1; then
    loop_emit forge-merge-refused issue="$issue" number="$number" why=fetch-refused
    return 1
  fi
  if [ "$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "origin/$base" 2>/dev/null)" != "$commit" ]; then
    loop_emit pr-merged issue="$issue" number="$number" base="$base" commit="$commit" landing=local
    return 1
  fi
  forge_landing="forge"
  # The landing's own three, exactly as the run's own merge set them (#709): the closure's `--landed`, the report's
  # landings line and the branch release all read these, and the commit is the forge's merge, not this tree's.
  merged_branch="$branch"
  merged_sha="$commit"
  merged_commits=$(git -C "$LOOP_ROOT" rev-list --no-merges --abbrev-commit "${base}~1..${base}" 2>/dev/null \
    | paste -sd, -) || merged_commits=""
  # The local base descends from the forge's merge before the next item starts. It is fast-forwarded in the **project
  # tree**, which is the checkout that holds the base branch — `$worktree` is the item's own and is on the item's
  # branch, so a merge there would move the wrong ref (measured 2026-12-14: `git log main` was still the base after a
  # forge landing because this ran elsewhere).
  local project_root
  project_root=$(git -C "$worktree" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  project_root=$(dirname "$project_root")
  [ -n "$project_root" ] || project_root="$LOOP_ROOT"
  git -C "$project_root" merge --ff-only --quiet "$commit" >&2 2>/dev/null || true
  loop_state set-base "$commit" >/dev/null 2>&1 || true
  loop_emit pr-merged issue="$issue" number="$number" base="$base" commit="$commit" landing=forge
  return 0
}


# ── the closure a closed item leaves (issues #715, #811, #1140, #1085; #1300) ───────────────────────────────
#
# The closure names the evidence the item leaves (its own directory, the archived change, the gate XMLs, the merged
# branch and the commits), the reason it closed, the note the tracker carries, and the round the run's own bound
# ended — that last one because a bound is a fact about the reading and not a finding about the change, so a
# closure that keeps it out of the account is the record a person reads to learn the review never finished.
#
# A refusal that blocked nothing carries its notes into the tracker, in the closure comment and in the state: the
# round would otherwise have cost the item a decision and lost what the reviewer found (#1085). And the waiver a
# child recorded travels only when it recorded one — `--gate-waived` is refused beside a gate that passed (#811).
close_write_closure() { # reads the outcome, the change, the gate field, the merge and the round facts; sets
#   $closure and writes the state the closure carries.
  evidence_paths="$item_dir, $worktree/openspec/changes/archive/$change, ${gate_xmls:-no gate evidence}"
  [ -z "$merged_branch" ] || evidence_paths="$evidence_paths, merged $merged_branch (commits $merged_commits) onto the base"
  close_reason="${root_cause:-closed by the run}"
  note_field=""
  # …and the round the run's own bound ended is named in the closure it closed over (issue #1140): the reviewer's
  # bound is a fact about the reading, not a finding about the change, and a closure that keeps it out of its own
  # account is the record a person reads to learn the review never finished.
  if [ -n "$green_cut_note" ]; then
    note_field="$green_cut_note"
    close_reason="$close_reason

**The round's bound:** $green_cut_note"
  fi
  if [ -n "$review_notes_text" ]; then
    # A refusal that blocked nothing carries its notes into the tracker, in the closure comment and in the
    # state: the round would otherwise have cost the item a decision and lost what the reviewer found (#205).
    note_field="round $review_rounds, 0 blocking finding:\n$review_notes_text"
    close_reason="$close_reason

**Review notes** (recorded, not blocking):
$review_notes_text"
  fi
  close_args=("$issue" --reason "$close_reason" --evidence "$evidence_paths")
  # The commit the landing made, for the same reason (#715): `merged_sha` is the base re-read after the merge.
  [ -z "$merged_sha" ] || close_args+=(--landed "$merged_sha")
  if [ "$may_close" = "no" ]; then close_args+=(--no-close); fi
  if loop_labels close "${close_args[@]}"; then closure="$(if [ "$may_close" = yes ]; then printf yes; else printf skipped; fi)"; fi
  # The waiver travels only when the child recorded one: `--gate-waived` is refused beside a gate that passed,
  # so an arm that always passed it would refuse every green close (issue #811).
  waived_args=()
  [ -z "$gate_waived" ] || waived_args+=(--gate-waived "$gate_waived")
  [ -z "$gate_waived_suite" ] || waived_args+=(--gate-waived-suite "$gate_waived_suite")
  loop_state done "$issue" --result done --verdict closed --change "$change" \
    --wall "$wall" --pi-exit "$worker_exit" --rounds "$review_rounds" --gate "$gate_field" \
    ${waived_args[@]+"${waived_args[@]}"} ${attribution_args[@]+"${attribution_args[@]}"} \
    --closed "$closure" --root-cause "$root_cause" --red-test "$red_test" \
    --merged-branch "$merged_branch" --merged-commits "$merged_commits" --merged-sha "$merged_sha" \
    --events "$events_file" --note "$note_field" --review-verdict "$review_verdict" \
    --route-divergence "$route_divergence" \
    --review-input "$review_input_cut_scale" --review-restart "$review_restart_line" >/dev/null
  score_landings
return 0
}
