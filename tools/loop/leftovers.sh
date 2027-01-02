#!/usr/bin/env bash
# leftovers.sh — what the run keeps, adopts, merges and discards: the worktree it holds after a refusal, the
# branch a landed child leaves behind, the markers that say what was already recorded, and the retry that
# follows a dirty tree. Third in the engine's order (`layout.tsv`): it reads `lib.sh` and the outside-write rule
# `evidence.sh` declares, and nothing a later file defines.
#
# Sourced by `run.sh` and by `child.sh`, which supervises the work this file adopts; the guard below makes the
# second read side-effect free.
[ -n "${LOOP_LEFTOVERS_SH:-}" ] && return 0
LOOP_LEFTOVERS_SH=1

# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"

# The other tree's record this file writes (issue #1092): `outside_write_patch_of` sets this to the file it kept, and
# `outside_write_line` in `evidence.sh` names it in the note the phase carries; empty when the difference left nothing
# to keep. Declared here, beside the function that owns it, as `keep_leftovers`' `leftover_patch` is declared in
# `run.sh` — one name, one owner, and no reader has to guess whether it is set.
outside_write_patch=""

adopt_finished_attempt() { # <issue> <branch> → 0 adopted and closed, 5 not adoptable (the reason printed)
  local issue="$1" branch="$2" out merged_branch merged_commits merged_change merged_evidence
  # The tree this adoption merges into, as the run's own reading of it stands (#862). The pre-flight refused a project
  # tree that was not clean (#798) and no child of this run can have started before the pre-screen, so a difference
  # the adoption meets here arrived after the run began and this run can tie it to no child of its own — the run's
  # rule for such a difference is that it is recorded and decides nothing (#286), and `worktree.sh` names the paths it
  # reads beside it, because a record that names none is a sentence nobody can act on (#285). `--strict-outside-write
  # yes` is the run that asked for that tree to be judged, so there the difference still refuses the merge.
  local land_args=()
  land_args+=(--outside-write-decides "$(if [ "$strict_outside_write" = yes ]; then printf yes; else printf no; fi)")
  land_args+=(--outside-write-note "read before the pre-screen: this run's pre-flight found the project tree clean and no child of this run has started since (#798), so the difference is one this run can tie to nothing of its own")
  out=$(bash "$LOOP_DIR/worktree.sh" adopt-item "$issue" "$branch" ${land_args[@]+"${land_args[@]}"} 2>&1) || {
    # Kept for the caller that records the refusal, exactly as `merge_refusal` is kept for the run's own merge
    # (#794): the text `adopt-item` printed is the item's record, not a line for the terminal alone.
    adoption_refusal="$out"
    relay "$out"
    return "$LOOP_REFUSE"
  }
  relay "$out"
  # The merge moved the base branch itself, so the base the run recorded is the commit every later item must
  # descend from — without this the next `start-item` would refuse the run's own merge as a stale base.
  base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$(loop_base_ref)") || base=""
  [ -z "$base" ] || loop_state set-base "$base" >/dev/null 2>&1 || true
  merged_branch=$(printf '%s\n' "$out" | sed -n 's/^adopted: branch \([^ ]*\) .*/\1/p')
  merged_commits=$(printf '%s\n' "$out" | sed -n 's/.* · commits \([^ ·]*\) ·.*/\1/p')
  merged_change=$(printf '%s\n' "$out" | sed -n 's/.* · change \([^ ·]*\) ·.*/\1/p')
  merged_evidence=$(printf '%s\n' "$out" | sed -n 's/.* · evidence \(.*\)$/\1/p')
  # The claim below reads "and was merged", and the tree is its only witness (issue #1670): measured 2026-12-24, #1635
  # and #1494 were each closed on that sentence while the base carried none of the branch's commits, and the pass that
  # retires a settled request closed their requests behind them. So the base is asked first, and a base that does not
  # carry the branch refuses the closure and leaves the item with its work. The question is asked by patch identity
  # (`loop_unlanded_commits` reads `git cherry`), not by ancestry: a cherry-picked adoption is not an ancestor of the
  # base — the comment on `release-branch` below says so — and would be refused by the wrong question.
  local unlanded=""
  if [ -n "$base" ] && [ -n "$merged_branch" ]; then
    unlanded=$(loop_unlanded_commits "$LOOP_ROOT" "$base" "$merged_branch")
  fi
  if [ -n "$unlanded" ]; then
    adoption_refusal="adopt-item: the base does not carry the branch's commits ($merged_branch still carries $(printf '%s' "$unlanded" | tr '\n' ' ' | sed 's/ $//')) — the item stays open and its request stands, so the work is not closed on a claim the tree contradicts (issue #1670)"
    relay "$adoption_refusal"
    return "$LOOP_REFUSE"
  fi
  local close_args=("$issue" \
    --reason "a previous attempt finished this item and was merged, not re-run" \
    --evidence "branch $merged_branch (commits $merged_commits), $worktree/openspec/changes/archive/$merged_change, evidence checked: $merged_evidence")
  # The base this adoption advanced is published before the closure (issue #1887, ruled by the owner on 2027-01-01): the
  # closure's claim is read against `origin/<base>` (#1881), and an adoption has no request for the forge to merge — the
  # work was finished and merged here — so publishing the base is the only road that makes the claim true. This is not
  # the publish #1350 refuses for an item's own landing: there the request carries the work, and a base push would be a
  # second landing of it. A base that cannot be published leaves the closure refused and the item owed, which the arm
  # below records rather than closing on a claim the remote contradicts.
  local base_ref=""
  # The publish is the ruled model (issue #1887, 2027-01-01) and it is what makes the closure's claim true. It is
  # guarded by its own switch so the change that fixed the *record* could land alone: a run that cannot publish — a
  # fixture with no remote, a host without credentials — takes the truthful branch below instead of failing.
  if [ "$(loop_conf_value LOOP_ADOPTION_PUBLISH 2>/dev/null || printf yes)" != no ] &&
     [ "$may_close" != no ] && [ -n "$base" ]; then
    base_ref=$(loop_base_ref 2>/dev/null) || base_ref=""
    if [ -n "$base_ref" ]; then
      # `ALLOW_MAIN_PUSH=1` is the one bypass the repository's own pre-push hook offers (`#1879`): the hook exists to
      # stop an *ad hoc* push to the base, and this is the engine's recorded landing — the item, its branch and its
      # evidence are in the run's state before the push is attempted.
      if ! ALLOW_MAIN_PUSH=1 git -C "$LOOP_ROOT" push origin "$base:refs/heads/$base_ref" >&2; then
        relay "adopt-item: the base $base could not be published to origin/$base_ref — the closure would name a commit the remote does not carry"
      fi
    fi
  fi
  # The commit the landing made is what the closure's claim rests on (#715): `base` is the branch this function
  # has just re-read, the same commit it records as `merged.sha` below.
  [ -z "$base" ] || close_args+=(--landed "$base")
  if [ "$may_close" = "no" ]; then close_args+=(--no-close); fi
  local closure="no" closure_refusal=""
  if loop_labels close "${close_args[@]}" >&2; then
    closure="$(if [ "$may_close" = yes ]; then printf yes; else printf skipped; fi)"
  else
    # The closure was refused, and the item is *landed and not closed* (issue #1887). The merge this function made
    # moved the base branch in this run's own tree; the closure's claim is read against `origin/<base>` (#1881), and
    # nothing publishes the base — the forge is the only road into it (#1350). So the claim is true of the tree and
    # not yet of the remote, the refusal is the correct answer, and the record must not answer differently: an item
    # written `closed` here is a closure the tracker does not carry, which is the one thing #1881 exists to stop.
    closure="no"
    closure_refusal="landed, the closure refused: the base this run advanced is not on origin yet — the publish is the owner's"
  fi
  # The `--adopted` flag is the one fact that tells this closure from one a child of the run worked (issue #1064): both
  # adoption paths come through this call, so the record is written here and nowhere else. A refused closure takes the
  # verdict that puts the item in the report's owed figures rather than the closed one.
  loop_state done "$issue" --result done \
    --verdict "$(if [ -n "$closure_refusal" ]; then printf blocked; else printf closed; fi)" \
    --change "$merged_change" \
    --closed "$closure" --note "$(if [ -n "$closure_refusal" ]; then printf '%s; %s' "$out" "$closure_refusal"; else printf '%s' "$out"; fi)" \
    --merged-branch "$merged_branch" --merged-commits "$merged_commits" --merged-evidence "$merged_evidence" \
    --merged-sha "$base" --adopted yes \
    --review-verdict off \
    >/dev/null
  score_landings
  # The branch is merged, so the work is in the base and the branch itself is a leftover: the run removes
  # the branch it merged (a cherry-picked adoption is not an ancestor of the base, so git's safe delete
  # refuses it and the branch stays for the sweep — which asks the same question by patch identity).
  bash "$LOOP_DIR/worktree.sh" release-branch "$branch" >&2 || true
  if [ -n "$closure_refusal" ]; then
    loop_emit item-blocked issue="$issue" result=blocked reason="$closure_refusal"
    return 0
  fi
  loop_emit item-closed issue="$issue" result=closed branch="$merged_branch" rounds=0
}

