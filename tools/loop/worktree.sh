#!/usr/bin/env bash
# worktree.sh — the working tree and the branches, owned by the run and never by an agent.
#
# Git is the part of the landing step that is mechanical, and this repository's most fragile one
# (design D4, proposal "Why"): one worktree per run so the measured 11-minute cold build is paid once,
# one branch per item off the run's recorded base so items can land independently, and a commit per
# step with the shape this repository already uses. No phase of an item invokes version control on its
# own behalf, and nothing pushes unless the run asked to publish.
#
# A stale base is refused rather than worked on: an item built on a tree nobody reviewed is worse than
# an item not started (D4). The worktree is kept at the end of a run — it is the next run's warm checkout —
# and removed only when the run asked for it. A kept tree keeps its sources and its git state and loses the
# module build directories the project records (`strip-scratch`): the next build regenerates them and no
# item reads them, and carrying them cost 1.9 GB per kept worktree (issue #210).
#
# Exit: 0 ok, 2 usage, 3 stop, 5 refuse.
#
# Usage:
#   worktree.sh create [--base <sha>] [--branch <name>]
#   worktree.sh start-item <issue> <slug> [--change <name>]
#   worktree.sh continue-item <issue> [checkpoint|bound]
#   worktree.sh commit-interrupted <issue> <slug> <why>
#   worktree.sh end-item <issue> <slug>
#   worktree.sh adopt-item <issue> <branch> [--outside-write-decides yes|no] [--outside-write-note <note>]
#   worktree.sh branch-state <issue> <branch>
#   worktree.sh set-aside <issue> <branch>
#   worktree.sh merge-item <issue> <branch> [--outside-write-decides yes|no] [--outside-write-note <note>]
#   worktree.sh release-branch <branch> [forge|local]
#   worktree.sh prune-landed [--apply]
#   worktree.sh record-review-round <issue> <change> <round> requested|passed|cut|rework-cut
#   worktree.sh record-review-failure <issue> <change> <round>
#   worktree.sh head
#   worktree.sh status
#   worktree.sh sync-module
#   worktree.sh check-module-pin [<base>]
#   worktree.sh strip-scratch
#   worktree.sh remove
#   worktree.sh repair <issue> [change]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"

loop_resolve
worktree="$LOOP_WORKTREE"

# `--slot <n>` gives a command its own tree (issue #1402). The run holds more than one item at a time, and two items in
# one tree is two writers in one checkout — measured 2026-12-15, when a deleted kept tree ended a run mid-item. Slot 1
# is the tree this engine has always held (`$LOOP_WORKTREE`, reused warm); a second slot is `.pi/worktrees/item-<n>`,
# created from the same base and stripped by the same code. The flag is read here, once, so every command takes it
# without its own parser growing a case for it; `LOOP_SLOTS` is the ceiling the project records and a slot above it is
# refused rather than silently created.
slot=""
slot_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --slot) [ $# -ge 2 ] || loop_die "--slot needs a number"; slot="${2:-}"; shift 2 ;;
    *) slot_args+=("$1"); shift ;;
  esac
done
set -- ${slot_args[@]+"${slot_args[@]}"}
if [ -n "$slot" ]; then
  case "$slot" in ''|*[!0-9]*|0) loop_die "--slot takes a number from 1 to LOOP_SLOTS, not '$slot'" ;; esac
  slots=$(loop_conf_value LOOP_SLOTS)
  case "$slots" in ''|*[!0-9]*|0) slots=1 ;; esac
  [ "$slot" -le "$slots" ] || loop_die "slot $slot is above LOOP_SLOTS=$slots — raise the key or use a slot it names"
  # The slot reaches every `state.sh` call this script makes (issue #1402): `state_base`, `record-change-copy` and
  # `record-resume` all resolve their state from `LOOP_SLOT`, so a slot's tree is read against the slot's own state
  # and never the first slot's.
  loop_slot_set "$slot"
  [ "$slot" -eq 1 ] || worktree="$LOOP_ROOT/.pi/worktrees/item-$slot"
fi

gitw() { git -C "$worktree" "$@"; }
gitr() { git -C "$LOOP_ROOT" "$@"; }

state_base() {
  bash "$LOOP_DIR/state.sh" get run.base
}

# The one submodule path a worktree does not inherit, read from the loop's configuration (D4): the path is the
# project's, so the loop never names one. Both paths of `create` owe it — the fresh one inherits no module at all,
# and the reused one inherits the previous branch's (issue #309) — so it is one step with one note. Best-effort,
# because a project with no submodule, no local properties or no vendored dependency is a project the loop still
# has to serve (D16).
#
# A pin the module's own clone cannot obtain is placed from the root checkout's module, and that fallback is why
# this is a command of its own rather than two lines in `create`. The module inside a loop worktree is a clone of
# its own, with the project's URL, so a commit only the root tree holds — a pin bumped before its branch was
# pushed — is a commit no fetch into that clone can reach by that URL, and the module then stays on its old pin:
# the superproject reports that as dirt under no item. Measured 2026-10-28: the pin was two unpublished commits
# ahead of the branch the module's origin already carried, the update ended in `upload-pack: not our ref`, and a run
# with 600 minutes left stopped after 69 seconds on `M <the module's path>`. One copy of the rule, because
# `run.sh`'s pre-flight and its two repairs call this command.
submodule_pin() { gitw rev-parse --verify --quiet "HEAD:$1" 2>/dev/null || true; }
module_holds() { # <path> <pin> → 0 when the module clone inside the worktree already has that commit
  [ -n "${2:-}" ] || return 1
  git -C "$worktree/$1" cat-file -e "$2" 2>/dev/null
}
fetch_pin_from_root() { # <path> <pin> → 0 when the worktree's module can now reach the pin
  local path="$1" pin="$2"
  module_holds "$path" "$pin" && return 0
  [ -n "$pin" ] && [ -d "$LOOP_ROOT/$path" ] || return 1
  git -C "$worktree/$path" fetch -q --no-tags "$LOOP_ROOT/$path" \
    '+refs/heads/*:refs/remotes/loop-root/*' >&2 || return 1
  module_holds "$path" "$pin"
}
sync_submodule() { # <the name this step prints itself under>
  local path
  path=$(loop_conf_value LOOP_SUBMODULE_PATH)
  [ -n "$path" ] && [ -f "$worktree/.gitmodules" ] || return 0
  if gitw submodule update --init --checkout "$path" >&2; then return 0; fi
  # The clone exists by now — the update initialises it before it checks anything out — so a pin only this machine
  # holds is fetched into it from the root tree's own module and the placement is retried once.
  if fetch_pin_from_root "$path" "$(submodule_pin "$path")" &&
     gitw submodule update --init --checkout "$path" >&2; then
    printf 'worktree: the module was placed from the root checkout — the pin is on no remote the module fetches\n'
    return 0
  fi
  loop_note "$1: the submodule could not be checked out — the build may not be able to run"
}
# The check a run pays before the pre-screen, because the failure it catches costs a whole run: the base's gitlink
# has to be a commit some clone the worktree can read holds, or every start on that base is refused as dirt nothing
# can place. Silent when it is reachable and for a project with no module; refuses with the repair in the message,
# so a person reads what to push instead of a run that ended under no item (measured 2026-10-28).
cmd_check_module_pin() { # [<base>]
  local base="${1:-}" path pin
  path=$(loop_conf_value LOOP_SUBMODULE_PATH)
  [ -n "$path" ] && [ -f "$LOOP_ROOT/.gitmodules" ] || return 0
  [ -n "$base" ] || base=$(state_base)
  pin=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "$base:$path" 2>/dev/null || true)
  [ -n "$pin" ] || return 0
  if module_holds "$path" "$pin"; then return 0; fi
  if [ -e "$LOOP_ROOT/$path/.git" ]; then
    git -C "$LOOP_ROOT/$path" cat-file -e "$pin" 2>/dev/null && return 0
    loop_refuse "the base ${base:0:12} pins $path at ${pin:0:12}, a commit neither this tree's module nor the worktree's holds — push it in the module (git -C $path push origin <branch>) or pin a commit the module's origin carries"
  fi
  # The root tree has no module checked out, so which commits its clone would carry is not a question this host can
  # answer offline: the placement itself decides, and the start-time refusal names the pin if it cannot.
  loop_note "check-module-pin: $LOOP_ROOT/$path is not checked out — a pin only that clone holds cannot be placed"
}
cmd_sync_module() {
  [ -d "$worktree" ] || loop_die "sync-module: no worktree at $worktree"
  sync_submodule sync-module
  gitw status --porcelain
}

cmd_create() {
  local base="" branch="" dirty
  while [ $# -gt 0 ]; do
    case "$1" in
      --base) need_value "$@"; base="${2:-}"; shift 2 ;;
      --branch) need_value "$@"; branch="${2:-}"; shift 2 ;;
      *) loop_die "create: unknown argument $1" ;;
    esac
  done
  [ -n "$base" ] || base=$(state_base) || loop_die "create: no base commit — run 'state.sh init' first"
  [ -n "$branch" ] || branch="loop-$(date -u +%Y%m%d-%H%M%S)"

  if [ -e "$worktree" ]; then
    # The worktree is kept at the end of a run so the next run inherits its warm checkout (D4): a second
    # run reuses it, on a branch of its own off its own base. A dirty tree is refused rather than
    # carried, because the previous run's unfinished work is not this run's to commit — the run's own
    # pre-flight refuses this earlier, under the item the marker names and with the repair flag offered
    # (issue #173), and this refusal stays for `create` used on its own.
    gitr worktree list --porcelain | grep -qx "worktree $worktree" ||
      loop_refuse "$worktree exists but is not this repository's worktree — remove it and run again"
    dirty=$(git -C "$worktree" status --porcelain)
    [ -z "$dirty" ] || loop_refuse "the worktree at $worktree is not clean — the previous run left work behind:
$dirty"
    git -C "$worktree" switch -c "$branch" "$base" >&2 || loop_die "create: could not branch from the base in the kept worktree"
    # The switch moves the superproject's gitlink to the commit the new base records and leaves the module's own
    # worktree on the pin the previous branch carried, so the tree is dirty the moment it is switched: `start-item`
    # refuses it mid-run, under no item, and the run ends with every queued item unworked (issue #309). The tree is
    # clean before the switch — that is what the refusal above asserts — so the checkout below discards nothing of a
    # previous run's work; it places the module on the pin this base records, as the fresh path does.
    sync_submodule worktree
    printf '%s\n' "$branch" > "$worktree/.pi/loop-branch"
    printf 'worktree %s reused (branch %s from %s)\n' "$worktree" "$branch" "${base:0:12}"
    return 0
  fi
  gitr worktree add "$worktree" -b "$branch" "$base" >&2 || loop_die "create: git worktree add failed"

  # Four inputs a fresh worktree does not inherit (REFERENCE.md, "Running the loop in a worktree").
  # Each is best-effort with a note, because a project with no submodule, no local properties or no
  # vendored dependency is a project the loop still has to serve (D16).
  sync_submodule worktree
  local local_props=0
  for f in "$LOOP_ROOT"/local.prop*; do
    [ -e "$f" ] || continue
    cp "$f" "$worktree/" && local_props=$((local_props + 1))
  done
  mkdir -p "$worktree/.pi/skills"
  cp -a "$LOOP_ROOT"/.pi/skills/openspec-* "$worktree/.pi/skills/" 2>/dev/null || true
  # Only the *generated* skills are seeded: `.pi/skills/openspec-*` is gitignored, so a fresh worktree does not
  # carry it, while the hand-written skills are versioned and arrive with the checkout. A copied one that is
  # versioned was a second copy of the tree's own file and nothing read it (issue #255).

  # `VCPKG_ROOT` is exported for the children from a file inside the worktree, not as a symlink: a
  # symlink named `vcpkg` is untracked and pollutes `git status`, which the run reads for evidence.
  # `run.sh` sources this file for every child it starts, and `gate.sh` sources it for itself — a gate typed by
  # hand in this tree used to run without the dependency root and fail at configuration, in 21 s, having executed
  # no test (issue #267).
  {
    printf '# Written by tools/loop/worktree.sh — the machine-local environment a child needs.\n'
    printf 'export VCPKG_ROOT=%q\n' "$LOOP_ROOT/vcpkg"
  } > "$worktree/.pi/loop-env.sh"

  printf 'worktree %s on branch %s from %s (%s local.prop* copied)\n' \
    "$worktree" "$branch" "${base:0:12}" "$local_props"
  printf '%s\n' "$branch" > "$worktree/.pi/loop-branch"
}

# The base the run recorded is the commit every item descends from. If the branch the run started on
# has moved, the next item would be built on a tree nobody reviewed, so it is refused with both
# commits named (D4).
base_ref() { loop_base_ref; }

check_base() {
  local base ref current
  base=$(state_base)
  ref=$(base_ref)
  current=$(gitr rev-parse --verify --quiet "$ref") || { loop_note "worktree: no '$ref' to compare the base against"; return 0; }
  if [ "$current" != "$base" ]; then
    printf 'base moved: %s is %s but this run recorded %s — refusing to build on a stale base\n' \
      "$ref" "${current:0:12}" "${base:0:12}"
    printf '  %s\n  %s\n' "$(gitr log -1 --format='%h %s' "$base")" "$(gitr log -1 --format='%h %s' "$current")"
    exit "$LOOP_REFUSE"
  fi
}

# The landing step merges into the project's **own tree**, so what a merge there moves is the branch that tree has
# checked out — never "the base" in the abstract. `check_base` compares the base *ref* with the base this run
# recorded and answers nothing about the checkout, so the precondition the two merge commands' comments assert is
# verified here instead of being relied on: a tree switched to another branch mid-run — the start's own guard
# (#301) covers the tree a run is opened on, not one a person switches while it is open — either fails the
# fast-forward after an item's whole budget, or, when the checkout merely fast-forwards to the item's branch,
# absorbs the merge while the base stays where it was. The run then re-reads the unchanged base, records it, and
# closes the item with its fix on neither (issue #302, from the read-only review of #301). Both branches are named,
# because the repair is a `switch` to the second one.
check_checkout() {
  local branch
  branch=$(gitr symbolic-ref --quiet --short HEAD 2>/dev/null) || branch=""
  if [ "$branch" != "$(base_ref)" ]; then
    loop_refuse "the project tree is on ${branch:-a detached HEAD}, not the base branch $(base_ref) — the merge lands in this tree, so switch it to $(base_ref) first"
  fi
}

