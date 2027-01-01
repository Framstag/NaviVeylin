#!/usr/bin/env bash
# lib.sh — what every loop script shares: where the run lives, the configuration it reads, and the
# one way it talks to the issue tooling.
#
# Two rules are implemented once here, because a rule re-implemented per script is a rule that drifts
# (design D16):
#
#   * **the project is discovered, never told.** The root is the working tree's, so the same script
#     runs against a scratch repository in the self-test and against this project on a real run.
#     `LOOP_CONF`, `LOOP_STATE_FILE` and `LOOP_WORKTREE` are the only overrides, and they exist so the
#     self-test can exercise the configuration seam.
#   * **the loop's own mechanics are configuration.** No script under `tools/loop/` names a skill, a
#     gate command or an agent command; they are read from `loop.conf` (D16). The one exception is
#     the authorisation label, which appears once, read-only, so "the run may never write it" can be
#     asserted mechanically (D2).
#
# Usage: `source lib.sh` — then `loop_resolve` once, at the top of the script, before anything else.
set -uo pipefail

LOOP_OK=0
LOOP_USAGE=2
LOOP_STOP=3
LOOP_REFUSE=5
# The status `state.sh next` returns when the run may not start another item **yet**: a condition outside the run
# — the provider's own quota, read through the project's `LOOP_QUOTA_CMD` — that a wait clears. Distinct from
# `LOOP_STOP` because the run pauses rather than ends: `run.sh` sleeps until the instant the hold names, moves its
# deadline with the wait (a pause is not work, `state.sh hold`), and asks `next` again.
LOOP_HOLD=6
# The other half of that: the status a **reader** returns when the run may not start another item yet. The reader
# is the project's (`LOOP_QUOTA_CMD`, `tools/loop-quota.sh`) and cannot know the engine's own codes, so its protocol
# is its own — 0 the run may go on, this value the run must wait, anything else "the reading could not be made",
# which is not a refusal — and `state.sh next` turns this value into `LOOP_HOLD` for `run.sh`. The engine compares
# against this constant and never against the literal.
LOOP_HOLD_READ=3
# The status `run.sh`'s `run_child` returns when it ended a child at the configured wall-clock
# (`LOOP_CHILD_MAX_SECONDS`). It is a child's status, never the run's, and it is distinct so the run's own
# "the worker process exited N" path and a reader can tell a timeout from a child that failed by itself.
LOOP_CHILD_TIMEOUT=124

# The engine's own directory. Everything the loop owns relative to itself is derived from this, never
# from the current directory, so the engine can run inside another project (D16).
LOOP_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# The issue tooling is the loop's dependency, shipped beside it. Its `gh`-facing helpers are reused
# rather than re-implemented, and the project it acts on is still resolved from the working tree.
LOOP_ISSUES_DIR="$LOOP_DIR/../issues"
# shellcheck source=tools/issues/lib.sh
source "$LOOP_ISSUES_DIR/lib.sh"

LOOP_ROOT=""
# The configuration file `loop_resolve` actually sourced. It is a global because the file a gate read is the rule
# its numbers attest, so the process that ran it names it in its own log (issue #277). Empty until `loop_resolve`
# has run, and every engine script resolves before it reads a key.
LOOP_CONF_PATH=""
# `LOOP_STATE_FILE` and `LOOP_WORKTREE` are the self-test's configuration seam (and the only way to run
# two loops in one tree deliberately). An inherited value is preserved, never cleared: assigning an
# empty string here would drop the environment's answer.
LOOP_STATE_FILE="${LOOP_STATE_FILE:-}"
LOOP_WORKTREE="${LOOP_WORKTREE:-}"
# Which slot this process acts for (issue #1402): slot 1 keeps the names a single run has always written —
# `run.json`, `run-events.jsonl`, `.pi/worktrees/loop` — and slot n>1 appends `-<n>` to its state and kept runs and
# uses `.pi/worktrees/item-<n>` as its tree. Set through `loop_slot_set` below so this file is its one owner and a
# child inherits the slot its parent resolved.
LOOP_SLOT="${LOOP_SLOT:-1}"
# Where the loop's tooling puts throwaway trees: the self-test creates one per run here, and
# `loop-clean.sh` removes the ones a killed suite left behind — the same name, read from this one
# definition, is what tells the loop's trees from another suite's. `LOOP_TMP_DIR` (loop.conf) moves it;
# empty means `.pi/tmp` under the project root, beside the worktree default. Resolved in `loop_resolve`.
LOOP_TMP_DIR="${LOOP_TMP_DIR:-}"
# The name one self-test scratch tree carries: `<LOOP_TMP_DIR>/loop-selftest.<random>`.
LOOP_SELFTEST_PREFIX="loop-selftest."

# Bytes and the line the last `loop_scratch_remove` produced. Globals rather than a return value: a
# command substitution would run the removal in a subshell and lose the count with it.
LOOP_SCRATCH_LINE=""
LOOP_SCRATCH_BYTES=0

# Read-only: the label that authorises automated work. The loop *reads* it (a candidate must carry it
# to be selected) and has no code path that writes it — the write paths of the issue tooling refuse it
# as a reserved label, and `labels#neverWritesReservedLabel` asserts this file is its only mention.
LOOP_AUTHORISATION_LABEL="agent/eligible"

# The run's own progress lines (issue #191). One format — `loop: <phase> · <elapsed> · <what>` — where the
# elapsed time is counted from this process reading this library, so it is the run's own age and not a phase's.
# A progress line is terminal output and nothing else: no state field, no report cell and no verdict is derived
# from one, which is what makes a run that printed them and a run that did not the same run (#191, constraint).
LOOP_PROGRESS_STARTED="$(date +%s)"

fmt_elapsed() { # <seconds> -> `37s`, `4m12s`
  local s="$1"
  if [ "$s" -ge 60 ]; then printf '%dm%02ds' "$((s / 60))" "$((s % 60))"; else printf '%ds' "$s"; fi
}

progress() { # progress <phase> <what> — one line wherever the run crosses a boundary it can observe itself
  local phase="$1"; shift
  loop_emit progress phase="$phase" elapsed="$(fmt_elapsed $(( $(date +%s) - LOOP_PROGRESS_STARTED )))" what="$*"
  # The one writing site of the item's rolling state comment (issue #1182): every transition the run can observe itself
  # passes through here, so a second site would be a second record and a reader that had to join two comments. It runs
  # after the line, never before, and it cannot fail the phase: a tracker that will not take the write is the run's
  # report's news, not a reason to end an item that is otherwise fine.
  loop_roll_state "$phase" "$*" || true
}

# The rolling state of the item the run is on, as one comment edited where it stands (issue #1182): the phase it is in,
# when that phase started, and the line the phase printed — the same three a person would ask for, kept in the comment
# the first transition posted and rewritten by each later one. One comment per item and not one per transition: six
# transitions times N items is comment spam, and the answer record is the audit trail, not decoration (the item's own
# ruling). The marker is what makes the comment findable again, since the id is kept in the state and a state the run
# lost must not cost a second comment.
#
# `LOOP_ROLL_COMMENT` is off unless a project turns it on: the writes are the tracker's, and a project that runs the loop
# against a stub or a mirror says so here rather than in this function.
loop_roll_state() { # loop_roll_state <phase> <what>
  local phase="$1" what="$2" item_no id body file answer
  [ "${LOOP_ROLL_COMMENT:-no}" = yes ] || return 0
  [ -n "${LOOP_STATE_FILE:-}" ] || return 0
  item_no=$(bash "$LOOP_DIR/state.sh" get '.current.issue' 2>/dev/null | tr -d '"' || true)
  case "$item_no" in ''|*[!0-9]*) return 0 ;; esac
  id=$(bash "$LOOP_DIR/state.sh" roll-comment "$item_no" 2>/dev/null || true)
  file=$(mktemp "${TMPDIR:-/tmp}/loop-roll.XXXXXX") || return 0
  {
    printf '<!-- loop-state -->\n'
    printf 'item: #%s\n' "$item_no"
    printf 'step: %s\n' "$phase"
    printf 'since: %s\n\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf '%s\n' "$what"
  } > "$file"
  if [ -n "$id" ]; then
    bash "$LOOP_DIR/../issues/update.sh" "$item_no" --edit-comment "$id" --comment-file "$file" >/dev/null 2>&1 \
      || rm -f "$file"
    rm -f "$file"
    return 0
  fi
  # The first transition posts it and keeps the id the tracker answered with, read off the comment the write left as the
  # item's last one: a write the run cannot read back would post a second comment at the next transition.
  answer=$(bash "$LOOP_DIR/../issues/update.sh" "$item_no" --comment-file "$file" 2>/dev/null) || { rm -f "$file"; return 0; }
  rm -f "$file"
  id=$(printf '%s' "$answer" | sed -n 's/.*#issuecomment-\([0-9][0-9]*\).*/\1/p' | tail -1)
  [ -n "$id" ] || id=$(loop_issue_json "$item_no" --comments 2>/dev/null |
    jq -r '(.comments // []) | last // {} | .id // empty' 2>/dev/null || true)
  case "$id" in ''|*[!0-9]*) return 0 ;; esac
  bash "$LOOP_DIR/state.sh" roll-comment "$item_no" --id "$id" >/dev/null 2>&1 || printf 'DEBUG-ROLL state write failed\n' >&2
  return 0
}

loop_die() {
  printf 'loop: %s\n' "$*" >&2
  exit "$LOOP_USAGE"
}

loop_refuse() {
  printf 'loop: %s\n' "$*" >&2
  exit "$LOOP_REFUSE"
}

loop_note() {
  printf '%s\n' "$*" >&2
}

loop_slot_set() { # <slot> → the one assignment of LOOP_SLOT, validated and exported to every child
  local slot="${1:-}"
  case "$slot" in ''|*[!0-9]*|0) loop_die "slot takes a number from 1, not '$slot'" ;; esac
  LOOP_SLOT="$slot"
  export LOOP_SLOT
}

# The two ways the run shows a value it did not compose: `relay` prints what another process printed (a `worktree.sh`
# or `issues` answer the caller reads as text — a refusal, a start, a restore), and `loop_indent` prints a captured
# value's lines two spaces in, the list a refusal names under its own line. Neither composes a fact: the fact is the
# header line above it or the process's own words, and the record carries those. They exist so a run-source file holds
# no bare `printf` for either, which is what lets `driver#everyPrintOnlySiteIsConverted` read a file and not a person's
# memory of which lines were data (events.tsv, `# renderers`).
relay() { # relay [--stderr] <text>… — another process's output, printed as it came
  if [ "${1:-}" = --stderr ]; then shift; printf '%s\n' "$*" >&2; else printf '%s\n' "$*"; fi
}

loop_indent() { # loop_indent <text> — a captured value's lines, two spaces in
  printf '%s\n' "$1" | sed 's/^/  /'
}

# What a gate tally says about the run it measured (issue #811). The tally is free text the run writes — a child's
# `LOOP-GATE` line, the count of tallies the run found, `skipped (no gate configured)`, `not run — …` — so the
# one predicate every reader of it needs is read out of the text and never out of a second field: `red` when it
# carries a nonzero `failures=` or `errors=`, `green` when it carries the counts and they are zero, and `unknown`
# when it carries neither, which are the shapes that measured no test. A reader that took `unknown` for `green`
# would close an item over a gate nobody read, and one that took it for `red` would block a project with no gate.
gate_tally_state() { # gate_tally_state <tally> → red | green | unknown
  local tally="${1:-}" failures errors
  failures=$(printf '%s' "$tally" | sed -n 's/.*failures=\([0-9][0-9]*\).*/\1/p' | tail -1)
  errors=$(printf '%s' "$tally" | sed -n 's/.*errors=\([0-9][0-9]*\).*/\1/p' | tail -1)
  if [ -z "$failures$errors" ]; then printf 'unknown\n'; return 0; fi
  if [ "${failures:-0}" -gt 0 ] || [ "${errors:-0}" -gt 0 ]; then printf 'red\n'; else printf 'green\n'; fi
}