# The difference the landing goes over, read once for both roads into the base (issues #862, #1098, #1351). The item's
# own readings decide it: a note, whether the reading placed the difference in the run's own work, and the paths its
# rounds took back. Since #1351 the forge lands every item, so this is no longer a private step of `merge-item` — the
# run itself has to be able to say what its landing went over, or the reader of a closed item learns nothing of the
# difference the run was handed.
landing_difference() { # reads the item's transcripts; sets $landing_write_note $landing_write_decides $landing_write_paths
  local landing_write_path
  # The item's own readings, as its children took them (#862): the first one that recorded a difference names the
  # paths, and whether the difference decides is what those readings said about it, never a second judgement here.
  landing_write_note=""
  [ -z "${worker_write_note:-}" ] || landing_write_note="$worker_write_note"
  if [ -z "$landing_write_note" ] && [ -n "${gate_write_note:-}" ]; then landing_write_note="$gate_write_note"; fi
  if [ -z "$landing_write_note" ] && [ -n "${outside_write_note:-}" ]; then landing_write_note="$outside_write_note"; fi
  landing_write_decides=""
  if [ "${worker_write_decides:-0}" = 1 ] || [ "${gate_write_decides:-0}" = 1 ]; then landing_write_decides=yes; fi
  if [ -z "$landing_write_decides" ] && [ -n "$landing_write_note" ]; then
    if outside_write_decides; then landing_write_decides=yes; else landing_write_decides=no; fi
  fi
  # The run that declared the tree exclusive made every difference a verdict, and that verdict is the landing's too.
  [ "$strict_outside_write" != yes ] || landing_write_decides=yes
  # The difference itself, not only the sentence about it (#1098): every path a round took back is gone from the tree
  # by the time this merge reads it, so the landing is handed the paths as the item's transcripts recorded them, and
  # names those. A landing that consulted the live tree alone would merge over nothing and record nothing, and the item
  # would close with no reading of the difference the run was handed — which is what the shipped
  # `run#mergesOverADifferenceItCannotPlace` measures. Empty when no round of the item took a path back, and then the
  # live reading decides as it always did.
  landing_write_paths=""
  while IFS= read -r landing_write_path; do
    [ -n "$landing_write_path" ] || continue
    case " $landing_write_paths " in *" $landing_write_path "*) continue ;; esac
    landing_write_paths="$landing_write_paths $landing_write_path"
  done <<EOF
$(sed -n 's/^LOOP-OUTSIDE-WRITE-RESTORED: //p' "$(dirname "$LOOP_STATE_FILE")/items/$issue"/*.md 2>/dev/null | tr ' ' '\n')
EOF
  landing_write_paths="${landing_write_paths# }"
}


merge_committed_branch() { # <issue> <branch> → 0 merged and the line printed, 5 refused (the reason in merge_refusal)
  # `base` is deliberately not in this list: the merge moves the run's own base, and every later item is cut from
  # it. Declared here, the assignment below wrote a copy — the state file advanced and the run kept the commit it
  # read once at its start, so the next item was handed a base several merges old (issue #252).
  local issue="$1" branch="$2" out landing_line landing_write_path refused_path
  # The difference this landing goes over, read by the one function both roads into the base share (#1351).
  landing_difference
  land_args=()
  [ -z "$landing_write_decides" ] || land_args+=(--outside-write-decides "$landing_write_decides")
  [ -z "$landing_write_note" ] || land_args+=(--outside-write-note "$landing_write_note")
  [ -z "$landing_write_paths" ] || land_args+=(--outside-write-recorded "$landing_write_paths")
  merge_refusal=""
  out=$(bash "$LOOP_DIR/worktree.sh" merge-item "$issue" "$branch" ${land_args[@]+"${land_args[@]}"} 2>&1) || {
    merge_refusal="$out"
    # The record of the refusal (issue #883): the branch this call asked to land, and the lines the refusal printed
    # after its `onto the base:` — the paths the porcelain read named. A refusal that names no path (a base that
    # moved, a branch this tree does not hold) records the branch alone and the report prints no path clause for it.
    merge_refused_branch="$branch"
    merge_refused_paths=()
    while IFS= read -r refused_path; do
      [ -n "$refused_path" ] || continue
      merge_refused_paths[${#merge_refused_paths[@]}]="$refused_path"
    done <<< "$(printf '%s\n' "$out" | sed -n '/onto the base:/,$p' | sed '1d')"
    relay --stderr "$out"
    return "$LOOP_REFUSE"
  }
  relay "$out"
  # The difference the landing merged over is the item's record of it (#862): a run that lands over work it could not
  # place says so where a reader looks for a reading, beside the ones its children took — `outside-write` for the
  # worker's, `outside-write-gate`, `outside-write-tail` and `outside-write-review-<round>` for the later ones.
  landing_line=$(printf '%s\n' "$out" | sed -n 's/^LOOP-OUTSIDE-WRITE: //p' | head -1)
  if [ -n "$landing_line" ]; then
    loop_state step A --name outside-write-landing --status ok --note "$landing_line" >/dev/null 2>&1 || true
    progress note "$landing_line"
  fi
  # The merge moved the base branch itself, so the base the run recorded is the commit every later item must
  # descend from — without this the next `start-item` would refuse the run's own merge as a stale base.
  base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$(loop_base_ref)") || base=""
  # A base the tree moved to but the state does not carry is not a warning to swallow: the run hands the next item
  # a commit the tree has left, which is the same defect one step further on. The merge is refused instead, so the
  # item blocks with its branch named rather than closing on a base nobody can reproduce (issue #252).
  if [ -z "$base" ] || ! loop_state set-base "$base" >/dev/null 2>&1; then
    merge_refusal="the base could not be recorded after the merge — $(loop_base_ref) did not resolve, or the run's state refused it, so the state and the tree would disagree about what every later item descends from"
    # This refusal is about the base record rather than the merge, and it is still a landing the run could not take:
    # the branch is the fact the run holds (issue #883), and the refusal named no path.
    merge_refused_branch="$branch"
    merge_refused_paths=()
    relay --stderr "$merge_refusal"
    return "$LOOP_REFUSE"
  fi
  # The branch and its commits are what a later reader checks the closure against: git lists the branch, nothing
  # else does once the run's state is replaced by the next run's.
  merged_branch=$(printf '%s\n' "$out" | sed -n 's/^merged: branch \([^ ]*\) .*/\1/p')
  merged_commits=$(printf '%s\n' "$out" | sed -n 's/.* · commits \([^ ·]*\)$/\1/p')
  # The commit the landing made is the base this function has just re-read (`base` above), not the abbreviated one
  # the merge line prints: `gh run list --commit` matches a commit, and the score of the pipeline it caused is what
  # the report's `landings:` line prints (issue #709).
  merged_sha="$base"
}

# The third trend figure is read here, once per landing, by the state's writer (issue #709): the run has just landed
# the item and the record carries the commit, so one `gh run list --commit` answers the pipeline that commit caused.
# It is best-effort on purpose — a landing the tracker does not answer for yet is recorded unscored and named by the
# report, and a network fault may never decide an item the run has already closed on its work.
score_landings() {
  loop_state score-landings 2>&1 | sed 's/^/  /' >&2 || true
}

