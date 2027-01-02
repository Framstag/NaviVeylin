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
  local issue="$1" branch="$2" number="${3:-}" difference
  local diff_args=()
  # The forge is the only road in (issue #1350): the run no longer merges its own branch into the base, because the
  # tree the base receives must be the tree the required check validated. A forge that will not merge is the item's
  # block, named with its branch — the refusal a merge the run could not take earned before. The run's own merge is
  # deliberately not kept as a fallback: a fallback is the bypass this change removes.
  # The difference the landing goes over is recorded whichever road lands the item (issue #862): the record used to be
  # `merge-item`'s own line, and the forge lands nothing in this tree, so the run reads the difference here — with the
  # same function the local merge called — and writes what it read. A tree that refuses the reading is the item's
  # block, as a merge it could not take always was.
  landing_difference
  diff_args=()
  [ -z "$landing_write_decides" ] || diff_args+=(--outside-write-decides "$landing_write_decides")
  [ -z "$landing_write_note" ] || diff_args+=(--outside-write-note "$landing_write_note")
  [ -z "$landing_write_paths" ] || diff_args+=(--outside-write-recorded "$landing_write_paths")
  if ! difference=$(bash "$LOOP_DIR/worktree.sh" landing-difference "$issue" ${diff_args[@]+"${diff_args[@]}"} 2>&1); then
    relay --stderr "$difference"
    # A refusal whose only cause is this tree's own dirt is not the forge's answer (issues #1576, #1574): the item's branch
    # is published, so a later pass takes the landing once the tree is clean, and the answer a person would give
    # ("continue") is what that pass does by itself. Recorded as a cut with the class and the refusal's text, never as a
    # block: a block is a decision slot, and three published branches spent one on 2026-12-20 that way — #1511, #1491 and
    # #1496, each with its own request open. Every other refusal stays `unmergeable` and stays a block.
    case "$difference" in
      *"the project tree is not clean"*)
        outcome="cut"; stop_reason="unmergeable"
        blocked_reason="the landing refused over the project tree's own dirt — $(printf '%s\n' "$difference" | sed -n '2p' | cut -c1-120)"
        return 0 ;;
    esac
    step_classify unmergeable close-merge branch="$branch"
    return 0
  fi
  [ -z "$difference" ] || relay "$difference"
  difference=$(printf '%s\n' "$difference" | sed -n 's/^LOOP-OUTSIDE-WRITE: //p' | head -1)
  if [ -n "$difference" ]; then
    loop_state step A --name outside-write-landing --status ok --note "$difference" >/dev/null 2>&1 || true
  fi
  forge_merge_landing "$issue" "$number" "$branch"
  landing_rc=$?
  if [ "$landing_rc" -eq 2 ]; then
    # A required check is still running (#1499): the closure the item earned stands, the request stays open and the
    # record names it, and the branch is not released — the forge will take it when its own check finishes. The three
    # fields the closure writes are set here and read by `close_write_closure` (#1500), so the boundary's re-read
    # selects on `landed.state` instead of parsing the note's sentence.
    forge_landing="request-open"
    landing_state="request-open"
    landing_request="$number"
    landing_check="${forge_merge_pending_check:-}"
    landing_branch="$branch"
    loop_state step A --name landing-pending --status ok \
      --note "landed: request-open — request #$number is open and waits on ${forge_merge_pending_check:-a required check}" >/dev/null 2>&1 || true
    return 0
  fi
  if [ "$landing_rc" -ne 0 ]; then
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
# ── the forge's answer, asked more than once (issues #1353, #1419) ─────────────────────────────────────────
#
# A request opened a second ago has no check reported yet and **no mergeability computed**: `gh pr view` answers
# `mergeable: UNKNOWN` until GitHub has read the branch, and a merge asked in that state is refused whatever the
# checks say. Two runs of 2026-12-16 stopped on `LOOP_MAX_IN_FLIGHT` with four requests that were `MERGEABLE` a second
# after the arm read them (measured on #1420, #1418, #1416 and #1400 — all four `MERGEABLE`, all four counted against
# the ceiling as unlanded). So the wait is on the **reading**, not on the merge: nothing is asked until the forge has
# answered `mergeable`, and the merge itself then keeps the retry of #1353. Both are the key's,
# `LOOP_PR_MERGE_WAIT_SECONDS=0` is the shape before either (one read, one ask, the refusal is the item's block).
forge_merge_ready() { # <number> <deadline_ms> <wait_s> → 0 the forge has answered its mergeability
  local number="$1" deadline_ms="$2" wait_s="$3" reading
  while :; do
    reading=$(gh pr view "$number" --json mergeable --jq '.mergeable' 2>/dev/null)
    case "$reading" in
      UNKNOWN|'') ;;
      *) return 0 ;;
    esac
    # A project that records no wait asks at once, as it did before this function existed.
    [ "$wait_s" -gt 0 ] || return 1
    [ "$(loop_now_ms)" -lt "$deadline_ms" ] || return 1
    sleep 5
  done
}