# The change an item's body records, copied into the item's worktree whole (design D1 of
# `loop-consumes-a-prepared-change`): the run cuts every worktree from the base, and a change a person wrote in the
# project tree is not in that base until an item's first commit carries it (issue #1455), so the plan reaches the
# worker only if the run puts it there. The directory family is the project's (`LOOP_CHANGE_SOURCE_DIR`), never a
# literal here.
#
# What is copied is the change directory and nothing else: the walk never follows a symlink (a link below the change
# is skipped, not recreated, so the worktree cannot reach out of itself through it) and no other path of the project
# is read — a build directory outside the change is not a change artifact.
copy_named_change() { # <issue> <change> — refuses when the tree holds no such change (exit 5)
  local issue="$1" change="$2" family rel src dest entry files bytes
  case "$change" in ''|*/*|.|..) loop_die "start-item: --change takes one change directory name, not '$change'" ;; esac
  family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
  family="${family:-openspec/changes}"
  rel="$family/$change"
  src="$LOOP_ROOT/$rel"
  dest="$worktree/$rel"
  if gitw cat-file -e "HEAD:$rel" 2>/dev/null; then
    # The base already carries the plan, so there is nothing to copy and nothing to refuse *unless* the tree beside it
    # has moved on: the worktree is cut from that same base, so the plan is already in it (issue #1873). Refusing here
    # made the two states the item can be in the only two that exist — absent, where the pre-screen excludes the item
    # as `change-unreadable` and no run ever creates the plan, and present in the base, where `start-item` refused it
    # and the run recorded the item `settled`. Nine items were in the second state on 2026-12-31 and one of them,
    # #1872, had spent six weeks excluded in the first.
    loop_note "start-item: the base already carries $rel — the plan the worktree is cut from is the one this item works"
    return 0
  fi
  if [ ! -d "$src" ]; then
    loop_refuse "the change '$change' that #$issue names is not in the tree — looked for $rel: the worktree is cut from the base and a new change lives only in the project tree until its first commit, so the run copies it in, and an absent source is a refusal rather than an empty directory"
  fi
  mkdir -p "$dest" || loop_die "start-item: could not create $rel in the worktree"
  while IFS= read -r -d '' entry; do
    case "$entry" in "$src"/*) ;; *) continue ;; esac
    if [ -L "$entry" ]; then continue; fi
    if [ -d "$entry" ]; then mkdir -p "$dest/${entry#"$src"/}"; continue; fi
    [ -f "$entry" ] || continue
    mkdir -p "$(dirname "$dest/${entry#"$src"/}")" &&
      cp -p -- "$entry" "$dest/${entry#"$src"/}" ||
      loop_die "start-item: could not copy ${entry#"$src"/} into the worktree"
  done < <(find "$src" -mindepth 1 -print0 2>/dev/null)
  # The change names the item it answers (issue #1455): the number is not new information at creation time — the item
  # has it — and a change that names no issue is the husk the hygiene check refuses. A field already written is left
  # alone.
  if [ -f "$dest/.openspec.yaml" ] && ! grep -qE '^x-issue:' "$dest/.openspec.yaml"; then
    printf '\nx-issue: %s\n' "$issue" >> "$dest/.openspec.yaml" ||
      loop_die "start-item: could not write x-issue into $rel/.openspec.yaml"
  fi
  files=$(find "$dest" -type f 2>/dev/null | wc -l | tr -d ' ')
  bytes=$(loop_bytes_of "$dest")
  if [ -f "$LOOP_STATE_FILE" ]; then
    bash "$LOOP_DIR/state.sh" record-change-copy "$issue" --change "$change" --source "$rel" \
      --files "$files" --bytes "$bytes" >&2
  fi
  printf 'change: %s copied into the worktree for #%s (%s file(s), %s B)\n' "$rel" "$issue" "$files" "$bytes"
}

# The work a child the run ended at a bound left is the next attempt's input, not a record nobody reads (issue #754).
# The run commits nothing the child did not claim — `keep_leftovers` writes the tree to the item's patch and the branch
# stands at the base (`spec.md`, "A child the run ended itself leaves no commit") — so the next attempt had exactly one
# account of that work to start from: the patch. It is applied **here**, on the branch just cut from the base and before
# a worker exists, so the item is worked on what it had done instead of paying for the same reading from zero. Nothing
# is committed: what the tree holds is the child's unclaimed work, and what the next child makes of it is its claim.
#
# The same applier serves the **run that cut the child** (issue #851), which needs one thing more than a later run does:
# see `continue_from_leftover` below.
#
# A patch that does not apply is not a discarded record either (measured 2026-11-08 on three kept patches: items/791 and
# items/729 exit 1, items/16 exit 128) — `--3way` absorbs a base that moved under the diff, and when that also fails the
# tree is put back on the base and the non-apply is recorded with the item, so the item is workable from the base and the
# report's reader learns why it started there.
resume_from_leftover() { # <item> → 0 the kept patch is applied, 1 there is none, 2 nothing applied
  local item="$1" patch
  patch=$(loop_leftover_patch_of "$item")
  [ -s "$patch" ] || return 1
  if gitw apply --whitespace=nowarn "$patch" >/dev/null 2>&1 ||
     gitw apply --3way --whitespace=nowarn "$patch" >/dev/null 2>&1; then
    record_resume "$item" "$patch" applied
    printf 'resume: #%s starts on the work a bound-ended child left, applied from %s\n' "$item" "$patch"
    return 0
  fi
  # `--3way` stops in the middle of a patch it cannot finish, and a half-applied tree is the one thing this step may not
  # hand a worker: the branch was cut from the base two lines up, so what the attempt leaves behind is that base.
  gitw reset -q --hard >&2 && gitw clean -qfd >&2 ||
    loop_die "start-item: could not undo the kept patch that does not apply"
  record_resume "$item" "$patch" no-apply
  printf 'resume: the work a bound-ended child left in %s does not apply — #%s starts from the base, and the item records it\n' \
    "$patch" "$item"
  return 2
}
# What the resume step found, in the item's own record (`state.sh record-resume`). A start runs before the run knows what
# the item will become, so the outcome is written beside the run state and `done` folds it into the note: one place, because
# every arm that records an item writes its own prose. A run with no state file — a bare `start-item` — records nothing.
record_resume() { # <item> <patch> <applied|no-apply> [detail]
  local item="$1" patch="$2" outcome="$3" detail="${4:-}"
  [ -f "$LOOP_STATE_FILE" ] || return 0
  if [ -n "$detail" ]; then
    bash "$LOOP_DIR/state.sh" record-resume "$item" --patch "$patch" --outcome "$outcome" --detail "$detail" >&2 || true
    return 0
  fi
  bash "$LOOP_DIR/state.sh" record-resume "$item" --patch "$patch" --outcome "$outcome" >&2 || true
}

# The patch a run cut its own child for, applied by that same run (issue #851). A run of 2026-11-11 ended two of eight
# items at `LOOP_ITEM_CONTEXT_MAX`, kept 1 010 460 B and 1 323 610 B of their work in their own patches — 44 % of the
# run's spend, closing nothing — and then stopped on an empty queue 435 min before its own deadline; the next run's
# applier failed on both, because the base had moved under them between the runs (2 of 2). Applying it in the run that
# cut it is the one moment the tree the patch was taken from is the tree it is applied to.
#
# `resume_from_leftover` is the applier, unchanged. What this adds is the tree it is applied **to**: the run is still
# standing in what the killed child left, which is the patch's own content, so the diff cannot be applied to it and
# nothing is gained by trying. The branch's HEAD is therefore what the tree is put back on first — the branch carries no
# commit of that child's (`keep_leftovers`' rule) — and what the continuation starts on is exactly what the record
# holds, not a file a process killed with `SIGKILL` left half-written. Only the ignored paths under the record directory
# that the patch **carries** are removed before it is applied: `keep_leftovers` names the ones above its size bound and
# copies nothing of them, so those are in the tree and in no record, and they stay.
continue_from_leftover() { # <item> [checkpoint] → 0 applied, 1 no patch, 2 no apply (the codes `resume_from_leftover` returns)
  local item="$1" reason="${2:-bound}" patch path record_dir rc=0
  case "$item" in ''|*[!0-9]*) loop_die "continue-item: usage: worktree.sh continue-item <issue> [checkpoint|bound]" ;; esac
  case "$reason" in bound|checkpoint) ;; *) loop_die "continue-item: the reason is bound or checkpoint, not '$reason'" ;; esac
  [ -d "$worktree" ] || loop_die "continue-item: no worktree at $worktree — run 'create' first"
  patch=$(loop_leftover_patch_of "$item")
  [ -s "$patch" ] || return 1
  gitw reset -q --hard >&2 || loop_die "continue-item: could not put the worktree back on its branch's HEAD"
  gitw clean -qfd >&2 || loop_die "continue-item: could not remove the untracked work the ended child left"
  record_dir="${LOOP_UNTRACKED_RECORD_DIR:-}"
  record_dir="${record_dir%/}"
  if [ -n "$record_dir" ]; then
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      grep -qF "+++ b/$path" "$patch" 2>/dev/null || continue
      rm -f -- "$worktree/$path" || loop_die "continue-item: could not clear $path, which the patch carries"
    done < <(gitw ls-files --others --ignored --exclude-standard -- "$record_dir" 2>/dev/null)
  fi
  resume_from_leftover "$item" || rc=$?
  # The sentence the item's own note opens with (`state.sh done`). It says what a later run cannot: the phase was resumed
  # by the run that ended it, in the same tree, rather than handed forward as a patch whose base may have moved.
  case "$rc" in
    0) case "$reason" in
         checkpoint) record_resume "$item" "$patch" applied "the run continued the item in the run that reached its context checkpoint — its child reached the recorded checkpoint, so the work it left in $patch was applied onto the branch's HEAD and one continuation child took it from there" ;;
         *) record_resume "$item" "$patch" applied "the run continued the item in the run that cut it — its child passed the context bound, so the work it left in $patch was applied onto the branch's HEAD and one continuation child took it from there" ;;
       esac ;;
    2) case "$reason" in
         checkpoint) record_resume "$item" "$patch" no-apply "the work the child this run cut at its context checkpoint left in $patch does not apply onto the branch's HEAD, so the run recorded the cut instead of continuing the item" ;;
         *) record_resume "$item" "$patch" no-apply "the work the child this run cut left in $patch does not apply onto the branch's HEAD, so the run recorded the cut instead of continuing the item" ;;
       esac ;;
  esac
  return "$rc"
}

cmd_start_item() {
  local issue="" slug="" change="" attempt=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --change) need_value "$@"; change="${2:-}"; shift 2 ;;
      --attempt) need_value "$@"; attempt="${2:-}"; shift 2 ;;
      -*) loop_die "start-item: unknown argument $1" ;;
      *) if [ -z "$issue" ]; then issue="$1"; elif [ -z "$slug" ]; then slug="$1"; else loop_die "start-item: too many arguments"; fi; shift ;;
    esac
  done
  case "$issue" in ''|*[!0-9]*) loop_die "start-item: usage: worktree.sh start-item <issue> <slug> [--change <name>]" ;; esac
  [ -n "$slug" ] || loop_die "start-item: usage: worktree.sh start-item <issue> <slug> [--change <name>]"
  [ -d "$worktree" ] || loop_die "start-item: no worktree at $worktree — run 'create' first"
  check_base
  # One writer per tree: a dirty tree is another item's unfinished work, and committing over it would
  # attribute two changes to one branch. The change copy this start itself places in the worktree is not
  # dirt: a retry of the same item sees the directory `copy_named_change` copied, so the guard leaves the
  # paths under it to the copy and names only the dirt beside it (issue #1532).
  local dirty change_path="" entry path
  if [ -n "$change" ]; then
    change_path=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
    change_path="${change_path:-openspec/changes}/$change"
  fi
  dirty=$(gitw status --porcelain -uall | while IFS= read -r entry; do
    path="${entry#???}"
    if [ -n "$change_path" ]; then
      case "$path" in "$change_path"|"$change_path"/*) continue ;; esac
    fi
    printf '%s\n' "$entry"
  done)
  [ -z "$dirty" ] || loop_refuse "the worktree is not clean — refusing to start #$issue:
$dirty"
  # The prepared change is copied in *before* the branch is cut and before any child exists: the worktree is cut from
  # the base and a new change lives only in the project tree until its first commit (issue #1455), so nothing else
  # would carry it, and an item whose change the tree does not hold is refused here rather than handed a worker an
  # empty directory.
  [ -z "$change" ] || copy_named_change "$issue" "$change"
  # An earlier run's branch for the same item, decided by what it *carries* (#228, #232):
  #   · nothing of its own — every patch is already in the base's history (`loop_unlanded_commits` is empty,
  #     which is how a branch whose work landed as a commit of the loop's own reads) — so the item starts on it
  #     again, because a blocked run that committed nothing leaves exactly that;
  #   · a blocked attempt (commits, no archived change of its own) — nothing on it states a question, and its
  #     commits are kept by renaming the branch aside, so the item is *worked* instead of being parked forever;
  #   · a finished attempt (an archived change of its own) — its change and evidence are the attempt's verdict
  #     and starting over would discard them, so it is refused with the branch and its commits named: `run.sh`
  #     adopts what is adoptable and escalates the rest (D4, D7, D9).
  # Patch identity, never ancestry alone: the loop lands work as `fix: … (#N)`, so a landed branch is not an
  # ancestor of the base and ancestry would refuse a leftover for ever (issue #228).
  local branch="fix/issue-$issue-$slug" base state set_aside carried
  base=$(state_base)
  if gitw rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
    carried=$(loop_unlanded_commits "$LOOP_ROOT" "$base" "$branch") ||
      loop_refuse "start-item: git cannot say what branch $branch carries — refusing to start #$issue on a branch nobody could read"
    state=$(branch_state_of "$issue" "$branch" "$base")
    if [ -z "$carried" ] || [ "$state" = "landed" ]; then
      gitw switch -C "$branch" "$base" >&2 || loop_die "start-item: git switch failed"
      printf 'item #%s on branch %s (reused — the branch carries no commit of its own)\n' "$issue" "$branch"
    elif [ "$state" = "interrupted" ] && [ "$attempt" = "$branch" ]; then
      # The run committed the tree its clock ended on this branch (`commit-interrupted`), so the branch is where the
      # work is and the successor continues on it rather than re-cutting from the base (issue #1759). The attempt is
      # the caller's: `worktree-arm.sh` reads this same state and asks for it, because the verb infers nothing — a
      # start handed no attempt still takes the set-aside arm below, and the state alone continues no attempt.
      gitw switch "$branch" >&2 || loop_die "start-item: git switch failed"
      printf 'item #%s on branch %s (resumable — the attempt is continued on its own branch)\n' "$issue" "$branch"
    elif [ "$state" = "unfinished" ] || [ "$state" = "interrupted" ] || [ "$state" = "rework-cut" ]; then
      set_aside=$(leftover_name "$branch")
      gitw branch -m "$branch" "$set_aside" >&2 ||
        loop_die "start-item: could not set the blocked attempt's branch aside"
      prune_old_attempts "$issue" || true
      if [ "$state" = "rework-cut" ]; then
        printf 'set-aside: branch %s carries a refusal whose rework the run ended at a bound — renamed to %s, its commits are kept\n' \
          "$branch" "$set_aside"
      elif [ "$state" = "interrupted" ]; then
        printf 'set-aside: branch %s carries the commit this run made for a child its clock ended — renamed to %s, its commits are kept and the work is resumed from them\n' \
          "$branch" "$set_aside"
      else
        printf 'set-aside: branch %s carries a blocked attempt (no archived change of its own) — renamed to %s, its commits are kept\n' \
          "$branch" "$set_aside"
      fi
      gitw switch -c "$branch" "$base" >&2 || loop_die "start-item: git switch failed"
      printf 'item #%s on branch %s (fresh — the previous attempt was set aside)\n' "$issue" "$branch"
    else
      # A finished attempt whose request the forge will not take because the base moved under it (#1586): the branch
      # carries an archived change of its own, so starting over would discard the attempt's own verdict, and refusing
      # leaves it DIRTY for ever. Started on its own branch instead, and the worktree is that branch's head — the
      # worker's first turn is the rebase, briefed with the conflict the boundary already recorded. The flag is asked
      # for by the caller that read the refusal, never inferred here: a start that silently continues an attempt is a
      # start whose base nobody declared.
      if [ "$attempt" = "$branch" ]; then
        gitw switch "$branch" >&2 || loop_die "start-item: git switch failed"
        printf 'item #%s on branch %s (rework — the attempt is continued on its own branch)\n' "$issue" "$branch"
      else
        loop_refuse "branch $branch already exists and carries commits the base does not — a previous attempt's work is on it:
$(printf '%s\n' "$carried" | head -5)"
      fi
    fi
  else
    gitw switch -c "$branch" "$base" >&2 || loop_die "start-item: git switch failed"
    printf 'item #%s on branch %s\n' "$issue" "$branch"
  fi
  # The work a bound-ended child left is applied before the worker exists (issue #754). The branch is at the base now —
  # just cut, or reused because it carries no commit of its own — so the patch lands on the base exactly as the tree it was
  # taken from once stood on it.
  resume_from_leftover "$issue" || true
  # The worktree's branch marker names the branch the tree is on, so a tree a killed run left behind still
  # says which item's work it carries — that is what the run's start-time pre-flight reads to attribute a
  # refusal (D7, issue #173).
  printf '%s\n' "$branch" > "$worktree/.pi/loop-branch"
}

# What a change's evidence has to hold to count as verified, in one function because two readers have to agree: the
# branch reader below works over git objects and `carry_gate_record` over the working tree, and a change the run wrote
# itself would read back as unverified if the two drifted apart (issue #979).
verification_record_green() { # <name> <content> → 0 when the record is a measurement that ran and passed
  case "$1" in
    *.xml)
      grep -Eq 'tests="[1-9]' <<< "$2" || return 1
      grep -Eq 'failures="0"' <<< "$2" || return 1
      grep -Eq 'errors="[1-9]"' <<< "$2" && return 1
      ;;
    *.log)
      # A suite log is a suite's worth of cases, more than one: one case's own log is the other half of a red proof —
      # the case a blocked run's focused suite happened to pass beside the gate that refused the change — and reading
      # it as the verification adopted a branch whose own gate read `failures=1` (issue #1036, measured on #1006's
      # branch, whose three one-case logs were accepted while its red gate and its red-on-HEAD proof sat beside them).
      [ "$(grep -E '^PASS +[A-Za-z][A-Za-z0-9_]*#[A-Za-z][A-Za-z0-9_]*' <<< "$2" | sort -u | wc -l)" -ge 2 ] || return 1
      grep -Eq '^FAIL ' <<< "$2" && return 1
      ;;
    *) return 1 ;;
  esac
  return 0
}

# A rebase rewrites the commits a gate read, so the evidence an archived change carries no longer describes the tree
# the base receives (issue #1482). `rebase-onto` writes `evidence/gate-evidence-stale.md` beside that evidence and
# commits it on the branch; both readers below refuse the old verdict when the record is there, and CI on the new head
# is the validation the repair owes.
carried_evidence_stale() { # <branch> <change> → 0 when a rebase recorded the change's evidence stale
  gitr cat-file -e "$1:openspec/changes/archive/$2/evidence/gate-evidence-stale.md" 2>/dev/null
}

# The gate's own record travels with the change it measured (issue #979). The gate writes one tally per step, and its
# own log beside them, under the directory the profile names (`LOOP_GATE_TALLY_DIR`) — the tree's build output, which
# git ignores, which the next item's start clears and which the next gate overwrites. That directory is not the
# change, so a finished attempt's `evidence/` held only what its worker happened to copy, a convention neither
# written nor enforced: measured 2026-11-21, item #964's archived change carried its red-on-HEAD record and no green
# one at all while its own gate had read `LOOP-GATE: tests=342 failures=0 errors=0`, and the next run read the branch
# `archived-not-green` and escalated a decision nobody owed (`carried_verification` below). `end-item` therefore
# copies the tally and the gate's log into the archived change's `evidence/` — a directory and nowhere else, the one
# place a write after the gate is allowed — when that change carries no green record of its own, and never over a
# file the worker wrote. A gate that did not pass travels too, as its verdict and nothing else (issue #1035): the
# run that ended on it is the reason its branch must not be adopted, and the tail that wrote the verdict left it in
# the item's own directory, which is machine-local. `gate-red.log` therefore carries the tally's `LOOP-GATE:` and
# `LOOP-GATE-STEP:` lines alone — never a step's log or XML, which `verification_record_green` would read as the
# measurement a blocked run never took.
carry_gate_record() { # → the gate's record in the archived change the tree carries, green or red
  local rel tally dir name greens state
  rel=$(loop_conf_value LOOP_GATE_TALLY_DIR)
  [ -n "$rel" ] || return 0
  case "$rel" in /*) tally="$rel" ;; *) tally="$worktree/$rel" ;; esac
  # No log is a gate that claimed no tally, or one that was cut before its verdict: neither measured this change.
  [ -f "$tally/gate.log" ] || return 0
  state=$(gate_tally_state "$(grep -a '^LOOP-GATE:' "$tally/gate.log" 2>/dev/null | tail -1)")
  # `unknown` counted nothing, which is no verdict to carry either way.
  case "$state" in green|red) ;; *) return 0 ;; esac
  # The archive the item just made is the one the tree carries and HEAD does not: `end-item` is its only committer, so
  # every directory holding a file git does not track is a change of this item's, named once however many files it
  # holds — `--directory` cannot be used for that, because a fixture whose archive holds nothing tracked collapses to
  # the archive root itself.
  while IFS= read -r dir; do
    [ -d "$worktree/$dir" ] || continue
    if [ "$state" = red ]; then
      # The verdict alone, and copied over the change whether or not it answers for a gate already: it is written
      # once, so a re-run of `end-item` never doubles it.
      mkdir -p "$worktree/$dir/evidence" 2>/dev/null || continue
      [ -e "$worktree/$dir/evidence/gate-red.log" ] && continue
      grep -a -e '^LOOP-GATE:' -e '^LOOP-GATE-STEP:' "$tally/gate.log" \
        > "$worktree/$dir/evidence/gate-red.log" 2>/dev/null || true
      continue
    fi
    greens=0
    for name in "$worktree/$dir"/evidence/*.xml "$worktree/$dir"/evidence/*.log; do
      [ -f "$name" ] || continue
      verification_record_green "${name##*/}" "$(< "$name")" && greens=1
    done
    [ "$greens" -eq 0 ] || continue
    mkdir -p "$worktree/$dir/evidence" 2>/dev/null || continue
    for name in "$tally"/*.xml "$tally"/gate.log; do
      [ -f "$name" ] || continue
      [ -e "$worktree/$dir/evidence/${name##*/}" ] && continue
      cp -- "$name" "$worktree/$dir/evidence/${name##*/}" 2>/dev/null || true
    done
  done <<< "$(gitw ls-files --others --exclude-standard -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 4 {print $1"/"$2"/"$3"/"$4}' | sort -u)"
}