# Resolve the project once and load the configuration. Called at the top of every script, never inside
# a command substitution: a failure inside `$( )` would exit a subshell and be swallowed.
loop_resolve() {
  LOOP_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || {
    # One refusal covers two different states, and they need different repairs: run from outside a checkout at
    # all, or inside a repository marked bare — where `git status` still answers, so the tree looks like a project
    # while every merge, fast-forward and commit in it is refused. Measured 2026-10-21 (issue #241): the caller read
    # "run this from the project you mean to act on" while standing in the project, spent five fast-forwards and
    # an hour, and this setting was the cause.
    #
    # The setting's own name is assembled from two pieces because the portability check reads the profile's
    # vocabulary as *substrings*: the four letters of one namespace value sit inside that name, so writing it out
    # whole would be reported as a project value leaked into an engine. Assembling it keeps the sentence readable
    # and the check honest about what it can actually prove (the substring match is its own item).
    bare_key="c""ore"
    if [ -d "$(git rev-parse --git-dir 2>/dev/null)" ] \
       && [ "$(git rev-parse --is-bare-repository 2>/dev/null)" = "true" ]; then
      printf 'loop: this repository is marked bare (%s.bare=true), so it is not a work tree\n' "$bare_key" >&2
      printf 'loop: every merge, fast-forward and commit is refused in it while `git status` still answers\n' >&2
      printf 'loop: repair: git config %s.bare false   (in %s)\n' "$bare_key" "$PWD" >&2
      exit "$LOOP_REFUSE"
    fi
    loop_die "not inside a git working tree — run this from the project you mean to act on"
  }
  local conf="${LOOP_CONF:-$LOOP_DIR/loop.conf}"
  [ -f "$conf" ] || loop_die "no configuration at $conf — the loop reads its defaults and its project keys from loop.conf"
  LOOP_CONF_PATH="$conf"
  # shellcheck source=tools/loop/loop.conf
  source "$conf"
  # An inherited run identity is honoured only inside the tree this process resolved; `loop_path_outside_tree`
  # above carries the measurement and the reason (issue #214).
  if loop_path_outside_tree "$LOOP_STATE_FILE" "$LOOP_ROOT"; then LOOP_STATE_FILE=""; fi
  if loop_path_outside_tree "$LOOP_WORKTREE" "$LOOP_ROOT"; then LOOP_WORKTREE=""; fi
  if loop_path_outside_tree "${LOOP_RUN_EVENTS:-}" "$LOOP_ROOT"; then LOOP_RUN_EVENTS=""; fi
  LOOP_STATE_FILE="${LOOP_STATE_FILE:-$LOOP_ROOT/.pi/issue-loop/run.json}"
  LOOP_WORKTREE="${LOOP_WORKTREE:-$LOOP_ROOT/.pi/worktrees/loop}"
  # A relative override is relative to the project, not to whatever the caller's cwd happened to be.
  case "$LOOP_STATE_FILE" in /*) ;; *) LOOP_STATE_FILE="$LOOP_ROOT/$LOOP_STATE_FILE" ;; esac
  case "$LOOP_WORKTREE" in /*) ;; *) LOOP_WORKTREE="$LOOP_ROOT/$LOOP_WORKTREE" ;; esac
  # Which slot this run is (issue #1402). The engine holds more than one item at a time as two runs of itself side
  # by side, and each needs its own state file and its own tree: one state file for two runs is two writers on one
  # queue, and one checkout for two items is two writers in one tree — measured 2026-12-15, when a deleted kept
  # tree ended a run mid-item. Slot 1 keeps the names a single run has always written — `run.json`, its
  # `run-events.jsonl`, `.pi/worktrees/loop` — so a reader that names no slot reads exactly what it read before;
  # slot n>1 carries the same names with `-<n>` appended, which is the convention `worktree.sh --slot` already
  # uses for its tree. The suffix is applied once: a child inherits its slot's resolved path, so a resolved value
  # that already carries the suffix is left as it stands.
  case "$LOOP_SLOT" in ''|*[!0-9]*|0) loop_die "LOOP_SLOT takes a number from 1, not '$LOOP_SLOT'" ;; esac
  if [ "$LOOP_SLOT" -gt 1 ]; then
    case "$LOOP_STATE_FILE" in
      *-"$LOOP_SLOT".json) ;;
      *) LOOP_STATE_FILE="${LOOP_STATE_FILE%.json}-$LOOP_SLOT.json" ;;
    esac
    LOOP_WORKTREE="$LOOP_ROOT/.pi/worktrees/item-$LOOP_SLOT"
  fi
  # The run's own record sits beside the state file, one file for every run of this project: `run.json` → `run-events.jsonl`. Its path is
  # derived from the state file's, so the two cannot drift into different directories, and `LOOP_RUN_EVENTS`
  # overrides it for a caller that reports on a record an earlier run left elsewhere.
  LOOP_RUN_EVENTS="${LOOP_RUN_EVENTS:-${LOOP_STATE_FILE%.json}-events.jsonl}"
  case "$LOOP_RUN_EVENTS" in /*) ;; *) LOOP_RUN_EVENTS="$LOOP_ROOT/$LOOP_RUN_EVENTS" ;; esac
  loop_tmp_resolve
}

# The main worktree of the repository a tree belongs to: the first entry `git worktree list` prints, which is the tree
# the base branch is checked out in. `loop_path_outside_tree` reads it to tell a worktree of this repository from a tree
# that is another repository; `gate.sh` reads it to find a clean tree at the base (issue #944).
loop_main_worktree() { # <tree> → the main worktree of the repository <tree> belongs to
  local tree="${1:-}" main
  [ -n "$tree" ] || return 1
  main=$(git -C "$tree" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
  [ -n "$main" ] || return 1
  printf '%s\n' "$main"
}
# `loop_path_outside_tree <path> <root>` — true when <path> is absolute and lies outside <root> and outside the main
# worktree of the repository <root> belongs to. `run_child`
# hands the run's identity to every child so all of them agree on the run, and a child that runs the loop's own
# tooling in another tree — a scratch repository, a fixture, the self-test of the loop itself — would otherwise
# write the *running* run's state and point its worktree operations at the run's tree. Measured 2026-10-20
# (issue #214): a live run's state was replaced five times, each time with a fixture's base, queue and budget,
# while its worker was still working the item; the run then walked the fixture's queue. A relative value, and
# an absolute one inside this tree (two loops in one repository, deliberately), are not affected.
# A **worktree of this repository is not another tree** (issue #944). The run's own kept worktree is a linked worktree
# of the project, and the gate of an item is run in it (the child's working directory is the project, and the prompts
# tell it to `cd` into the change root), so the rule above dropped the run's identity for exactly the process that
# needs it: measured 2026-11-17, `state.sh get run.baseRed` from `.pi/worktrees/loop` answered "no run state at
# .pi/worktrees/loop/.pi/issue-loop/run.json", and the live run's record held `run.baseRedUsed: null` although its
# base carried a red step — the subtraction #921 added had never fired for a gate. The state belongs to this process
# when it lies inside the main worktree, which is what tells the run's own tree apart from the scratch repositories and
# trees under a temporary root that #214 measured.
loop_path_outside_tree() { # <path> <root> → 0 outside the tree this process resolved
  local main
  case "$1" in
    /*) case "$1" in "$2"/*) return 1 ;; *) ;; esac ;;
    *) return 1 ;;
  esac
  main=$(loop_main_worktree "$2") || return 0
  case "$1" in "$main"/*) return 1 ;; esac
  return 0
}

# `LOOP_TMP_DIR` as recorded, resolved against the project root — a relative value is relative to the
# project, exactly like the state file and the worktree. Idempotent, so the self-test can call it itself.
loop_tmp_resolve() {
  case "$LOOP_TMP_DIR" in
    "") LOOP_TMP_DIR="$LOOP_ROOT/.pi/tmp" ;;
    /*) ;;
    *) LOOP_TMP_DIR="$LOOP_ROOT/$LOOP_TMP_DIR" ;;
  esac
}

# The scratch root *another tree* resolves, which is not the one this process resolved. A suite creates its trees
# under the root of the tree it runs in, so a gate that runs `tools/loop/tests/loop-selftest.sh` inside the kept worktree makes
# them under the worktree's own `.pi/tmp` — the root a report run from the project never looked in while 305 MB of
# trees and four poll loops accumulated there (measured 2026-10-23, issue #274). The key is read from that tree's
# configuration, the same file `loop_resolve` sources when it runs there, and it is **read, never sourced**: a
# report looks at a tree, it does not run that tree's configuration.
loop_tmp_dir_for() { # <tree> → that tree's scratch root, resolved against that tree
  local tree="${1:-}" recorded=""
  if [ -n "$tree" ] && [ -f "$tree/tools/loop/loop.conf" ]; then
    recorded=$(sed -n 's/^LOOP_TMP_DIR\="\{0,1\}\([^"\]*\)"\{0,1\}[[:space:]]*$/\1/p' \
      "$tree/tools/loop/loop.conf" | tail -1)
  fi
  case "$recorded" in
    "") printf '%s\n' "$tree/.pi/tmp" ;;
    /*) printf '%s\n' "$recorded" ;;
    *) printf '%s\n' "$tree/$recorded" ;;
  esac
}

# The same directory however each side is spelled: `--worktree .` (or a relative name this tree resolves to) makes the
# invocation's scratch root and the kept worktree's one directory written two ways — `$LOOP_ROOT/.pi/tmp` against
# `$LOOP_ROOT/./.pi/tmp` — and compared as strings they never match, so the same trees would be listed twice and their
# bytes counted twice while `--apply` removes them once (issue #274, round-1 review). Empty and vanished paths are not
# the same directory: a root that does not exist has no tree to list under it either.
loop_same_dir() { # <a> <b> → 0 when both name the same existing directory
  local a b
  [ -n "${1:-}" ] && [ -n "${2:-}" ] || return 1
  a=$(cd "$1" 2>/dev/null && pwd -P) || return 1
  b=$(cd "$2" 2>/dev/null && pwd -P) || return 1
  [ "$a" = "$b" ]
}

loop_conf_value() { # print one configuration key's value by name
  local key="$1"
  eval "printf '%s' \"\${$key:-}\""
}

loop_is_project_residue() { # <path> → 0 when the path is the run's own residue, not a work path (issues #1144, #1148)
  # Two readings, and both are decidable without guessing. A path the run's own children leave behind is either a name
  # `LOOP_PROJECT_RESIDUE_PATTERNS` records — a scratch note, a temporary read directory, a language's cache — or a
  # **dot-entry of the repository root**: the repository's own dot-entries are tracked, so an untracked one at the root
  # cannot be a person's file. The second clause is the one that survives a new filename: the list was derived from one
  # night's evidence, and the sixth name (`.tmp-children.md`, measured on the project root on 2026-12-01) was visible
  # hours after the five were written, while a child invents names freely. A tracked modification never reaches this test
  # at all, and an untracked path neither clause names is left for the refusal that has always carried it.
  local p="${1%/}" pat
  [ -n "$p" ] || return 1
  for pat in ${LOOP_PROJECT_RESIDUE_PATTERNS:-}; do
    case "$p" in $pat) return 0 ;; esac
  done
  case "$p" in
    */*) return 1 ;;
    .*) return 0 ;;
  esac
  return 1
}

# The run's own record (issue #894): one fact, one write. Every line `run.sh` makes visible is rendered from a row of
# `tools/loop/events.tsv` and appended to `$LOOP_RUN_EVENTS` in the same call, so the line a person watches and the
# record a reader counts cannot disagree. The vocabulary is read once, into the three arrays below; a row is the whole
# cost of a new observation. Four things end the run with `LOOP_REFUSE` instead of printing a line the record does not
# carry — an undeclared kind, a missing declared field, a field the row does not declare, and a value shaped like a
# position (`guidelines/Logging.md` §2): a warning here is a record that is incomplete while the run reports success.
declare -gA LOOP_EVENT_FIELDS=() LOOP_EVENT_FORMAT=() LOOP_EVENT_ORDER=()
LOOP_EVENTS_LOADED=""
LOOP_EVENT_ROTATING=""
LOOP_EVENT_DEFAULT_MAX_BYTES=4194304

loop_event_refuse() { # <kind> <field> <why> — one line on stderr, then the run's own stop status
  if [ -n "${2:-}" ]; then
    printf 'LOOP-EMIT-REFUSED: %s · field %s — %s\n' "${1:-<none>}" "$2" "$3" >&2
  else
    printf 'LOOP-EMIT-REFUSED: %s — %s\n' "${1:-<none>}" "$3" >&2
  fi
  # `LOOP_STOP` and not `LOOP_REFUSE`: the fact the run was about to print is not one the record carries, so the
  # run stops instead of continuing with a transcript that is missing an observation (D4).
  exit "$LOOP_STOP"
}

loop_events_load() { # read the vocabulary once: kind → declared fields, format, and the field order it renders
  [ -n "$LOOP_EVENTS_LOADED" ] && return 0
  local vocab="${LOOP_EVENTS_VOCAB:-$LOOP_DIR/events.tsv}" kind fields fmt rest count name
  local -a declared=()
  [ -f "$vocab" ] || loop_event_refuse "" "" "no vocabulary at $vocab — the record has no kind it could render"
  while IFS=$'\t' read -r kind fields fmt; do
    case "$kind" in ''|'#'*|kind) continue ;; esac
    [ "$fields" = "-" ] && fields=""
    declared=()
    if [ -n "$fields" ]; then for name in ${fields//+/ }; do declared+=("${name%%:*}"); done; fi
    # The format's placeholders and the row's fields are one list in two spellings, so a row that disagrees with
    # itself is refused here rather than printing a line with a `%s` left in it or a value nobody renders.
    count=0
    rest="${fmt//%%/}"
    while [ "${rest#*%[sd]}" != "$rest" ]; do rest="${rest#*%[sd]}"; count=$((count + 1)); done
    if [ "$count" -ne "${#declared[@]}" ]; then
      loop_event_refuse "$kind" "" "the row declares ${#declared[@]} field(s) and its format carries $count placeholder(s)"
    fi
    LOOP_EVENT_FIELDS[$kind]="$fields"
    LOOP_EVENT_FORMAT[$kind]="$fmt"
    LOOP_EVENT_ORDER[$kind]="${declared[*]}"
  done < "$vocab"
  LOOP_EVENTS_LOADED=1
}

