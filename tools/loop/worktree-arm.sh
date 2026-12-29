#!/usr/bin/env bash
# worktree-arm.sh — the entry's worktree arm: the one tree a run builds in and the start of each item it works — the
# run's own branch off the recorded base, the item's branch, the refusals a dirty tree and a moved base raise, the
# patch a kept tree carries and the pin the module's attempt is placed at (issue #1185, the worktree unit of #1164's
# chain).
#
# Sixth in the engine's order (`layout.tsv`): it reads `lib.sh`, `evidence.sh` and `leftovers.sh`, and `child.sh` for
# the memory floor's `host_free_mib`, which it sources itself because a driver case refuses a call to a function of a
# file the caller has not sourced (issue #892). It ends a run
# through the entry's own `end_run`, `stop_run`, `loop_state` and `loop_labels`, which stay in `run.sh` because the
# entry is what decides how a run stops. A file that is only functions, so `phases.tsv` names it behind the
# `worktree` row and a case can call the arm without the entry paying a phase before it.
#
# The `progress worktree` site stays in the entry: the arm performs the phase and the entry reports it, which is the
# shape `phases.tsv` is read for (`phases_sites` scans the entry), so `worktree_phase` sets the two names the site
# prints and emits nothing itself. The per-item half hands the loop a status instead of taking its edges: 0 the item
# started, 1 the next candidate is the queue's, 2 the run stops — the two edges `continue` and `break` stood for when
# this body ran inside the entry's own loop.
#
# Sourced by `run.sh`; the guard below makes a second read side-effect free.
[ -n "${LOOP_WORKTREE_ARM_SH:-}" ] && return 0
LOOP_WORKTREE_ARM_SH=1

# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"
# shellcheck source=tools/loop/leftovers.sh
source "$here/leftovers.sh"
# shellcheck source=tools/loop/child.sh
source "$here/child.sh"

worktree_phase() { # → the run's tree and branch, or the create's own exit; leaves `worktree` and `branch`
  # ── the working tree, once per run ──────────────────────────────────────────────────────────────
  worktree="$LOOP_WORKTREE"
  branch="loop-$(date -u +%Y%m%d-%H%M%S)"
  bash "$LOOP_DIR/worktree.sh" create --branch "$branch" || exit $?
  if [ -f "$worktree/.pi/loop-env.sh" ]; then
    # shellcheck source=/dev/null
    source "$worktree/.pi/loop-env.sh"
    export VCPKG_ROOT
  fi
  loop_emit worktree-started worktree="$worktree" branch="$branch" base="${base:0:12}"
}

# The item names a change the base already carries: `start-item`'s copy-in arm refuses to replace the committed
# directory (issue #1453), and the refusal is the item's, not the run's — the change has landed, so nothing is
# copied over it, the item is recorded settled and the next candidate is taken instead of the run stopping (issue
# #1772, measured 2026-12-27 on #1358's `the-factory-measures-itself`, committed on the base, which ended two runs
# in a row at this refusal). Called by the start's own refusal and by the retry inside the dirty-tree arm, which
# can meet the same landed change once the dirt it was retried over is discarded.
skip_item_whose_change_landed() { # <refusal text> → the item recorded skipped; the caller returns 1 for the next candidate
  local landed_change
  landed_change=$(printf '%s' "$1" | sed -n 's/.* the base already carries \([^ ]*\) (HEAD:.*/\1/p' | head -1)
  loop_state done "$issue" --result skipped --verdict settled --change "${item_change:-}" \
    --note "the change ${landed_change:-${item_change:-the item names}} is already on the base, so the item's work has landed and nothing is copied over it — skipped at the start rather than reworked (issue #1772)" >/dev/null
  loop_emit item-result issue="$issue" result=skipped detail=settled wall="0" rounds=0
  in_progress=""
}

# The class a refused start records (issue #1555): the refusal `start-item` already wrote is the evidence the arm
# holds, so map its shape onto the state's closed vocabulary and leave a shape it does not recognise as `refused`
# rather than inventing a class for it. The caller records the refusal's first clause in the note for that fallback.
block_stop_class_for_refusal() { # <refusal text> → the state's block class
  local text="${1:-}"
  case "$text" in
    *"base moved"*) printf 'base-moved' ;;
    *"carries commits the base does not"*|*"carries work the base does not"*) printf 'branch-carries-work' ;;
    *"gate-red"*|*"red gate"*|*"LOOP-GATE:"*) printf 'gate-red' ;;
    *"not clean"*) printf 'uncommitted' ;;
    *) printf 'refused' ;;
  esac
}