# The tree a child the run itself ended leaves behind, committed (issue #1345). A child ended at the item's clock can
# have the whole change written and its report unwritten; `end-item` is skipped for it because the run ended it, so
# the work survives only as a patch file under the item's directory and as a tree nobody committed.
#
# The commit is the tree and nothing else: it carries the run's own message and a `Loop-Interrupted:` trailer, so it
# reads as a record of what the tree held rather than as a delivery, and the item's result stays `cut`. It lands in
# the state the loop already resumes: `branch-state` answers `interrupted` for a branch with commits and no archived
# change, and the pre-screen already treats that as work. Nothing here decides anything about the change.
cmd_commit_interrupted() { # <issue> <slug> <why> -> "committed:<sha>" or "nothing"
  local issue="${1:-}" slug="${2:-}" why="${3:-}" who_name who_email head
  case "$issue" in ''|*[!0-9]*) loop_die "commit-interrupted: usage: worktree.sh commit-interrupted <issue> <slug> <why>" ;; esac
  [ -n "$slug" ] || loop_die "commit-interrupted: usage: worktree.sh commit-interrupted <issue> <slug> <why>"
  [ -d "$worktree" ] || loop_die "commit-interrupted: no worktree at $worktree"
  # The gate's own record travels with the work when it is there: it is what the next round reads to know how far the
  # gate got, and a commit without it would make the tree look like one the gate never saw.
  carry_gate_record
  gitw add -A >&2
  if gitw diff --cached --quiet; then
    printf 'nothing\n'
    return 0
  fi
  IFS=$'\t' read -r who_name who_email <<< "$(loop_commit_identity)"
  # The trailer is the whole difference between this commit and a delivery: a reader may look for it, and the
  # adoption path may refuse to treat such a commit as an answer.
  gitw -c user.name="$who_name" -c user.email="$who_email" commit -q \
    -m "wip: $slug (#$issue) — the run ended the child before it answered" \
    -m "Loop-Interrupted: ${why:-the item clock ended the child}" >&2 ||
    loop_die "commit-interrupted: could not commit the tree"
  head=$(gitw rev-parse --short HEAD 2>/dev/null)
  printf 'committed:%s\n' "${head:-unknown}"
}