# The pre-screen asks git for a previous attempt's branch and records it as a decision (#175), and the start's
# own check refuses one that appears while the run is open (#163). Both are the *same* decision this function
# makes once, before anything is escalated for them, so an item whose attempt finished is merged and closed
# instead of being handed to the owner.
adopt_finished_exclusions() {
  [ "$dry_run" -eq 0 ] || return 0
  local issue branch attempt_state leftover
  jq -r --arg d "$decision_agent" '
    .excluded[] | select(.verdict == $d) | select((.evidence // "") | startswith("fix/issue-"))
    | [(.issue | tostring), .evidence] | @tsv
  ' "$LOOP_STATE_FILE" 2>/dev/null |
  while IFS=$'\t' read -r issue branch; do
    [ -n "$issue" ] || continue
    if adopt_finished_attempt "$issue" "$branch" >&2; then
      continue
    fi
    # The status the loop used to discard says which refusal this was (#794). `adoptable` is the branch's own
    # answer that nothing on it is the owner's, so what refused the merge is the tree it lands in, the base it
    # replays onto or the replay itself — a later run finds the first clean once the dirt is gone, so the item is
    # work and the refusal is its own result, recorded beside the exclusion. Any other state is the evidence's
    # refusal, and exactly as before it stays the pre-screen's decision.
    attempt_state=$(bash "$LOOP_DIR/worktree.sh" branch-state "$issue" "$branch" 2>/dev/null | cut -f1)
    leftover=""
    case "$adoption_refusal" in
      *replaying*)
        # The branch's commits cannot replay onto the base, so a later start would replay the same conflict and
        # escalate the item again: keep them under a leftover name the pre-screen no longer offers (#1540).
        leftover=$(bash "$LOOP_DIR/worktree.sh" set-aside "$issue" "$branch" 2>/dev/null | tail -1)
        ;;
    esac
    [ "$attempt_state" = adoptable ] || [ -n "$leftover" ] || continue
    if [ -n "$leftover" ]; then
      adoption_refusal="$adoption_refusal — the replay refused its commits, and the branch is set aside as $leftover"
    fi
    loop_state adoption-refused "$issue" --reason "$adoption_refusal" >/dev/null ||
      loop_emit adoption-unrecorded issue="$issue" --stderr
  done
}

# The work a child the run ended left is written down before the run moves on or stops (issue #308): the tracked
# diff, each untracked file, and the ignored files under the profile's record directory — this project's unarchived
# changes live under `openspec/changes/`, which is gitignored, and an unarchived change is exactly what a killed
# worker leaves behind. Every other ignored path is *named* in the header rather than copied, so no build directory
# lands in the patch, and so is any file above the size bound. Measured 2026-10-25: the item whose gate hung was
# repaired by hand from `git status` and a diff, because the run recorded that the tree was dirty and wrote the diff
# nowhere, and the only repair it named was `--reset-worktree`.
keep_leftovers() { # keep_leftovers <item> → sets $leftover_patch (+ the file it wrote)
  local item="$1" dir patch path size named change left_out=0 family
  leftover_patch=""
  case "$item" in ''|*[!0-9]*) return 0 ;; esac
  [ -d "$LOOP_WORKTREE" ] || return 0
  patch=$(loop_leftover_patch_of "$item")
  dir=$(dirname "$patch")
  mkdir -p "$dir" 2>/dev/null || return 0
  # The change directory the run copied into the worktree is the plan the item was handed, not its work (issue
  # #1531): `copy_named_change` leaves it untracked beside the worker's files, and `keep_leftovers` names it in the
  # header and leaves every path under it out of the patch.
  change=""
  if [ -f "${LOOP_STATE_FILE:-}" ]; then
    change=$(jq -r --arg i "$item" '(.changeCopies // {})[$i].source // ""' "$LOOP_STATE_FILE" 2>/dev/null || true)
  fi
  if [ -z "$change" ] && [ -f "$dir/change-copy.json" ]; then
    change=$(jq -r '.source // ""' "$dir/change-copy.json" 2>/dev/null || true)
  fi
  family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
  family="${family:-openspec/changes}"
  case "$change" in "$family"/*) ;; *) change="" ;; esac
  {
    printf '# the work #%s left in %s\n' "$item" "$LOOP_WORKTREE"
    # `diff HEAD` and not `diff`: a refused `end-item` leaves the work **staged** — the commit is what failed — and
    # `git diff` shows neither a staged addition nor a staged deletion, so the tracked half of the record would lose
    # exactly the work the loop's own commit path had staged (issue #308, measured on
    # `run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn`: `demo-fix.txt` was staged by the refused `end-item` and
    # absent from a `git diff`-only patch).
    printf '# tracked changes (staged and unstaged, against HEAD):\n'
    git -C "$LOOP_WORKTREE" diff HEAD --no-color 2>/dev/null || true
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      if [ -n "$change" ]; then
        case "$path" in "$change"/*) left_out=$((left_out + 1)); continue ;; esac
      fi
      size=$(wc -c < "$LOOP_WORKTREE/$path" 2>/dev/null || printf 0)
      if [ "$size" -gt 262144 ]; then
        printf '# %s: %s bytes, not copied\n' "$path" "$size"
      else
        diff -u --label "/dev/null" --label "b/$path" /dev/null "$LOOP_WORKTREE/$path" 2>/dev/null || true
      fi
    done < <(git -C "$LOOP_WORKTREE" ls-files --others --exclude-standard 2>/dev/null)
    if [ -n "$record_dir" ]; then
      printf "# ignored files under %s (the unarchived changes of this project):\n" "$record_dir"
      while IFS= read -r path; do
        [ -n "$path" ] || continue
        if [ -n "$change" ]; then
          case "$path" in "$change"/*) left_out=$((left_out + 1)); continue ;; esac
        fi
        size=$(wc -c < "$LOOP_WORKTREE/$path" 2>/dev/null || printf 0)
        if [ "$size" -gt 262144 ]; then
          printf '# %s: %s bytes, not copied\n' "$path" "$size"
        else
          diff -u --label "/dev/null" --label "b/$path" /dev/null "$LOOP_WORKTREE/$path" 2>/dev/null || true
        fi
      done < <(git -C "$LOOP_WORKTREE" ls-files --others --ignored --exclude-standard -- "$record_dir" 2>/dev/null)
    fi
    named=0
    printf '# ignored paths not carried above (their contents are not in this patch):\n'
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      if [ -n "$change" ]; then
        case "$path" in "$change"/*) left_out=$((left_out + 1)); continue ;; esac
      fi
      if [ -n "$record_dir" ]; then case "$path" in "$record_dir"/*) continue ;; esac; fi
      if [ "$named" -lt 40 ]; then printf '# %s\n' "$path"; fi
      named=$((named + 1))
    done < <(git -C "$LOOP_WORKTREE" ls-files --others --ignored --exclude-standard 2>/dev/null)
    if [ "$named" -gt 40 ]; then printf '# … and %s more ignored path(s), not listed\n' "$((named - 40))"; fi
    if [ -n "$change" ]; then
      printf '# left out %s path(s) the item itself copied in: %s\n' "$left_out" "$change"
    fi
  } > "$patch" 2>/dev/null || { rm -f "$patch"; return 0; }
  [ -s "$patch" ] || { rm -f "$patch"; return 0; }
  leftover_patch="$patch"
}

# The *other* tree's record (issue #1092): `keep_leftovers` diffs the worktree the run ended the child in, so a round
# that wrote the project's own tree kept the reading of the difference and no patch of it — a person was left with four
# measured instances (#1080's `tools/loop/evidence-check.sh` +143 and its spec hunk on 2026-11-25, #1034's five files
# +126/−3 on 2026-11-26, a `tools/__pycache__` and a probe directory on 06-04) and had to re-derive the diff, judge
# whether it was the item's work, and re-home it by hand. The two states `run_child`'s reading already took are the
# whole input, so the patch is one `diff` and one walk of the untracked paths — the shape `keep_leftovers` uses, taken
# of `$LOOP_ROOT` — and it applies to a clean tree because the pre-flight refuses a dirty one (`run.sh`). `.pi/*` is
# gitignored, so the record cannot dirty the tree it records. It restores nothing, grades nothing and prevents
# nothing: it is the file a person opens instead of re-deriving what the round did.
outside_write_patch_of() { # outside_write_patch_of <phase> → sets $outside_write_patch (the file, or empty)
  local phase="$1" path size p record_dir named
  outside_write_patch=""
  case "$phase" in ''|*/*) return 0 ;; esac
  case "${item_dir:-}" in ''|/) return 0 ;; esac
  [ -d "$item_dir" ] || return 0
  path="$item_dir/outside-write/$phase.patch"
  mkdir -p "$item_dir/outside-write" 2>/dev/null || return 0
  # `diff HEAD` and not `diff`, for `keep_leftovers`' own reason: the tracked half of the record is what a refused
  # commit left staged, and a plain `git diff` shows neither a staged addition nor a staged deletion.
  git -C "$LOOP_ROOT" diff HEAD --no-color > "$path" 2>/dev/null || { rm -f "$path"; return 0; }
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    size=$(wc -c < "$LOOP_ROOT/$p" 2>/dev/null || printf 0)
    # A path above the bound `keep_leftovers` records is named in the patch, not copied into it: the record says what
    # the round wrote without carrying a binary or a build output, and it is the same bound, stated the same way.
    if [ "$size" -gt 262144 ]; then
      printf '# %s: %s bytes, not copied\n' "$p" "$size" >> "$path"
    else
      diff -u --label /dev/null --label "b/$p" /dev/null "$LOOP_ROOT/$p" >> "$path" 2>/dev/null || true
    fi
  done < <(git -C "$LOOP_ROOT" ls-files --others --exclude-standard 2>/dev/null)
  # The project's change records are gitignored, so the status reading the comparison takes cannot see a write there:
  # no `LOOP-OUTSIDE-WRITE` line names it and, until this walk, no patch carried it either, which is a round's whole
  # output recorded nowhere (issue #1099, the sibling of #1089's patch and #1098's restore). The walk is
  # `keep_leftovers`' own, taken of the directory the profile names instead of the worktree — each path copied into the
  # patch under the same size bound, each larger one named in it, and every other ignored path named in the header
  # below. Nothing else moves: the comparison keeps `LOOP_WRITE_IGNORE` and a path no child could have written is
  # still not a write, because carrying a path decides nothing.
  record_dir="${LOOP_UNTRACKED_RECORD_DIR:-}"
  record_dir="${record_dir%/}"
  if [ -n "$record_dir" ]; then
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      size=$(wc -c < "$LOOP_ROOT/$p" 2>/dev/null || printf 0)
      if [ "$size" -gt 262144 ]; then
        printf '# %s: %s bytes, not copied\n' "$p" "$size" >> "$path"
      else
        diff -u --label /dev/null --label "b/$p" /dev/null "$LOOP_ROOT/$p" >> "$path" 2>/dev/null || true
      fi
    done < <(git -C "$LOOP_ROOT" ls-files --others --ignored --exclude-standard -- "$record_dir" 2>/dev/null)
  fi
  # Every ignored path the patch does not carry is named in its header, at `keep_leftovers`' bound of forty: a build
  # directory is not copied into a record, but a reader is still owed that it was there. Written only into a patch
  # that already carries something, so a phase that left nothing keeps no patch and no header.
  if [ -s "$path" ]; then
    named=0
    printf '# ignored paths not carried above (their contents are not in this patch):\n' >> "$path"
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      if [ -n "$record_dir" ]; then case "$p" in "$record_dir"/*) continue ;; esac; fi
      if [ "$named" -lt 40 ]; then printf '# %s\n' "$p" >> "$path"; fi
      named=$((named + 1))
    done < <(git -C "$LOOP_ROOT" ls-files --others --ignored --exclude-standard 2>/dev/null)
    if [ "$named" -gt 40 ]; then
      printf '# … and %s more ignored path(s), not listed\n' "$((named - 40))" >> "$path"
    fi
  fi
  [ -s "$path" ] || { rm -f "$path"; return 0; }
  outside_write_patch="$path"
}

# The gate on the work a cut keeps (issue #885). An item the run's own bound ends keeps what its child left — the patch
# `keep_leftovers` writes and the tree exactly as it stands — and until this, the caller was owed a resume action and
# nothing else: the run of 2026-11-13T05:47:11Z cut #862 at 200 297 tokens and #875 at 205 503 (38.0 Mtok), recorded no
# gate result for either, and the recorded precedent for a patch applied one run later is that it fails on a base that
# has moved (2 of 2). So the gate runs **on the tree the cut left**, before the item ends, while that work is still in
# the one tree it was taken from — and the item still ends `cut`: the result is recorded beside the cut and is not a
# verdict, so the ceiling that keeps the loop finite is untouched and incomplete work is not manufactured into
# `blocked`.
#
# Three things it must not do. It must not start after the run's own deadline, for the reason the continuation above is
# refused there: a phase started past the clock is ended on its first second, replacing the cut's own reason with the
# deadline's. It must not run over work there is none of — a patch carrying no file is `keep_leftovers`' own preamble.
# And it must not invent a gate where the change root carries none: a profile that names a gate a tree does not hold has
# no gate to run, and a `failed` recorded for a command that never existed is a finding about the work nobody made.
gate_the_kept_work() { # <item> <item directory> → sets $cut_gate_result (+ the log it was read from)
  local item="$1" dir="$2" prog="" files=0 now=0 deadline_epoch=0 bound=0 left=0
  cut_gate_result=""
  cut_gate_log=""
  case "$item" in ''|*[!0-9]*) return 0 ;; esac
  [ -n "$LOOP_GATE_CMD" ] && [ -d "$LOOP_WORKTREE" ] || return 0
  # The work there is, counted from the patch the cut left rather than from a second reading of the tree: the patch is
  # the record of what the child wrote, and `state.sh` counts its files from the same line.
  if [ -n "$leftover_patch" ] && [ -r "$leftover_patch" ]; then
    files=$(grep -c '^+++ ' "$leftover_patch" 2>/dev/null)
    case "$files" in ''|*[!0-9]*) files=0 ;; esac
  fi
  [ "$files" -gt 0 ] || return 0
  # The gate the profile names, resolved from the change root the children run in (a command that is a path) or as the
  # path it already is: absent everywhere means the tree has no gate, and this run measured none.
  prog=${LOOP_GATE_CMD%% *}
  case "$prog" in
    /*) [ -x "$prog" ] || return 0 ;;
    *) [ -x "$LOOP_WORKTREE/$prog" ] || return 0 ;;
  esac
  now=$(date +%s)
  deadline_epoch=$(jq -r '.run.deadlineEpoch // 0' "$LOOP_STATE_FILE" 2>/dev/null)
  case "$deadline_epoch" in ''|*[!0-9]*) deadline_epoch=0 ;; esac
  if [ "$deadline_epoch" -gt 0 ] && [ "$now" -ge "$deadline_epoch" ]; then return 0; fi
  # Bounded by what the run has left and by the profile's own step bound, whichever runs out first: a gate given the
  # step bound with two minutes to the deadline is a gate the deadline ends mid-step, and one given the deadline alone
  # has no bound on a host whose step hangs.
  bound="$LOOP_GATE_STEP_MAX_SECONDS"
  case "$bound" in ''|*[!0-9]*) bound=1800 ;; esac
  if [ "$deadline_epoch" -gt 0 ]; then
    left=$(( deadline_epoch - now ))
    if [ "$left" -lt "$bound" ]; then bound="$left"; fi
  fi
  [ "$bound" -gt 0 ] || return 0
  cut_gate_log="$dir/cut-gate.log"
  # The gate is a job of the run's own, in a process group of its own (`set -m`) and held in `$cut_gate_pid` beside
  # `$active_child` (issue #1266): a run that takes a signal while this gate runs has to end it before it writes the
  # item, and a foreground command is one the shell's trap cannot run beside — measured 2026-12-06, a run ended with
  # its cut gate still writing `cut-gate.log` and its item recorded with no gate result at all.
  set -m
  ( cd "$LOOP_WORKTREE" && timeout "$bound" bash -c "$LOOP_GATE_CMD" ) > "$cut_gate_log" 2>&1 &
  cut_gate_pid=$!
  set +m
  wait "$cut_gate_pid"
  cut_gate_status=$?
  cut_gate_pid=""
  case "$cut_gate_status" in
    0) cut_gate_result="passed" ;;
    124) cut_gate_result="bound" ;;
    *) cut_gate_result="failed" ;;
  esac
  return 0
}

worktree_is_dirty() {
  git -C "$LOOP_ROOT" worktree list --porcelain 2>/dev/null | grep -qx "worktree $worktree" &&
    [ -n "$(git -C "$worktree" status --porcelain 2>/dev/null)" ]
}

# The item whose work a worktree holds: `start-item` writes the item's branch into the tree's own branch marker,
# so a tree somebody left mid-work still says whose it is. One reading, two readers — the start-time pre-flight
# below, and the start a refusal stops mid-run (issue #284) — because a second copy of the rule is a second rule.
owner_of_marker() { # owner_of_marker <branch> → the item that branch names, or nothing
  printf '%s\n' "${1:-}" | sed -n 's#^fix/issue-\([0-9][0-9]*\)-.*#\1#p' | head -1
}

own_leftovers_of() { # own_leftovers_of <item> → 0 when this run ended that item and kept its work as a patch
  case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac
  case "$own_leftovers" in *" $1 "*) ;; *) return 1 ;; esac
  [ -s "$(loop_leftover_patch_of "$1")" ]
}

# The other way a tree is left dirty by work this run is responsible for (measured 2026-11-10). A child the run ended at a
# bound is not the only producer: an item this run has **recorded** can leave its tree dirty behind it — the run of
# 2026-11-10T08:19:24Z recorded #807 at 11:27:56Z and stopped 262 of its 480 minutes later over that item's leftovers
# (`.pi/issue-loop/runs/2026-11-10T08:19:24Z.json`), which the refusal below read as "another item's" dirt because
# `own_leftovers` is only appended by the cap arm. The rule that refusal protects is that nothing is discarded
# unrecorded — and an item this run recorded, whose leftovers `keep_leftovers` has just written to its patch, is
# recorded: the record is the item's own state entry and the patch beside it. Over the archive, five of the ten runs
# that ended on this refusal had leftovers belonging to an item they had recorded themselves, 1 699 minutes unspent
# (`jq -r '.run.stop.reason'` and the run's own `items[]` over `.pi/issue-loop/runs/*.json`).
recorded_here() { # recorded_here <item> → 0 when this run's own state already holds that item
  case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac
  [ -f "$LOOP_STATE_FILE" ] || return 1
  [ "$(jq -r --argjson i "$1" '[.items[] | select(.issue == $i)] | length' "$LOOP_STATE_FILE" 2>/dev/null)" != "0" ]
}

# The work of an item this run recorded is written down and then discarded, so the next item can start: the same repair
# the cap arm's leftovers take (issue #664), one condition wider. It is a refusal to *discard* without a record, never a
# refusal to *work*, and the record is the item's own patch beside its own state entry.
recorded_leftovers_of() { # recorded_leftovers_of <item> → 0 when this run recorded it and its work is now in its patch
  recorded_here "${1:-}" || return 1
  own_leftovers_of "$1" && return 0
  keep_leftovers "$1"
  [ -n "$leftover_patch" ] || return 1
  own_leftovers="$own_leftovers$1 "
  loop_emit leftover-kept issue="$1" patch="$leftover_patch"
  return 0
}

# A tree whose only leftovers are the module's gitlink — the module sits on another pin and its own tree is clean —
# is not work: nothing inside the module was written, and placing the pin the base records loses nothing. The run
# repairs it where it used to stop on dirt no item owns (measured 2026-10-28): the pin was two unpublished commits ahead of
# the module's remote, the placement at `create` ended in `upload-pack: not our ref`, and the dirt that followed
# ended a run with 600 minutes left after 69 seconds. The project's configuration names the module, so a project
# without one answers no.
submodule_only_dirt() { # <the leftovers `git status --porcelain` printed> → 0 when only the module's pin differs
  local path line
  path=$(loop_conf_value LOOP_SUBMODULE_PATH)
  [ -n "$path" ] && [ -f "$worktree/.gitmodules" ] || return 1
  [ -n "${1:-}" ] || return 1
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in " M $path") ;; *) return 1 ;; esac
  done <<< "$1"
  [ -z "$(git -C "$worktree/$path" status --porcelain 2>/dev/null)" ]
}

place_submodule_pin() { # → 0 when the tree is clean afterwards; the placement is `worktree.sh`'s, not a second copy
  bash "$LOOP_DIR/worktree.sh" sync-module >&2 || return 1
  [ -z "$(git -C "$worktree" status --porcelain 2>/dev/null)" ]
}

retry_start_item() { # → 0 when the retried start succeeded; its output is left in $start_out
  if start_out=$(bash "$LOOP_DIR/worktree.sh" start-item "$issue" "$slug" --change "${item_change:-}" 2>&1); then
    start_after_discard=1
    return 0
  fi
  # A retry that meets the item's own attempt continues it (#1588): the branch carries the item's work, the screen
  # ranked that work first, and handing it to a person is how a run ends with a branch nobody works and an item nobody
  # can start. The branch is named in the refusal itself (#1516): a title that changed since the branch was cut
  # slugifies differently, so a name rebuilt from the slug points at a branch nobody has.
  case "$start_out" in
    *"carries commits the base does not"*)
      attempt_branch=${start_out#*branch }
      attempt_branch=${attempt_branch%% already exists*}
      case "$attempt_branch" in fix/*) ;; *) attempt_branch="" ;; esac
      [ -n "$attempt_branch" ] || attempt_branch=$(git -C "$LOOP_ROOT" for-each-ref --format='%(refname:short)' "refs/heads/fix/issue-$issue-*" 2>/dev/null | head -1)
      [ -n "$attempt_branch" ] || attempt_branch="fix/issue-$issue-$slug"
      if start_out=$(bash "$LOOP_DIR/worktree.sh" start-item "$issue" "$slug" --change "${item_change:-}" \
          --attempt "$attempt_branch" 2>&1); then
        start_after_discard=1
        return 0
      fi
      ;;
  esac
  relay "$start_out"
  retry_refusal=$(printf '%s' "$start_out" | head -1)
  return 1
}

# The write bit a case's own scratch cleared, restored before the repair asks git to discard it (issue #1152).
# `MapSourceSwitchTest` copies its map fixtures in and clears their directory's write bit without putting it back, and
# a directory at `0555` cannot be emptied: the clean then answers `Keine Berechtigung` for every entry inside it and
# the repair dies on a leftover no item owns. Measured the night of 2026-12-02 — `Fehler beim Löschen von
# .tmp/junit*/junit*/maps/berlin/map.lib` immediately before `run: could not clean the kept worktree`, whose exit 2 a
# supervisor reads as a usage error and ends the chain on. `chmod -R u+w` over what the caller is discarding costs
# milliseconds and is the one repair that shape needs. The paths are the caller's own reading, so this is no second
# copy of what the tree carries; a path whose mode this cannot change is still the clean's refusal, and the status
# reading after the verbs names it.
restore_write_bits() { # restore_write_bits <the leftovers this repair discards, `git status --porcelain`> → the bit set
  local line path
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    path="${line:3}"
    chmod -R u+w -- "$worktree/$path" 2>/dev/null || true
  done <<< "${1:-}"
}

# The repair both refusals share: discard what the tree carries and answer whether it is clean afterwards. The
# start-time refusal reaches it behind `--reset-worktree`; the mid-run refusal reaches it only for the work this
# run ended itself, whose record already exists (issue #664) — one copy of the rule, because a second copy of a rule
# is a second rule (as `owner_of_marker` says above). The caller prints the line naming what is being discarded.
discard_kept_worktree() { # discard_kept_worktree <the name this repair prints itself under> <leftovers> → 0 when clean
  local label="${1:-reset-worktree}" leftovers_to_name="${2:-}" reset_after
  loop_indent "$leftovers_to_name"
  restore_write_bits "$leftovers_to_name"
  git -C "$worktree" reset -q --hard || loop_die "run: could not reset the kept worktree"
  git -C "$worktree" clean -qfd || loop_die "run: could not clean the kept worktree"
  # Neither verb above reaches a submodule the previous run's building left on another commit, which is dirt this
  # repair's own refusal names: the module's index already matches its own `HEAD`, so the reset has nothing to undo
  # there, and a module's path is tracked, so the clean leaves it alone. Measured 2026-10-25 in the kept worktree at
  # #309: `reset --hard` and `clean -fd` still printed the module path as modified, and
  # `submodule update --init --checkout <path>` printed nothing (issue #310). The path is the project's own, read
  # from the profile and only where the project carries a `.gitmodules`, and the checkout is best-effort with a
  # note exactly as the fresh worktree's is (D4).
  # …and the placement itself is `worktree.sh sync-module`, which also fetches a pin only the root tree's module holds
  # (measured 2026-10-28): `git -C"…" submodule update` here would be a second copy of that rule, and a second copy is a
  # second rule.
  if [ -n "$(loop_conf_value LOOP_SUBMODULE_PATH)" ] && [ -f "$worktree/.gitmodules" ]; then
    bash "$LOOP_DIR/worktree.sh" sync-module >/dev/null 2>&1 ||
      loop_note "$label: the submodule could not be checked out — the tree may still be dirty"
  fi
  # What is still dirty after both verbs and the checkout is dirt this repair cannot discard (a file inside the
  # module, say), so the repair says so and names it instead of announcing a clean tree the next start refuses.
  reset_after=$(git -C "$worktree" status --porcelain)
  if [ -n "$reset_after" ]; then
    loop_emit reset-cannot-discard label="$label" worktree="$worktree"
    loop_indent "$reset_after"
    return 1
  fi
  loop_emit reset-clean label="$label" worktree="$worktree"
}

# The caller's tree, put back where the round found it (issue #1098). A phase can write the project's own tree by
# absolute path, and the run's only answer to that was a sentence: the difference was recorded and left standing, so
# the next run's start-time check read its own child's leftover as an edit made while it was not running and stopped
# (`tools/loop/run.sh:645-665`). Two such refusals in a row stop the chain — measured four times in two days, #1080's
# `tools/loop/evidence-check.sh` and its spec hunk, #1034's five files and its archive directory. So the difference is
# removed where it is recorded: tracked paths restored with `git checkout --`, untracked paths removed, the record
# taken *before* the restore because that line is what a person acts on.
#
# The paths are the difference's — from the two readings of the project tree (issue #1495). The kept patch beside the
# item (#1092) is the record a person reads, not evidence of a write in the project tree: a path it names alone is the
# worktree's diff against the base and is left where it stands. Every one of them is removed, placed or not: the writes
# this was measured on all read
# `attributed=none`, because a worker's own shell in the project is deliberately unplaced, so a restore limited to
# placed differences would remove none of them — the owner's decision of 2026-11-26 on #1098. Two exclusions are owed
# and are not a judgement about the write: a path the caller had already changed before the round began is left where
# it is and named, because `checkout --` would discard the caller's own edit with the child's (that tree is what the
# start-time refusal still owes a reader, #988); and the run's own state directory is left alone, for the reason the
# same refusal leaves it alone — this process wrote it (`run.sh:649-654`).
restore_project_difference() { # restore_project_difference <report file> <before> <after> [kept patch] → 0 when every path is back
  local report="$1" before="$2" after="$3"
  local paths p entry now clause restored="" kept="" ours_left="" ours=0 state_rel state_dir_rel rc=0
  # The project tree's own reading is the only evidence of a write there (issue #1495): the paths the two readings
  # name are the round's candidates, and the patch the round kept (`$4`, #1092) records the difference for a person to
  # read but never decides what is removed — a path it names alone is the worktree's diff against the base.
  paths=$({ printf '%s\n' "$before"; printf '%s\n' "$after"; } | sed '/^work-tree=/d;/^[[:space:]]*$/d')
  paths=$(printf '%s\n' "$paths" | loop_drop_ignorable_writes | sed 's/^...//;s/ -> /\n/' | sort -u)
  state_rel="${LOOP_STATE_FILE#"$LOOP_ROOT"/}"
  state_dir_rel=$(dirname "$state_rel")
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    case "$p" in \"*\") p=$(printf '%s' "$p" | sed 's/^"/";s/"$//') ;; esac
    # the run's own record, which is the tree's dirt only because a project need not gitignore `.pi/`
    [ -n "$state_dir_rel" ] && [ "$state_dir_rel" != "." ] || state_dir_rel=""
    case "$p" in "$state_dir_rel"|"$state_dir_rel"/*) continue ;; esac
    # A path the caller had already changed is theirs, not the round's — unless the run's own start found the
    # tree clean (issue #1511): then the only writer of that path is a phase of this run, and a phase that meets
    # dirt its predecessor left must take it back, or the first phase that failed to restore makes the path the
    # caller's for the rest of the run. Measured 2026-12-25: 27 items were cut at their landing over
    # ` M openspec/specs/agent-issue-loop/spec.md` — a stale child's downgrade of the slot requirement — because
    # the marker below said "clean", no phase would restore it, and every landing refused over it.
    entry=$(printf '%s\n' "$before" | sed '/^work-tree=/d;s/^...//' | grep -F -x -- "$p" | head -1)
    loop_start_tree_state
    ours=0
    if [ -n "$entry" ] && [ "$loop_start_state" = clean ]; then entry=""; ours=1; fi
    if [ -n "$entry" ]; then kept="$kept$p "; continue; fi
    case "$p" in /*|*..*|"") continue ;; esac
    # Tracked or not is asked of the index, not of the reading: a path the project ignores (`openspec/changes/*/` is)
    # appears in no `git status` line at all, and `git clean` leaves it standing where it is — so a restore that read the
    # status would name it and leave it (measured: the kept patch then failed to apply, #1098).
    # Only a restore that happened is named as one (issue #1142): the checkout of a path under a directory the round
    # made read-only exits non-zero and leaves the path where it stands, and the KEPT reading below is what names that
    # remainder — a line that claims it was put back is the one line a person reads to know what was.
    if git -C "$LOOP_ROOT" ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
      if git -C "$LOOP_ROOT" checkout -- "$p" >/dev/null 2>&1; then restored="$restored$p "; fi
    else
      # A path the project ignores (`git check-ignore`) is the operator's, not the round's (issue #1496): the project
      # tree's readings never carry an ignored path, so one handed here is not a write the round made — the round's
      # own gitignored write is carried by its kept patch (#1099) — and it is left standing rather than deleted.
      if git -C "$LOOP_ROOT" check-ignore -q -- "$p" >/dev/null 2>&1; then
        continue
      fi
      git -C "$LOOP_ROOT" clean -qfd -- "$p" >/dev/null 2>&1
      if [ -e "$LOOP_ROOT/$p" ]; then rm -rf -- "$LOOP_ROOT/$p"; fi
      if [ ! -e "$LOOP_ROOT/$p" ]; then restored="$restored$p "; fi
    fi
    # …and a path this round owns but could not put back is a remainder of its own (issue #1511). The reading below
    # names what the two readings differ by, which is empty for a path that was already dirty when this round began:
    # without this line the very path the rule exists for — dirt a predecessor left, met again by this phase — is
    # taken back, fails, and is named nowhere. Measured 2026-12-25: 27 items were cut at their landing over
    # ` M openspec/specs/agent-issue-loop/spec.md` and no transcript named the path a person had to repair.
    if [ "$ours" -eq 1 ]; then
      case " $restored " in *" $p "*) ;; *) ours_left="$ours_left$p " ;; esac
    fi
  done <<EOF
$paths
EOF
  # What the tree still reads as a difference after the restore is a path this could not take back — a permission, a
  # path outside the root, or a writer that wrote again while it ran — and it is named rather than assumed clean: the
  # next round's start-time check reads this same reading and refuses on it.
  now=$(project_state)
  if project_state_differs "$before" "$now"; then
    clause=$(outside_write_clause_of "$before" "$now")
    printf 'LOOP-OUTSIDE-WRITE-KEPT: %s\n' "$clause" >> "$report"
    rc=1
  fi
  if [ -n "$restored" ]; then
    printf 'LOOP-OUTSIDE-WRITE-RESTORED: %s\n' "${restored% }" >> "$report"
  fi
  if [ -n "$ours_left" ]; then
    clause=$(printf '%s\n' "$before" | sed '/^work-tree=/d' |
      awk -v list=" $ours_left " '{ p=substr($0,4); if (index(list, " " p " ")) { print } }' |
      paste -sd'; ' - 2>/dev/null)
    [ -n "$clause" ] || clause="${ours_left% }"
    printf 'LOOP-OUTSIDE-WRITE-KEPT: %s\n' "$clause" >> "$report"
    rc=1
  fi
  if [ -n "$kept" ]; then
    printf 'LOOP-OUTSIDE-WRITE-NOT-OURS: %s — changed before this round began, so nothing of it was removed\n' "${kept% }" \
      >> "$report"
  fi
  return "$rc"
}

# The only push in the loop, and only when the run asked to publish (D4). A pull request is opened from the step
# below it, and only when the run was handed `--open-pr yes` (issue #1174): the push says the remote holds the head,
# the change request says somebody may review it, and a run asked for neither still does neither. It runs after the item is done, and a closed item's branch is gone by then — the run
# merged it and `release-branch` deleted it a few lines earlier. Pushing a refspec whose local ref no longer
# exists fails with git's `src refspec … does not match any`, so a run asked to publish printed two error lines
# for the branch it had removed itself (measured 2026-10-23 on #277, inside an otherwise green run). The flag
# publishes what still exists; a branch whose work is in the base is a skip, and the run says which it did. The base
# the landing was merged into is published by the same function (issue #1018): a landing is local until the remote's
# base carries it, and a CI-driven sensor reads that remote, not this tree.
push_branch() { # push_branch <branch>
  if ! git -C "$worktree" rev-parse --verify --quiet "refs/heads/$1" >/dev/null; then
    loop_emit publish-nothing branch="$1" --stderr
    return 0
  fi
  # A ref is attempted once per run (issue #1351): the request publishes the head it names, and the publish loop the
  # `--push` flag reaches would be the second attempt at the same ref — a second refusal of it is a second line for
  # one failure, and on a remote that answers it is a push git has nothing to send. The attempt and its refusal are
  # one site, so the record is written by whoever made the only attempt.
  case " ${publish_attempted:-} " in
    *" $1 "*)
      # …and a ref whose one attempt failed is still the refusal the run owes: the caller reads it from here.
      [ "${publish_refused_branch:-}" = "$1" ] && return 1
      return 0
      ;;
  esac
  publish_attempted="${publish_attempted:-} $1"
  # A branch that was rebased has a rewritten history, so the second push of it is a force — and the force carries a
  # lease (issue #1177): it overwrites the tip this tree last read and nothing else, so a head somebody else moved
  # since is refused by git instead of replaced by a rewrite. The first push of a branch has no remote ref to lease
  # against, and `--force-with-lease` refuses an absent one, so the lease is taken only when the remote holds it. A
  # remote that refused the push is a status its caller owes a record of (issue #1027): the function ends on the
  # `publish-failed` arm and returns 1, so `run.sh` can write the branch where the landing's sha is instead of
  # reading a success for a branch no remote carries.
  local lease=""
  if git -C "$worktree" rev-parse --verify --quiet "refs/remotes/origin/$1" >/dev/null; then
    lease="--force-with-lease"
  fi
  if ! git -C "$worktree" push $lease --set-upstream origin "$1" >&2; then
    loop_emit publish-failed branch="$1" --stderr
    # The refusal is **remembered**, not written: the attempt is made before the item is closed (the request publishes
    # the head) and the record the refusal belongs to only exists once the item is in the state, so the run writes it
    # from these facts at the one site that runs after the close (issue #1027, #1351).
    publish_refused_branch="$1"
    publish_refused_sha=$(git -C "$worktree" rev-parse --verify --quiet "refs/heads/$1" || true)
    publish_refused_remote=$(git -C "$worktree" rev-parse --verify --quiet "refs/remotes/origin/$1" || true)
    return 1
  fi
  return 0
}

# The branch is rebased onto the base before it is published (issue #1177), and the order is the whole point: a
# rebase rewrites the commits a gate read, so a gate that ran before the rebase validated a tree the base never
# receives. Rebased first, published second, and CI — which reads the head, not this tree — validates what lands.
# The work is `worktree.sh`'s `rebase-onto`, which owns branch mechanics; this keeps the record a run owes and says
# which of the three states the branch came back in. A branch that cannot be rebased is a record, not a refusal: its
# conflicting paths are named, the branch is left exactly as it stood, and the caller publishes it anyway. The
# landing is this tree's own merge (`close_merge`), so a conflict costs the change request's mergeability and never
# the item — which is what the report line is for.
# Whether every path in a rebase conflict is one the engine has a **written rule** for (`worktree.sh`'s
# `resolve_declaration_conflicts`): the families it resolves mechanically. A path outside them is a judgement, so the
# caller escalates it instead of handing it to a worker (issue #1896).
rebase_paths_are_ruled() { # <space-separated paths> → 0 every path has a rule
  local p
  for p in $1; do
    case "$p" in
      tools/loop/layout.tsv|tools/loop/shared.tsv) ;;
      openspec/specs/*|tools/loop/tests/*) ;;
      *) return 1 ;;
    esac
  done
  return 0
}
rebase_onto_base() { # <issue> <branch> <base> → 0 rebased, already current or absent; 1 the rebase conflicted
  local issue="$1" branch="$2" base="$3" reading behind ahead had_ref rc
  # A branch the pass fetches is not a previous attempt (issue #1545): `rebase-onto` fetches it into `refs/heads/` to
  # check it out, and the start of the item whose branch that is would then refuse it as `a previous attempt's work is
  # on it` — the repair the boundary makes becoming the refusal that stops the next item, and the mail the owner reads.
  # The ref is remembered here and dropped on every arm below.
  had_ref=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "refs/heads/$branch" 2>/dev/null || true)
  drop_fetched() {
    # The ref is dropped whatever it was — a branch this tree rebased locally and did not publish is not work the item
    # may be refused for, and the remote copy is the one a request reads (issues #1545, #1574) — **except** when the
    # remote holds no copy: then this tree is the only place the work exists, and a drop would destroy it. Measured
    # 2026-12-20: two kept branches (`fix/issue-1432-…`, `fix/issue-1472-…`) are local-only.
    [ -z "$branch" ] && return 0
    if git -C "$LOOP_ROOT" ls-remote --exit-code --heads origin "refs/heads/$branch" >/dev/null 2>&1; then
      git -C "$LOOP_ROOT" branch -D "$branch" >/dev/null 2>&1 || true
    fi
  }
  reading=$(bash "$LOOP_DIR/worktree.sh" rebase-onto "$issue" "$branch" "$base" 2>/dev/null)
  # Every arm carries the two counts in the same columns but the conflict arm carries the base and then the paths
  # between them (`worktree.sh`'s rebase-onto says at its printf), so the parse is per arm and never positional by
  # accident: a count is a whole number and a word that reached a `num` field is the emitter refusing the event.
  case "$reading" in
    conflict*) behind=$(printf '%s\n' "$reading" | awk '{print $4}'); ahead=$(printf '%s\n' "$reading" | awk '{print $5}') ;;
    *) behind=$(printf '%s\n' "$reading" | awk '{print $3}'); ahead=$(printf '%s\n' "$reading" | awk '{print $4}') ;;
  esac
  case "${behind:-}" in ''|*[!0-9]*) behind=0 ;; esac
  case "${ahead:-}" in ''|*[!0-9]*) ahead=0 ;; esac
  rc=0
  case "$reading" in
    absent*|current*)
      loop_emit pr-rebase issue="$issue" branch="$branch" base="$base" behind="${behind:-0}" ahead="${ahead:-0}" \
        outcome=current
      ;;
    conflict*)
      loop_emit pr-rebase issue="$issue" branch="$branch" base="$base" behind="${behind:-0}" ahead="${ahead:-0}" \
        outcome=conflict
      if [ -n "${report:-}" ]; then
        printf 'LOOP-PR-REBASE: %s does not take %s — %s. The branch was left as it stood.\n' \
          "$branch" "$base" "$(printf '%s\n' "$reading" | cut -d' ' -f6-)" >> "$report"
      fi
      # A conflict a rule cannot read is the item's own work, not the owner's (#1586): the paths are recorded with the
      # branch, and the pre-screen offers the item again as `rework` so a worker continues the attempt on this very
      # branch. Recorded only when the branch belongs to an item of this tracker — a request whose number stands in for
      # the issue has no item to hand the work to, and a record for it would be a candidate nothing can start.
      rebase_paths=$(printf '%s\n' "$reading" | cut -d' ' -f6- | tr ' ' '\n' | grep . | head -8 | tr '\n' ' ')
      bash "$LOOP_DIR/state.sh" rework-owed "$issue" --branch "$branch" --paths "${rebase_paths% }" >&2 || \
        loop_emit rework-unrecorded issue="$issue" --stderr
      # …and a conflict **no rule covers** is not handed to a worker for long (issue #1896): the engine resolves the
      # three families it has a written rule for (`worktree.sh`'s `resolve_declaration_conflicts`), and everything else
      # is a judgement about which side is right — which a worker may not make and cannot make without the item's
      # intent. Measured 2027-01-01: `#1882`, `#1896` and `#1893` each conflicted in a declaration file outside the
      # families and stood red for hours while every boundary re-offered the same rework. So the item is escalated with
      # the paths, and the owner's queue carries the question instead of a silent red request.
      if [ -n "${issue:-}" ] && [ -n "${rebase_paths% }" ] && ! rebase_paths_are_ruled "${rebase_paths% }"; then
        loop_labels escalate "$issue" \
          --reason "the request conflicts in a file no rebase rule covers, so which side is right is the owner's" \
          --evidence "$branch conflicts with $base in: ${rebase_paths% } (resolved by hand or by a written rule, never by a worker)" >&2 || \
          loop_note "the conflict of $branch could not be escalated on #$issue"
      fi
      rc=1
      ;;
    rebased*)
      loop_emit pr-rebase issue="$issue" branch="$branch" base="$base" behind="$behind" ahead="$ahead" outcome=rebased
      # A standing request this pass rebased is published below and keeps its local ref: the rebase rewrote the head
      # the request reads, and the branch is the only evidence of what it was rebased onto until the forge answers
      # again. Measured 2026-12-20: the drop took `fix/issue-21-an-attempt` after its own rebase and publish, so
      # `prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked` read `Not a valid object name` (issue #1579).
      rebased_here=1
      # The rebase rewrote history, so it is published with the force this pass leases itself. `push_branch` is not
      # used: it attempts one push per ref per run (issue #1351) and a second call returns without sending, which left
      # a rebased branch unpublished and its remote head stale (issue #1545).
      local lease=""
      git -C "$LOOP_ROOT" rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null 2>&1 && lease="--force-with-lease"
      git -C "$LOOP_ROOT" push $lease --set-upstream origin "$branch" >&2 || true
      ;;
    *) loop_emit pr-rebase issue="$issue" branch="$branch" base="$base" behind=0 ahead=0 outcome=current ;;
  esac
  [ -n "${rebased_here:-}" ] || drop_fetched
  return "$rc"
}

# The boundary pass (issue #1459/#1497): before the ceiling is read, every open request of the owner's own that
# the forge answers CONFLICTING is offered to `rebase_onto_base`, so the standing branch the base moved under is
# repaired instead of sitting out the run until a person rebases it. The pass is idempotent: a branch that already
# carries the base is skipped, and a dry run skips the pass at its callers. The forge unreachable writes nothing.
rebase_conflicting_requests() { # → 0, the owner's conflicting standing requests offered to the rebase
  local login prs number branch base mergeable issue repo bound offered settled=0 settled_missing=0 branch_ref ahead
  login=$(gh api user --jq .login 2>/dev/null) || return 0
  [ -n "$login" ] || return 0
  prs=$(gh pr list --limit 100 --json number,mergeable,headRefName,baseRefName,author 2>/dev/null) || return 0
  printf '%s\n' "$prs" | jq -e 'type == "array"' >/dev/null 2>&1 || return 0
  repo="${worktree:-$LOOP_WORKTREE}"
  [ -d "$repo" ] || repo="$LOOP_ROOT"
  # One candidate at a time (the owner's rule of 2026-12-23): a request is *chosen*, rebased, fixed and landed, and a pass
  # that offers every conflicted request at every boundary is the opposite — measured 2026-12-23: nineteen conflicting
  # requests offered at each of 535 launches, 1216 `conflict` outcomes, and the pre-screen itself paying minutes per pass
  # for branches no worker was going to touch. The next pass takes the next one, so nothing is starved and the cost of a
  # boundary is one rebase rather than the size of the pipe.
  bound="${LOOP_REBASE_REQUESTS_PER_PASS:-1}"
  case "$bound" in ''|*[!0-9]*|0) bound=1 ;; esac
  offered=0
  # A request this run has already recorded a rework for is not rebased again at the next boundary (#1584): the item is
  # work the run will take, and a pass that re-attempts the same conflict every pass writes a record per pass — measured
  # 2026-12-22, 240 records in 27 minutes for five branches, none of which the rebase could resolve.
  already_recorded=$(jq -r '[(.excluded // [])[] | select((.mechanism // "") == "conflict-rework") | (.issue | tostring)] | join(" ")' \
    "${LOOP_STATE_FILE:-/dev/null}" 2>/dev/null || true)
  while IFS=$'\t' read -r number branch base mergeable; do
    [ "$offered" -lt "$bound" ] || break
    [ -n "$number" ] && [ -n "$branch" ] && [ -n "$base" ] || continue
    # Two classes are offered to the same repair (issue #1703). A request the forge calls CONFLICTING has always been
    # offered; a request it calls MERGEABLE whose branch does not contain the base is the same problem one step
    # earlier — every check it ran was against an older tree, so the CLEAN the landing waits for cannot arrive, and
    # nothing else in the engine moves its base. Measured 2026-12-25: five requests (#1437 #1528 #1692 #1706 #1709)
    # stood mergeable, red and behind, and four of them went green only when a person merged main into the branch.
    case "$mergeable" in
      CONFLICTING) ;;
      MERGEABLE)
        behind_ref=$(git -C "$repo" for-each-ref --format='%(refname)' "refs/heads/$branch" "refs/remotes/*/$branch" 2>/dev/null | head -1)
        [ -n "$behind_ref" ] || continue
        git -C "$repo" merge-base --is-ancestor "$base" "$behind_ref" 2>/dev/null && continue
        ;;
      *) continue ;;
    esac
    issue=$(printf '%s\n' "$branch" | sed -n 's/[^0-9]*\([0-9][0-9]*\).*/\1/p')
    [ -n "$issue" ] || issue="$number"
    case " ${already_recorded:-} " in *" $issue "*) continue ;; esac
    # A branch that already carries the base is not rebased a second time at the same boundary.
    if git -C "$repo" merge-base --is-ancestor "$base" "refs/heads/$branch" 2>/dev/null; then continue; fi
    # The ref this request's branch actually is, wherever the tree holds it (#1666): the local branch once the pass
    # has fetched it, the remote-tracking ref otherwise. A branch in neither place is not a candidate at all, and the
    # old test let it through — a missing ref fails the ancestry check in the direction that offers it.
    branch_ref=$(git -C "$repo" for-each-ref --format='%(refname)' "refs/heads/$branch" "refs/remotes/*/$branch" 2>/dev/null | head -1)
    if [ -z "$branch_ref" ]; then
      settled_missing=$((settled_missing + 1))
      continue
    fi
    # A branch the base already contains carries nothing left to publish: rebasing it repairs no conflict, the forge
    # keeps answering CONFLICTING, and the next boundary offers it again — measured 2026-12-24, 59 attempts in one day
    # on a branch whose `rev-list --count <base>..<branch>` was 0. Settled work is set aside, counted, and not rebased.
    ahead=$(git -C "$repo" rev-list --count "$base..$branch_ref" 2>/dev/null || printf '0')
    if [ "${ahead:-0}" -eq 0 ]; then
      settled=$((settled + 1))
      continue
    fi
    offered=$((offered + 1))
    rebase_onto_base "$issue" "$branch" "$base" || true
  done < <(printf '%s\n' "$prs" | jq -r --arg login "$login" '
    .[]
    | select(.mergeable == "CONFLICTING" or .mergeable == "MERGEABLE")
    | select((.author.login // "") == $login)
    | [.number, .headRefName, .baseRefName, .mergeable] | @tsv' 2>/dev/null)
  # The pass says what it set aside, so a boundary that rebased nothing can be told from a boundary that found nothing
  # (#1666): the count is the number of requests the pipe holds that cannot be repaired, and it is meant to reach zero.
  [ "$settled" -eq 0 ] || loop_note "rebase: $settled request(s) set aside — the base already carries every commit they have"
  [ "$settled_missing" -eq 0 ] || loop_note "rebase: $settled_missing request(s) set aside — the branch is not in this tree"
  return 0
}

# The change request a run asked for (issue #1174): the loop's one write to the forge, and the only line in the
# engine that asks it to create one (the case `worktree#noPushWithoutTheFlag` counts the call). It publishes the head
# first through the same `push_branch` every publish takes, opens the request onto the base the landing goes to,
# and then records the forge's own reading of it — the checks the head carries, whether the forge can merge it and
# how many requests stand open — beside the number the forge answered with. A forge that is down is a refusal this
# returns rather than one it raises: the local merge is what lands the work, so the item keeps its closure either
# way and the run says which of the two it got.
open_pull_request() { # <issue> <branch> <base> → 0 when the forge holds the request, 1 when it refused
  local issue="$1" branch="$2" base="$3" url number reading checks mergeable open
  rebase_onto_base "$issue" "$branch" "$base" || true
  push_branch "$branch" || return 1
  url=$(gh pr create --head "$branch" --base "$base" --title "loop: $branch" \
    --body "Item #$issue, produced by the agent loop. The run's own record is the jsonl beside its state file." \
    2>/dev/null) || {
    # A request that already exists is not a forge that refused (#1516, #1463): measured 2026-12-22, two items were cut with
    # `create-refused` while their requests stood open — the forge refuses a create for a head branch that already has
    # one, and the engine read that as "the forge is down" and gave up on work that was published and ready. The existing
    # request is the one this run would have opened, so its number is used and the item goes on to its landing.
    existing=$(gh pr list --head "$branch" --json url --jq '.[0].url // empty' 2>/dev/null || true)
    if [ -n "$existing" ]; then
      loop_emit pr-exists issue="$issue" request="$(printf '%s\n' "$existing" | sed -n 's|.*/pull/\([0-9][0-9]*\).*|\1|p' | head -1)" --stderr
      url="$existing"
    else
      loop_emit pr-unreachable issue="$issue" why=create-refused --stderr
      return 1
    fi
  }
  number=$(printf '%s\n' "$url" | sed -n 's|.*/pull/\([0-9][0-9]*\).*|\1|p' | head -1)
  if [ -z "$number" ]; then
    loop_emit pr-unreachable issue="$issue" why=no-number --stderr
    return 1
  fi
  # The number the close arm asks the forge to land (issue #1349): the request's own, recorded where it is parses out
  # of the URL and handed to the arm by the entry, the way `merged_branch` travels.
  pr_number="$number"
  reading=$(loop_forge_reading "$number")
  checks=$(printf '%s\n' "$reading" | sed -n 's/^checks=\([^ ]*\).*/\1/p')
  mergeable=$(printf '%s\n' "$reading" | sed -n 's/.* mergeable=\([^ ]*\).*/\1/p')
  open=$(printf '%s\n' "$reading" | sed -n 's/.* open=\([0-9][0-9]*\).*/\1/p')
  loop_emit pr-opened issue="$issue" number="$number" branch="$branch" base="$base" \
    checks="${checks:-unknown}" mergeable="${mergeable:-unknown}" open="${open:-0}"
  return 0
}