forge_merge_asked() { # <number> <method> → 0 the forge took it, 1 it would not, 2 a required check is still running
  local number="$1" method="$2" wait_s deadline_ms
  wait_s=$(loop_conf_value LOOP_PR_MERGE_WAIT_SECONDS)
  case "$wait_s" in ''|*[!0-9]*) wait_s=0 ;; esac
  deadline_ms=$(( $(loop_now_ms) + wait_s * 1000 ))
  # A mergeability GitHub has not computed is not a refusal (issue #1419): read until it has one, then ask.
  forge_merge_ready "$number" "$deadline_ms" "$wait_s" || {
    [ "$wait_s" -gt 0 ] || true
  }
  while :; do
    # A required check that is still running is not the item's block (#1499). The forge refuses a merge while one is
    # pending exactly as it refuses a conflicting base, and the arm read both as `merge-refused`: on 2026-12-18 four
    # items ended blocked with their work finished and a request open (`#1427`, `#1432`, `#1467`, `#1443`), and
    # `#1468` — later merged by hand — read `BLOCKED` with every loop check green and only the APK build running.
    # The pending state is answered as its own outcome so the caller can record it instead of the item's verdict.
    if forge_merge_pending "$number"; then
      forge_merge_pending_check=$forge_pending_check
      return 2
    fi
    gh pr merge "$number" "$method" >/dev/null 2>&1 && return 0
    [ "$wait_s" -gt 0 ] || return 1
    [ "$(loop_now_ms)" -lt "$deadline_ms" ] || return 1
    sleep 15
  done
}

# The third state the forge answers with (#1498, #1499): `BLOCKED` while a **required** check has not finished. It is not
# a refusal — nothing about the work is wrong — and it is not `UNKNOWN`, which is a field the forge has not computed
# (#1419). The reading is the request's own roll-up: a check whose `conclusion` is empty is still running, and one that
# failed is a refusal the caller keeps. `forge_pending_check` names the first still-running check, for the record.
forge_merge_pending() { # <number> → 0 a required check is still running (sets $forge_pending_check), 1 it is not
  local number="$1" state pending
  forge_pending_check=""
  state=$(gh pr view "$number" --json mergeStateStatus --jq '.mergeStateStatus' 2>/dev/null)
  [ "$state" = "BLOCKED" ] || return 1
  pending=$(gh pr view "$number" --json statusCheckRollup \
    --jq '[.statusCheckRollup[]? | select((.conclusion // "") == "" or .conclusion == "PENDING") | .name] | join(",")' \
    2>/dev/null)
  [ -n "$pending" ] || return 1
  forge_pending_check="$pending"
  return 0
}