cmd_end_item() {
  local issue="${1:-}" slug="${2:-}"
  case "$issue" in ''|*[!0-9]*) loop_die "end-item: usage: worktree.sh end-item <issue> <slug>" ;; esac
  [ -n "$slug" ] || loop_die "end-item: usage: worktree.sh end-item <issue> <slug>"
  # The gate's own record is the change's, and it is committed with it (issue #979).
  carry_gate_record
  # Two commits, in the order the archive requires: the fix first, then the archive with its evidence.
  # The archive travels with the fix, but it is not the fix — a later revert of the fix must not have to
  # revert the record of why it was made.
  gitw add -A -- . ':(exclude)openspec/changes/archive' >&2
  # The identity is the run's own (design D1): git refuses a commit with nothing configured, and a fresh
  # runner or container has nothing, so relying on the machine would block the item on its own commit.
  local who_name who_email
  IFS=$'\t' read -r who_name who_email <<< "$(loop_commit_identity)"
  local committed=""
  if ! gitw diff --cached --quiet; then
    gitw -c user.name="$who_name" -c user.email="$who_email" commit -q -m "fix: $slug (#$issue)" >&2 ||
      loop_die "end-item: could not commit the fix"
    committed="fix"
  fi
  # The item's source copy is the run's to remove once the branch carries it (issue #1455): the copy is committed with
  # the item's first work, and a source left standing in the project tree is a second, divergent copy the pre-screen
  # would read as another live change. It is removed only when HEAD carries it, and the removal is named in the run's
  # record.
  local source family
  source=""
  if [ -f "$LOOP_STATE_FILE" ]; then
    source=$(bash "$LOOP_DIR/state.sh" get ".changeCopies[\"$issue\"].source" 2>/dev/null | tr -d '"' || true)
  fi
  family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
  family="${family:-openspec/changes}"
  case "$source" in "$family"/*) ;; *) source="" ;; esac
  if [ -n "$source" ] && [ -d "$LOOP_ROOT/$source" ] && [ -n "${LOOP_RUN_EVENTS:-}" ] &&
     gitw cat-file -e "HEAD:$source" 2>/dev/null; then
    rm -rf -- "$LOOP_ROOT/$source" ||
      loop_die "end-item: could not remove the source copy $source"
    loop_emit change-source-removed issue="$issue" source="$source"
  fi
  gitw add -A >&2
  if ! gitw diff --cached --quiet; then
    gitw -c user.name="$who_name" -c user.email="$who_email" commit -q \
      -m "fix: $slug (#$issue) — archive with its evidence" >&2 ||
      loop_die "end-item: could not commit the archive"
    committed="$committed archive"
  fi
  printf 'committed:%s\n' "${committed:- nothing}"
}

# A previous attempt that finished carries three things the run can *check*, and they are what decides its
# branch: one archived change the base does not have (one root cause), and a verification record inside that
# change that is green. A branch a blocked attempt left behind carries neither, so the refusal, its escalation
# and the person who owns the decision stay exactly where they were (issue #176).
#
# The change must be this branch's **own** work, and that is what the commit subject decides: the run lands work
# as `fix: <slug> (#<issue>)` (`end-item` below), so a change whose adding commit names another issue came in on
# history the branch shares with somebody else's attempt. Counting it credits the branch with work it never did —
# measured on #230, whose four-commit branch held #126's commit and was refused for
# `2026-10-19-fix-i18n-gate-state-field-text`, a change that has nothing to do with the item (issue #232).
carried_change() { # <issue> <branch> <base> → the one archived change the branch is credited with, or nothing
  local issue="$1" branch="$2" base="$3" dirs count added
  dirs=$(gitr diff --name-only --diff-filter=A "$base".."$branch" -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 3 {print $4}' | sort -u)
  count=$(printf '%s' "$dirs" | grep -c . || true)
  [ "$count" -eq 1 ] || return 0
  # A change the base archived itself is not this branch's work, and cannot make it adoptable.
  [ -z "$(gitr ls-tree --name-only "$base" -- "openspec/changes/archive/$dirs")" ] || return 0
  added=$(gitr log --reverse --format=%H --diff-filter=A "$base".."$branch" -- "openspec/changes/archive/$dirs" | head -1)
  [ -n "$added" ] || return 0
  gitr log -1 --format=%s "$added" 2>/dev/null | grep -qF "(#$issue)" || return 0
  printf '%s\n' "$dirs"
}

# A verification record is a measurement that ran and passed, in either of the two shapes this project's gate leaves:
# a JUnit testsuite that ran at least one test and passed all of them, and the shell suites' own console log — a suite's
# worth of `PASS <group>#<case>` lines and no `FAIL` line, which is what `tools/loop/tests/loop-selftest.sh` prints and
# what the gate derives its tally from. The evidence directory of a *finished* attempt holds the red-on-HEAD record
# that reproduced the defect beside the green one — the two real branches issue #176 was measured on carry exactly
# that — so "green" cannot mean "no record names a failure": it means "at least one record names a passing run". A
# blocked attempt carries no such record (its only record is the red one), which is the difference the merge is
# allowed to act on.
#
# The log shape is what a `tools/**` item leaves, and it is not a widening to prose (issue #997): that class' gate is
# the shell suites, and its green proof is the suite's log, so a branch carrying one read `archived-not-green`
# however green its gate was — measured 2026-11-21 on three branches one run left behind, each with one archived
# change, `PASS <group>#<case>` and no XML, while the two branches of the same run that carried an XML read
# `adoptable`. A log with a `FAIL` line is the red proof and stays one, and a log carrying one case's verdict is the
# red proof's other half rather than the gate (issue #1036).
carried_verification() { # <branch> <base> <change> → the evidence it accepted, or nothing when it is not green
  local branch="$1" change="$3" files name accepted=""
  carried_evidence_stale "$branch" "$change" && return 0
  files=$(gitr ls-tree -r --name-only "$branch" -- "openspec/changes/archive/$change/evidence" 2>/dev/null)
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    verification_record_green "${name##*/}" "$(gitr show "$branch:$name" 2>/dev/null)" || continue
    accepted="$accepted${accepted:+,}${name##*/}"
  done <<< "$files"
  # The records it accepted, not the directory's whole list: a red proof named beside the green one reads as
  # verification in the record the closure carries, which is the second half of the same arm (issue #1036).
  [ -n "$accepted" ] || return 0
  printf '%s\n' "$accepted"
}

# The verdict a run ended on is evidence too (issue #1035). A blocked attempt's evidence is the logs its focused runs
# made — which is exactly what `carried_verification` reads as a green record — and the run that refused it left its
# `LOOP-VERDICT: blocked` and its red `LOOP-GATE:` line in the item's own directory, machine-local, where the next run
# never looks. `end-item` therefore carries that verdict onto the branch as `evidence/gate-red.log`, and this reads it
# back out of the branch itself: the records whose own `LOOP-GATE:` line is red, printed as one comma-separated list
# so the state can name the record it read. A reader of the merge must ask this before it asks whether the change is
# verified, because a red gate is *why* the verification is incomplete.
carried_gate_red() { # <branch> <change> → the evidence stating a red gate, comma-separated, or nothing
  local branch="$1" change="$2" files name reds=""
  carried_evidence_stale "$branch" "$change" && return 0
  files=$(gitr ls-tree -r --name-only "$branch" -- "openspec/changes/archive/$change/evidence" 2>/dev/null)
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    case "$name" in *.log|*.md|*.txt) ;; *) continue ;; esac
    [ "$(gate_tally_state "$(gitr show "$branch:$name" 2>/dev/null | grep -a '^LOOP-GATE:' | tail -1)")" = red ] || continue
    reds="${reds:+$reds,}${name##*/}"
  done <<< "$files"
  [ -n "$reds" ] || return 0
  printf '%s\n' "$reds"
}

# The reviewer's verdict is evidence, and the *round* is evidence too (#262): the answer alone cannot be told
# apart from a reviewer that never wrote one, so a branch whose round was announced and never answered looked
# exactly like a branch whose round passed. Measured 2026-10-22: the round-2 reviewer of #249 was killed
# mid-answer, its report was 0 bytes, and the next run adopted the branch and closed the item although nobody had
# graded the change. A round is therefore written on the branch twice — announced before the reviewer starts, and
# answered when it arrives — and the highest round the branch names is its last.
#
#   review-round-<n>-requested.md   the run announced the round; no answer arrived yet
#   review-round-<n>-passed.md      the round answered, and the change passed it
#   review-round-<n>-cut.md         the run ended the round at a bound it records, so no answer was owed
#                                   and none arrived either (issue #785)
#   review-failed-round-<n>.md      the round answered, and it refused the change (#185)
#
# A round that carries an answer reads as that answer, and a refusal outranks a pass if a branch ever carries
# both: the reading is the conservative one, as an old-shaped review never passes. A round the run itself cut is
# **not** an unanswered one — the run announced it and the run ended it, before any reviewer could answer — so it
# is read as its own value (issue #785): `blocked` for a round nobody refused spent a decision slot and a person's
# evening on #780, #783, #767 and #763 on 2026-11-05, whose changes were archived, gated green and cut at a bound.
carried_review_state() { # <branch> <change> → "<round> <passed|failed|requested|cut|rework-cut>", or nothing
  local branch="$1" change="$2" files round
  files=$(gitr ls-tree -r --name-only "$branch" -- "openspec/changes/archive/$change/evidence" 2>/dev/null) || return 0
  round=$(printf '%s\n' "$files" |
    sed -n -e 's#.*/review-failed-round-\([0-9][0-9]*\)\.md$#\1#p' \
      -e 's#.*/review-round-\([0-9][0-9]*\)-requested\.md$#\1#p' \
      -e 's#.*/review-round-\([0-9][0-9]*\)-cut\.md$#\1#p' \
      -e 's#.*/review-round-\([0-9][0-9]*\)-rework-cut\.md$#\1#p' \
      -e 's#.*/review-round-\([0-9][0-9]*\)-passed\.md$#\1#p' |
    sort -n | tail -1)
  [ -n "$round" ] || return 0
  # The rework of a refusal, ended by a bound the run enforces, outranks the refusal it reworks (issue #788): the
  # round was asked and the reviewer answered, and what did not finish is the answer to that answer. Read as the
  # refusal, the branch asks its owner about a question the loop itself ended.
  case "$files" in *"/review-round-$round-rework-cut.md"*) printf '%s rework-cut\n' "$round"; return 0 ;; esac
  case "$files" in *"/review-failed-round-$round.md"*) printf '%s failed\n' "$round"; return 0 ;; esac
  case "$files" in *"/review-round-$round-passed.md"*) printf '%s passed\n' "$round"; return 0 ;; esac
  case "$files" in *"/review-round-$round-cut.md"*) printf '%s cut\n' "$round"; return 0 ;; esac
  printf '%s requested\n' "$round"
}

# What a branch is, as one value, because three callers ask the same question and must not answer it
# differently: `adopt-item` merges what finished, the pre-screen records what a person must decide, and
# `start-item` may only set aside what carries nothing of its own (#232).
#
#   adoptable          one archived change of its own, a green verification, no reviewer's refusal, and no
#                      review round left unanswered and unread — a round the run itself cut asks nobody anything
#                      (issue #785), so it does not make the branch a person's
#   review-refused     the same, and the reviewer refused it — the owner's (#185)
#   review-unanswered  the same, and the last review round was announced and never answered — the owner's (#262)
#   gate-red           the run that made the change ended on a gate that did not pass and carried its verdict as
#                      `evidence/gate-red.log` — the owner's, and never merged (#1035)
#   archived-not-green the change is there and never verified — the owner's (#176)
#   interrupted        commits and no archived change, and the tip is the run's own commit for a child its clock
#                      ended (`Loop-Interrupted:`): the same standing as `unfinished` — work to resume — named apart
#                      so a person can tell a tree that holds the change from one that holds nothing
#   unfinished         commits and no archived change of its own: a blocked attempt, so work rather than a question
#   diverged           commits the base does not have **and** a base commit it lacks, so the head cannot be
#                      fast-forwarded onto the base and a replay may conflict — the one shape a person decides
#                      (issue #1135); everything else ahead of the base is a fast-forward the run takes
#   rework-cut         the reviewer's refusal of the last round and the rework of it that the run's own bound
#                      ended: a phase, not a finding, so work the next run resumes (#788)
#   landed             every commit is already in the base — the item is startable on that branch again
#   absent             there is no such branch
branch_state_of() { # <issue> <branch> <base> → the state, one word
  local issue="$1" branch="$2" base="$3" change evidence review_state gate_red ahead behind
  gitr rev-parse --verify --quiet "refs/heads/$branch" >/dev/null || { printf 'absent\n'; return 0; }
  if gitr merge-base --is-ancestor "$branch" "$base" 2>/dev/null; then
    printf 'landed\n'
    return 0
  fi
  # A branch that carries commits the base does not **and** lacks commits the base has cannot be fast-forwarded onto
  # it: a replay may conflict, so it is the one shape a person has to answer for (issue #1135). Every other branch
  # ahead of the base is a fast-forward, which is the shape an answer produces — measured 2026-11-30, #1129 and #1130
  # were answered `--continue` and both were asked again twenty minutes later, and the chain's focus guard stopped the
  # run within seconds of the head vanishing.
  ahead=$(gitr rev-list --count "$base..$branch" 2>/dev/null || true)
  behind=$(gitr rev-list --count "$branch..$base" 2>/dev/null || true)
  if [ -n "$ahead" ] && [ -n "$behind" ] && [ "$ahead" -gt 0 ] && [ "$behind" -gt 0 ]; then
    printf 'diverged\n'
    return 0
  fi
  change=$(carried_change "$issue" "$branch" "$base")
  # A branch whose tip is a commit the run made when its clock ended a child (issue #1345) has no archived change
  # *yet* — the work is in the tree and the child never answered. It is therefore `unfinished` in everything a phase
  # decides, and `interrupted` in what a person reads: the commit names itself with a `Loop-Interrupted:` trailer, and
  # the difference between "wrote nothing" and "wrote everything and was ended" is the difference between starting
  # over and resuming. Every arm that reads `unfinished` reads this one too.
  if [ -z "$change" ] && gitr log -1 --format='%B' "$branch" 2>/dev/null | grep -q '^Loop-Interrupted:'; then
    printf 'interrupted\n'
    return 0
  fi
  [ -n "$change" ] || { printf 'unfinished\n'; return 0; }
  # The verdict before the verification: a red gate is the reason the verification is the run's own partial one.
  gate_red=$(carried_gate_red "$branch" "$change")
  [ -z "$gate_red" ] || { printf 'gate-red\n'; return 0; }
  evidence=$(carried_verification "$branch" "$base" "$change")
  [ -n "$evidence" ] || { printf 'archived-not-green\n'; return 0; }
  review_state=$(carried_review_state "$branch" "$change")
  case "$review_state" in
    *' failed') printf 'review-refused\n'; return 0 ;;
    *' requested') printf 'review-unanswered\n'; return 0 ;;
    *' rework-cut') printf 'rework-cut\n'; return 0 ;;
  esac
  printf 'adoptable\n'
}

cmd_branch_state() { # <issue> <branch> → <state> TAB <change> TAB <evidence>
  local issue="${1:-}" branch="${2:-}" base="" state="" change="" evidence=""
  case "$issue" in ''|*[!0-9]*) loop_die "branch-state: usage: worktree.sh branch-state <issue> <branch>" ;; esac
  [ -n "$branch" ] || loop_die "branch-state: usage: worktree.sh branch-state <issue> <branch>"
  base=$(state_base)
  state=$(branch_state_of "$issue" "$branch" "$base")
  case "$state" in
    adoptable|review-refused|review-unanswered|archived-not-green|rework-cut)
      change=$(carried_change "$issue" "$branch" "$base")
      evidence=$(carried_verification "$branch" "$base" "$change")
      ;;
    gate-red)
      change=$(carried_change "$issue" "$branch" "$base")
      evidence=$(carried_gate_red "$branch" "$change")
      ;;
  esac
  printf '%s\t%s\t%s\n' "$state" "$change" "$evidence"
}