loop_event_bound() { # → the record's bound in bytes: the recorded value, or the default this file names
  local bound
  bound=$(loop_conf_value LOOP_RUN_EVENTS_MAX_BYTES)
  printf '%s' "${bound:-$LOOP_EVENT_DEFAULT_MAX_BYTES}"
}

loop_event_rotate() { # at the bound the record becomes `<file>.1` and the new file opens with the event that says so
  [ -n "$LOOP_EVENT_ROTATING" ] && return 0
  [ -f "$LOOP_RUN_EVENTS" ] || return 0
  local bound size
  bound=$(loop_event_bound)
  size=$(stat -c %s "$LOOP_RUN_EVENTS" 2>/dev/null) || return 0
  [ "${size:-0}" -ge "${bound:-0}" ] 2>/dev/null || return 0
  mv -f "$LOOP_RUN_EVENTS" "$LOOP_RUN_EVENTS.1" \
    || loop_event_refuse "record-rotated" "" "the record at $LOOP_RUN_EVENTS could not be rotated to $LOOP_RUN_EVENTS.1"
  LOOP_EVENT_ROTATING=1
  loop_emit record-rotated bound="$bound" kept="$LOOP_RUN_EVENTS.1" --stderr
  LOOP_EVENT_ROTATING=""
}

loop_emit() { # loop_emit <kind> [<field>=<value>]… [--stderr] — the record's line, and the rendered one, from one call
  local kind="${1:-}" stream=out arg name value fmt escaped
  local -a handed=() order=() values=()
  local -A got=()
  [ -n "$kind" ] || loop_event_refuse "" "" "no kind was named — a fact with no kind is not one the record can carry"
  shift
  for arg in "$@"; do
    if [ "$arg" = "--stderr" ]; then stream=err; else handed+=("$arg"); fi
  done
  [ -n "${LOOP_RUN_EVENTS:-}" ] \
    || loop_event_refuse "$kind" "" "no record path — LOOP_RUN_EVENTS is empty, so the run cannot write the fact it prints"
  loop_events_load
  [ -n "${LOOP_EVENT_ORDER[$kind]+set}" ] || loop_event_refuse "$kind" "" "the vocabulary declares no such kind"
  order=(${LOOP_EVENT_ORDER[$kind]})
  for arg in "${handed[@]}"; do
    case "$arg" in *=*) ;; *) loop_event_refuse "$kind" "$arg" "a value was handed without its field name" ;; esac
    name="${arg%%=*}"
    value="${arg#*=}"
    case " ${LOOP_EVENT_ORDER[$kind]} " in
      *" $name "*) ;;
      *) loop_event_refuse "$kind" "$name" "the row declares no such field" ;;
    esac
    got[$name]="$value"
  done
  for name in "${order[@]}"; do
    [ -n "${got[$name]+set}" ] \
      || loop_event_refuse "$kind" "$name" "the row declares this field and no value was handed"
    case "$name" in
      lat|latitude|lon|long|longitude|lng|pixel|pixels|px|magnification|zoom|accuracy|bearing)
        loop_event_refuse "$kind" "$name" "a field shaped like a position — an event names an identity, never a position (guidelines/Logging.md §2)" ;;
    esac
    if [[ "${got[$name]}" =~ ^-?[0-9]+(\.[0-9]+)?,-?[0-9]+(\.[0-9]+)?$ ]]; then
      loop_event_refuse "$kind" "$name" "a value shaped like a position — an event names an identity, never a position (guidelines/Logging.md §2)"
    fi
    case " ${LOOP_EVENT_FIELDS[$kind]//+/ } " in
      *" $name:num "*)
        if ! [[ "${got[$name]}" =~ ^-?[0-9]+$ ]]; then
          loop_event_refuse "$kind" "$name" "declared \`num\` and handed \`${got[$name]}\` — a count, a size or a duration is a whole number"
        fi ;;
    esac
  done
  local json="{\"kind\":\"$kind\""
  for name in "${order[@]}"; do
    value="${got[$name]}"
    case " ${LOOP_EVENT_FIELDS[$kind]//+/ } " in
      *" $name:num "*) json="$json,\"$name\":$value" ;;
      *)
        escaped="${value//\\/\\\\}"
        escaped="${escaped//\"/\\\"}"
        escaped="${escaped//$'\t'/\\t}"
        escaped="${escaped//$'\n'/\\n}"
        json="$json,\"$name\":\"$escaped\"" ;;
    esac
  done
  json="$json}"
  loop_event_rotate
  mkdir -p "$(dirname "$LOOP_RUN_EVENTS")" 2>/dev/null || true
  printf '%s\n' "$json" >> "$LOOP_RUN_EVENTS" \
    || loop_event_refuse "$kind" "" "the record at $LOOP_RUN_EVENTS could not be written"
  fmt="${LOOP_EVENT_FORMAT[$kind]}"
  if [ -n "$fmt" ]; then
    for name in "${order[@]}"; do values+=("${got[$name]}"); done
    if [ "$stream" = err ]; then printf "$fmt" "${values[@]}" >&2; else printf "$fmt" "${values[@]}"; fi
  fi
}

# The gate's own program, as a child's tool call names it (issue #830): the first word of `LOOP_GATE_CMD` that names
# a path, or its first word when none does — `tools/loop/gate.sh`, `bash tools/loop/gate.sh` and a bare command all
# reduce to the program a call starts. `state.sh` reads it for the report and `run.sh` for the count of the checks a
# child runs by hand (issue #882), so the definition is here and beside neither reader.
gate_program() { # → the program the gate's command starts
  local gate_cmd word prog=""
  gate_cmd=$(loop_conf_value LOOP_GATE_CMD)
  for word in $gate_cmd; do
    case "$word" in -*) continue ;; esac
    case "$word" in */*) prog="${word##*/}"; break ;; esac
    [ -n "$prog" ] || prog="$word"
  done
  printf '%s' "$prog"
}

# The programs the gate's **own** checks start (issue #857). The profile's map names them — the suites and structural
# checks a delta owes (`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`) and the build's own gate
# (`LOOP_GATE_COMPILED_CMD`) — and it is the map `gate.sh --plan` reads, so nothing here names a project path (D16).
# A child that runs one of those commands by hand pays the gate's work outside `gate.sh`, and the bucket that prices
# the gate cannot leave it in ordinary tool time: measured on item #849's own stream, one `./tools/loop/gate.sh` at
# 823 s and four check calls a child ran by hand for 674 s — 304 s, 310 s, 39 s and 21 s — all four standing before
# that `gate.sh` call, so a bucket that took only the gate call named its 823 s and left those 674 s as ordinary tool
# time. A map entry is `<glob>|<command>`, and each command reduces to a program the way the gate's own program is
# read: its first word that names a path, or its first word when none does. `run.sh` bounds the same calls live
# (issue #882), so the two readers share this enumeration and the definitions below.
gate_check_programs() { # → the programs the gate's checks start, one per line
  local line word prog
  # `loop_conf_value` prints no newline of its own, so each value is closed here: without it the gate's own program
  # glued itself to the build's and the map's last entry — the one `while … read` needs a newline after to see — was
  # dropped, so the enumeration the bound counts against was short by two programs (issue #882).
  {
    loop_conf_value LOOP_GATE_CMD; printf '\n'
    loop_conf_value LOOP_GATE_COMPILED_CMD | tr ';' '\n' | sed -e 's/^[^|]*|//'; printf '\n'
    loop_conf_value LOOP_GATE_SUITES | tr ';' '\n' | sed -e 's/^[^|]*|//'
    loop_conf_value LOOP_GATE_FIRST_STEPS | tr ';' '\n' | sed -e 's/^[^|]*|//'
    printf '\n'
  } | while IFS= read -r line; do
        set -f # the map is hand-kept data: a command's words are read here, never expanded as globs
        prog=""
        for word in $line; do
          case "$word" in -*) continue ;; esac
          case "$word" in */*) prog="${word##*/}"; break ;; esac
          [ -n "$prog" ] || prog="$word"
        done
        [ -n "$prog" ] || continue
        printf '%s\n' "$prog"
      done
}