forge_merge_landing() { # <issue> <number> <branch> → 0 the base carries the forge's merge (sets $merged_*); 1 it does not
#   $forge_landing is `forge` on success and `local` on every refusal, which is the word the report prints.
  local issue="$1" number="$2" branch="${3:-}" base_ref method commit
  forge_landing="local"
  forge_merge_reason=""
  case "$number" in
    ''|*[!0-9]*)
      # Nothing to ask the forge about: a run that was not asked for a request, or one whose opening left no number.
      loop_emit forge-merge-skipped issue="$issue" why=no-request
      return 1
      ;;
  esac
  base_ref=$(loop_base_ref)
  method="${LOOP_PR_MERGE_METHOD:---squash}"
  forge_merge_asked "$number" "$method"
  case $? in
    0) : ;;
    2)
      # The work is finished and its request is open; the forge's own check is what has not finished. Nothing about the
      # item is wrong, so it is neither landed nor blocked: the record carries the request and the check (#1499).
      forge_landing="request-open"
      loop_emit forge-merge-pending issue="$issue" number="$number" check="${forge_merge_pending_check:-}"
      return 2
      ;;
    *)
      loop_emit forge-merge-refused issue="$issue" number="$number" why=merge-refused
      forge_merge_reason="merge-refused"
      # The record a refused landing leaves (issue #883), now that the forge is the only arm that can refuse one: the
      # branch the base would not take, and no paths — a forge refuses a request, it does not name a porcelain's.
      merge_refused_branch="$branch"
      merge_refused_paths=()
      return 1
      ;;
  esac
  commit=$(gh pr view "$number" --json mergeCommit --jq '.mergeCommit.oid' 2>/dev/null)
  if [ -z "$commit" ] || [ "$commit" = "null" ]; then
    loop_emit forge-merge-refused issue="$issue" number="$number" why=no-commit
    forge_merge_reason="no-commit"
    return 1
  fi
  # The base is fetched into its remote-tracking ref by an explicit refspec: `git fetch origin <branch>` answers in
  # `FETCH_HEAD` alone, and the ref this compares is the one the branch's name maps to.
  if ! git -C "$LOOP_ROOT" fetch --quiet origin "+refs/heads/$base_ref:refs/remotes/origin/$base_ref" >/dev/null 2>&1; then
    loop_emit forge-merge-refused issue="$issue" number="$number" why=fetch-refused
    forge_merge_reason="fetch-refused"
    return 1
  fi
  if [ "$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "origin/$base_ref" 2>/dev/null)" != "$commit" ]; then
    loop_emit pr-merged issue="$issue" number="$number" base="$base_ref" commit="$commit" landing=local
    forge_merge_reason="base-mismatch"
    return 1
  fi
  forge_landing="forge"
  # The landing's own three, exactly as the run's own merge set them (#709): the closure's `--landed`, the report's
  # landings line and the branch release all read these, and the commit is the forge's merge, not this tree's.
  merged_branch="$branch"
  merged_sha="$commit"
  # The commits the landing carried, read from **the commit the forge answered** and not from the local base: the base
  # this tree holds is still the pre-merge tip, because the fast-forward below has not run yet (measured 2026-12-14:
  # `merged.commits` came back empty and the closure's `merged <branch> (commits ) onto the base` named nothing).
  # A squash landing is the one commit it made; a merge landing is the head's own commits, the ones the base gained.
  if [ "$(git -C "$LOOP_ROOT" rev-list --parents -n 1 "$commit" 2>/dev/null | wc -w)" -ge 3 ]; then
    merged_commits=$(git -C "$LOOP_ROOT" rev-list --reverse --no-merges --abbrev-commit "${commit}^1..${commit}^2" 2>/dev/null \
      | paste -sd, -) || merged_commits=""
  else
    merged_commits=$(git -C "$LOOP_ROOT" rev-list --no-merges --abbrev-commit "${commit}~1..${commit}" 2>/dev/null \
      | paste -sd, -) || merged_commits=""
  fi
  # The local base descends from the forge's merge before the next item starts. It is fast-forwarded in the **project
  # tree**, which is the checkout that holds the base branch — `$worktree` is the item's own and is on the item's
  # branch, so a merge there would move the wrong ref (measured 2026-12-14: `git log main` was still the base after a
  # forge landing because this ran elsewhere).
  local project_root
  project_root=$(git -C "$worktree" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
  project_root=$(dirname "$project_root")
  [ -n "$project_root" ] || project_root="$LOOP_ROOT"
  if ! git -C "$project_root" merge --ff-only --quiet "$commit" >/dev/null 2>&1; then
    # The forge merged, and this tree could not follow it: the run's base and the forge's disagree, so the item is not
    # closed on work the tree it will build on does not carry — the class a landing it cannot take has always had.
    loop_emit pr-merged issue="$issue" number="$number" base="$base_ref" commit="$commit" landing=local
    forge_merge_reason="base-not-fast-forwarded"
    return 1
  fi
  # The base the next item is cut from, and the one every later prompt names: `base` is a global and deliberately not
  # local (issue #252) — the local merge assigned it here, and this landing took that merge's place, so it assigns it
  # too. Without it the second item's prompt was rendered with the run's *start* commit while the record had advanced,
  # which is the regression `run#theBaseAdvancesWithEveryMerge` measures.
  base="$commit"
  loop_state set-base "$commit" >/dev/null 2>&1 || true
  loop_emit pr-merged issue="$issue" number="$number" base="$base_ref" commit="$commit" landing=forge
  return 0
}