# The name a branch the run sets aside keeps its commits under: the branch's own name without its `fix/` prefix —
# the issue, the slug and the UTC it was set aside — so the item it belongs to is readable from the leftover itself,
# and `prune-landed` sweeps that one namespace. One owner of the name, because `start-item` and the pre-screen both
# set a branch aside (#232, #847).
leftover_name() { # <branch> → loop/leftover/<issue>-<slug>-<utc>
  printf 'loop/leftover/%s-%s\n' "${1#fix/}" "$(date -u +%Y%m%dT%H%M%SZ)"
}

# Keeping every attempt is not keeping work (#1667): an attempt of an item that never lands leaves one branch per pass —
# 316 of them over 21 items on 2026-12-24, 67 for a single item — and the newest few are the ones a person consults. The
# newest `LOOP_ATTEMPTS_KEPT` are kept and the rest are deleted by name: a branch is a name over commits its successor
# already carries, so the pruning takes no commit a later attempt lacks.
prune_old_attempts() { # <item> → 0, the item keeps its newest attempts
  local issue="$1" keep count
  keep="$(loop_conf_value LOOP_ATTEMPTS_KEPT 2>/dev/null || true)"
  case "$keep" in ''|*[!0-9]*|0) keep=3 ;; esac
  count=$(gitr for-each-ref --format='%(refname:short)' "refs/heads/loop/leftover/issue-$issue-*" 2>/dev/null | grep -c . || true)
  [ "${count:-0}" -gt "$keep" ] || return 0
  # The order is the name's, not the commit's: a set-aside name ends in the UTC it was given (`leftover_name`), so the
  # newest is the greatest name even when two attempts point at the same commit.
  gitr for-each-ref --sort=-refname --format='%(refname:short)' "refs/heads/loop/leftover/issue-$issue-*" 2>/dev/null |
    tail -n "+$((keep + 1))" | while IFS= read -r old; do
      [ -n "$old" ] || continue
      gitr branch -D "$old" >/dev/null 2>&1 || continue
      loop_note "pruned $old — the item keeps its newest $keep attempts"
    done
  return 0
}

# The commits are what a set-aside keeps, so the rename is the whole of it: nothing is deleted, and a rename git
# refuses — the branch another worktree stands on — is the refusal it is, never a set-aside that did not happen.
set_aside_branch() { # <branch> → the leftover name on stdout, or the refusal and the refusal's exit status
  local branch="$1" name
  name=$(leftover_name "$branch")
  gitr branch -m "$branch" "$name" >&2 || return "$LOOP_REFUSE"
  # The item's own set of attempts is bounded here, where a new one joins it (#1667).
  prune_old_attempts "$(printf '%s\n' "$name" | sed -n 's|^loop/leftover/issue-\([0-9][0-9]*\)-.*|\1|p')" || true
  printf '%s\n' "$name"
}

# A finished attempt the owner has answered is a rework round, not a question (#847): the pre-screen sets the
# attempt's branch aside exactly as `start-item` sets a blocked one aside, and the item is then worked again on its
# own branch, cut fresh from the base. The rename is also what makes the answer durable — the run's state is
# machine-local and the branch is not, so the next run reads what was executed from git rather than from a comment.
cmd_set_aside() { # <issue> <branch>
  local issue="${1:-}" branch="${2:-}" name
  case "$issue" in ''|*[!0-9]*) loop_die "set-aside: usage: worktree.sh set-aside <issue> <branch>" ;; esac
  [ -n "$branch" ] || loop_die "set-aside: usage: worktree.sh set-aside <issue> <branch>"
  gitr rev-parse --verify --quiet "refs/heads/$branch" >/dev/null ||
    loop_refuse "there is no branch $branch to set aside"
  name=$(set_aside_branch "$branch") || exit $?
  printf 'set-aside: branch %s renamed to %s, its commits are kept\n' "$branch" "$name" >&2
  printf '%s\n' "$name"
}

# What the landing step is handed about the project's own tree (issue #862). The run's rule is that a difference it
# can tie to no process of its own is recorded and decides nothing (#286, #274) — and the landing step is where the
# run disagreed with it: both merges refused any `git status` output with no attribution clause, so an item that was
# green, red-tested and reviewed was dropped for a path its own children never touched (#862's count: 5 of the 145
# archived states carry `stopReason: unmergeable`). The reading the run took travels with the call: `--outside-write-decides
# no` for a difference it placed in no process of its own, `yes` for one it did, or for a run that declared the tree
# exclusive — and the note names the paths, because a record that names none is a sentence nobody can act on (#285).
# A call that carries no reading still refuses: a difference the run never read is not one it can place, and the two
# merges' own safety rule is unchanged.
landing_args() { # <option>… → sets `landing_decides`, `landing_note` and `landing_recorded`
  landing_decides=""
  landing_note=""
  landing_recorded=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --outside-write-decides)
        [ $# -ge 2 ] || loop_die "landing: --outside-write-decides needs a value (yes|no)"
        landing_decides="$2"; shift 2 ;;
      --outside-write-note)
        [ $# -ge 2 ] || loop_die "landing: --outside-write-note needs a value"
        landing_note="$2"; shift 2 ;;
      --outside-write-recorded)
        [ $# -ge 2 ] || loop_die "landing: --outside-write-recorded needs a value"
        # One path a line, because the refusing arm below prints them that way and `run.sh` reads one path a line back
        # out of that message (#883).
        landing_recorded=$(printf '%s\n' "$2" | tr ' ' '\n' | sed '/^$/d'); shift 2 ;;
      *) loop_die "landing: unknown option '$1' — the landing takes --outside-write-decides, --outside-write-note and --outside-write-recorded" ;;
    esac
  done
  case "$landing_decides" in
    yes|no|'') ;;
    *) loop_die "landing: --outside-write-decides takes yes or no, not '$landing_decides'" ;;
  esac
}

# The dirt the merge would land over, decided by the reading the run handed it (issue #862): recorded and merged
# over where the run placed the difference in nothing of its own, refused where it did or where nothing was read.
#
# Since issue #1098 the round takes its own difference back before it ends, so the tree this step reads is clean of it
# and the live reading alone would name nothing. The paths the round took back travel with the call
# (`--outside-write-recorded`), and they are the difference this step records and merges over — the reading, not the
# tree, is what the run decides on. The live reading is still read first as a fact: a path neither recorded nor placed
# is the caller's own work, and a refusal names it.
landing_reads_the_difference() { # <the live dirt> → prints the record, or exits 5 with the refusal
  local clause paths
  paths="${landing_recorded:-}"
  if [ -n "$paths" ] && [ -n "$1" ]; then paths=$(printf '%s\n%s\n' "$paths" "$1"); fi
  [ -n "$paths" ] || paths="$1"
  [ -n "$paths" ] || return 0
  if [ "$landing_decides" = "no" ]; then
    # The paths are the ones this step read, bounded as every note the run prints is (`run.sh`'s
    # `outside_write_clause`): a damaged tree carries thousands of `git status` lines and a note is a sentence a
    # person reads on the tracker. The reading the run handed in follows it, so a reader has both what changed and
    # what the run made of it. **The refusing arm below keeps one path per line**: `run.sh` reads the paths it records
    # from that message, and a joined clause would record one path where two were read (measured: the gate red on a
    # joined clause, `expected '2', got '1'`; `worktree#theRefusalNamesThePathsTheRecordCarries` asserts the shape).
    clause=$(printf '%s\n' "$paths" | cut -c1-120 |
      awk -v cap=10 'NF { n++; if (n <= cap) printf "%s%s", (n > 1 ? "; " : ""), $0 }
                     END { if (n > cap) printf "%s and %d more", (cap > 0 ? "; " : ""), n - cap }')
    printf 'LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to: %s%s\n' \
      "$clause" "${landing_note:+ — $landing_note}" >&2
    return 0
  fi
  loop_refuse "the project tree is not clean — refusing to merge onto the base:
$paths"
}

# The branch of a finished attempt is merged onto the run's base and the item is closed by the run's own
# closure path (run.sh calls this, then `labels.sh close`) — no loop path merged one before, so an item whose
# earlier attempt finished but was never merged was permanently ineligible (issue #176). The merge is one
# recorded action: its inputs are printed here and recorded in the run state, and it is never taken on a
# branch that carries no green verification.
cmd_adopt_item() {
  local issue="${1:-}" branch="${2:-}"
  case "$issue" in ''|*[!0-9]*) loop_die "adopt-item: usage: worktree.sh adopt-item <issue> <branch>" ;; esac
  [ -n "$branch" ] || loop_die "adopt-item: usage: worktree.sh adopt-item <issue> <branch>"
  shift 2 2>/dev/null || true
  landing_args "$@"
  # The merge lands in the project's own tree, where the base branch is checked out — the pre-screen's
  # adoption happens before the run's worktree exists, so the worktree is not required here.
  check_base
  check_checkout
  local base change evidence dirty commits review_state gate_red
  base=$(state_base)
  gitr rev-parse --verify --quiet "refs/heads/$branch" >/dev/null ||
    loop_refuse "there is no branch $branch to adopt"
  # A commit the run made when its clock ended a child carries a `Loop-Interrupted:` trailer: it is a record of the
  # tree that stood, never an answer, so the adoption refuses it before anything on the base moves (issue #1788).
  if gitr log --format='%B' "$base..$branch" 2>/dev/null | grep -q '^Loop-Interrupted:'; then
    loop_refuse "branch $branch is not adopted — its commits carry Loop-Interrupted: (a child the run ended at a bound before it answered), which is not an answer: the work is resumed rather than merged onto the base"
  fi
  change=$(carried_change "$issue" "$branch" "$base")
  [ -n "$change" ] ||
    loop_refuse "branch $branch is not adopted — it adds no single archived change of its own"
  # Before the verification refusal: a red gate is what ended the run that made this change, and naming it is the
  # sentence the owner can act on (issue #1035).
  gate_red=$(carried_gate_red "$branch" "$change")
  [ -z "$gate_red" ] ||
    loop_refuse "branch $branch is not adopted — the run that made $change ended on a red gate (evidence/$gate_red): the item is its owner's, and the change is not merged onto the base"
  evidence=$(carried_verification "$branch" "$base" "$change")
  [ -n "$evidence" ] ||
    loop_refuse "branch $branch is not adopted — the change $change carries no green verification record"
  review_state=$(carried_review_state "$branch" "$change")
  case "$review_state" in
    *' failed')
      loop_refuse "branch $branch is not adopted — the reviewer refused $change in round ${review_state%% *} (evidence/review-failed-round-${review_state%% *}.md); apply the reviewer's corrections and merge it by hand, or delete that file deliberately if the verdict no longer applies" ;;
    *' requested')
      loop_refuse "branch $branch is not adopted — review round ${review_state%% *} of $change was announced and never answered (evidence/review-round-${review_state%% *}-requested.md): no reviewer graded that change, so it is reviewed and merged by hand, or that announcement is deleted deliberately when the round is not to be waited for" ;;
    *' rework-cut')
      loop_refuse "branch $branch is not adopted — the rework of the refusal in review round ${review_state%% *} of $change was ended by a bound the run enforces (evidence/review-round-${review_state%% *}-rework-cut.md): the phase is the item's work, not a verdict, so the item is worked again and this branch is set aside" ;;
  esac
  commits=$(gitr rev-list --reverse "$base".."$branch" | tr '\n' ' ' | sed 's/ $//')
  [ -n "$commits" ] || loop_refuse "branch $branch carries no commit the base does not"
  # The merge lands in the project tree, where the base branch is checked out: over uncommitted work it would
  # attribute that work to the merge, which is the rule `create` already refuses for. What that dirt *is* decides it
  # (#862): a difference the run placed in no process of its own is recorded and merged over, exactly as it decides
  # nothing anywhere else (#286).
  dirty=$(gitr status --porcelain -uall | loop_drop_ignorable_writes untracked)
  landing_reads_the_difference "$dirty"
  if gitr merge-base --is-ancestor "$base" "$branch"; then
    gitr merge --ff-only "$branch" >&2 || loop_die "adopt-item: the fast-forward failed"
  else
    # A replay writes onto the base branch itself, so it would leave the base ahead of origin/<base> — the state the
    # run's own pre-flight refuses at exit 5, leaving every later run deadlocked until a person pushes (issue #1788).
    # The branch is refused before anything is written and set aside by the caller, so the item is worked again.
    loop_refuse "adopt-item: replaying $branch onto the base is refused — the branch has diverged from the base, so a replay would advance the base past origin/$(loop_base_ref) and the next run would refuse itself; the branch is set aside and the item is worked again"
  fi
  printf 'adopted: branch %s -> %s · commits %s · change %s · evidence %s\n' \
    "$branch" "$(gitr rev-parse --short HEAD)" "$(printf '%s' "$commits" | sed 's/ /,/g')" "$change" "$evidence"
}

# The run's own item, merged onto the base before the run closes it (#229). `end-item` commits on the item's
# branch and nothing merged it, so a closed item read `status/fixed-by` while its fix lived only on
# `fix/issue-N-…`: measured 2026-10-20 on #201, whose two commits a person fast-forwarded onto the base by hand
# 35 minutes after the run reported the closure. The branch descends from the base the run recorded —
# `start-item` cut it there and `end-item` only added commits — so this is a fast-forward or it is nothing. A
# branch the base cannot fast-forward is *not* replayed here: that is the adoption of a previous attempt
# (`cmd_adopt_item`), which decides on evidence a stranger to the run can see, and its decision is not this one.
# The difference the landing goes over, read without merging anything (issue #1351): since the forge is the only road
# into the base, the run lands nothing in its own tree, and the record of what it went over would have had no reader.
# The reading is the same one `merge-item` takes — the tree's own dirt, decided by the run's transcripts — and it prints
# the record, or exits 5 with the refusal, exactly as the merge would have.
cmd_landing_difference() { # <issue>
  local issue="${1:-}"
  case "$issue" in ''|*[!0-9]*) loop_die "landing-difference: usage: worktree.sh landing-difference <issue>" ;; esac
  shift || true
  landing_args "$@"
  check_checkout
  landing_reads_the_difference "$(gitr status --porcelain -uall | loop_drop_ignorable_writes untracked)"
}