item_start_phase() { # <issue> → 0 the item started, 1 the next candidate, 2 the run stops
  issue=$1
  # A landing refusal is the record of the item it refused (issue #883), so an item starts holding none: the arm that
  # carries one clears it after its own `done`, and this is the other half of that promise — no later item can record
  # a landing the run never asked of it.
  merge_refused_branch=""
  merge_refused_paths=()
  # The host is read again for every item, because memory is what the previous item's own gate may have spent,
  # and it is read *before* the item's first child exists: below the recorded floor the item is recorded
  # `blocked` with the measurement and the number it was compared against, and the run stops. A run on a starved
  # host cannot become productive by taking the next item either — the gate that would have run there measures
  # the desktop session instead of the change (issue #209). Nothing was started, so nothing is escalated: this
  # is not a decision the item owes, it is a condition a person clears by freeing memory and re-running.
  # The engine's own files are what this run started with, or the change is named (#1581): a child that writes into the
  # project root can edit the loop's own scripts and its spec, and one that runs git there can revert the run's
  # uncommitted engine edits — measured 2026-12-22, when three of them vanished while the run was live. The item goes on:
  # the item's own work happens in its worktree, and the landing step is where a dirty project tree is refused. A guard
  # that stops the item instead would spin the run on a tree the item never touched, and the reason it wrote was not one
  # the state's block classes carry.
  if [ -n "${engine_digest:-}" ]; then
    loop_engine_digest "$LOOP_ROOT"
    engine_now="$LOOP_ENGINE_DIGEST"
    if [ "$engine_now" != "$engine_digest" ]; then
      loop_engine_moved "$LOOP_ROOT"
      engine_moved="$LOOP_ENGINE_MOVED"
      loop_emit engine-tree-changed issue="$issue"
      [ -z "$engine_moved" ] || loop_indent "$engine_moved"
      loop_state step A --name "engine-tree-changed-$issue" --status warn \
        --note "the engine's own files are not what this run started with: $(printf '%s' "${engine_moved:-not visible in the status, so the change was a revert}" | tr '\n' ' ')" >/dev/null 2>&1 || true
    fi
  fi
  free_mib=$(host_free_mib)
  if [ -n "$free_mib" ] && [ "$free_mib" -lt "$min_free_mib" ]; then
    shortfall="the host has ${free_mib} MiB available, below the recorded floor of ${min_free_mib} MiB (LOOP_MIN_FREE_MIB) — the item was not started"
    loop_state done "$issue" --result blocked --verdict blocked --stop-reason bound --note "$shortfall" >/dev/null
    loop_emit item-blocked issue="$issue" result=blocked reason="$shortfall"
    stop_run "$shortfall; free memory and re-run — a starved host cannot become productive by taking the next item"
    return 2
  fi
  # One item the tracker will not answer for is *unknown*: not a verdict about that item and not the end of the run.
  # The pre-screen has read that rule since #231 (a candidate it cannot read is recorded and the screen continues), and
  # this read — the one that happens once per item, asking for the comments a recorded decision arrives in — was the
  # last place that turned the same unknown into a `stop_run`: one unanswered read cost a run the budget it had left
  # (measured 2026-11-06, the 480-minute run that ended at 03:31Z with 108 minutes and 69 item slots unspent — the
  # record `.pi/issue-loop/runs/2026-11-06T21:19:06Z.json`: 480 min − 372 min elapsed = 108 min, 80 item slots − 11
  # recorded = 69). The read is the seam's own (`tools/issues/lib.sh`), so what reaches here is the failure the seam
  # handed back: a refusal it passes through without retrying, or a transport failure it retried and reported as
  # `tracker-unreachable`. The item is recorded with the word the screen writes for the same unknown and the queue
  # moves on: a tracker that answers nothing still ends the run, on the refusal streak `state.sh next` reads — the
  # count the engine is given (`LOOP_REFUSAL_STREAK_STOP`, `tools/loop/loop.conf:83`; 4 in this tree), not a pair
  # (issue #804).
  read_err=$(mktemp) || read_err=""
  if ! issue_json=$(loop_issue_json "$issue" --comments 2>"${read_err:-/dev/stderr}"); then
    read_error=$(tr '\n' ' ' < "${read_err:-/dev/null}" | sed -e 's/  */ /g' -e 's/ *$//')
    [ -z "$read_err" ] || rm -f "$read_err"
    loop_emit tracker-unreadable issue="$issue" error="${read_error:-the CLI gave no message}" --stderr
    loop_state done "$issue" --result blocked --verdict unreadable \
      --stop-reason unanswered \
      --note "the tracker could not be read for this item, so nothing is decided about it — ${read_error:-the CLI gave no message}" >&2 || true
    return 1
  fi
  [ -z "$read_err" ] || rm -f "$read_err"
  title=$(printf '%s' "$issue_json" | jq -r '.title // ""')
  # The item's class is a work input, not a label the worker guesses: a feature takes the propose-first path
  # while a bug and an improvement take the fix path (`tools/loop/prompts/worker.md`).
  class=$(printf '%s' "$issue_json" | jq -r '[.labels[]? | if type == "string" then . else .name end |
    select(startswith("class/")) | sub("^class/"; "")] | .[0] // ""')
  # The class that is planned before it is applied is the profile's value, not a word in the skeleton (D16).
  propose_class=$(loop_role proposeClass)
  slug=$(slugify "$title")
  [ -n "$slug" ] || slug="issue-$issue"
  # The change the item's body records (`finding-shape-at-filing`) is the plan a person wrote and gated: the run copies
  # it into the worktree and hands it over, so a tier-B item is never planned a second time. Empty is a tier-A item,
  # whose plan is the worker's own; nothing below reads the body for any other purpose.
  item_body=$(printf '%s' "$issue_json" | jq -r '.body // ""')
  item_change=$(issues_change_of "$item_body")
  changes_family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
  changes_family="${changes_family:-openspec/changes}"

  # The branch a rework continues (#1586): the boundary writes it into this run's own record beside the paths its rebase
  # refused over, and the start reads it there — not from the queue row, which a later screening replaces. An item with
  # the record starts *on its own branch* instead of being refused for carrying an attempt; the attempt is the point.
  item_rework=$(jq -r --argjson i "$issue" '[(.excluded // [])[] | select(.issue == $i) | select((.mechanism // "") == "conflict-rework") | .branch] | .[0] // ""' "${LOOP_STATE_FILE:-/dev/null}" 2>/dev/null || true)
  if [ -n "$item_rework" ]; then
    attempt_args=(--attempt "$item_rework")
    # The bound counts worker turns (#1588): this is the one place a turn is taken, so the record learns it here.
    loop_state rework-started "$issue" >/dev/null 2>&1 || true
  elif [ "$(bash "$LOOP_DIR/worktree.sh" branch-state "$issue" "fix/issue-$issue-$slug" 2>/dev/null | cut -f1)" = interrupted ]; then
    # The branch a bound left is resumable (issue #1759): `commit-interrupted` committed the tree the item's clock
    # ended under a `Loop-Interrupted:` commit, so `branch-state` answers `interrupted` — the state the item's own
    # `resumable` class records — and the successor continues on that branch instead of the verb setting it aside
    # and re-cutting from the base, which pays the same bound on the same item a second time. The arm decides it
    # here and the verb still infers nothing: a bare `start-item` keeps setting such a branch aside, which is what
    # keeps the class a decision of this arm rather than a property of the state.
    attempt_args=(--attempt "fix/issue-$issue-$slug")
  else
    attempt_args=()
  fi

  if ! start_out=$(bash "$LOOP_DIR/worktree.sh" start-item "$issue" "$slug" --change "${item_change:-}" \
      ${attempt_args[@]+"${attempt_args[@]}"} 2>&1); then
    relay "$start_out"
    case "$start_out" in
      # The base moved: the base branch is not what this run recorded, so nothing may be branched off it. That is a
      # stop with a reason, not a silent exit — a run that ends without recording why makes its own report read
      # "ended without recording a reason" and its numbers unattributable (#184, measured 2026-10-20). The reason
      # repeats what `check_base` observed — both commits — and adds nothing it cannot know: it used to claim the
      # base had "advanced while this run was open", which was false for a run opened from a feature branch whose
      # `init` had recorded that branch's commit instead of the base branch's (issue #301).
      *"base moved"*) stop_run "the base moved: $(printf '%s' "$start_out" | head -1 | sed 's/^base moved: //')"; return 2 ;;
      *"carries commits the base does not"*)
        # A previous attempt left a *finished* change on the item's branch — `start-item` has already set a
        # blocked attempt aside, so what reaches here carries one. What it carries decides: a finished change
        # with a green verification is merged and the item closed, and only a branch without that evidence is the
        # owner's — recorded and escalated rather than dropped, because an unrecorded refusal is how a run ends
        # with "nothing processed" and no reason (D7, D9, issue #232). The run then takes the next candidate.
        if adopt_finished_attempt "$issue" "fix/issue-$issue-$slug"; then
          in_progress=""
          return 1
        fi
        # An attempt of the item's own whose verification is not green is still the item's own work (#1588): the screen
        # ranked it first because that branch carries work the base does not, so escalating it here makes the run offer
        # work it then cannot start — the shape that stopped three runs on #1530 while its branch stood ready. Started
        # again on that branch instead: the tree becomes the attempt's head, and the worker's first turn is to make it
        # landable. Nothing is decided for the owner and no label is written. A start that still refuses falls through
        # to the escalation below, because a branch the run cannot stand on is the owner's after all.
        # The branch the refusal is about is named in the refusal itself (#1516): a title that changed since the branch
        # was cut slugifies differently, so a name rebuilt from the slug points at a branch nobody has — the start then
        # refuses again and the item is escalated for a branch that is right there.
        attempt_branch=${start_out#*branch }
        attempt_branch=${attempt_branch%% already exists*}
        case "$attempt_branch" in fix/*) ;; *) attempt_branch="" ;; esac
        [ -n "$attempt_branch" ] || attempt_branch=$(git -C "$LOOP_ROOT" for-each-ref --format='%(refname:short)' "refs/heads/fix/issue-$issue-*" 2>/dev/null | head -1)
        [ -n "$attempt_branch" ] || attempt_branch="fix/issue-$issue-$slug"
        if retried_out=$(bash "$LOOP_DIR/worktree.sh" start-item "$issue" "$slug" --change "${item_change:-}" \
            --attempt "$attempt_branch" 2>&1); then
          relay "$retried_out"
          start_out="$retried_out"
        else
          relay "$retried_out"
          start_out="$retried_out"
          escalated_label=""
          if loop_labels escalate "$issue" --reason "a previous attempt's branch carries work the base does not" \
            --evidence "branch ${attempt_branch:-fix/issue-$issue-$slug}" >&2; then
            escalated_label="$decision_label"
          fi
          stop_class=$(block_stop_class_for_refusal "$start_out")
          blocked_note="$start_out"
          if [ "$stop_class" = refused ]; then
            blocked_note="${start_out%%$'\n'*}"
            [ -n "$blocked_note" ] || blocked_note="$start_out"
          fi
          loop_state done "$issue" --result blocked --verdict blocked \
            --stop-reason "$stop_class" --note "$blocked_note" \
            --decision-label "$escalated_label" >/dev/null
          in_progress=""
          return 1
        fi
        ;;
      *"not clean"*)
        # The dirt is the *previous* item's unfinished work, not this candidate's failure (#284). The run used to
        # record only the first line of the refusal and end, so the item whose work the tree held — already
        # recorded for another reason — was named nowhere, the leftovers were attributed nowhere, and the item
        # that could not start went back into the queue untouched (measured 2026-10-23: 166 minutes into an 8 h
        # budget, 7 eligible items unworked). The tree's own branch marker names the item, so the leftovers are
        # recorded there and escalated exactly as the start-time pre-flight records them (#173), and the stop
        # reason names the files instead of the refusal's first line (issue #284, item (b) and (c)).
        # The candidate is not recorded and not escalated: nothing was done to it, and it stands in the queue as
        # its owner set it. Continuing down the queue is not an alternative and is not taken: the tree stays
        # dirty, nothing is discarded without `--reset-worktree`, so every later candidate would be refused the
        # same way and one cause would leave a blocked item per candidate.
        # …unless the dirt is the run's *own* (issue #664). A child this run ended at its cap left it, and
        # `keep_leftovers` has already written it to that item's patch — so the record the refusal protects is in
        # place, and the tree is the one this run has to start its next item on. It is discarded and the start
        # retried once; that is the whole difference between the dirt of *another* item, which still stops the run,
        # and the dirt of the item the run itself just ended. Measured 2026-10-26: #310 was ended at its cap at
        # 08:08:45Z and its patch written at 08:08:38Z, the start of #309 was refused at 08:09:04Z, and the run
        # stopped having spent 166 of its 400 minutes — 234 minutes and the one queued item unspent.
        marker=$(cat "$worktree/.pi/loop-branch" 2>/dev/null || true)
        owner_item=$(owner_of_marker "$marker")
        leftovers=$(git -C "$worktree" status --porcelain 2>/dev/null)
        leftover_files=$(printf '%s\n' "$leftovers" | sed '/^$/d' | paste -sd, - | sed 's/,/, /g')
        start_after_discard=0
        retry_refusal=""
        if recorded_leftovers_of "$owner_item" && discard_kept_worktree discard "$leftovers"; then
          loop_emit leftover-discarded issue="$owner_item" patch="$(loop_leftover_patch_of "$owner_item")" starts="$issue"
          # The console scrolls away, so the fact is written where a later reader looks for it: the run's own steps. The
          # item it belongs to already carries its record and its label, which is why this is a step and not a second
          # `done` for the same item — one record per item, and the record was the old arm's too.
          loop_state step A --name "leftovers-discarded-$owner_item" --status ok \
            --note "the work #$owner_item left after this run recorded it is kept at $(loop_leftover_patch_of "$owner_item") and was discarded so #$issue could start" >/dev/null 2>&1 || true
          retry_start_item
        elif submodule_only_dirt "$leftovers" && place_submodule_pin; then
          # The module on another pin is not work: nothing inside it was written, so the pin the base records is placed
          # and the start is retried — the case a person met before as "the worktree is not clean" under no item.
          loop_emit gitlink-pin-placed issue="$issue"
          retry_start_item
        fi
        if [ "$start_after_discard" -eq 0 ]; then
          # The retry is a start of its own and can be refused for a reason that has nothing to do with the dirt it
          # was retried over: the base moved while the child ran, or the branch carries work the base does not. That
          # reason is the refusal a reader needs, so it is the one recorded — read from the retry's own output, and
          # only the dirt keeps the attribution below (issue #664, round 2: without this, a retried start refused for
          # another reason was reported as "the worktree is not clean" with an empty list of files, on a tree the run
          # had just cleaned itself).
          case "$start_out" in
            *"not clean"*) ;;
            *"the base already carries"*)
              # The retry met the item's own landed change and not the dirt it was retried over (#664, round 2):
              # the item is skipped and the run goes on, exactly as at the start (issue #1772).
              skip_item_whose_change_landed "$start_out"
              return 1
              ;;
            *) stop_run "the item could not be started: ${retry_refusal:-$(printf '%s' "$start_out" | head -1)}"; return 2 ;;
          esac
          # Read again now and not before the retry: a discarded tree's files are gone, and a stop reason that named
          # them would name work nobody can find (issue #664, round 2).
          leftovers=$(git -C "$worktree" status --porcelain 2>/dev/null)
          leftover_files=$(printf '%s\n' "$leftovers" | sed '/^$/d' | paste -sd, - | sed 's/,/, /g')
          if [ -n "$owner_item" ]; then
            leftover_owner="the leftovers are #$owner_item's (branch $marker)"
          else
            leftover_owner="the worktree is on ${marker:-an unknown branch}, which names no item"
          fi
          # …and the leftovers it found are written down before the run ends (issue #308): they are this item's, the
          # item is named by the branch marker, and the stop reason below names the file — so `--reset-worktree` is no
          # longer the only repair a person has, and the work is readable after it. An item whose work this run already
          # wrote is **not** written again (issue #664, round 2): the tree it would read is the one the repair above
          # just discarded or half-discarded, so the second write would replace a record of real work with a header
          # and a residual, and the record is the whole reason the dirt is discardable in the first place.
          own_leftovers_of "$owner_item" || keep_leftovers "$owner_item"
          if [ "$dry_run" -eq 0 ] && [ -n "$owner_item" ]; then
            escalated_label=""
            if loop_labels escalate "$owner_item" \
              --reason "a start was refused mid-run because the worktree is not clean — the leftovers are this item's" \
              --evidence "branch ${marker:-unknown}, worktree $worktree: $leftover_files" >&2; then
              escalated_label="$decision_label"
            fi
            loop_state done "$owner_item" --result blocked --verdict blocked \
              --stop-reason uncommitted \
              --note "the worktree was not clean when #$issue was started: the leftovers are #$owner_item's, and no item can start until they are dealt with — $leftover_files" \
              --decision-label "$escalated_label" >/dev/null
          fi
          stop_run "the item could not be started: the worktree is not clean — $leftover_owner, so #$issue and no item after it can start until they are dealt with: $leftover_files${leftover_patch:+ (the work is kept in $leftover_patch)} (repair: --reset-worktree discards them, and names them before it does)"
          return 2
        fi
        ;;
      *"the base already carries"*)
        # The item's change has landed: the refusal is the item's, so it is recorded skipped and the next candidate
        # is taken rather than the run stopping (issue #1772).
        skip_item_whose_change_landed "$start_out"
        return 1
        ;;
      *) stop_run "the item could not be started: $(printf '%s' "$start_out" | head -1)"; return 2 ;;
    esac
  fi
  # A blocked attempt's branch is kept under a name of its own instead of being overwritten (issue #232), and
  # the run prints exactly that line: the rename is the only record of where those commits went, and the start's
  # captured output also holds git's own chatter, which the run does not repeat. The same one line is printed for
  # the attempt the run *continued* (issue #1759): a run that resumes the work its predecessor's bound stopped says
  # so, and the line is the start's own rather than a second sentence about it.
  case "$start_out" in
    *set-aside:*) printf '%s\n' "$start_out" | grep '^set-aside:' || true ;;
    *'(resumable —'*) printf '%s\n' "$start_out" | grep '^item #' || true ;;
  esac
  loop_labels pick "$issue" || {
    loop_emit progress-mark-failed issue="$issue" --stderr
    stop_run "the in-progress label could not be written on #$issue"
    return 2
  }
  in_progress="$issue"
  # The state names the item from here on and not only a phase: `.current` is what `state.sh show` prints and
  # what `done` clears, so a person who opens the state of a killed run reads which item was in flight instead
  # of resolving the worktree's branch marker by hand (issue #263). Its `change` is the name the run asks the
  # worker for — the same slug the branch carries — because the change the worker files is not known until it
  # reports, and `done` records that one beside the item.
  change_hint="${item_change:-$(if [ "$class" = "$propose_class" ]; then printf add; else printf fix; fi)-$slug}"
  loop_state start "$issue" --change "$change_hint" >/dev/null || {
    loop_emit progress-record-failed issue="$issue" --stderr
    stop_run "the state could not name #$issue as the item in progress"
    return 2
  }

  item_dir="$stage_dir/items/$issue"
  mkdir -p "$item_dir"
  # The one place beside its change a child may write (issue #800): `run_child` starts every child in the project's
  # own tree, so a write with a project-relative path lands in the tree the landing step needs clean, and writing
  # beside the change was the only path a child had. It is created before the prompt that names it is rendered, so
  # the directory a child reads out of its prompt is one that exists.
  scratch_dir="$item_dir/scratch"
  mkdir -p "$scratch_dir"
  # What the run copied into the worktree, beside the item's other evidence: the source directory, the file count and
  # the bytes are the run's own record of the preparation, and `loop-clean.sh` reports the source from the state.
  if [ -n "$item_change" ] && [ -f "$LOOP_STATE_FILE" ]; then
    jq --arg i "$issue" '(.changeCopies // {})[$i] // empty' "$LOOP_STATE_FILE" > "$item_dir/change-copy.json" 2>/dev/null || true
  fi
  # The report a person can tail while the item is worked, named where the item starts: the child's own stream
  # arrives only when it exits, so that file is the view that exists in between (issue #191).
  return 0
}

# ── the delivery arm (issue #1160, issue #1286) ────────────────────────────────────────────────────────────
#
# The tree a bound-ended child left is the item delivery when the gate run on that very tree passed and the
# round blocking count is zero: the arm commits it and reads the change back, because every arm below it
# reads that change — the no-archived-change block, the evidence check and the closure own evidence path.
# The entry keeps the guard (`$cut_delivery`) and the `progress commit` site the phase table names; what
# moves here is the work, and it hands back the three values those arms read.
delivery_commit() { # <issue> <slug> → sets $head_now, $archives and $change from the delivered tree
  local issue="$1" slug="$2"
  bash "$LOOP_DIR/worktree.sh" end-item "$issue" "$slug" >/dev/null 2>&1 || true
  head_now=$(bash "$LOOP_DIR/worktree.sh" head 2>/dev/null)
  # …and the change is read again now that the archive is committed, because every arm below reads it.
  archives=$(git -C "$worktree" diff --name-only "$base"..HEAD -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 3 {print $4}' | sort -u)
  change=$(printf '%s\n' "$archives" | grep -x -- "${change_claim:-}" 2>/dev/null | head -1)
  [ -n "$change" ] || change=$(printf '%s\n' "$archives" | head -1)
}