# A request the close arm recorded open is answered again (issue #1507): the pending landing belongs to the forge,
# and the run's record must not leave it for a person. Every item whose `landed.state` is `request-open` is asked
# again through `forge_merge_landing`, which records `pr-merged` or `forge-merge-refused`, and a still-pending
# answer counts one pass; after `LOOP_REQUEST_OPEN_MAX_PASSES` passes the request is not asked again and the report
# names it.
resume_request_open_landings() { # answers every recorded-open request again and records its outcome
  [ "${dry_run:-0}" -eq 0 ] || return 0
  local max_passes issue request check branch passes root_cause change rc
  max_passes=$(loop_conf_value LOOP_REQUEST_OPEN_MAX_PASSES)
  case "$max_passes" in ''|*[!0-9]*) max_passes=3 ;; esac
  [ -n "${LOOP_STATE_FILE:-}" ] && [ -r "$LOOP_STATE_FILE" ] || return 0
  while IFS=$'\x1f' read -r issue request check branch passes root_cause change; do
    [ -n "$issue" ] || continue
    case "$request" in ''|*[!0-9]*) continue ;; esac
    case "$passes" in ''|*[!0-9]*) passes=0 ;; esac
    [ "$passes" -lt "$max_passes" ] || continue
    if [ -z "$branch" ]; then
      branch=$(gh pr view "$request" --json headRefName --jq '.headRefName' 2>/dev/null || true)
    fi
    forge_merge_landing "$issue" "$request" "$branch"
    rc=$?
    if [ "$rc" -eq 0 ]; then
      local closure="skipped" close_args=()
      close_args=("$issue" --reason "${root_cause:-closed by the run}" \
        --evidence "request #$request landed as ${merged_sha:-} by the resumed close arm${change:+, change $change}")
      [ -z "${merged_sha:-}" ] || close_args+=(--landed "$merged_sha")
      [ "${may_close:-yes}" = yes ] || close_args+=(--no-close)
      if loop_labels close "${close_args[@]}" >&2; then
        if [ "${may_close:-yes}" = yes ]; then closure="yes"; fi
      fi
      bash "$LOOP_DIR/worktree.sh" release-branch "$branch" "${forge_landing:-forge}" >&2 || true
      loop_state landing-result "$issue" --state pr-merged --request "$request" \
        --check "$check" --branch "$branch" --passes 0 --commit "${merged_sha:-}" --closed "$closure" \
        --merged-branch "${merged_branch:-}" --merged-commits "${merged_commits:-}" \
        --merged-evidence "request #$request landed as ${merged_sha:-} by the resumed close arm" >/dev/null 2>&1 || true
      loop_emit item-closed issue="$issue" result=closed branch="${merged_branch:-$branch}" rounds=0 || true
    elif [ "$rc" -eq 2 ]; then
      passes=$((passes + 1))
      [ -z "${forge_merge_pending_check:-}" ] || check="$forge_merge_pending_check"
      loop_state landing-result "$issue" --state request-open --request "$request" \
        --check "$check" --branch "$branch" --passes "$passes" >/dev/null 2>&1 || true
    else
      loop_state landing-result "$issue" --state forge-merge-refused --request "$request" \
        --check "$check" --branch "$branch" --passes 0 --reason "${forge_merge_reason:-merge-refused}" \
        >/dev/null 2>&1 || true
    fi
  done < <(jq -r '
    .items[]? | select((.landed.state // "") == "request-open")
    | [((.issue // "") | tostring), ((.landed.request // "") | tostring),
       ((.landed.check // "") | tostring | gsub("[\t\r\n]"; " ")),
       ((.landed.branch // "") | tostring | gsub("[\t\r\n]"; " ")),
       ((.landed.passes // 0) | tostring),
       ((.metrics.rootCause // "") | tostring | gsub("[\t\r\n]"; " ")),
       ((.change // "") | tostring | gsub("[\t\r\n]"; " "))] | join("\u001f")' "$LOOP_STATE_FILE" 2>/dev/null)
  return 0
}


# The boundary lands what the forge has already judged (issue #1553). A request reading CLEAN is the forge's own
# statement that the head is mergeable **and carries the base** — a branch behind it reads BEHIND, and one held by a
# required check reads BLOCKED — so there is nothing left for the run to work out and everything to lose by waiting.
# Measured 2026-12-20: request #1550 read CLEAN at 14:14 and was still unmerged at 15:06, across three boundary passes,
# because the boundary's rebase pass (`leftovers.sh`) acts on `CONFLICTING` alone and both landing paths (`close_merge`,
# the adoption) are local: neither looks at a request the forge has already judged. The landing is this file's own
# (`forge_merge_landing`: the profile's method, the merge commit the forge answers, the base fetched and advanced
# here), and the closure is the one the tracker reads, carrying that commit as its evidence.
land_clean_request() { # <issue> <number> <branch> → 0 landed and the item closed, 1 this arm did not land it
  local issue="$1" number="$2" branch="${3:-}" close_args=()
  forge_merge_landing "$issue" "$number" "$branch"
  case "$?" in
    0) ;;
    *)
      # A refusal, and a required check the forge has not finished, are both "not ours to land yet": the request stays
      # open exactly as it stood and the next boundary reads it again. Nothing is written on the item either way.
      return 1
      ;;
  esac
  close_args=("$issue" --reason "the boundary landed the item's standing request" \
    --evidence "request #$number merged as $merged_sha${branch:+ on $branch}${merged_commits:+ (commits $merged_commits)}" \
    --landed "$merged_sha")
  # `--may-close no` keeps the item open and still posts the comment, the rule every closure keeps (D8).
  [ "$may_close" != "no" ] || close_args+=(--no-close)
  loop_labels close "${close_args[@]}" >&2 ||
    loop_note "landing: request #$number is merged as $merged_sha but #$issue was not closed on the tracker"
  loop_state step A --name landing-clean --status ok \
    --note "request #$number ($branch) merged as $merged_sha, and #$issue closed on it" >/dev/null 2>&1 || true
  return 0
}

# The pass itself: the owner's own open requests, one read, each one the forge can take now — a request whose merge
# state is CLEAN — and each one the forge has not judged yet (`mergeable` UNKNOWN) handed to the landing (issues #1553,
# #1491). #1553 handed the CLEAN requests alone, which dropped every request the forge had not judged yet before the
# arm's own mergeability wait could read it (issue #1419); the pass now reads `mergeable` beside the merge state and
# hands the unjudged ones too, so an UNKNOWN reading reaches `forge_merge_ready` instead of sitting out the run. A
# request the forge answers `CONFLICTING` is the rebase pass's, and a request it answers `MERGEABLE` is a request whose
# head the run has not published — the run asks the forge about a branch it can see, so a request whose head is
# nowhere is left exactly as it stands (the standing branch the base moved under is the rebase pass's own case). A
# request authored by someone else is left as it stands too; `state` is read rather than assumed, because a request
# this arm has already landed answers MERGED and is not landed a second time.
land_clean_requests() { # → 0, the owner's clean standing requests landed and their items closed
  local login prs number branch issue dropped=0 merged base_ref project_root origin_base commit close_args=()
  login=$(gh api user --jq .login 2>/dev/null) || return 0
  [ -n "$login" ] || return 0
  prs=$(gh pr list --limit 100 --json number,state,mergeStateStatus,mergeable,headRefName,author 2>/dev/null) || return 0
  printf '%s\n' "$prs" | jq -e 'type == "array"' >/dev/null 2>&1 || return 0
  # A request whose item is CLOSED holds nothing this loop still owes (measured 2026-12-23: #1567 for #1490 and #1508 for #1493
  # stood open in a pipe of eighteen, and the boundary rebased them at every pass). The item closed because its change landed
  # through another request — the squash took the branch's work — or because a person abandoned it; either way the request has
  # no reason to stand, and its place in the pipe is one the loop pays for at every boundary. Only the *item* is asked, once per
  # request, and only when the branch names one: a branch that names no item is not this rule's business.
  while IFS=$'\t' read -r number branch issue; do
    [ -n "$number" ] && [ -n "$branch" ] && [ -n "$issue" ] || continue
    [ "$(gh issue view "$issue" --json state --jq .state 2>/dev/null || true)" = "CLOSED" ] || continue
    gh pr close "$number" --comment "the item this branch names (#$issue) is closed, so the request holds nothing the loop still owes — it is closed to keep the pipe honest" >/dev/null 2>&1 || continue
    dropped=$((dropped + 1))
  done < <(printf '%s\n' "$prs" | jq -r --arg login "$login" '
    .[]
    | select((.state // "OPEN") == "OPEN")
    | select((.author.login // "") == $login)
    | [.number, .headRefName, ((.headRefName // "") | [scan("[0-9]+")] | .[0] // "")] | @tsv' 2>/dev/null)
  [ "$dropped" -eq 0 ] || loop_emit requests-settled count="$dropped"
  while IFS=$'\t' read -r number branch; do
    [ -n "$number" ] && [ -n "$branch" ] || continue
    issue=$(printf '%s\n' "$branch" | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')
    [ -n "$issue" ] || issue="$number"
    land_clean_request "$issue" "$number" "$branch" || true
  done < <(printf '%s\n' "$prs" | jq -r --arg login "$login" '
    .[]
    | select((.state // "OPEN") == "OPEN")
    | select((.mergeStateStatus // "") == "CLEAN" or (.mergeable // "UNKNOWN") == "UNKNOWN")
    | select((.author.login // "") == $login)
    | [.number, .headRefName] | @tsv' 2>/dev/null)
  # A request the forge merged outside the loop is a finished item nothing else reads back (issue #1551): the branch
  # is gone from the local set and the run's own close runs only after its own landing. The boundary reads the owner's
  # merged requests and closes the item each branch names on the forge's merge commit, when that item is open and the
  # commit is an ancestor of the base; the closure is the same shape the local landing writes, so `loop_labels close`
  # answers both, and the base is fast-forwarded to the fetched tip that carries the commit before the closure.
  base_ref=$(loop_base_ref)
  project_root=$(loop_main_worktree "$LOOP_ROOT" 2>/dev/null || true)
  [ -n "$project_root" ] || project_root="$LOOP_ROOT"
  git -C "$LOOP_ROOT" fetch --quiet origin "+refs/heads/$base_ref:refs/remotes/origin/$base_ref" >/dev/null 2>&1 || true
  origin_base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "origin/$base_ref" 2>/dev/null || true)
  [ -n "$origin_base" ] || origin_base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$base_ref^{commit}" 2>/dev/null || true)
  merged=$(gh pr list --state merged --limit 100 --json number,state,headRefName,mergeCommit,author 2>/dev/null) || merged=""
  printf '%s\n' "$merged" | jq -e 'type == "array"' >/dev/null 2>&1 || merged="[]"
  while IFS=$'\t' read -r number branch commit; do
    [ -n "$number" ] && [ -n "$branch" ] && [ -n "$commit" ] || continue
    issue=$(printf '%s\n' "$branch" | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')
    [ -n "$issue" ] || continue
    [ "$(gh issue view "$issue" --json state --jq .state 2>/dev/null || true)" = "OPEN" ] || continue
    [ -n "$origin_base" ] || continue
    git -C "$LOOP_ROOT" merge-base --is-ancestor "$commit" "$origin_base" >/dev/null 2>&1 || continue
    git -C "$project_root" merge --ff-only --quiet "$origin_base" >/dev/null 2>&1 || continue
    base="$origin_base"
    loop_state set-base "$origin_base" >/dev/null 2>&1 || true
    close_args=("$issue" --reason "the forge merged the item's request outside the run" \
      --evidence "request #$number merged as $commit${branch:+ on $branch}" \
      --landed "$commit")
    [ "$may_close" != "no" ] || close_args+=(--no-close)
    loop_labels close "${close_args[@]}" >&2 ||
      loop_note "landing: request #$number is merged as $commit but #$issue was not closed on the tracker"
    loop_state step A --name landing-merged --status ok \
      --note "request #$number ($branch) merged as $commit, and #$issue closed on it" >/dev/null 2>&1 || true
  done < <(printf '%s\n' "$merged" | jq -r --arg login "$login" '
    .[]
    | select((.state // "") == "MERGED")
    | select((.author.login // "") == $login)
    | select((.mergeCommit.oid // "") != "")
    | [.number, .headRefName, .mergeCommit.oid] | @tsv' 2>/dev/null)
  return 0
}

# An item whose work reached the base and which no arm closed (issues #1496 and #1532, measured 2026-12-25): its
# branch is contained in the base, so the item is settled work — and an open item is work the run takes again.
# #1496 was continued by a child that morning while `git merge-base --is-ancestor` said its branch was in `main`;
# #1532 was parked as a decision ("Already fixed — landed in b6663f3") with its request merged the day before.
# Both are the same shape: the arm that lands is not always the arm that closes, and nothing sweeps up behind it.
#
# The test is containment of *every* ref that names the item, not one of them: a local branch a rebase has reset
# reads contained while the remote still carries the attempt (#1662, same morning: local 0 ahead,
# `origin/fix/issue-1662-…` 3 ahead), and closing on that would close an item with work in flight. A leftover a
# bound-ended child left under `loop/leftover/issue-<n>-*` names the item too and is counted the same way.
#
# The evidence is the commits the base already holds for it, which is what a landing writes: the run does not
# claim a merge it cannot point at.
close_settled_items() { # → 0; prints each item it closed
  local base refs n all settled landing landed evidence br landed_issues
  [ "$may_close" != "no" ] || return 0
  base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$(loop_base_ref)" 2>/dev/null) || return 0
  case "$base" in [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]*) ;; *) return 0 ;; esac
  refs=$(git -C "$LOOP_ROOT" for-each-ref --format='%(refname:short)' \
    'refs/heads/fix/issue-*' 'refs/remotes/origin/fix/issue-*' 'refs/heads/loop/leftover/issue-*' 2>/dev/null) || return 0
  # An item whose branch was deleted after its merge names itself in no ref at all, and the landing commit is then
  # the only witness: every commit this engine lands is titled `loop: fix/issue-<n>-…` (#1532's is `b6663f308 loop:
  # fix/issue-1532-the-dirty-tree-guard… (#1589)`), so the subjects in the base are read once and the items they
  # name join the candidates.
  landed_issues=$(git -C "$LOOP_ROOT" log --format='%s' -n 3000 "$base" 2>/dev/null |
    grep -oE 'fix/issue-[0-9]+-' | grep -oE '[0-9]+' | sort -un || true)
  for n in $( { printf '%s\n' "$refs" | sed -n 's/.*issue-\([0-9][0-9]*\)-.*/\1/p'; printf '%s\n' "$landed_issues"; } |
               grep -E '^[0-9]+$' | sort -un); do
    all=$(printf '%s\n' "$refs" | grep -E "issue-$n-" || true)
    settled=yes
    landed=""
    if [ -n "$all" ]; then
      while IFS= read -r br; do
        [ -n "$br" ] || continue
        if git -C "$LOOP_ROOT" merge-base --is-ancestor "$br" "$base" 2>/dev/null; then
          [ -n "$landed" ] || landed=$(git -C "$LOOP_ROOT" rev-parse --short "$br" 2>/dev/null || true)
        else
          settled=no
        fi
      done <<< "$all"
    fi
    [ "$settled" = yes ] || continue
    # **A contained ref is not a landing** (measured 2026-12-25): five items — #1348 #1558 #1561 #1562 #1662 — were
    # closed because the branch naming them was an ancestor of the base, and every one of those branches had been
    # rebased to the base's own tip and carried nothing. Containment is only the veto above (a ref that still carries
    # work keeps the item open); the witness is a commit the base holds whose **subject** names the item — the landing
    # shape `loop: fix/issue-<n>-…` — and an item with none stays open whatever its refs say.
    #
    # The subject and not the message: `git log --grep` reads the body too, and it read the sweep's own commit as the
    # landing for #1532 because that commit's prose quotes `fix/issue-1532-the-dirty-tree-guard…` (#1589's subject)
    # while explaining the rule. A closure whose evidence is a commit that merely talks about the item is the same
    # error as a closure whose evidence is the base itself.
    witness=$(git -C "$LOOP_ROOT" log --format='%h %s' -n 800 "$base" 2>/dev/null |
      grep -E "^[0-9a-f]+ (loop: )?fix/issue-$n-[^ ]*" | head -1)
    if [ -n "$witness" ]; then
      evidence=$witness
      landed=${witness%% *}
    elif printf '%s\n' "$landed_issues" | grep -qx "$n"; then
      evidence="$landed is in $base"
    else
      continue
    fi
    [ -n "$landed" ] || continue
    # The run's own item is never settled: a child is working it, and its branch is the base's child, not an
    # ancestor of it. Read from the run's own record, so a sweep in one slot never closes what the other works.
    [ "$n" != "$(loop_state get current.issue 2>/dev/null || true)" ] || continue
    [ "$(gh issue view "$n" --json state --jq .state 2>/dev/null || true)" = "OPEN" ] || continue
    if loop_labels close "$n" --reason "the work this item names is already in the base" \
         --evidence "every branch naming it is contained in $base, and the base holds $evidence" \
         --landed "$landed" >&2; then
      # The row's four fields, not a fifth: `settled` was never declared on `item-closed`, so this emit recorded
      # nothing — and it was missing `branch` and `rounds` as well, which is why the vocabulary guard beside it now
      # reads the two declarations against each other (`driver`, issue #1844).
      loop_emit item-closed issue="$n" result=closed branch="${evidence%% *}" rounds=0
    else
      loop_note "settled: #$n carries work the base holds and the tracker refused its closure"
    fi
  done
  # …and a closure the run's own record claims while no commit backs it is named, not left invisible (issue #1655):
  # measured 2026-12-25, slot 2 recorded #1655 as `done/closed` with no commit of any kind while the tracker still
  # read OPEN. The sweep cannot close it — the base holds nothing — so what a reader can act on is the sentence.
  if [ -n "${LOOP_STATE_FILE:-}" ] && [ -r "$LOOP_STATE_FILE" ]; then
    jq -r '.items[]? | select((.verdict // "") == "closed") | select(((.merged.sha // "") | length) == 0) | .issue' \
      "$LOOP_STATE_FILE" 2>/dev/null | while IFS= read -r n; do
      [ -n "$n" ] || continue
      [ "$(gh issue view "$n" --json state --jq .state 2>/dev/null || true)" = "OPEN" ] || continue
      loop_note "settled: #$n is recorded as closed and nothing in the base backs it — the tracker still holds it open, so it is work again"
    done
  fi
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
  # A request waiting on its required check is not a closure: the item keeps its in-progress mark and its branch,
  # and the record `done` writes below carries `landed: request-open` with the request's number for the pre-screen
  # to offer to the boundary (issue #1485). Closing it here would unmark the work the forge has still to take.
  if [ "${landing_state:-}" = "request-open" ]; then
    closure="skipped"
  else
    close_args=("$issue" --reason "$close_reason" --evidence "$evidence_paths")
    # The commit the landing made, for the same reason (#715): `merged_sha` is the base re-read after the merge.
    [ -z "$merged_sha" ] || close_args+=(--landed "$merged_sha")
    if [ "$may_close" = "no" ]; then close_args+=(--no-close); fi
    if loop_labels close "${close_args[@]}"; then closure="$(if [ "$may_close" = yes ]; then printf yes; else printf skipped; fi)"; fi
  fi
  # The waiver travels only when the child recorded one: `--gate-waived` is refused beside a gate that passed,
  # so an arm that always passed it would refuse every green close (issue #811).
  waived_args=()
  [ -z "$gate_waived" ] || waived_args+=(--gate-waived "$gate_waived")
  [ -z "$gate_waived_suite" ] || waived_args+=(--gate-waived-suite "$gate_waived_suite")
  # The pending landing the arm above recorded travels into the item's own entry (#1500): a step is a line in a log and
  # the boundary selects on the item's record.
  landing_args=()
  [ -z "${landing_state:-}" ] || landing_args+=(--landing-state "$landing_state" --landing-request "$landing_request" --landing-check "${landing_check:-}" --landing-branch "${landing_branch:-}")
  loop_state done "$issue" --result done --verdict closed --change "$change" \
    ${landing_args[@]+"${landing_args[@]}"} \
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

# ── the item boundary's conflicted standing requests (issue #1493) ────────────────────────────────────────────
#
# A request that the base moved under reads CONFLICTING, and at the item boundary nothing wrote it down: only the
# close arm's own ask named it, for the item it had just closed. This pass reads the open requests once, after the
# boundary's rebase offer, and records every request that still reads CONFLICTING with its number and head, so the
# next reading and a person both see which request is stuck. A forge that cannot answer writes nothing.
boundary_record_conflicted_requests() { # → 0, the boundary's conflicted requests recorded
  local prs number head base mergeable issue
  prs=$(gh pr list --limit 100 --json number,mergeable,headRefName,baseRefName 2>/dev/null) || return 0
  printf '%s\n' "$prs" | jq -e 'type == "array"' >/dev/null 2>&1 || return 0
  while IFS=$'\t' read -r number head base mergeable; do
    [ -n "$number" ] && [ -n "$head" ] && [ -n "$base" ] || continue
    [ "$mergeable" = "CONFLICTING" ] || continue
    issue=$(printf '%s\n' "$head" | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')
    [ -n "$issue" ] || issue="$number"
    loop_emit pr-conflicted issue="$issue" number="$number" head="$head" base="$base" mergeable="$mergeable"
  done < <(printf '%s\n' "$prs" | jq -r '.[] | [.number, (.headRefName // ""), (.baseRefName // ""), (.mergeable // "")] | @tsv' 2>/dev/null)
  return 0
}

# An epic whose every child is closed is finished, and nothing in this engine said so (the owner's question, 2027-01-01):
# the tooling has had the sweep since #1838 — `close.sh --retire-containers` finds the open containers, retires the ones
# whose sub-issues are all closed and reports the ones it left alone — and no path of the run ever called it, so an epic
# sat open until a person swept it by hand (two were swept that way on 2027-01-01, #1789 and #1017).
#
# It runs at the item boundary, beside the other boundary reads, because that is where the run already spends a tracker
# round and where a closed epic is visible to the next pre-screen. A refusal is recorded and changes nothing: the sweep
# is a read of the tracker plus a closure the tooling already gates on the container's own census.
retire_completed_containers() { # → 0 always; the sweep's own refusals are reported, not raised
  [ "$(loop_conf_value LOOP_RETIRE_CONTAINERS 2>/dev/null || printf on)" = on ] || return 0
  local out finished left
  # The sweep answers with its own reading and this arm names no word of it: the count of retirements is the difference
  # between what the sweep reports and what it left alone, which are the tool's own fields (`outcome`, `retired`, `left`)
  # and not a project's vocabulary.
  out=$(loop_issue_tool close.sh --retire-containers --json 2>&1) || {
    loop_note "the container sweep could not run: $(printf '%s' "$out" | head -1)"
    return 0
  }
  case "$out" in *'"outcome"'*) ;; *) loop_note "the container sweep answered no reading"; return 0 ;; esac
  finished=$(printf '%s' "$out" | jq -r '.retired // 0' 2>/dev/null) || finished=0
  left=$(printf '%s' "$out" | jq -r '.left // 0' 2>/dev/null) || left=0
  [ "${finished:-0}" -eq 0 ] && [ "${left:-0}" -eq 0 ] && return 0
  loop_emit containers-swept retired="${finished:-0}" left="${left:-0}"
  printf '%s' "$out" | jq -r '.containers[]? | select(.outcome != "left") | "#\(.issue) \(.outcome) — \(.detail)"' 2>/dev/null |
    while IFS= read -r line; do [ -n "$line" ] && loop_indent "$line"; done
  return 0
}