cmd_merge_item() { # <issue> <branch>
  local issue="${1:-}" branch="${2:-}" base commits dirty
  case "$issue" in ''|*[!0-9]*) loop_die "merge-item: usage: worktree.sh merge-item <issue> <branch>" ;; esac
  [ -n "$branch" ] || loop_die "merge-item: usage: worktree.sh merge-item <issue> <branch>"
  shift 2 2>/dev/null || true
  landing_args "$@"
  # The merge lands in the project's own tree, where the base branch is checked out, and that is verified: over a
  # checkout off the base branch the merge has no tree to land in (issue #302).
  check_base
  check_checkout
  base=$(state_base)
  gitr rev-parse --verify --quiet "refs/heads/$branch" >/dev/null ||
    loop_refuse "there is no branch $branch to merge"
  commits=$(gitr rev-list --reverse "$base".."$branch" | tr '\n' ' ' | sed 's/ $//')
  [ -n "$commits" ] || loop_refuse "branch $branch carries no commit the base does not"
  gitr merge-base --is-ancestor "$base" "$branch" ||
    loop_refuse "branch $branch does not descend from the base ${base:0:12} — refusing to replay it onto a tree nobody reviewed"
  # Over uncommitted work the merge would attribute that work to itself, which `create` already refuses for — and a
  # difference the run tied to no process of its own is recorded and merged over instead of ending the item (#862),
  # which is what `run.sh`'s own `outside_write_decides` says about that same reading (#286).
  dirty=$(gitr status --porcelain -uall | loop_drop_ignorable_writes untracked)
  landing_reads_the_difference "$dirty"
  gitr merge --ff-only "$branch" >&2 || loop_die "merge-item: the fast-forward failed"
  printf 'merged: branch %s -> %s · commits %s\n' \
    "$branch" "$(gitr rev-parse --short HEAD)" "$(printf '%s' "$commits" | sed 's/ /,/g')"
}

# The run's record of a review round, written onto the item's branch: the *announcement* before the reviewer
# starts, the answer when it arrives (#262), the cut that says the run ended the round (#785), and — when the
# run's own bound ended the *rework* of a refusal — the rework's cut beside the refusal it reworks (#788). The
# branch is what a later run reads — the item's own directory (`.pi/issue-loop/items/<n>/`) is
# machine-local and is gone or unreadable to it — so a reviewer that is killed mid-answer has to leave a round that
# says "never answered" rather than no trace at all, and a round the run cut has to say that instead of reading as
# one nobody ever asked.
cmd_record_review_round() { # <issue> <change> <round> <requested|passed|cut|rework-cut>
  local issue="$1" change="$2" round="$3" what="${4:-}" dir file who_name who_email
  case "$issue" in ''|*[!0-9]*) loop_die "record-review-round: usage: worktree.sh record-review-round <issue> <change> <round> requested|passed|cut|rework-cut" ;; esac
  [ -n "$change" ] && [ -n "$round" ] ||
    loop_die "record-review-round: usage: worktree.sh record-review-round <issue> <change> <round> requested|passed|cut|rework-cut"
  case "$what" in requested|passed|cut|rework-cut) ;; *) loop_die "record-review-round: usage: worktree.sh record-review-round <issue> <change> <round> requested|passed|cut|rework-cut" ;; esac
  [ -d "$worktree" ] || loop_die "record-review-round: no worktree at $worktree"
  [ -d "$worktree/openspec/changes/archive/$change" ] ||
    loop_refuse "record-review-round: $change is not an archived change in the worktree"
  dir="$worktree/openspec/changes/archive/$change/evidence"
  file="$dir/review-round-$round-$what.md"
  mkdir -p "$dir" || loop_die "record-review-round: could not create $dir"
  if [ "$what" = requested ]; then
    {
      printf 'The run announced review round %s of this change before its reviewer started.\n\n' "$round"
      printf 'Recorded by the run for issue #%s at %s, on the item branch, because a branch is what a later run\n' \
        "$issue" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      printf 'can see: a round whose answer never arrives must not read like a round that passed, and this file\n'
      printf 'is the only record that the round existed at all.\n'
    } > "$file" || loop_die "record-review-round: could not write $file"
  elif [ "$what" = cut ]; then
    # The announcement is withdrawn in the same commit that records the cut: the run made both statements, so a
    # branch that carried "nobody answered round n" beside "the run ended round n at its bound" would ask a person
    # about a round the loop itself ended. What the round found is then simply nothing — no reviewer graded it.
    {
      printf 'The run ended review round %s of this change at a bound it records, before the reviewer answered.\n\n' "$round"
      printf 'Recorded by the run for issue #%s at %s, on the item branch: the round was cut, not refused, and no\n' \
        "$issue" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      printf 'reviewer graded this change. The transcript of the round the run ended names the bound — the role%s\n' \
        "'"
      printf 'turn bound or the run%s own deadline — in the item directory this run recorded.\n' "'"
    } > "$file" || loop_die "record-review-round: could not write $file"
    if [ -f "$dir/review-round-$round-requested.md" ]; then
      gitw rm -q -- "$dir/review-round-$round-requested.md" >&2 ||
        loop_die "record-review-round: could not withdraw the announcement of round $round"
    fi
  elif [ "$what" = rework-cut ]; then
    # The refusal of this round stays, and the announcement stays beside it: the round was asked *and* answered,
    # and what the bound ended is the rework of that answer. Withdrawing either would make the branch read as a
    # question nobody asked, which is the shape that spent a decision slot and a person's evening (issue #788).
    {
      printf 'The reviewer refused this change in review round %s, and the run ended the rework of that\n' "$round"
      printf 'refusal at a bound it records, before the rework answered it.\n\n'
      printf 'Recorded by the run for issue #%s at %s, on the item branch: the round was asked and answered, and\n' \
        "$issue" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      printf 'what did not finish is the answer to the refusal, so nothing here states a question its owner owes\n'
      printf 'a decision on. The transcript of the child the run ended names the bound in the item directory this\n'
      printf 'run recorded.\n'
    } > "$file" || loop_die "record-review-round: could not write $file"
  else
    {
      printf 'The reviewer passed this change in review round %s.\n\n' "$round"
      printf 'Recorded by the run for issue #%s at %s, on the item branch, beside the announcement of the same\n' \
        "$issue" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
      printf 'round: a later run adopting this branch reads the answer here instead of trusting a silence.\n'
    } > "$file" || loop_die "record-review-round: could not write $file"
  fi
  gitw add -- "$file" >&2 || loop_die "record-review-round: could not stage $file"
  IFS=$'\t' read -r who_name who_email <<< "$(loop_commit_identity)"
  gitw -c user.name="$who_name" -c user.email="$who_email" \
    commit -qm "review: $change round $round $what (#$issue)" >&2 ||
    loop_die "record-review-round: could not commit the round"
  printf 'recorded: evidence/review-round-%s-%s.md in %s (%s)\n' "$round" "$what" "$change" \
    "$(gitw rev-parse --short HEAD)"
}

# The reviewer's verdict, written when the round answers (#262) and again, idempotently, when the run ends on the
# round (issue #975): a round that refused and was then repaired is recorded by the first write, so the last-round
# write on the way out finds the file already there and adds nothing — no second commit, and no refusal of a record
# that says exactly what this one would say.
cmd_record_review_failure() { # <issue> <change> <round>
  local issue="${1:-}" change="${2:-}" round="${3:-}" dir file who_name who_email
  case "$issue" in ''|*[!0-9]*) loop_die "record-review-failure: usage: worktree.sh record-review-failure <issue> <change> <round>" ;; esac
  [ -n "$change" ] && [ -n "$round" ] ||
    loop_die "record-review-failure: usage: worktree.sh record-review-failure <issue> <change> <round>"
  [ -d "$worktree" ] || loop_die "record-review-failure: no worktree at $worktree"
  [ -d "$worktree/openspec/changes/archive/$change" ] ||
    loop_refuse "record-review-failure: $change is not an archived change in the worktree"
  dir="$worktree/openspec/changes/archive/$change/evidence"
  file="$dir/review-failed-round-$round.md"
  mkdir -p "$dir" || loop_die "record-review-failure: could not create $dir"
  if [ -f "$file" ]; then
    printf 'recorded: evidence/review-failed-round-%s.md in %s (already recorded)\n' "$round" "$change"
    return 0
  fi
  {
    printf 'The reviewer refused this change in review round %s.\n\n' "$round"
    printf 'Recorded by the run for issue #%s at %s, on the item branch, because a branch is what a later run\n' \
      "$issue" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    printf 'can see: its archived change and its green verification say nothing about this verdict, and adopting\n'
    printf 'it would close the item on a decision the reviewer had just refused.\n'
  } > "$file" || loop_die "record-review-failure: could not write $file"
  gitw add -- "$file" >&2 || loop_die "record-review-failure: could not stage $file"
  IFS=$'\t' read -r who_name who_email <<< "$(loop_commit_identity)"
  gitw -c user.name="$who_name" -c user.email="$who_email" \
    commit -qm "review: $change failed round $round (#$issue)" >&2 ||
    loop_die "record-review-failure: could not commit the verdict"
  printf 'recorded: evidence/review-failed-round-%s.md in %s (%s)\n' "$round" "$change" \
    "$(gitw rev-parse --short HEAD)"
}

# The base a sweep compares against: the base the run recorded, or the base branch when no state exists. It is
# read here rather than passed by the caller because both the run's end and a person's `prune-landed` ask the same
# question, and a sweep against a base that is not the one the tree lands on would delete the wrong refs.
prune_base() {
  local base
  base=$(state_base 2>/dev/null) || base=""
  [ -n "$base" ] || base=$(gitr rev-parse --verify --quiet "$(loop_base_ref)" 2>/dev/null) || return 1
  printf '%s\n' "$base"
}

# The base the ref sweep compares against, and the reason it is not `prune_base`'s answer: `run.base` is the commit
# the run started on, so a branch that landed while the run was open is not landed in it, and the sweep kept a fully
# landed branch with the note "carries work the base does not have" (issue #763, the second reading recorded on
# #727). The published base is fetched first, and a project with no remote falls back to the recorded one — the
# sweep is offline-skippable, never silently comparing against a pin it could not refresh.
sweep_base() {
  local branch
  branch=$(loop_base_ref)
  if gitr fetch --quiet origin "$branch" >/dev/null 2>&1; then
    gitr rev-parse --verify --quiet "origin/$branch" && return 0
  fi
  printf 'worktree: no published %s could be fetched — the sweep compares against the base the run recorded\n' \
    "$branch" >&2
  prune_base
}

# The archived changes a branch adds, one directory name per line. The branch's own change is what the refusal for
# a refused review reads, and what must be on the base before a branch can be called landed on that reading.
branch_added_changes() { # <branch> <base> → one change name per line
  local branch="$1" base="$2" merge_base
  merge_base=$(gitr merge-base "$base" "$branch" 2>/dev/null) || return 0
  gitr diff --name-only --diff-filter=A "$merge_base".."$branch" -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 3 { print $4 }' | sort -u
}

# A reviewer's refusal is its owner's verdict (#185), not a leftover: the branch stays even when its patch is in the
# base. The answer is read on the change the branch's tip commit adds, because a round's own commit is always that
# change's evidence — and the answer that counts is the **last round's** (issue #975): the sweep used to keep a branch
# carrying any `review-failed-round-*.md` at all, which was sound only while a refusal was written for the last round
# alone, so a round that refused and was then repaired would have kept a landed branch for ever and named it refused.
# The name it is parsed from is the second argument when the rev is a remote ref (`origin/fix/issue-3-refused`),
# because the sweep reads both arms with the same refusal.
branch_carries_refused_review() { # <rev> [<branch name>] → 0 when the change the rev carries was refused
  local rev="$1" branch="${2:-$1}" issue subject change
  case "$branch" in fix/issue-*) ;; *) return 1 ;; esac
  issue=${branch#fix/issue-}
  issue=${issue%%-*}
  case "$issue" in ''|*[!0-9]*) return 1 ;; esac
  subject=$(gitr log -1 --format=%s "$rev" 2>/dev/null)
  case "$subject" in *"(#$issue)"*) ;; *) return 1 ;; esac
  while IFS= read -r change; do
    [ -n "$change" ] || continue
    case "$(carried_review_state "$rev" "$change")" in
      *' failed') return 0 ;;
    esac
  done <<< "$(gitr diff-tree --no-commit-id --name-only -r --diff-filter=A "$rev" -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 3 { print $4 }' | sort -u)"
  return 1
}

# Landed by any reading that says the base already carries the work. The four readings are not one test written
# four ways: ancestry sees a fast-forward; patch identity (`git cherry`) sees a branch the loop re-landed as a
# fresh `fix: … (#N)` commit; identical content sees a branch whose net change is already there; and an archived
# change the branch adds must be on the base, so a branch that adds a change the base does not hold is never read
# as landed by one of the first three. The fourth is a veto as well as a reading, which is why it is checked first.
branch_is_landed() { # <branch> <base> → 0 when the base carries every patch the branch has
  local branch="$1" base="$2" merge_base paths change changes unlanded
  changes=$(branch_added_changes "$branch" "$base")
  while IFS= read -r change; do
    [ -n "$change" ] || continue
    gitr cat-file -e "$base:openspec/changes/archive/$change" 2>/dev/null || return 1
  done <<< "$changes"
  gitr merge-base --is-ancestor "$branch" "$base" 2>/dev/null && return 0
  if unlanded=$(loop_unlanded_commits "$LOOP_ROOT" "$base" "$branch"); then
    [ -n "$unlanded" ] || return 0
  fi
  merge_base=$(gitr merge-base "$base" "$branch" 2>/dev/null) || return 1
  paths=$(gitr diff --name-only "$merge_base" "$branch" 2>/dev/null)
  [ -n "$paths" ] || return 0
  # shellcheck disable=SC2086 # the paths are the line-separated output of git, and this tree has no path with whitespace
  gitr diff --quiet "$base" "$branch" -- $paths 2>/dev/null && return 0
  return 1
}