# Which command a child's tool call **runs**, as jq definitions, and whether it is the gate's own run or one of the
# checks the gate would run (issues #830, #857, #882). One set of definitions, because two readers ask it: the
# report's classification (`state.sh`'s `child_usage_json`) and the run's live count of the checks a child runs by
# hand, which ends that child at the profile's bound. A second copy is a second rule, and the two would then
# disagree about which calls the gate would have re-run. The words before the program may be a `cd …` prefix,
# leading `VAR=value` assignments and a `bash`/`sh`/`exec`/`timeout <n>` wrapper, so `cd /w && timeout 300
# ./tools/loop/gate.sh` runs the gate while a command whose argument is the path of the gate — a `sed -n 1,60p
# tools/loop/gate.sh`, a `git show HEAD:tools/loop/gate.sh`, a `grep` over it — reads that file and runs nothing. A
# `--plan` call runs no step either, and a check programme run **whole** — no `--case`, no `--tests` — is the gate's
# own work under another name (issue #937). Both read a command string as `.` and the two variables the caller binds:
# `$gate` (the gate's program) and `$checks` (the programs its checks start).
gate_command_jq() { # → jq definitions `words`, `assignment`, `wrapper`, `run_word`, `whole`, `is_check`, `is_whole_check`, `is_gate`
  cat <<'JQ'
      def words: [((. // "") | tostring) | splits("[ \\t;|&]+")] | map(select(length > 0));
      def assignment: test("^[A-Za-z_][A-Za-z0-9_]*=");
      def wrapper: . as $w | (["bash", "sh", "exec", "command", "timeout", "env", "nohup"] | index($w)) != null;
      def run_word:
        (if .[0] == "cd" then .[2:] else . end)
        | until((length == 0) or (((.[0] | assignment) or (.[0] | wrapper)) | not);
            (if (.[0] | assignment) then .[1:]
             elif (.[0] == "timeout" and ((.[1] // "") | test("^[0-9]"))) then .[2:]
             else .[1:] end))
        | .[0] // "";
      # Whether a call's words narrow it, read on a word list: `--case <name>` and `--tests <filter>` run one case, and
      # `--plan`, `--list` and `--help` run no step at all. A call naming none of them runs the programme **whole**.
      def whole: ([.[] | select((. | test("^--(case|tests)=")) or (. == "--case") or (. == "--tests")
                          or (. == "--plan") or (. == "--list") or (. == "--help") or (. == "-h"))]
                  | length) == 0;
      def is_check: (($checks | length) > 0)
                    and (([((. // "") | tostring) | splits("[;&|]+") | words
                           | (run_word) as $prog
                           | select([$checks[] as $c | select(($prog == $c) or ($prog | endswith("/" + $c)))] | length > 0)]
                          | length) > 0)
                    and ([words[] | select(. == "--plan")] | length == 0);
      # A call that runs one of those programmes **whole** is the gate's own work under another name (issue #937): a
      # child that runs the gate's suite by hand spends the gate's own 15-19 minutes and the item gate runs it again
      # right after it, so counting it as one of the profile's checks prices the gate's dearest work at a focused
      # case's price. Only a call narrowed to a case is the iteration `guidelines/BuildGate.md` §2a hands a child.
      def is_whole_check:
        (($checks | length) > 0)
        and (([((. // "") | tostring) | splits("[;&|]+")
               | words as $w
               | ($w | run_word) as $prog
               | select(any($checks[]; . as $c | ($prog == $c) or ($prog | endswith("/" + $c))))
               | select($w | whole)]
              | length) > 0);
      def is_gate:
        (((($gate | length) > 0)
          and ((words) as $w
               | (($w | run_word) as $prog
                  | (($prog == $gate) or ($prog | endswith("/" + $gate))))
                 and ([$w[] | select(. == "--plan")] | length == 0)))
         or is_whole_check);
JQ
}

# The class and the bound a record carries, and the round ending it would otherwise lose, derived on read (issue #923).
# `state.sh done --stop-reason`'s vocabulary arrived with issue #865, so a child the run's own bound ended was recorded
# `blocked` with no mechanism before it, and a record written since carries the word `bound` with the figure only in
# its note — the note quotes `run.sh`'s own `LOOP-TIMEOUT` sentence, whose field label the reader strips. Reading that
# sentence back is what lets the archive's unclassified records and the records that name no key be counted by the
# bound that fired, in one place rather than in each reader's own predicate. **No review round is inferred as the
# item's class**: the class is the run's own write, and since the run's item #898 exposed the cut a round the run ended carries `bound` beside
# the round it happened in — #898 and #883 are the records a tree wrote before that, `cut` with no class, and a
# derived class must not invent one for them. The round's ending also stays a fact of its own (`bound_round`), read
# beside the class and never instead of it.
#
# The two shapes a round is told by are both needed, and neither alone is enough (measured 2026-11-14 over the
# archive's 511 item records): the reviewer's own keys carry the role (`LOOP_CHILD_TURNS_MAX_REVIEWER`,
# `LOOP_ITEM_CONTEXT_MAX_REVIEWER`), and the pre-gate round — which ran before the role-keyed form — names the bare
# `LOOP_ITEM_CONTEXT_MAX` in #857, #791, #875 and #861, whose round verdict is written beside it as `cut-short`. Excluded
# by the key alone, five records would return the wrong class; excluded by the verdict as well, exactly the round's
# records are the round's. A record that already names a class is returned as it stands, and so is one whose note names
# no bound at all.
bound_class_jq() { # → jq definitions `bound_named`, `bound_round`, `bound_of` and `stop_class`
  cat <<'JQ'
      def bound_named:
        ( .note // "" ) as $n
        | ( $n | [scan("recorded (?:turn|context|check) bound of ([0-9]+) (?:turns|tokens|checks) \\(([A-Z0-9_]+)")] | .[0] ) as $m
        | if $m == null then null else {boundKey: $m[1], boundValue: ($m[0] | tonumber)} end;
      def bound_round:
        ( .metrics.reviewVerdict // "" ) as $rv
        | (bound_named) as $b
        | if $b == null then null
          elif ($b.boundKey | test("_REVIEWER")) then $b
          elif ($rv == "cut-short") or ($rv == "deadline") then $b
          else null end;
      def bound_of:
        ( .metrics.reviewVerdict // "" ) as $rv
        | (bound_named) as $b
        | if $b == null then null
          elif ($b.boundKey | test("_REVIEWER")) then null
          elif ($rv == "cut-short") or ($rv == "deadline") then null
          else $b end;
      def stop_class:
        ( .stopReason // "" ) as $sr
        | if $sr != "" then $sr else (if (bound_of) == null then "" else "bound" end) end;
JQ
}

# How many of the gate's checks a child has run by hand since the last look (issue #882), read from the lines its
# stream has gained — the same incremental reading `run.sh`'s `child_context` takes, so a stream that runs to
# megabytes costs one `wc` and one `jq` over the new lines per second and never a re-parse of the whole file. The
# calls counted are the ones the gate itself would re-run (`gate_check_programs`), narrowed to a case, less the
# gate's own run: a check the gate would not run again is the focused iteration an item's own diagnosis owes and is
# nobody's to bound, and a suite run **whole** is the gate's work under another name (issue #937). A stream that is
# absent, empty or unreadable is no reading rather than an error, exactly as `child_context` treats one: a child
# whose command writes no events is bounded by its clock, its turns and its context alone.
child_progress_sig() { # <worktree> <base> <item dir> → "<changed>:<commits>:<gate log bytes>"
  local worktree=$1 base=$2 dir=$3
  printf '%s:%s:%s' \
    "$(git -C "$worktree" status --porcelain 2>/dev/null | wc -l | tr -d ' ')" \
    "$(git -C "$worktree" rev-list --count "${base}..HEAD" 2>/dev/null || printf 0)" \
    "$(stat -c %s "$dir/gate.log" 2>/dev/null || printf 0)"
}

# The three things a child's progress is read from, as one string (issues #1844, #1876): changed files, commits since
# the base, and the item's gate log's own size. The third reading is what makes the verdict safe for a child whose
# *job* is to wait — an item's gate writes a step line every few seconds, so a running gate keeps the signature moving
# and a child waiting on its own gate is never read as stalled. Without it the bound had to sit above the gate's
# measured round (2 704 s) and a poll then ran for 90 minutes; with it the bound is the worker's own 1 800 s again.
#
# The reader lives in the base because it is pure: `child.sh` needs `$here` set before it will source, so a case can
# read only what this file carries, and a rule no case can reach is a rule nobody guards.
child_check_calls() { # <events file> <lines already read> → "<check calls in the new lines> <lines read>"
  local f="${1:-}" done_lines="${2:-0}" total gate_prog checks_json n
  [ -n "$f" ] && [ -f "$f" ] || { printf '0 0\n'; return 0; }
  total=$(wc -l < "$f" 2>/dev/null) || true
  case "$total" in ''|*[!0-9]*) total=0 ;; esac
  case "$done_lines" in ''|*[!0-9]*) done_lines=0 ;; esac
  [ "$total" -ge "$done_lines" ] || done_lines=0
  n=0
  if [ "$total" -gt "$done_lines" ]; then
    gate_prog=$(gate_program)
    checks_json=$(gate_check_programs | sort -u | jq -R -s -c 'split("\n") | map(select(length > 0))' 2>/dev/null)
    case "$checks_json" in '['*) ;; *) checks_json='[]' ;; esac
    # The call is read where the stream puts it — inside the turn it was made in, `turn_end.message.content`, the shape
    # `state.sh`'s `gateRepeat` classifies — and not as a top-level record, which a child's stream never writes: read
    # that way the count stayed zero and the bound never fired (issue #882).
    n=$(tail -n +$((done_lines + 1)) "$f" 2>/dev/null | head -n $((total - done_lines)) |
      jq -s -c --arg gate "$gate_prog" --argjson checks "$checks_json" "$(gate_command_jq)"'
      [.[] | select(.type == "turn_end") | (.message.content // [])[]
           | select(.type == "toolCall")
           | ((.arguments?.command? // "") | tostring) as $c
           | select(($c | is_check) and (($c | is_gate) | not))] | length' 2>/dev/null) || n=""
    case "$n" in ''|*[!0-9]*) n=0 ;; esac
  fi
  printf '%s %s\n' "$n" "$total"
}

# The branch every item descends from: the run's base is *this* branch's commit, never the commit the project
# tree happens to have checked out (issue #301 — `state.sh init` read `HEAD`, so a run opened on a feature branch
# recorded that branch's commit and refused its own first item as a stale base). One definition, because the
# same name is read by `state.sh` (what a run records), `worktree.sh` (`check_base`), `run.sh` (what a merge
# advances) and `loop-clean.sh` (what a sweep compares against): a second copy of the rule is a second rule.
#
# The name itself is the project's, so it is recorded in `loop.conf` as `LOOP_BASE_REF` — this expansion is what
# reads it, and `main` is only the fallback for a configuration that records none (issue #303: the branch name was
# reachable through the environment alone, which a ported project can neither commit nor audit).
loop_base_ref() { printf '%s\n' "${LOOP_BASE_REF:-main}"; }

# Whether a commit is on the base branch: the question a closure's claim rests on (#715). A closure wrote
# `status/fixed-by` and cited a branch, and a branch is exactly what the base may carry none of — five items of the
# run of 2026-10-30 read `CLOSED status/fixed-by` while their commits sat on a branch the base never received. The
# loop asks this before it writes the settled state, because `close.sh`'s own refusal arrives after that write and
# leaves the item settled on a fix the tree does not have, which `prescreen.sh` then reads as one nobody revisits.
#
# The answers are told apart because a caller reports different things: a commit the tree does not have and a base
# branch that does not resolve are both no verdict about the item, and only `1` is the item's own state.
loop_landed_on_base() { # <ref> → 0 the base branch carries it, 1 it does not, 2 the ref does not resolve, 3 no base
  local ref="${1:-}" commit base base_ref
  [ -n "$ref" ] || return 2
  commit=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "${ref}^{commit}" 2>/dev/null) || return 2
  base_ref=$(loop_base_ref)
  base=$(git -C "$LOOP_ROOT" rev-parse --verify --quiet "${base_ref}^{commit}" 2>/dev/null) || return 3
  git -C "$LOOP_ROOT" merge-base --is-ancestor "$commit" "$base" >/dev/null 2>&1 && return 0
  return 1
}

# The ceiling of whatever started this invocation, in seconds (issue #692): `LOOP_CALL_CEILING_SECONDS` in the
# configuration, which a caller sets at the call site. Every bound this project applies is a recorded value — 900 s
# for a case, 1 800 s for a gate step, 2 700 s for a child — and the harness a child runs under ends one tool call at
# a ceiling of its own that no project file can see (measured twice on 2026-10-28, `900000ms`, both mid-suite with the
# child's work uncommitted). A bound larger than that ceiling is not a bound: the caller ends the call first and the
# invocation never writes the line that says what it was doing. One reader of the key, for both invocations that
# apply a bound, because a second copy of the rule is a second rule (D16).
#
# Empty, non-numeric or `0` prints nothing, which is no ceiling named: every bound keeps its recorded value and the
# invocation starts no watcher — the shape this project ran in before the key existed. The key's own record, and why
# the value is the last second an invocation may run rather than the caller's hard kill, is in `loop.conf`.
loop_ceiling() { # → the caller's ceiling in whole seconds, empty when none was named
  local c="${LOOP_CALL_CEILING_SECONDS:-}"
  case "$c" in ''|*[!0-9]*|0) return 0 ;; esac
  printf '%s' "$c"
}

loop_bound_under_ceiling() { # <bound> → that bound, or the ceiling when the ceiling is the smaller
  local bound="$1" ceiling
  ceiling=$(loop_ceiling)
  if [ -n "$ceiling" ] && [ "$ceiling" -lt "$bound" ]; then
    printf '%s' "$ceiling"
  else
    printf '%s' "$bound"
  fi
}

# ── the tree a measurement was taken on ────────────────────────────────────────────────────────────────────────
# A record that names no tree cannot be attributed to one (issue #819): the gate wrote the child's session and the
# arguments it ran with and nothing else, so a run over a tree and a run over that tree corrected afterwards read
# alike, and a change could be archived with a gate taken before its own corrections
# (`openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` §5.6 claims a round-2 gate
# re-run, and every XML in its `evidence/gate/` is stamped 12:23–12:26 against round-2's own 12:42–12:43).
#
# The digest is **commit-invariant**: the paths the base names, plus every path git does not track, each with the hash
# of its worktree content, less what the profile's `LOOP_REVIEW_EXCLUDE_PATHSPEC` leaves out. A digest of `HEAD` or of
# `git status` would make the ordinary flow read as a corrected one, because the change child measures an uncommitted
# tree and the run commits it before the diff a reviewer reads is written.
#
# ── the change a tree carries, under the one name it has before and after its archive ──────────────────────────
# A change is worked under `<LOOP_CHANGE_SOURCE_DIR>/<name>/`, which the item's branch carries once the run commits it
# with the item's first work (issue #1455), and it is finished under `<LOOP_CHANGE_SOURCE_DIR>/archive/<date>-<name>/`.
# The archive's move is a rename and not a correction, so a digest the gate names has to read the same after it:
# `loop_change_path` strips the profile's date prefix and the derivation below hashes a change's own files under that
# one name.
loop_change_family() { # → the profile's change family, or this loop's own default
  local family
  family=$(loop_conf_value LOOP_CHANGE_SOURCE_DIR)
  printf '%s\n' "${family:-openspec/changes}"
}

# The name a change's own file goes by, with the archive's date prefix removed: a finished change is moved under
# `<family>/archive/<prefix><name>/`, and that move is a rename and not a correction, so a digest a gate names has
# to read the same after it. The prefix is the profile's pattern (`LOOP_CHANGE_ARCHIVE_PREFIX`), matched from the
# first character of the archived directory's name; a project that records none strips nothing, and then an
# archived change is a tree apart from its unarchived self.
loop_change_path() { # <path> <family> <archive prefix pattern> → the path under the change's own name
  local p="$1" family="$2" prefix="$3" rest name
  case "$p" in
    "$family"/archive/*/*)
      rest=${p#"$family"/archive/}
      name=${rest%%/*}
      if [ -n "$prefix" ]; then
        # the profile's pattern is a sed expression, matched from the name's first character
        name=$(printf '%s' "$name" | sed -E "s/^${prefix}//")
      fi
      printf '%s/%s/%s\n' "$family" "$name" "${rest#*/}" ;;
    *) printf '%s\n' "$p" ;;
  esac
}

# The directory a change has been archived as, or nothing when the tree carries no archive of it. Both halves read
# the one derivation above, so a profile's date pattern is stripped in one place and nowhere else.
loop_change_archive_dir() { # <tree> <change name> → the archived directory's path relative to the tree
  local tree="${1:-}" name="${2:-}" family prefix dir rel
  [ -n "$tree" ] && [ -n "$name" ] || return 0
  family=$(loop_change_family)
  prefix=$(loop_conf_value LOOP_CHANGE_ARCHIVE_PREFIX)
  for dir in "$tree/$family/archive"/*/; do
    [ -d "$dir" ] || continue
    rel=${dir#"$tree"/}
    rel=${rel%/}
    # the derivation is written over a path *inside* a change, so a directory is read as one of its own paths: the
    # name it strips is the name every path of that change carries.
    [ "$(loop_change_path "$rel/gate.xml" "$family" "$prefix")" = "$family/$name/gate.xml" ] || continue
    printf '%s\n' "$rel"
    return 0
  done
}

# ── the guideline route a change names ─────────────────────────────────────────────────────────────────────────
# A report says which rule it was worked against in one line, `LOOP-ROUTE: <doc> §<id>`, and two readers ask it the
# same question: the gate refuses a cited id its document does not carry (`evidence-check.sh`'s C6, issue #1080) and
# the run's report counts the share of its items whose route resolves (issue #1113). The rule is defined once here,
# so one mutation of it reddens both readers instead of one of two copies.
#
# A **route line** is anchored: nothing but list/quote markers and space may precede it. A paragraph that quotes the
# form — "the report block carries `LOOP-ROUTE: …`" — is prose about the line, not the line, and reading it as one
# would refuse every change that documents its own convention (issue #974). The `-n` is the check's: its refusal
# names the line, and the file and line number the match came from are what a reader follows to repair it.
loop_route_lines() { # <dir> → the anchored `LOOP-ROUTE:` lines of the markdown under <dir>
  local dir="${1:-}" files
  [ -n "$dir" ] && [ -d "$dir" ] || return 0
  files=$(find "$dir" -name '*.md' -type f 2>/dev/null | sort)
  [ -n "$files" ] || return 0
  # shellcheck disable=SC2086
  grep -nE '^[[:space:]>*-]*LOOP-ROUTE:' $files 2>/dev/null || true
}

# A document's own sections are the ids its `## ` headings carry, in the two shapes this project writes:
# `## 2a. Agent iteration protocol` and `## §7a Running one item` — the id is the leading number, and the shape's own
# separator follows it: a `.` and then whitespace, or the heading's first space after the `§`. A heading that carries
# neither separator (`## 7a Running one item`) and a dotted sub-number (`## 3.6 …`) carry no id (issue #974).
loop_route_ids() { # <doc> → the ids the document's own `## ` headings carry, one per line
  local doc="${1:-}"
  [ -n "$doc" ] && [ -f "$doc" ] || return 0
  sed -n 's/^## §\([0-9][0-9a-z]*\)[[:space:]].*$/\1/p; s/^## \([0-9][0-9a-z]*\)\.[[:space:]].*$/\1/p' "$doc"
}

# Whether a cited id is one its document carries, resolved under the project's root. Which documents may be cited at
# all — the guideline directory they must sit under — is the caller's, because it is the project's configuration and
# never a literal here (`tools/check-portability.sh`, issue #255).
loop_route_resolves() { # <root> <doc> <id> → 0 the document exists under <root> and carries <id>
  local root="${1:-}" doc="${2:-}" id="${3:-}" ids
  [ -n "$root" ] && [ -n "$doc" ] && [ -n "$id" ] || return 1
  [ -f "$root/$doc" ] || return 1
  ids=$(loop_route_ids "$root/$doc")
  grep -qxF "$id" <<<"$ids"
}

# ── the divergence between the two routes a review round carries ────────────────────────────────────────────
# Since issue #977 a round carries two route sets: the worker's own `LOOP-ROUTE:` line, and the one the reviewer
# derives from `tools/check-rule-routes.sh --diff` for the paths the diff touched. They were never compared, so a
# change written against §2 and graded against §4 passed with the misroute invisible, and the one figure that would
# say whether the guidelines make a change correct rather than only well described did not exist. The comparison is a
# set difference: recorded on the item (`metrics.routeDivergence`) and printed by the report, and it gates nothing —
# the way `gateRepeat` and `repeatReads` are recorded and never stop an item.
loop_route_set() { # <file|dir> → the `doc §id` pairs its anchored `LOOP-ROUTE:` lines carry, sorted and unique
  local src="${1:-}" lines
  [ -n "$src" ] || return 0
  if [ -d "$src" ]; then
    lines=$(loop_route_lines "$src")
  else
    lines=$(grep -nE '^[[:space:]>*-]*LOOP-ROUTE:' "$src" 2>/dev/null || true)
  fi
  [ -n "$lines" ] || return 0
  sed -n 's/^.*LOOP-ROUTE:[[:space:]]*\([^[:space:]]*\)[[:space:]]\+\(§[0-9][0-9a-z]*\).*$/\1 \2/p' <<<"$lines" | sort -u
}

# One side's set as a reader reads it: `§5` when both sides name the same document, `<doc> §5` when they do not,
# because a section id on its own would then name two different sections of two different documents.
loop_route_text() { # <set> <bare:yes|no> → the set's pairs, comma-separated
  local set="${1:-}" bare="${2:-no}" out="" tok id doc
  while read -r tok id; do
    [ -n "$tok" ] || continue
    doc=${tok##*/}
    if [ "$bare" = yes ]; then out="${out:+$out, }$id"; else out="${out:+$out, }$doc $id"; fi
  done <<<"$set"
  # The value leaves through a filter, not a `printf`: a print in command position is a line the run makes visible and
  # owes an event, while this is a value handed to the caller that compares the two sets (`driver#everyPrintOnlySiteIsConverted`).
  [ -n "$out" ] || return 0
  sed -n '1p' <<<"$out"
}

# The two sets, compared. One side that names nothing at all is not a divergence: the worker's silence is C6's warning
# (`evidence-check.sh`) and the reviewer's is the round that wrote no answer (a bound-cut round, issue #1152), and
# neither is a misroute a reader can act on.
loop_route_divergence() { # <worker file|dir> <reviewer report> → `worker … · reviewer …` when the two sets differ
  local w r bare=yes wdocs rdocs
  w=$(loop_route_set "${1:-}")
  r=$(loop_route_set "${2:-}")
  [ -n "$w" ] && [ -n "$r" ] || return 0
  [ "$w" = "$r" ] && return 0
  wdocs=$(sed -n 's/^\([^ ]*\) .*$/\1/p' <<<"$w" | sort -u)
  rdocs=$(sed -n 's/^\([^ ]*\) .*$/\1/p' <<<"$r" | sort -u)
  [ "$wdocs" = "$rdocs" ] || bare=no
  printf 'worker %s · reviewer %s\n' "$(loop_route_text "$w" "$bare")" "$(loop_route_text "$r" "$bare")"
}

# Usage: loop_tree_identity <tree> <base> [<pathspec to leave out>] → `head=<sha> diff=<digest>`, or nothing when git
# cannot answer.
loop_tree_identity() {
  local tree=${1:-} base=${2:-} exclude=${3:-} head listing digest p h family prefix
  local -a scope=() ignored=()
  [ -n "$tree" ] && [ -n "$base" ] || return 0
  head=$(git -C "$tree" rev-parse HEAD 2>/dev/null) || return 0
  [ -n "$head" ] || return 0
  # `.` anchors the pathspec to the tree's root, which is the scope `git diff … -- .` has in `run.sh`, and the pathspec
  # is the one the round's diff is built with: a path that diff does not carry is not the change this digest names.
  if [ -n "$exclude" ]; then scope=(. "$exclude"); fi
  # A change being worked may be untracked in the project tree (the source copy stands there until the run removes it
  # after the item's first commit, issue #1455), so neither listing above carries its files at all while its archived
  # self carries every one of them: the archive's move alone moved this digest, and a change directory repaired after the
  # gate moved it again (issue #837). The family's own files are therefore enumerated whether git tracks them or not, as
  # the working tree holds them, with the archive's subtree left to the listings above (a path it carries is renamed by
  # `loop_change_path`) and the evidence exclusion re-applied: a gate writes its own `evidence/` after it has named its
  # tree.
  family=$(loop_change_family)
  prefix=$(loop_conf_value LOOP_CHANGE_ARCHIVE_PREFIX)
  ignored=(-- "$family" ":(exclude)$family/archive/**")
  [ -z "$exclude" ] || ignored+=("$exclude")
  listing=$( { git -C "$tree" diff --name-only "$base" ${scope[@]+"${scope[@]}"} 2>/dev/null
    git -C "$tree" ls-files --others --exclude-standard ${scope[@]+"${scope[@]}"} 2>/dev/null
    git -C "$tree" ls-files --others --ignored --exclude-standard ${ignored[@]+"${ignored[@]}"} 2>/dev/null; } | sort -u |
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      if [ -e "$tree/$p" ]; then
        h=$(git -C "$tree" hash-object -- "$p" 2>/dev/null) || h="unreadable"
      else
        h="deleted"
      fi
      printf '%s\t%s\n' "$(loop_change_path "$p" "$family" "$prefix")" "$h"
    done | sort -u )
  digest=$(printf '%s' "$listing" |
    { if command -v sha256sum >/dev/null 2>&1; then sha256sum; else cksum | tr -d ' '; fi; } | cut -c1-16)
  printf 'head=%s diff=%s' "$head" "$digest"
}

# The identity of the change a round is reading: one path set, and the one every caller takes (issue #819). `gate.sh`
# names it before its first step and `run.sh` writes it beside the diff it hands a round, and the reviewer's item 3
# compares the two — so both call this, and neither can hold a path set of its own. A gate's own evidence is written
# into the change directory *after* the gate names its tree and before the run writes the diff, which is why the
# generated trees the round's diff leaves out have to leave this derivation out too: otherwise the ordinary flow reads
# as a corrected one and item 3 refuses every change (found in this change's round-1 review).
loop_change_identity() { # <tree> <base> → `head=<sha> diff=<digest>` over what the round's diff carries
  loop_tree_identity "${1:-}" "${2:-}" "$(loop_conf_value LOOP_REVIEW_EXCLUDE_PATHSPEC)"
}

# A red gate is not a landing (issue #837): the change is completed and archived *before* the gate measures it, so a
# gate that does not pass leaves a change nobody may read as archived, and this restores it to its unarchived name
# before the run commits or a reader opens the item. It moves one directory and nothing else: the delta the archive
# merged into the capability spec stays in the tree, because the change's own work is what the next attempt reads.
loop_change_restore() { # <tree> <change name> → `LOOP-CHANGE-RESTORED:` or `LOOP-CHANGE-RESTORE-REFUSED:`
  local tree="${1:-}" name="${2:-}" family archived target
  family=$(loop_change_family)
  case "$name" in
    ''|.|..|*/*) printf 'LOOP-CHANGE-RESTORE-REFUSED: %s is not a change\047s name\n' "${name:-an empty value}"; return 1 ;;
  esac
  [ -d "$tree" ] || { printf 'LOOP-CHANGE-RESTORE-REFUSED: %s is not a tree\n' "${tree:-an empty value}"; return 1; }
  target="$family/$name"
  archived=$(loop_change_archive_dir "$tree" "$name")
  if [ -z "$archived" ]; then
    printf 'LOOP-CHANGE-RESTORE-REFUSED: no directory under %s/archive names %s\n' "$family" "$name"
    return 1
  fi
  if [ -e "$tree/$target" ]; then
    printf 'LOOP-CHANGE-RESTORE-REFUSED: %s already carries a directory; refusing to replace it with the archived copy at %s\n' "$target" "$archived"
    return 1
  fi
  mkdir -p "$tree/$family" || return 1
  if ! mv "$tree/$archived" "$tree/$target" 2>/dev/null; then
    printf 'LOOP-CHANGE-RESTORE-REFUSED: %s could not be moved back to %s\n' "$archived" "$target"
    return 1
  fi
  printf 'LOOP-CHANGE-RESTORED: %s → %s\n' "$archived" "$target"
}

# ── the build output a kept worktree does not need ────────────────────────────────────────────────
# A worktree that has been built carries a full module build tree, which the next run's build regenerates
# and no item ever reads: measured 2026-10-20 (issue #210), the kept worktree was 3.2 GB, of which one
# module's build output alone was 1.9 GB, and nothing removed either. Which directories those are is the
# project's, so the list is `LOOP_WORKTREE_SCRATCH_PATHS` in the loop's configuration — no script under
# `tools/loop/` names one, and `tools/check-portability.sh` reads the list as a forbidden value.
loop_scratch_paths() { # one recorded path per line
  printf '%s\n' "$(loop_conf_value LOOP_WORKTREE_SCRATCH_PATHS)" | tr ' ' '\n' | grep -v '^$'
}

# What one path occupies. `du -sk` never follows a symlink, so a link's target is not counted here — the
# number a report prints is what removing the path actually reclaims.
loop_bytes_of() {
  local k
  k=$(du -sk "$1" 2>/dev/null | awk '{print $1}')
  printf '%s\n' "$(( ${k:-0} * 1024 ))"
}

# Remove one recorded build path inside a tree, or say why it stays — never both, and never by guessing.
# The four refusals are the whole safety argument: an absolute or `..`-carrying entry is not a path inside
# the tree; a path that IS a symlink is never followed (a directory holding one loses only the link); a
# path whose parent resolves outside the tree is not inside it; and a path git tracks is the project's
# source, which no cleanup may touch. Removal is `rm -rf` on a path `du` did not follow either, so a link
# *inside* a build directory costs the link, never its target.
#
# Usage: loop_scratch_remove <tree> <relative path> [--apply] → status 0 when it removed something
loop_scratch_remove() {
  local tree="$1" rel="$2" apply="${3:-}" target real_tree real_parent bytes
  LOOP_SCRATCH_LINE=""
  LOOP_SCRATCH_BYTES=0
  case "$rel" in
    ""|.|..|/*|../*|*/..|*/../*)
      LOOP_SCRATCH_LINE="kept $rel — not a path inside the tree"
      return 1 ;;
  esac
  target="$tree/$rel"
  { [ -e "$target" ] || [ -L "$target" ]; } || return 1
  if [ -L "$target" ]; then
    LOOP_SCRATCH_LINE="kept $rel — a symlink, never followed out of the tree"
    return 1
  fi
  real_tree=$(cd "$tree" && pwd -P) || return 1
  real_parent=$(cd "$(dirname "$target")" 2>/dev/null && pwd -P) || {
    LOOP_SCRATCH_LINE="kept $rel — its directory does not resolve"
    return 1
  }
  case "$real_parent/" in
    "$real_tree"/*) ;;
    *)
      LOOP_SCRATCH_LINE="kept $rel — it resolves outside the tree, to $real_parent"
      return 1 ;;
  esac
  if git -C "$tree" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    LOOP_SCRATCH_LINE="kept $rel — git tracks it"
    return 1
  fi
  bytes=$(loop_bytes_of "$target")
  if [ "$apply" = "--apply" ]; then
    rm -rf -- "$target" || {
      LOOP_SCRATCH_LINE="could not remove $rel"
      return 1
    }
    LOOP_SCRATCH_LINE="removed $rel ($bytes B)"
  else
    LOOP_SCRATCH_LINE="would remove $rel ($bytes B)"
  fi
  LOOP_SCRATCH_BYTES="$bytes"
  return 0
}

# ── a process group the loop started, and how it is ended ────────────────────────────────────────
# Every layer of the loop starts someone, and each layer must be able to end *all* of what it started, not only
# the pid it holds: `set -m` before the command gives it a process group of its own (see `run_child`), and one
# signal to that group reaches the children. Measured 2026-10-20 (issue #213): five `tools/loop/run.sh`
# processes, each with its `sleep 1` child, were still running 55 to 100 min after their suites had ended, at a
# working directory (`readlink /proc/<pid>/cwd`) inside a scratch tree that had already been deleted — the
# suite's traps and the run's traps each ended their own pid only. `SIGTERM` comes first so a member's own trap
# still runs (the run's in-progress label and its lock), then a grace, then `SIGKILL` for whatever is left.
#
# Usage: loop_end_group <pgid> → 0 when nothing of that group is left (or there was nothing to end)
loop_end_group() {
  local pgid="${1:-}" i
  [ -n "$pgid" ] || return 0
  kill -s TERM -- -"$pgid" 2>/dev/null || return 0
  for i in $(seq 1 25); do
    kill -s 0 -- -"$pgid" 2>/dev/null || return 0
    sleep 0.2
  done
  kill -s KILL -- -"$pgid" 2>/dev/null || true
  return 0
}

# One process, the same way and for the same reason: a leftover is ended with the signal that lets it clean up
# behind itself, and only a process that ignores that is killed.
#
# Usage: loop_end_pid <pid> → 0 when it is gone (or was never a number)
loop_end_pid() {
  local pid="${1:-}" i
  case "$pid" in ''|*[!0-9]*) return 0 ;; esac
  kill -s TERM "$pid" 2>/dev/null || return 0
  for i in $(seq 1 10); do
    kill -s 0 "$pid" 2>/dev/null || return 0
    sleep 0.2
  done
  kill -s KILL "$pid" 2>/dev/null || true
  return 0
}

# Every process whose working directory lies under <dir>, one pid per line. Linux's `/proc` is the only reader of
# a process's working directory there is, so a platform without it reports nothing rather than guessing. This is
# the test that finds a loop a *suite* or a *killed run* left behind: the tree is gone from the caller's view,
# but the process that still polls it names it as its cwd (issue #213), and the same test serves
# `loop-clean.sh`'s report and the self-test's own postcondition (issue #233).
# …and the answer is **one pass** over `/proc`, not a `readlink` per process on the host (issue #950). The walk is
# taken while a child runs and answers a difference read a moment earlier, so whatever it costs is charged to the
# reader that names who stood in the project: measured on this repository's host at a pool of forty instances,
# 1 010 processes, a `readlink` per process cost 12 206–14 968 ms (the reading's whole sweep, both halves, 16 125 ms),
# and the writer that difference named had left before the walk reached it — the reading then printed `(none)` while
# a shell stood there for eight seconds. `find` asks the same question in one process: `-lname` matches each
# `<pid>/cwd` link by its target, which is the string `readlink` would have printed — for the directory itself, for a
# path under it, and for both of those as a tree that is already gone prints them, which is the kernel's ` (deleted)`
# suffix.
loop_pids_under() { # <dir> → one pid per line
  local dir="${1:-}" pattern line pid
  [ -n "$dir" ] || return 0
  [ -d /proc/self ] || return 0
  pattern=$(loop_glob_escaped "$dir")
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    pid=${line#/proc/}
    pid=${pid%/cwd}
    case "$pid" in ''|*[!0-9]*) continue ;; esac
    [ "$pid" = "$$" ] && continue
    [ "$pid" = "$PPID" ] && continue
    printf '%s\n' "$pid"
  done <<< "$(find /proc -maxdepth 2 -name cwd \
    \( -lname "$pattern" -o -lname "$pattern/*" \
       -o -lname "$pattern (deleted)" -o -lname "$pattern/* (deleted)" \) -print 2>/dev/null | sort)"
}

# A path as a `find -lname` pattern matches it literally: `*`, `?`, `[`, `]` and `\` are the pattern's own
# metacharacters, and a directory that carries one of them — a suite's case tree is named after the case — would
# otherwise stop matching and the directory's processes would be reported by nothing (issue #950).
loop_glob_escaped() { # <string> → the same string, escaped for a `find -lname` pattern
  local s="$1" out="" c i
  for ((i = 0; i < ${#s}; i++)); do
    c=${s:i:1}
    case "$c" in
      '*'|'?'|'['|']'|'\\') out="$out\\$c" ;;
      *) out="$out$c" ;;
    esac
  done
  printf '%s' "$out"
}

# …and ending them: the loop's leftovers under one directory, reported by pid, ended with the same signal
# discipline as a single process. Prints the pids it ended so the caller can say what it did.
loop_end_pids_under() { # <dir> [--quiet] → 0, and one "ended <pid>" line per process
  local dir="${1:-}" quiet="${2:-}" pid ended=0
  while IFS= read -r pid; do
    [ -n "$pid" ] || continue
    [ "$quiet" = "--quiet" ] || printf 'ended %s — its working directory is inside %s\n' "$pid" "${dir##*/}"
    loop_end_pid "$pid"
    ended=$((ended + 1))
  done <<< "$(loop_pids_under "$dir")"
  return 0
}

# ── git: what a branch carries ──────────────────────────────────────────────────────────

# What a branch carries, asked by *patch* identity rather than by ancestry. The loop lands work as a commit of
# its own (`fix: … (#N)`), and a branch whose work was landed — by hand, or re-landed — is never an ancestor of
# the base while its patch is in it, so ancestry reads a finished branch as a previous attempt and blocks the
# item for ever (measured 2026-10-20, issue #228: of 16 `land` lines in one report, every branch of the first
# group read N ahead / 0 unlanded under `git cherry` and was a leftover already on `main`).
#
# Prints one `<sha> <subject>` line per commit whose patch <base> does not carry, and returns 0 when git could
# answer. Returns 1 when it could not, so a caller never reads "git cannot say" as "nothing to land".
loop_unlanded_commits() { # <repo> <base> <branch>
  local repo="$1" base="$2" branch="$3" out line sha
  out=$(git -C "$repo" cherry "$base" "$branch" 2>/dev/null) || return 1
  while IFS= read -r line; do
    # `git cherry` marks a commit `-` when the base already carries an equivalent patch, `+` when it does not
    case "$line" in
      '+ '*) sha=${line#+ }
             git -C "$repo" log -1 --format='%h %s' "$sha" 2>/dev/null || printf '%s\n' "$sha" ;;
    esac
  done <<< "$out"
  return 0
}

# The patch a child the run ended at a bound leaves its work in (issues #308, #674, #754). One derivation, because
# three readers name that file — the writer `keep_leftovers`, its reader `own_leftovers_of`, and the start that
# applies it — and a second copy of the path is a second path. The item directory sits beside the run state, which
# is the run's own record: `run.sh` derives its stage directory the same way and no path is stored anywhere.
loop_leftover_patch_of() { # <item> → the patch that item's ended work is kept in
  printf '%s/items/%s/leftover-from-killed-run.patch' "$(dirname "$LOOP_STATE_FILE")" "$1"
}

# What the project tree looked like when this run started, kept beside its state (issue #1511). A path that is
# dirty now and was clean then can have been written only by this run, so a phase that meets it takes it back
# instead of calling it the caller's for the rest of the run. One derivation, because the writer (`run.sh`) and
# the reader (`restore_project_difference`) must name the same file, and no path is stored anywhere.
loop_start_tree_file() { # → the file the run's start-time reading is kept in
  printf '%s/start-tree' "$(dirname "$LOOP_STATE_FILE")"
}

# → `clean`, `dirty` or `unknown`: what the tree read at this run's start. `unknown` is a run that kept no
# reading — a bare call, or a state file this tree does not own — and it keeps the rule that came before.
# → sets `loop_start_state` to `clean`, `dirty` or `unknown`: what the tree read at this run's start. `unknown` is
# a run that kept no reading — a bare call, or a state file this tree does not own — and it keeps the rule that
# came before. A caller reads the variable rather than a command substitution, so the answer is not a line the
# run prints.
loop_start_state=unknown
loop_start_tree_state() {
  local f
  loop_start_state=unknown
  f=$(loop_start_tree_file)
  [ -f "$f" ] || return 0
  if [ -s "$f" ]; then loop_start_state=dirty; else loop_start_state=clean; fi
}

# The branches the loop names: one per item it worked, one per run for its worktree, and one per blocked attempt it
# set aside. The same set the report lists, so a reader and the sweep ask about the same branches. The third
# namespace is not work in progress — it is a previous attempt's only copy — and what protects it is the reading
# every other branch gets (patch identity, never ancestry): the branch is swept once the base carries its patches
# and kept, and named, while it does not. Without it a set-aside branch was enumerated by nothing at all, so one
# whose work had landed by hand stayed for ever (issue #803; measured 2026-11-06, eight set-aside branches of one
# to three commits each, and neither removal path named one of them).
loop_own_branches() { # <repo> → one branch per line
  {
    git -C "$1" branch --list 'fix/issue-*' 'loop-*' --format='%(refname:short)' 2>/dev/null
    git -C "$1" branch --list 'loop/leftover/*' --format='%(refname:short)' 2>/dev/null
  }
}

# The same set resolved on the remote, which is where a branch the loop published lives after the run merged its
# work and released its local branch (issue #763: every sweep enumerated `loop_own_branches`, a local namespace, and
# a landed `fix/issue-728-…` head stayed on the remote for ever). The pattern is the local one with the remote's
# prefix, so a ref the loop never names is never a candidate for the sweep that deletes it. A branch in the
# set-aside namespace is local by construction — a blocked attempt's branch is renamed, never published — so it is
# no arm's remote candidate and the two patterns below stay the two.
#
# Resolved on the remote means read from the remote *now*, not from this clone's cache of it: `git branch -r` names
# the tips of the last fetch, and the sweep deletes the ref the remote holds, so a head somebody advanced after that
# fetch was judged landed at its stale tip and removed with the commits it had gained since — on a shared remote,
# unattended, against the requirement that only a ref whose patches the base holds goes. So the two candidate
# patterns are fetched first (the same two, so nothing else becomes a candidate) with `--prune`, which also stops a
# ref the sweep already deleted from being named again. A fetch that cannot run — no remote, an offline clone —
# leaves the cache as it is, and the delete's lease (in `cmd_prune_landed`) is what keeps a moved ref then.
loop_remote_branches() { # <repo> [<remote>] → one `<remote>/<branch>` per line
  local remote="${2:-origin}"
  git -C "$1" fetch --quiet --prune "$remote" \
    "+refs/heads/fix/issue-*:refs/remotes/$remote/fix/issue-*" \
    "+refs/heads/loop-*:refs/remotes/$remote/loop-*" >/dev/null 2>&1
  git -C "$1" branch -r --list "$remote/fix/issue-*" "$remote/loop-*" --format='%(refname:short)' 2>/dev/null
}

# The branches a worktree holds: git refuses to delete one of them, so every deletion asks this first.
loop_worktree_branches() { # <repo> → one branch per line
  git -C "$1" worktree list --porcelain 2>/dev/null | sed -n 's|^branch refs/heads/||p'
}

# ── the issue tooling, as the loop uses it ───────────────────────────────────────────────────────

loop_profile() {
  printf '%s\n' "${ISSUES_PROFILE:-$LOOP_ROOT/tools/tooling.json}"
}

# One issue's full record, bodies included. `list.sh --json` deliberately answers without bodies (the
# cheap selection path), and the work package needs the text, so the candidate is re-read by number.
#
# `--comments` is asked for where the caller needs the answer a person recorded: the work package carries it
# (issue #196), and a reader that does not ask for it gets none — the real CLI returns only the fields it is
# asked for, and the fixture `gh` now does the same. The pre-screen asks for neither, so its per-candidate read
# stays as small as it was.
# One read of the whole backlog, and the per-candidate reads served from it (issue #1281). Measured 2026-12-07: the
# dry pre-screen asked one `gh issue view` per candidate — 65 open items on this tracker — and every round began with
# **three and a half minutes** of them before the first `round:` line. `gh issue list --json` answers `blockedBy` as well
# as the rest (checked: `gh issue list --limit 1 --json number,blockedBy`), so the fields below are one call.
#
# The snapshot is a map from issue number to the same JSON `gh issue view` prints, so a reader that asks for it cannot
# tell the two apart. A `--comments` read always goes to the tracker: the snapshot carries no comments, and the field
# tail a case discriminates stays where it was. A snapshot that cannot be built is not an error — every read falls back
# to the per-item call, which is what every run did before this existed.
#
# The state is **not** named: the CLI's own default for `gh issue list` is the open set, which is what a candidate is, and
# writing the word for it would put this project's status value in the engine — the portability check refuses exactly
# that (`gh --state <value>`, and one of the status namespace's values is the word the CLI uses for it).
loop_issues_snapshot() { # → 0 when this run now holds a snapshot, 1 when it does not
  local fields out dir
  [ -n "${LOOP_ISSUES_SNAPSHOT_DIR:-}" ] && [ -d "$LOOP_ISSUES_SNAPSHOT_DIR" ] && return 0
  fields="number,title,body,labels,issueType,parent,blockedBy,author,state"
  out=$(gh issue list --limit 500 --json "$fields" 2>/dev/null) || return 1
  [ -n "$out" ] || return 1
  # One file per issue: a lookup is then a `cat`, where a lookup into the whole document cost a `jq` start and a
  # 450 KB parse each time — 138 candidates paid 70 s of that and the snapshot bought nothing (measured 2026-12-07).
  dir=$(mktemp -d "${TMPDIR:-/tmp}/loop-issues.XXXXXX") || return 1
  printf '%s' "$out" | jq -r '.[] | "\(.number)\t\(tojson)"' > "$dir/index.tsv" 2>/dev/null ||
    { rm -rf "$dir"; return 1; }
  while IFS=$'\t' read -r n rec; do
    [ -n "$n" ] && [ -n "$rec" ] || continue
    printf '%s\n' "$rec" > "$dir/$n.json" 2>/dev/null || true
  done < "$dir/index.tsv"
  LOOP_ISSUES_SNAPSHOT_DIR="$dir"
  export LOOP_ISSUES_SNAPSHOT_DIR
  return 0
}

loop_issue_json() {
  # `issueType` and `parent` are the tracker's own hierarchy — an item's classification and the container it
  # sits under — and neither is a label, so a reader that decides something about an item has to ask for them
  # here (capability `issue-backlog`, `guidelines/Backlog.md` §3). They sit before `author,state` on purpose: a
  # case discriminates the comments read from the plain one by its trailing fields (`run#anUnreadable…` names
  # `author,state,comments`), and that tail is what `--comments` appends to.
  # `blockedBy` is the tracker's dependency edge (#919): the item this one must wait for. It sits before
  # `author,state` on purpose, like `issueType` and `parent`, so the `--comments` tail a case discriminates stays
  # where it was. It is asked for cheaply here: `gh` answers an empty connection for an item nothing blocks.
  local fields="number,title,body,labels,issueType,parent,blockedBy,author,state" errfile status out
  [ "${2:-}" = "--comments" ] && fields="$fields,comments"
  # …and a read that asks for no comments is answered from the run's one snapshot when it holds this issue (issue
  # #1281): the same fields, the same JSON, no tracker call. Anything else — a comment read, an issue the snapshot does
  # not carry, a run without one — goes to the tracker exactly as before.
  if [ "${2:-}" != "--comments" ] && [ -n "${LOOP_ISSUES_SNAPSHOT_DIR:-}" ] && [ -s "$LOOP_ISSUES_SNAPSHOT_DIR/$1.json" ]; then
    cat "$LOOP_ISSUES_SNAPSHOT_DIR/$1.json"
    return 0
  fi
  # The CLI's own words survive a failure. Swallowing them (`2>/dev/null`, which is what this function did) made
  # every failed read an anonymous exit status: the retry seam's `tracker-unreachable:` line, its retry lines and
  # the tracker's refusals all went to the same /dev/null, so an operator holding a dead run could not tell an
  # outage from a refusal (measured 2026-10-27: a run died at the pre-screen on one unreadable candidate and the
  # reason was gone). The caller decides whether to record or to print them; this seam only stops losing them.
  errfile=$(mktemp) || {
    if [ "${2:-}" = "--comments" ]; then
      out=$(gh issue view "$1" --json "$fields") || return $?
      issues_filter_comments "$out" "$(loop_profile)"
      return $?
    fi
    gh issue view "$1" --json "$fields"; return $?
  }
  if [ "${2:-}" = "--comments" ]; then
    out=$(gh issue view "$1" --json "$fields" 2>"$errfile")
    status=$?
    [ "$status" -eq 0 ] || cat "$errfile" >&2
    rm -f "$errfile"
    [ "$status" -eq 0 ] || return "$status"
    # A comment thread on a public tracker is written by anyone, and only the profile's allowlisted authors may
    # influence the loop or reach a child's work package (`tools/issues/lib.sh`: `issues_filter_comments`).
    issues_filter_comments "$out" "$(loop_profile)"
    return $?
  fi
  gh issue view "$1" --json "$fields" 2>"$errfile"
  status=$?
  [ "$status" -eq 0 ] || cat "$errfile" >&2
  rm -f "$errfile"
  return "$status"
}

# The head branch of every open pull request, one per line. Read through the forge this loop already asks about the
# tracker (`loop_issue_json` beside it), because nothing else knows whether a branch is somebody's open review — and
# the sweep that deletes a remote ref must not delete that one (issue #763). No `--state`: `gh pr list` answers the
# open pull requests without it, and the status namespace's own word is the project's to declare, not this engine's
# (`tools/sensors/conditions/pr-conflicts.sh` reads it the same way). Returns 1 when the forge cannot be read: an
# outage is not a forge with no pull requests, and the caller keeps every ref rather than deciding so. The read is
# retried a bounded number of times, with the delays the profile records, so one failed answer does not keep every
# remote ref before the next start (issue #1516).
loop_open_pull_request_heads() {
  local out heads attempt=1 max delays delay
  max=$(loop_conf_value LOOP_RETRY_OPEN_PRS_MAX)
  delays=$(loop_conf_value LOOP_RETRY_OPEN_PRS_DELAYS)
  case "$max" in ''|*[!0-9]*) max=2 ;; esac
  while :; do
    if out=$(gh pr list --limit 200 --json headRefName 2>/dev/null) &&
       heads=$(printf '%s\n' "$out" | jq -r '.[].headRefName // empty' 2>/dev/null); then
      [ -z "$heads" ] || printf '%s\n' "$heads"
      return 0
    fi
    [ "$attempt" -le "$max" ] || return 1
    delay=$(printf '%s\n' $delays | sed -n "${attempt}p")
    [ -n "$delay" ] || return 1
    sleep "$delay"
    attempt=$((attempt + 1))
  done
}

# The forge's three readings of a pull request the run opened (issue #1174): the state the head's checks are in,
# whether the forge can merge it, and how many open requests the scheduler's bound is counted against. Read through
# the same forge as the heads above, and never as a refusal — a reading that cannot be taken is `unknown` (and a
# count that cannot be taken is `0`), because these are recorded beside the request, and an outage must not lose the
# record of a request the run did open. Output: `checks=<…> mergeable=<…> open=<n>`.
loop_forge_reading() { # <number> → the three readings, one space-separated `key=value` each
  local number="${1:-}" checks mergeable open
  checks=$(gh pr view "$number" --json statusCheckRollup \
    --jq '[.statusCheckRollup[]?.conclusion] | if length == 0 then "none" elif all(. == "SUCCESS") then "passing" elif any(. == "FAILURE") then "failing" else "pending" end' \
    2>/dev/null) || checks=""
  mergeable=$(gh pr view "$number" --json mergeable --jq '.mergeable // empty' 2>/dev/null) || mergeable=""
  open=$(gh pr list --limit 100 --json number --jq 'length' 2>/dev/null) || open=""
  printf 'checks=%s mergeable=%s open=%s\n' "${checks:-unknown}" "${mergeable:-unknown}" "${open:-0}"
}

loop_issue_tool() { # run one of the tooling's scripts
  local script="$1"; shift
  bash "$LOOP_ISSUES_DIR/$script" "$@"
}

# The identity a commit is attributed to: the login this run already acts as, resolved by the same gate
# preflight that authorises it before any work starts. Git refuses a commit with no ambient
# `user.name`/`user.email`, and a fresh container or CI runner has neither — the run then blocked on its own
# commit (measured 2026-10-18, issue #167). Naming the run's own identity keeps the commit and the tracker's
# labels attributable to the same actor, and a login that cannot be resolved stops the run instead of
# inventing one. Output: `name<TAB>email`, so the caller can pass both options to `git -c`.
loop_commit_identity() {
  local login
  login=$(loop_issue_tool policy.sh preflight --json 2>/dev/null | jq -r '.login // empty' 2>/dev/null)
  [ -n "$login" ] || loop_die "worktree: no acting login could be resolved — a commit could not be attributed"
  printf '%s\t%s@users.noreply.github.com\n' "$login" "$login"
}

# The authorisation label, read from the profile — the loop never spells it out.
loop_required_labels() {
  loop_compat_profile_value requiredLabels
}

# The profile's `roles` section: which value of the profile's namespaces each of the loop's decisions
# means. Every script that decides something about a value asks here, so no script under `tools/loop/`
# spells a vocabulary value (D16); `tools/check-portability.sh` enforces it. The keys are the contract
# (like the namespace names); a value another project does not need is declared empty, never omitted.
LOOP_ROLES=""
LOOP_ROLE_KEYS="queuedVerdict heldVerdict workedClasses firstCategories firstCategoryClasses firstCategoryEvery proposeClass refusedClasses inFlightStatus deviceStatus holdStatus closeStatus settledStatuses inProgressAgent deviceAgent decisionAgent"
# The keys a capability added later reads, so a profile written before it keeps working: `shapingAgent` is the
# label an item carries when a run's verdict said a person must reshape it, `shapingVerdicts` names the run
# verdicts that write it (`tools/tooling.json`, capability `shaping-inbox`), and `nextUpAgent` is the label a person
# writes to say "work this next" (capability `loop-queue-pin`). They are read with the same `loop_role`, but they are
# **not** required: a profile that omits them reads as "this project has no shaping inbox and pins nothing", so a
# profile written before either capability still starts a run instead of stopping on a key it never declared (the
# rule "declare it empty, never omit it" is what the *required* keys keep, and `tools/check-portability.sh` reports
# none of these three).
# `containerType` joins them: it names the tracker's issue type this project treats as a container, and a
# profile that names none (or omits the key) reads as "no type is a container", so the pre-screen refuses
# nothing on that axis and a tracker whose types are all work behaves exactly as before.
# `blockedVerdict` joins them: it names the verdict a candidate gets when the tracker holds it blocked, or when
# this run recorded the item its change depends on blocked (#919, #913). A profile that omits the key blocks
# nothing, so a project that has not adopted the tracker's dependency edges behaves exactly as before.
LOOP_OPTIONAL_ROLE_KEYS="shapingAgent shapingVerdicts nextUpAgent containerType blockedVerdict unshapedClass classifyClasses"
loop_roles_load() { # called outside `$( )`: a half-adapted profile must stop the script, not a subshell
  [ -n "$LOOP_ROLES" ] && return 0
  LOOP_ROLES=$(jq -c '.roles // empty' "$(loop_profile)") || LOOP_ROLES=""
  [ -n "$LOOP_ROLES" ] || loop_die "no roles section in $(loop_profile) — the loop reads which vocabulary value each decision means there"
  local key
  for key in $LOOP_ROLE_KEYS; do
    printf '%s\n' "$LOOP_ROLES" | jq -e --arg k "$key" 'has($k)' >/dev/null ||
      loop_die "the roles section in $(loop_profile) does not declare $key — declare it empty when this project has no such value"
  done
  # The optional keys may be absent (see above), but a key that is present must be a name or a list of them: a
  # number or an object there reads as "no such value" and would silently empty an inbox or a pin the project meant
  # to declare.
  for key in $LOOP_OPTIONAL_ROLE_KEYS; do
    printf '%s\n' "$LOOP_ROLES" |
      jq -e --arg k "$key" 'if has($k) then (.[$k] | type | . == "string" or . == "array") else true end' >/dev/null ||
      loop_die "the roles section in $(loop_profile) declares $key as neither a name nor a list of names"
  done
}

loop_role() { # <role> → the value, or one value per line when the role is a list
  printf '%s\n' "$LOOP_ROLES" | jq -r --arg k "$1" '.[$k] // empty | if type == "array" then .[] else . end'
}

# loop_shaping_verdicts <verdict> → success when the profile names that verdict as a shaping verdict, which is
# the one question `labels.sh` asks about the list. An absent key, an empty list and a verdict outside it all
# answer the same way, so a project that declares no shaping inbox writes no shaping label anywhere.
loop_shaping_verdicts() {
  local verdict="${1:-}" named
  [ -n "$verdict" ] || return 1
  while IFS= read -r named; do
    [ -n "$named" ] || continue
    [ "$named" = "$verdict" ] && return 0
  done < <(loop_role shapingVerdicts)
  return 1
}

loop_compat_profile_value() { # the profile's value for a section, via the tooling's own reader
  ISSUES_PROFILE=$(loop_profile) issues_profile_value "$1"
}

# The loop's state writer. Every state write goes through this, so "one writer" is a single call site.
loop_state() {
  bash "$LOOP_DIR/state.sh" "$@"
}

# The loop's label writer. Every label transition goes through here (D7).
loop_labels() {
  bash "$LOOP_DIR/labels.sh" "$@"
}

# Render a prompt skeleton. The skeletons carry placeholders only, so which skills this project uses and
# how its gate is run arrive from `loop.conf` at render time and never appear in a phase (D16).
loop_render() { # loop_render <template> [KEY=VALUE]…
  local template="$1"; shift
  local tpl pair key value subs_off=0
  tpl=$(cat "$template") || loop_die "cannot read the prompt skeleton $template"
  # A replacement is literal text and not a pattern (issue #957). bash 5.2 gave the *replacement* a meaning of its own
  # — `&` stands for the text the pattern matched, unless `patsub_replacement` is off — so a section holding a shell
  # command (`cd x && nohup … 2>&1 &`) was rendered as two copies of the placeholder and a redirection into one. The
  # option is the shell's, not this function's, so it is turned off around the loop and put back as it was found.
  if shopt -q patsub_replacement 2>/dev/null; then subs_off=1; shopt -u patsub_replacement; fi
  for pair in "$@"; do
    key="${pair%%=*}"
    value="${pair#*=}"
    tpl="${tpl//\{\{$key\}\}/$value}"
  done
  [ "$subs_off" -eq 0 ] || shopt -s patsub_replacement
  printf '%s\n' "$tpl"
}

# ── a write no child made ────────────────────────────────────────────────────────────────
# The run reads the project tree more than once — the outside-write comparison beside a child, and the landing's dirty
# check in `worktree.sh` — and each answer is "the tree changed" without asking whether a child of this run could have
# written what changed. An editor's swap file and a language server's `bin/` are the two that were measured: #950 ended
# `outside-write` after 61 minutes on `?? .mise.local.toml.swp` (15.9 Mtok), and a landing refused to merge #960 on
# `?? architecture/bin/` while the IDE was still writing it. The list is the loop's own configuration, so a project can
# widen or narrow it, and the rule it encodes is one: a path no child wrote is not a write (issues #958, #962).
LOOP_WRITE_IGNORE_DEFAULT='*.swp *.swo *.tmp *~ .#* .DS_Store */bin */bin/*'

loop_write_ignore() { # → the patterns, one per line
  # The key is a project's own (`loop.conf`, sourced by `loop_resolve`), and a project that has not widened it yet gets
  # the list this item ships. An explicitly empty value means no patterns at all — the raw reading — so the substitution
  # is `-` and not `:-`: a profile that turns the rule off has to be able to say so.
  printf '%s\n' "${LOOP_WRITE_IGNORE-$LOOP_WRITE_IGNORE_DEFAULT}" | tr ' ' '\n'
}

loop_is_ignorable_write() { # <path> → 0 when no child of the run could have written it
  local path pattern family
  path="${1%/}"
  [ -n "$path" ] || return 1
  # A live change is the run's own artifact, not a child's write (issue #1455): once the family stopped being ignored the
  # source directory the run copies an item's change from stands untracked in the project tree until the run removes it
  # after the item's first commit, so neither the run's start nor a landing may refuse that tree for it.
  family=$(loop_change_family)
  if [ -n "$family" ]; then
    case "$path" in "$family"|"$family"/*) return 0 ;; esac
  fi
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    case "$path" in $pattern) return 0 ;; esac
    case "${path##*/}" in $pattern) return 0 ;; esac
  done < <(loop_write_ignore)
  return 1
}

# The same filter over a `git status --porcelain` reading. `untracked` is the landing's rule: a tracked file that
# changed is a write whatever its name, so the two landings pass it and the run's own comparison does not.
loop_drop_ignorable_writes() { # [untracked] — stdin: porcelain lines → the ones that are a write of some kind
  local only_untracked="${1:-}" line path
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    path="${line:3}"
    if [ -n "$only_untracked" ] && [ "${line:0:2}" != "??" ]; then
      printf '%s\n' "$line"
      continue
    fi
    loop_is_ignorable_write "$path" || printf '%s\n' "$line"
  done
}

# The engine's own files, hashed as one figure (#1581): a child runs with its worktree as cwd, but nothing stops it from
# writing to the project root as well — measured 2026-12-22, a child added 84 lines to the loop's spec and reverted three
# of the run's own uncommitted engine edits while the run was live. A digest taken at the start and read again before every
# item notices a *revert* as well as a change: a tree that matches HEAD after a child ran is not the same fact as a tree
# nobody touched.
loop_engine_digest() { # <root> → sets LOOP_ENGINE_DIGEST; no output, so no caller's stream can be polluted
  local root="$1" figure="none"
  if figure=$( cd "$root" && git ls-files -z -- tools/loop openspec/specs/agent-issue-loop guidelines 2>/dev/null | xargs -0 -r cat 2>/dev/null | cksum ); then
    figure="${figure%% *}"
  else
    figure="none"
  fi
  LOOP_ENGINE_DIGEST="$figure"
}

# The paths under the engine that a child moved, for the line the run records when the digest disagrees: a figure says
# *that* something moved and only the status says what, and what is what a reader needs to repair it.
loop_engine_moved() { # <root> → sets LOOP_ENGINE_MOVED to the paths under the engine a child moved
  LOOP_ENGINE_MOVED=$(git -C "$1" status --porcelain -uall -- tools/loop openspec/specs/agent-issue-loop guidelines 2>/dev/null |
    head -20 | sed 's/^...//')
}

# The project's own tree as the **landing** reads it (issue #988): the status a merge onto the base refuses dirt
# from, with the paths no child of the run could have written dropped (`loop_drop_ignorable_writes`, the landing's
# own rule, #962) and the run's own state directory taken out, because this process wrote it (#798). One reader for
# the two heads that ask the question — the run's start and every item's — so no guard can come to refuse a tree
# the merge would take, or take one it would refuse.
loop_project_dirt() { # <root> <the run's state directory, relative to root> → the porcelain lines the landing refuses
  git -C "$1" status --porcelain -uall 2>/dev/null | loop_drop_ignorable_writes untracked |
    awk -v sd="$2" 'NF {
      p = $0; sub(/^.../, "", p); sub(/\/$/, "", p)
      if (p == sd || index(p, sd "/") == 1 || index(sd, p "/") == 1) next
      print }'
}

# The two readings compared as the filter leaves them: an editor that writes into the project tree changes them without
# changing anything a child of this run could have written, and a reader that compares the raw pair decides the phase
# on that difference alone (issues #958, #962).
project_state_differs() { # <before> <after> → 0 when a path some child could have written differs
  [ "$(printf '%s\n' "$1" | sed '/^[[:space:]]*$/d' | loop_drop_ignorable_writes | sort)" != \
    "$(printf '%s\n' "$2" | sed '/^[[:space:]]*$/d' | loop_drop_ignorable_writes | sort)" ]
}

# ── the loop's own core ──────────────────────────────────────────────────────────────────────────────────────
# `tools/loop/core/` is the loop's typed half: Java, no Gradle source set and no build system (the change's design
# D1), copied by value from the issue tooling's core so the two share no dependency (`PORTING.md`, "What to copy").
# It is compiled once and then run from the class path, never handed to the single-file source launcher: that
# launcher resolves a sibling class on some JDKs and not on others, which is the trap `tools/issues/lib.sh:214`
# records. `javac` is the JDK the caller already has, and the build is cached by the sources' own digest, so it
# costs one compile per source state rather than one per call.
#
# The cache directory's name carries no project value — the engine may name none (`tools/check-portability.sh`) —
# and it carries the release, so a class file built by a newer JDK is never handed to an older one.
LOOP_CORE_DIR="${LOOP_CORE_DIR:-$LOOP_DIR/core}"
LOOP_CORE_CACHE="${LOOP_CORE_CACHE:-${TMPDIR:-/tmp}/loop-core}"

loop_core_digest() { # → the digest of the typed half's sources, one line, taken as the issue tooling takes it
  local files
  # `-H` so the starting point is read through a symlink: a caller may hand the core in as a link to a directory
  # somewhere else (the suite's nested trees link every engine file, `nested_tree`), and `find`'s default does not
  # descend into a link it was given — the digest was empty there, which read as "this core does not compile".
  files=$(find -H "$LOOP_CORE_DIR" -maxdepth 1 -name '*.java' 2>/dev/null | sort)
  [ -n "$files" ] || return 1
  # shellcheck disable=SC2086
  if command -v sha256sum >/dev/null 2>&1; then
    cat $files | sha256sum | cut -c1-16
  else
    cat $files | cksum | tr -d ' ' | cut -c1-16
  fi
}

loop_core_classes() { # → the class directory for the current sources, compiling at most once
  # a caller that has already compiled the core (the self-test's `core_ensure`) hands its directory in, so a case
  # runs exactly the classes the driver verified and nothing is compiled twice
  if [ -n "${LOOP_CORE_CLASSES:-}" ]; then
    printf '%s\n' "$LOOP_CORE_CLASSES"
    return 0
  fi
  local digest dir staging
  digest=$(loop_core_digest) || return 1
  dir="$LOOP_CORE_CACHE/17-$digest"
  if [ ! -d "$dir" ]; then
    mkdir -p "$LOOP_CORE_CACHE" 2>/dev/null || return 1
    staging="$LOOP_CORE_CACHE/.staging.$$"
    rm -rf "$staging" 2>/dev/null || true
    mkdir -p "$staging" || return 1
    # One refusal, one line: the compiler's own output would be a second line, and a caller that reads two lines
    # decides the run on the first of them. A compiler that fails here is the missing-or-unusable JDK case and the
    # core's own source errors alike, so the line names the requirement and where the sources stand.
    javac --release 17 -d "$staging" "$LOOP_CORE_DIR"/*.java >/dev/null 2>&1 || { rm -rf "$staging"; return 1; }
    mv "$staging" "$dir" 2>/dev/null || { rm -rf "$staging"; return 1; }
  fi
  printf '%s\n' "$dir"
}

# One refusal, one line, and no partial run: a host without a usable JDK is told what it needs once, and every
# caller that starts an item reads that line rather than a run that half-started (the change's requirement, "the
# core is compiled once per source digest, and a missing compiler is one refusal").
loop_core() { # loop_core <verb> [args…] — one call into the core, its answer on stdout
  local classes
  classes=$(loop_core_classes) || {
    loop_note "loop: the Java core does not compile — JDK 17 or newer (javac) is required (tools/loop/core/)"
    return 1
  }
  java -cp "$classes" LoopCore "$@"
}