# The ref sweep at the run's end, and the command a person can repeat. It is deliberately narrower than
# `loop-clean.sh`: it touches refs only, never a tree, a scratch path or a process. `--apply` deletes exactly the
# branches it named, and every refusal is a branch that stays. Two arms, because a branch the loop published is a
# remote ref no local namespace holds (issue #763), and both are compared against the base the remote publishes.
cmd_prune_landed() {
  local apply=0 base remote held remote_refs branch ref tip pr_heads="" pr_unread=0 extra=""
  local kept_work=0 kept_checked=0 kept_refused=0 kept_pr=0 kept_unread=0 removed=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --apply) apply=1; shift ;;
      *) loop_die "prune-landed: unknown argument $1" ;;
    esac
  done
  base=$(sweep_base) || loop_die "prune-landed: no base to compare against — run 'state.sh init' or name the base branch"
  held=$(loop_worktree_branches "$LOOP_ROOT" | tr '\n' ' ')
  # The remote arm's candidates, and the one reading a shared remote owes before anything on it can be deleted: a
  # ref that is the head of an open pull request is somebody's review, and an unreadable forge is not a forge with
  # no pull requests.
  remote=origin
  remote_refs=$(loop_remote_branches "$LOOP_ROOT" "$remote")
  [ -z "$remote_refs" ] || pr_heads=$(loop_open_pull_request_heads) || pr_unread=1
  while IFS= read -r branch; do
    [ -n "$branch" ] || continue
    case " $held " in
      *" $branch "*)
        printf 'kept %s — checked out\n' "$branch"
        kept_checked=$((kept_checked + 1))
        continue ;;
    esac
    if branch_carries_refused_review "$branch"; then
      printf 'kept %s — the reviewer refused it\n' "$branch"
      kept_refused=$((kept_refused + 1))
      continue
    fi
    if ! branch_is_landed "$branch" "$base"; then
      printf 'kept %s — carries work the base does not have\n' "$branch"
      kept_work=$((kept_work + 1))
      continue
    fi
    if [ "$apply" -eq 1 ]; then
      # The force is the price of patch identity: a branch whose work was re-landed as a different commit is not
      # an ancestor of the base, and git's own guard would refuse a branch that carries nothing.
      gitr branch -D "$branch" >/dev/null 2>&1 || { printf 'kept %s — could not be removed\n' "$branch"; kept_work=$((kept_work + 1)); continue; }
      printf 'removed %s (its patches are in the base)\n' "$branch"
    else
      printf 'would remove %s (its patches are in the base)\n' "$branch"
    fi
    removed=$((removed + 1))
  done <<< "$(loop_own_branches "$LOOP_ROOT")"
  while IFS= read -r ref; do
    [ -n "$ref" ] || continue
    branch=${ref#"$remote"/}
    # The tip this ref was judged at, and the lease the delete below carries: the candidates were read a moment
    # ago, and this is a shared remote — a ref that moved since must not be removed with the commits it gained.
    tip=$(gitr rev-parse --verify --quiet "refs/remotes/$remote/$branch" 2>/dev/null) || tip=""
    if [ "$pr_unread" -eq 1 ]; then
      printf 'kept %s — the open pull requests could not be read\n' "$ref"
      kept_unread=$((kept_unread + 1))
      continue
    fi
    case " $pr_heads " in
      *" $branch "*)
        printf 'kept %s — the head of an open pull request\n' "$ref"
        kept_pr=$((kept_pr + 1))
        continue ;;
    esac
    case " $held " in
      *" $branch "*)
        printf 'kept %s — checked out\n' "$ref"
        kept_checked=$((kept_checked + 1))
        continue ;;
    esac
    if branch_carries_refused_review "$ref" "$branch"; then
      printf 'kept %s — the reviewer refused it\n' "$ref"
      kept_refused=$((kept_refused + 1))
      continue
    fi
    if ! branch_is_landed "$ref" "$base"; then
      printf 'kept %s — carries work the base does not have\n' "$ref"
      kept_work=$((kept_work + 1))
      continue
    fi
    if [ "$apply" -eq 1 ]; then
      # The remote's own delete, never a forced refspec: the remote keeps a protected branch. The lease pins the
      # delete to the tip the judgement was made on (`--force-with-lease` refuses a ref that moved), and a ref it no
      # longer holds needs no removal from here.
      gitr push --quiet --force-with-lease="refs/heads/$branch:$tip" "$remote" --delete "$branch" >/dev/null 2>&1 ||
        { printf 'kept %s — could not be removed\n' "$ref"; kept_work=$((kept_work + 1)); continue; }
      printf 'removed %s (its patches are in the base)\n' "$ref"
    else
      printf 'would remove %s (its patches are in the base)\n' "$ref"
    fi
    removed=$((removed + 1))
  done <<< "$remote_refs"
  [ "$kept_pr" -eq 0 ] || extra="$extra · $kept_pr kept (an open pull request)"
  [ "$kept_unread" -eq 0 ] || extra="$extra · $kept_unread kept (the open pull requests could not be read)"
  if [ "$removed" -eq 0 ] && [ "$kept_work" -eq 0 ] && [ "$kept_checked" -eq 0 ] && [ "$kept_refused" -eq 0 ] &&
     [ "$kept_pr" -eq 0 ] && [ "$kept_unread" -eq 0 ]; then
    printf 'worktree: no branch of the loop to prune\n'
  elif [ "$apply" -eq 1 ]; then
    printf 'worktree: %s landed branch(es) removed · %s kept (carries work the base does not) · %s kept (checked out) · %s kept (the reviewer refused it)%s\n' \
      "$removed" "$kept_work" "$kept_checked" "$kept_refused" "$extra"
  else
    printf 'worktree: would remove %s landed branch(es) · %s kept (carries work the base does not) · %s kept (checked out) · %s kept (the reviewer refused it)%s\n' \
      "$removed" "$kept_work" "$kept_checked" "$kept_refused" "$extra"
  fi
}

# A branch the run committed for an item and merged is done with: the work is in the base, and the branch
# itself is a leftover. Git refuses to delete a branch a worktree holds, and the kept worktree is on it — so
# the worktree is released first (detached at the branch's own HEAD, which is where the work is) and the
# branch is then removed with git's *safe* delete, which refuses a branch whose work is not in the base. The
# worktree's branch marker stays: it names the item whose work the tree carries, and a tree that is dirty
# when the next run starts is attributed by it.
cmd_release_branch() { # <branch> [forge|local] — a forge landing removes the branch by itself
  local branch="${1:-}" landing="${2:-local}"
  [ -n "$branch" ] || loop_die "release-branch: usage: worktree.sh release-branch <branch> [forge|local]"
  gitr rev-parse --verify --quiet "refs/heads/$branch" >/dev/null || {
    printf 'no branch %s to release\n' "$branch"
    return 0
  }
  if [ -d "$worktree" ] && [ "$(gitw rev-parse --abbrev-ref HEAD 2>/dev/null)" = "$branch" ]; then
    gitw switch --detach >&2 || loop_die "release-branch: could not release the worktree from $branch"
  fi
  # `git branch -d` refuses a branch whose commits are not in the base, and since #1350 the base receives the
  # **forge's** merge — a squash merge carries the work as one commit the branch never had, so the safe delete refuses
  # a branch whose work is demonstrably in the base. What identifies the landing is the patch, not the commits: each
  # commit the branch carries must have its patch already in the base (`git cherry`), and only then is the branch
  # removed, with `-D` because the identity was just proved. A branch with one commit the base does not hold is kept
  # and named, which is the property `git branch -d` was there for.
  # A landing the **forge** made is its own evidence (issue #1350): the request was merged, the base carries the merge
  # commit, and the branch is a leftover. Patch identity cannot be read across that merge — a squash collapses four
  # commits into one, so `git cherry` marks all four as unlanded and the branch would be kept for work that is in the
  # base. Every other landing keeps the safe check.
  if [ "$landing" = "forge" ]; then
    gitr branch -D "$branch" >&2 || {
      printf 'branch %s was not removed — git refused the delete\n' "$branch" >&2
      return 1
    }
    printf 'released: branch %s removed (the forge landed its work)\n' "$branch"
    return 0
  fi
  unlanded=$(gitr cherry "$(loop_base_ref)" "$branch" 2>/dev/null | grep -c '^+' || true)
  if [ "${unlanded:-0}" -gt 0 ]; then
    printf 'branch %s was not removed — %s of its commit(s) are not in the base by patch\n' "$branch" "$unlanded" >&2
    return 1
  fi
  gitr branch -D "$branch" >&2 || {
    printf 'branch %s was not removed — git refused the delete\n' "$branch" >&2
    return 1
  }
  printf 'released: branch %s removed (its work is in the base by patch)\n' "$branch"
}

# The record a rebase writes beside the gate evidence it invalidated (issue #1482): the rebased branch's own archived
# change carries `evidence/gate-evidence-stale.md` naming every evidence file the gate read before the rewrite, and the
# record is committed on the branch so a later run reads it from git rather than from the tree that was rebased.
mark_rebased_evidence_stale() { # <issue> <branch> <base>
  local issue="$1" branch="$2" base="$3" dirs dir files name wrote=0 who_name who_email
  dirs=$(gitw diff --name-only --diff-filter=A "$base".."$branch" -- openspec/changes/archive 2>/dev/null |
    awk -F/ 'NF > 4 {print $1"/"$2"/"$3"/"$4}' | sort -u)
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    files=""
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      [ "$name" = "gate-evidence-stale.md" ] && continue
      files="$files${files:+$'\n'}$name"
    done <<< "$(gitw ls-tree -r --name-only "$branch" -- "$dir/evidence" 2>/dev/null |
      awk -F/ 'NF {print $NF}' | sort -u)"
    [ -n "$files" ] || continue
    mkdir -p "$worktree/$dir/evidence" || loop_die "rebase-onto: could not create $dir/evidence"
    {
      printf '# Gate evidence stale after rebase\n\n'
      printf 'Branch `%s` was rebased onto `%s` after its gate ran. The rebase rewrote the commits the gate read,\n' \
        "$branch" "$base"
      printf 'so the gate evidence below no longer describes the tree the base receives. The landing must not read it\n'
      printf 'as a verdict; CI on the new head validates the rebased branch.\n\n'
      printf 'Gate evidence invalidated by the rebase:\n'
      printf '%s\n' "$files" | sed 's/^/- /'
    } > "$worktree/$dir/evidence/gate-evidence-stale.md" ||
      loop_die "rebase-onto: could not write the stale evidence record for $dir"
    gitw add -- "$dir/evidence/gate-evidence-stale.md" >&2 ||
      loop_die "rebase-onto: could not stage the stale evidence record for $dir"
    wrote=1
  done <<< "$dirs"
  if [ "$wrote" = 1 ]; then
    IFS=$'\t' read -r who_name who_email <<< "$(loop_commit_identity)"
    gitw -c user.name="$who_name" -c user.email="$who_email" \
      commit -q -m "chore: the rebase marked the gate evidence stale (#$issue)" >&2 ||
      loop_die "rebase-onto: could not commit the stale evidence record"
  fi
}

# A rebase conflict in a declaration file is not a conflict of intent (#1544): the two sides appended to the same
# table, or raised the same row's bound. Three families have a written rule, and this resolves them:
#
#   tools/loop/layout.tsv                 a row keeps the larger of the two bounds; the branch's row set wins
#   openspec/specs/*/spec.md, tools/loop/tests/**   the union: what the base already had, then the branch's new lines,
#                                        then the base's new lines — every block stays in the order its side had it
#
# Any other path answers no rule, and one such path refuses the whole resolution: the branch is left as it stood, which
# is exactly what happened before this arm existed.
resolve_declaration_conflicts() {
  local f ok=1 tmp
  tmp=$(mktemp -d 2>/dev/null) || return 1
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    case "$f" in
      tools/loop/layout.tsv)
        # `:2` is what the branch is being rebased onto and `:3` the commit being replayed: the branch's rows are the
        # result, and a bound the base raised is not lowered by a branch that predates it.
        gitw show ":3:$f" >"$tmp/theirs" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        gitw show ":2:$f" >"$tmp/ours" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        awk -F'\t' 'NR==FNR { if (NF>=2) m[$1]=$2+0; next }
                    { if (NF>=2 && ($1 in m) && (m[$1] > $2+0)) $2=m[$1]; print }' \
          OFS='\t' "$tmp/ours" "$tmp/theirs" >"$tmp/merged" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        cat "$tmp/merged" >"$f"
        ;;
      tools/loop/shared.tsv)
        # The declaration `name ⇥ assigner ⇥ readers` is where the engine's own work collides most (issue #1896): two
        # changes append rows to one table, so the conflict is an append on each side and not a disagreement. The rule
        # is the one the case for this file states: union the rows by name, merge the reader sets, and refuse when the
        # two sides name **different assigners** — that is a real contradiction and no union is right for it. A name
        # the base dropped is dropped here too: the base's row set is the one the branch is being replayed onto.
        gitw show ":2:$f" >"$tmp/ours" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        gitw show ":3:$f" >"$tmp/theirs" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        if ! awk -F'\t' -v OFS='\t' '
              NR==FNR { if ($1 !~ /^#/ && NF>=2) { owner[$1]=$2; if (!($1 in first)) order[++n]=$1; first[$1]=1 } next }
              { if ($1 ~ /^#/ || NF<2) next
                if ($1 in owner) { if (owner[$1] != $2) { bad=1; exit 1 } }
                else { owner[$1]=$2; order[++n]=$1 }
                nr=split($3, r, " ")
                for (i=1;i<=nr;i++) if (r[i] != "") reader[$1 SUBSEP r[i]]=1
                if (!($1 in first)) first[$1]=1
              }
              END {
                if (bad) exit 1
                for (i=1;i<=n;i++) {
                  name=order[i]; readers=""
                  for (k in reader) { split(k, p, SUBSEP); if (p[1]==name) readers = readers (readers==""?"":" ") p[2] }
                  m=split(readers, rr, " ")
                  for (a=1;a<=m;a++) for (b=a;b<=m;b++) if (rr[b] < rr[a]) { t=rr[a]; rr[a]=rr[b]; rr[b]=t }
                  out=""
                  for (a=1;a<=m;a++) out = out (a>1?" ":"") rr[a]
                  printf "%s\t%s\t%s\n", name, owner[name], out
                }
              }' "$tmp/ours" "$tmp/theirs" >"$tmp/merged" 2>/dev/null; then
          # Two sides naming different assigners for one name is the one conflict this rule refuses (issue #1896).
          grep -E '^[[:space:]]*#' "$tmp/ours" > "$f" 2>/dev/null || true
          rm -rf "$tmp"; return 1
        fi
        grep -E '^[[:space:]]*#' "$tmp/ours" > "$f" 2>/dev/null || true
        LC_ALL=C sort -k1,1 "$tmp/merged" >> "$f"
        ;;
      openspec/specs/*|tools/loop/tests/*)
        gitw show ":1:$f" >"$tmp/base" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        gitw show ":2:$f" >"$tmp/ours" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        gitw show ":3:$f" >"$tmp/theirs" 2>/dev/null || { rm -rf "$tmp"; return 1; }
        grep -Fx -v -f "$tmp/base" "$tmp/ours" >"$tmp/ours.new" 2>/dev/null || : >"$tmp/ours.new"
        cat "$tmp/base" "$tmp/ours.new" >"$tmp/seen"
        grep -Fx -v -f "$tmp/seen" "$tmp/theirs" >"$tmp/theirs.new" 2>/dev/null || : >"$tmp/theirs.new"
        cat "$tmp/base" "$tmp/ours.new" "$tmp/theirs.new" >"$f"
        ;;
      *) ok=0 ;;
    esac
    [ "$ok" -eq 1 ] || break
    gitw add -- "$f" >/dev/null 2>&1 || ok=0
  done < <(gitw diff --name-only --diff-filter=U 2>/dev/null)
  rm -rf "$tmp"
  [ "$ok" -eq 1 ]
}

cmd_rebase_onto() { # <issue> <branch> <base> → 0 current or rebased; 1 the rebase conflicted
  local issue="$1" branch="$2" base="$3" behind ahead paths start_head=""
  case "$issue" in ''|*[!0-9]*) loop_die "rebase-onto: usage: worktree.sh rebase-onto <issue> <branch> <base>" ;; esac
  [ -n "$branch" ] && [ -n "$base" ] || loop_die "rebase-onto: usage: worktree.sh rebase-onto <issue> <branch> <base>"
  [ -d "$worktree" ] || loop_die "rebase-onto: no worktree at $worktree"
  # The rebase runs on the item's own worktree, through `gitw`: the branch lives there, and the base lives in the
  # project tree, so a bare `git` here would rewrite the wrong checkout's HEAD. A standing branch is not the branch
  # the worktree happened to leave checked out, so the rebase checks it out first and restores the previous head.
  # The branch a standing request points at may exist only on the remote: the cleanup that removes landed branches takes
  # the local ref with it, so a boundary pass then answered `absent` for every one of them and repaired none (#1544).
  # The fetch is this arm's own; a branch the remote does not hold either stays `absent`, which is the honest reading.
  if ! gitw rev-parse --verify --quiet "refs/heads/$branch" >/dev/null 2>&1; then
    gitw fetch --quiet origin "+refs/heads/$branch:refs/heads/$branch" >/dev/null 2>&1 ||
      { printf 'absent %s\n' "$branch"; return 0; }
  fi
  start_head=$(gitw symbolic-ref --quiet --short HEAD 2>/dev/null) || start_head=""
  if [ "$start_head" != "$branch" ]; then
    if ! gitw checkout -q "$branch" >/dev/null 2>&1; then
      paths=$(gitw diff --name-only --diff-filter=U 2>/dev/null | tr '\n' ' ')
      # The counts are carried on every arm, in the same two columns, so a caller never has to ask which shape it
      # holds: `absent <branch> 0 0`, `current <branch> <behind> <ahead>`, `rebased <branch> <behind> <ahead>`, and
      # here `conflict <branch> <base> <behind> <ahead> <paths>` — the base stays in its column for the message.
      printf 'conflict %s %s %s %s %s\n' "$branch" "$base" 0 0 "${paths:-a path git did not name}"
      return 1
    fi
  fi
  behind=$(gitw rev-list --count "$branch..$base" 2>/dev/null)
  ahead=$(gitw rev-list --count "$base..$branch" 2>/dev/null)
  if [ "${behind:-0}" = "0" ]; then
    [ -z "$start_head" ] || [ "$start_head" = "$branch" ] || gitw checkout -q "$start_head" >/dev/null 2>&1 || true
    printf 'current %s %s %s\n' "$branch" "${behind:-0}" "${ahead:-0}"
    return 0
  fi
  # A worktree carrying uncommitted work cannot be rebased, and it is not this verb's job to decide what to do with
  # that work: git refuses, the refusal is the conflict arm, and the branch is left exactly as it stood.
  if ! gitw rebase "$base" >/dev/null 2>&1; then
    # A conflict in a declaration file is not a conflict of intent (#1544): both sides appended to the same table, or
    # raised the same row's bound, and the rule that resolves it is written down. Where every path answers that rule
    # the rebase is continued; where one path does not, the branch is left as it stood, exactly as before.
    if resolve_declaration_conflicts; then
      GIT_EDITOR=true gitw rebase --continue >/dev/null 2>&1
      while [ -d "$(gitw rev-parse --git-path rebase-merge 2>/dev/null)" ] || [ -d "$(gitw rev-parse --git-path rebase-apply 2>/dev/null)" ]; do
        if gitw diff --name-only --diff-filter=U 2>/dev/null | grep -q .; then
          resolve_declaration_conflicts || break
        fi
        GIT_EDITOR=true gitw rebase --continue >/dev/null 2>&1 || break
      done
      if ! gitw diff --name-only --diff-filter=U 2>/dev/null | grep -q . &&
         [ ! -d "$(gitw rev-parse --git-path rebase-merge 2>/dev/null)" ]; then
        mark_rebased_evidence_stale "$issue" "$branch" "$base"
        [ -z "$start_head" ] || [ "$start_head" = "$branch" ] || gitw checkout -q "$start_head" >/dev/null 2>&1 || true
        printf 'rebased %s %s %s\n' "$branch" "${behind:-0}" "${ahead:-0}"
        return 0
      fi
    fi
    paths=$(gitw diff --name-only --diff-filter=U 2>/dev/null | tr '\n' ' ')
    gitw rebase --abort >/dev/null 2>&1
    [ -z "$start_head" ] || [ "$start_head" = "$branch" ] || gitw checkout -q "$start_head" >/dev/null 2>&1 || true
    printf 'conflict %s %s %s %s %s\n' "$branch" "$base" "${behind:-0}" "${ahead:-0}" "${paths:-a path git did not name}"
    return 1
  fi
  mark_rebased_evidence_stale "$issue" "$branch" "$base"
  [ -z "$start_head" ] || [ "$start_head" = "$branch" ] || gitw checkout -q "$start_head" >/dev/null 2>&1 || true
  printf 'rebased %s %s %s\n' "$branch" "$behind" "${ahead:-0}"
  return 0
}

cmd_head() { [ -d "$worktree" ] || loop_die "head: no worktree at $worktree"; gitw rev-parse HEAD; }
cmd_status() { [ -d "$worktree" ] || loop_die "status: no worktree at $worktree"; gitw status --porcelain; }

# The build output a kept worktree does not need (issue #210). Which directories those are is the project's
# (`LOOP_WORKTREE_SCRATCH_PATHS`), and the safety of removing them is `lib.sh`'s `loop_scratch_remove`, so
# this command and `loop-clean.sh` remove the same paths under the same four refusals. The total is printed
# because the point of the removal is a number a reader can check against `du`.
cmd_strip_scratch() {
  local rel removed=0 kept=0 bytes=0
  [ -d "$worktree" ] || loop_die "strip-scratch: no worktree at $worktree"
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    if loop_scratch_remove "$worktree" "$rel" --apply; then
      removed=$((removed + 1)); bytes=$((bytes + LOOP_SCRATCH_BYTES))
      printf 'worktree: %s\n' "$LOOP_SCRATCH_LINE"
    else
      [ -z "$LOOP_SCRATCH_LINE" ] && continue
      kept=$((kept + 1))
      printf 'worktree: %s\n' "$LOOP_SCRATCH_LINE"
    fi
  done <<< "$(loop_scratch_paths)"
  if [ "$removed" -eq 0 ] && [ "$kept" -eq 0 ]; then
    printf 'worktree: no recorded build output in the kept worktree (0 B)\n'
    return 0
  fi
  printf 'worktree: %s build path(s) removed from the kept worktree: %s B — its sources and its git state stay\n' \
    "$removed" "$bytes"
}

cmd_remove() {
  local branch=""
  [ -e "$worktree/.pi/loop-branch" ] && branch=$(cat "$worktree/.pi/loop-branch")
  if [ -d "$worktree" ]; then
    gitr worktree remove --force "$worktree" >&2 || loop_die "remove: git worktree remove failed"
  fi
  printf 'worktree removed%s\n' "${branch:+ (branch $branch kept)}"
}

# Extract one added file out of a kept patch: `keep_leftovers` writes ignored change documents as `/dev/null` →
# `b/<path>` diffs, so the plus lines of the first hunk are that file's bytes.
extract_patch_file() { # <patch> <path under b/>
  awk -v want="+++ b/$2" '
    $0 == want { found = 1; next }
    found && /^@@/ { hunk = 1; next }
    found && hunk {
      if (substr($0, 1, 1) == "+") { sub(/^\+/, ""); print; next }
      if (substr($0, 1, 1) == "\\") next
      if ($0 ~ /^diff --git / || $0 ~ /^--- / || $0 ~ /^\+\+\+ /) exit
      if (substr($0, 1, 1) == " ") { sub(/^ /, ""); print; next }
      if (substr($0, 1, 1) == "-") next
      exit
    }
  ' "$1"
}

# The documents a kept patch carries under the change's live name, even when the archive put them under an archived
# twin: restore each one the live directory does not have, and print the path restored (issue #1737).
repair_change_docs() { # <patch> <change> → restored paths, one per line
  local patch="$1" change="$2" family prefix target rel name
  family=$(loop_change_family)
  prefix=$(loop_conf_value LOOP_CHANGE_ARCHIVE_PREFIX)
  if [ -z "$change" ]; then
    change=$(sed -n 's/^+++ b\///p' "$patch" | while IFS= read -r target; do
      [ -n "$target" ] || continue
      rel=$(loop_change_path "$target" "$family" "$prefix")
      case "$rel" in
        "$family"/*/design.md|"$family"/*/proposal.md|"$family"/*/tasks.md|"$family"/*/specs/*)
          name=${rel#"$family"/}; printf '%s\n' "${name%%/*}" ;;
      esac
    done | sort -u | head -1)
  fi
  [ -n "$change" ] || return 0
  while IFS= read -r target; do
    [ -n "$target" ] || continue
    rel=$(loop_change_path "$target" "$family" "$prefix")
    case "$rel" in
      "$family/$change/design.md"|"$family/$change/proposal.md"|"$family/$change/tasks.md") ;;
      "$family/$change/specs/"*) ;;
      *) continue ;;
    esac
    [ ! -e "$LOOP_ROOT/$rel" ] || continue
    mkdir -p "$(dirname "$LOOP_ROOT/$rel")" 2>/dev/null || continue
    extract_patch_file "$patch" "$target" > "$LOOP_ROOT/$rel" || { rm -f "$LOOP_ROOT/$rel"; continue; }
    [ -s "$LOOP_ROOT/$rel" ] || { rm -f "$LOOP_ROOT/$rel"; continue; }
    printf '%s\n' "$rel"
  done < <(sed -n 's/^+++ b\///p' "$patch" | sort -u)
}

# The one repair step a person runs (issue #1737): restore the change documents the item's kept patch carries but the
# live directory lost, and say what was restored. This is not a run.
cmd_repair() { # <issue> [change]
  local issue="${1:-}" change="${2:-}" patch rel
  case "$issue" in ''|*[!0-9]*) loop_die "repair: usage: worktree.sh repair <issue> [change]" ;; esac
  patch=$(loop_leftover_patch_of "$issue")
  if [ -s "$patch" ]; then
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      printf 'repair: restored %s from %s\n' "$rel" "$patch" >&2
    done <<< "$(repair_change_docs "$patch" "$change")"
  fi
}

cmd="${1:-}"; shift || true
case "$cmd" in
  create) cmd_create "$@" ;;
  start-item) cmd_start_item "$@" ;;
  continue-item) continue_from_leftover "$@" ;;
  end-item) cmd_end_item "$@" ;;
  commit-interrupted) cmd_commit_interrupted "$@" ;;
  record-review-round) cmd_record_review_round "$@" ;;
  record-review-failure) cmd_record_review_failure "$@" ;;
  adopt-item) cmd_adopt_item "$@" ;;
  branch-state) cmd_branch_state "$@" ;;
  set-aside) cmd_set_aside "$@" ;;
  merge-item) cmd_merge_item "$@" ;;
  landing-difference) cmd_landing_difference "$@" ;;
  release-branch) cmd_release_branch "$@" ;;
  prune-landed) cmd_prune_landed "$@" ;;
  prune-old-attempts) prune_old_attempts "${1:-}" ;;
  rebase-onto) cmd_rebase_onto "$@" ;;
  head) cmd_head "$@" ;;
  status) cmd_status "$@" ;;
  sync-module) cmd_sync_module "$@" ;;
  check-module-pin) cmd_check_module_pin "$@" ;;
  strip-scratch) cmd_strip_scratch "$@" ;;
  remove) cmd_remove "$@" ;;
  repair) cmd_repair "$@" ;;
  ""|-h|--help) sed -n '2,34p' "$0" ;;
  *) loop_die "unknown command '$cmd'" ;;
esac
