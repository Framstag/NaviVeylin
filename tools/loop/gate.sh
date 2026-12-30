#!/usr/bin/env bash
# gate.sh — the gate a change owes is the one its own pathspec asks for, not one command for every item.
#
# `guidelines/Build.md` §2 already states the rule ("verification follows the changed files"), and the pipeline
# enforces more than the loop's gate did: it runs the shell suites beside the build's gate, while the loop's gate
# was the build's alone, so a landing could be green in the run and red in the pipeline. It was, on 2026-10-21
# (issue #242): a merge passed the build's gate and broke a shell suite, and the red main was found by the pipeline
# instead of by the run.
#
# This half is the engine's, and it names no project fact of its own — the loop's own case for that rule forbids
# it — so the mapping comes from the profile:
#
#   LOOP_GATE_COMPILED_CMD       the build's own gate, as one command or as `<glob>|<command>` pairs (issue #945)
#   LOOP_GATE_COMPILED_PATTERNS  the globs that make a path compiled
#   LOOP_GATE_PACKAGE_CMD        the packaging invocation the pipeline's build step runs: owed by the same paths
#                                as the compiled step and run alone right after it, because the build refuses the
#                                test suite and the packaging in one invocation (issue #1181)
#   LOOP_GATE_SUITES             `<glob>|<command>` pairs, `;`-separated: the suites a path pulls in
#   LOOP_GATE_FIRST_STEPS        the same shape, read before the build and before every suite: a step that
#                                refuses a delta in seconds is not left to the end of the gate
#   LOOP_GATE_MERGED_STEPS       `;`-separated commands whose subject is a comparison between files: each owed step
#                                is measured over a trial merge of the base branch into a throwaway copy of the item
#                                worktree, because CI judges the merge request and not the item tree alone (issue
#                                #1434)
#   LOOP_GATE_POOL_JOBS          how many of the suites that follow may be in flight at once: the first steps and
#                                the build run alone, and `1` is the serial gate (issue #801)
#
# Every suite that ran contributes the numbers of its own summary line to one record, and its own wall clock
# beside them: the summary line names each suite's seconds, and the tally carries the same number as its `time`
# attribute, so the gate reports what an iteration cost instead of leaving it to a stopwatch and a `ps`.
# Each writes a JUnit-shaped tally under the tally directory, so the run's own check — "a green claim has a test
# result in the tree" — reads what actually executed. The tally is derived from the suite's summary and, where a
# suite prints none, from the failing cases the suite itself named (`finish_step`), never invented.
#
# Exit: 0 everything that ran passed (or nothing was owed); 1 something failed, and the line names which; 2 usage
# or a base this tree cannot resolve; 3 this child has already spent the full runs the profile records, so this one
# was refused and measured nothing (neither a red nor a green); 4 another gate of this tree holds the tally
# directory, so this one was refused before it wrote a tally and measured nothing either.
#
# A gate is a measurement, and a measurement is taken once: see `runs_max` below and the refusal it arms.
#
# The red the run's base already carried is not the delta's (issue #921). Measured 2026-11-14: five items of one run
# went red at a step no change of theirs touched, and the run's green rate read as the changes' fault. So a step's red is
# subtracted from this gate's tally and named (`LOOP-GATE-BASERED:<step>:<n>`), pair by pair, against a record of what
# the base failed at that step. Since issue #944 that record is measured **when a gate first needs it**, one step at a
# time, and cached for the rest of the run: measured 2026-11-16, a pre-flight over the profile's whole step set cost
# 1 772 s at the run's start, of which 1 540 s were five steps and 1 251 s were steps no item of the night would
# consult. The measurement the gate takes runs in a clean tree at the base (`base_tree` below), writes no tally, holds
# no tally lock and spends no `runs_max`, and `state.sh base-red-step` merges it into `run.baseRed` with
# `run.baseRedBase` naming the commit it was taken on. It is switchable by `LOOP_BASE_RED`; a step whose base state no
# measurement could take is charged to the item, because a set that could not be measured must never stand as a base
# that was green.
#
# Usage: gate.sh [--base <sha>] [--plan] [--quiet] [--base-red [--step <command>]]
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# What this run was asked to do, for the record it leaves behind (issue #756). The parser below shifts the arguments
# away, so the line is taken here: the engine names its own script and never a project's gate command (D16,
# `tools/check-portability.sh`), and the arguments are what tells a reader which run it was.
gate_argv="${BASH_SOURCE[0]##*/}${*:+ $*}"
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"

base=""
plan=0
quiet=0
base_red_mode=0
base_red_step=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) need_value "$@"; base="${2:-}"; shift 2 ;;
    --plan) plan=1; shift ;;
    --quiet) quiet=1; shift ;;
    --base-red) base_red_mode=1; shift ;;
    --step) need_value "$@"; base_red_step="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    *) loop_die "gate: unknown argument $1" ;;
  esac
done

loop_resolve

# The base-red pre-flight is the same gate asked one other question (issue #921): which of the profile's steps are
# already red on the base this run starts from. It owes every pair rather than one delta's (`owe_pairs` below), writes
# no tally and holds no tally lock — it is not the item's measurement, so it must not spend the runs the profile
# records for the child (`runs_max` below), and it must not be read as a carrier of this run's evidence. It measures
# the base tree as it stands: a tree that cannot name a base takes none, and a run refuses nothing here.
if [ "$base_red_mode" -eq 1 ]; then
  [ "$plan" -eq 0 ] || loop_die "gate: --plan lists a delta's commands; --base-red measures the base's own steps — one call is one of the two"
  # A pre-flight's own steps run with the pre-flight switched off: a suite of this tree starts runs, and a run started
  # inside one would take a second pre-flight of its own (issue #921). The switch is the profile's, and this one line
  # is the only place the engine overrides it.
  export LOOP_BASE_RED=off
else
  [ -z "$base_red_step" ] || loop_die "gate: --step narrows a --base-red measurement; an item's gate names no step of its own"
fi
# Whether this gate may take a step's base state itself (issue #944). Read after the override above, so the measurement
# a gate starts never starts one of its own: `off` charges every red to the item, and it is also what the measurement's
# own steps run under.
base_red_on=0
case "$(loop_conf_value LOOP_BASE_RED)" in off|no|0) ;; *) base_red_on=1 ;; esac

# The environment a kept worktree carries is the gate's own, not only its children's (issue #267). `worktree.sh`
# writes the machine-local values into `<worktree>/.pi/loop-env.sh` — a file rather than a `vcpkg` symlink, because a
# symlink is untracked and pollutes the `git status` the run reads for evidence — and until this line existed only
# `run.sh` sourced it for the children it starts. A gate typed by hand in that tree therefore ran without the
# dependency root and failed at configuration, in 21 s, having executed no test (a Gradle task could not even be
# created: `vcpkg installed-status file not found`): a red indistinguishable from a real one, and faster than a
# working gate, which is the trap. The file is read from the tree git resolves, not from the cwd, so a gate invoked
# from a subdirectory of that tree still gets it; a tree that carries no such file gates exactly as before.
# Sourcing it twice (a run's child already inherits it) is harmless: the file assigns, it never appends.
if [ -f "$LOOP_ROOT/.pi/loop-env.sh" ]; then
  # shellcheck source=/dev/null
  . "$LOOP_ROOT/.pi/loop-env.sh"
fi

compiled_cmd=$(loop_conf_value LOOP_GATE_COMPILED_CMD)
compiled_patterns=$(loop_conf_value LOOP_GATE_COMPILED_PATTERNS)
package_cmd=$(loop_conf_value LOOP_GATE_PACKAGE_CMD)
first_steps=$(loop_conf_value LOOP_GATE_FIRST_STEPS)
suites=$(loop_conf_value LOOP_GATE_SUITES)
merged_steps=$(loop_conf_value LOOP_GATE_MERGED_STEPS)
tally_root=$(loop_conf_value LOOP_GATE_TALLY_DIR)
# The pre-flight writes no tally: it is not the item's measurement, so it holds no lock and leaves no carrier of a
# step it measured on the base (issue #921).
[ "$base_red_mode" -eq 0 ] || tally_root=""

# A step is bounded, and the profile owns the bound (issue #311): the run bounds a child with
# `LOOP_CHILD_MAX_SECONDS` and the suite bounds one case with `LOOP_CASE_MAX_SECONDS`, but inside the gate nothing
# answered a step, so one suite that never returned held a worker for its whole wall-clock — measured 2026-10-25, the
# run ended that child while its gate log already read `LOOP-GATE: tests=558 failures=0 errors=0` and its evidence
# check already read PASS, and the item was recorded `blocked` with its work uncommitted. The bound is a recorded
# value like the other two, it is read here, and the wave below enforces it per step (issue #801).
step_max=$(loop_conf_value LOOP_GATE_STEP_MAX_SECONDS)
case "$step_max" in ''|*[!0-9]*|0) step_max=2400 ;; esac
# …and the bound is the smaller of that and the ceiling of whatever started this gate (issue #692): the harness a
# child runs under ends one tool call at a ceiling of its own (900 s on the measured host, twice on 2026-10-28), and a
# step bound above it is not a bound — the caller ends the gate first, mid-step, and neither the console line nor the
# tally's `LOOP-GATE-STEP:` line that names the step is ever written. The clock in force is printed below, before the
# first step starts, so a log that ends without a verdict still says which one it was under.
step_recorded=$step_max
step_max=$(loop_bound_under_ceiling "$step_max")
# How many steps one wave may carry (issue #801). A change in this project owes the build and four shell suites, and
# the four share nothing but the read-only engine — each resolves a scratch tree of its own and writes a tally of its
# own — so they were spent one after another for no reason the profile stated. The pool is a recorded value like the
# bound beside it, because which suites a host may run at once is the host's fact and not this engine's: `1` runs
# them exactly as the serial gate did.
pool_jobs=$(loop_conf_value LOOP_GATE_POOL_JOBS)
case "$pool_jobs" in ''|*[!0-9]*|0) pool_jobs=4 ;; esac

# How many *full* runs of this gate the child that started it may spend (issue #756). The gate is the loop's only
# expensive action that a child runs rather than the run, so the run's one bound on a child — `child_turns`, which
# counts `turn_end` lines — cannot see it: measured 2026-11-03 over the archive's 227 items and 558 child sessions,
# the gate was started **910 times and spent 35.1 h** (60 % of all tool wall clock), and **117 of the 245 sessions
# that ran it at all — 48 % — ran it three or more times**. A second *full* round repeats the suites the first one
# already passed, and each round is 10–19 minutes of the item's end. Unrecorded or `0` is no bound, the rule every
# other bound in the profile follows — the engine names no project value of its own (D16).
runs_max=$(loop_conf_value LOOP_GATE_RUNS_MAX)
case "$runs_max" in ''|*[!0-9]*) runs_max=0 ;; esac

# A run leaves its own record, and the record is what the count is read from. Reading the child's event stream instead
# was the first shape of this rule and it does not hold: that stream carries every command the child ran, and a command
# that *mentions* this file — a `grep` over it, a `sed` of it, a read of it — cannot be told from one that runs it.
# What the stream is needed for is the child's identity: the stream carries one `session` line per child, and a record
# line that carries another session's id was another child's run — so each child of an item starts at zero, which is
# what the run's own phase split needs.
runs_record=""
session_key=""
session_key_of() { # session_key_of <events file> → the id of the last `session` line, or nothing
  local f=${1:-} line
  [ -n "$f" ] && [ -f "$f" ] || return 0
  line=$(grep -E '"type": *"session"' "$f" 2>/dev/null | tail -1)
  [ -n "$line" ] || return 0
  printf '%s' "$line" | jq -r '.id // empty' 2>/dev/null
}

# The gate's own log, beside its tallies (issue #853). A red gate is attributed from what it printed — its step
# blocks, its `FAIL <group>#<name>` lines and its verdict — and `tools/gate-attribute.sh` reads exactly that text, so
# the gate writes it rather than leaving a reader to the child's console: the file is the one source of the failing
# case and of the rerun command derived from the failing step's own line. It is written whether or not `--quiet`
# suppressed the console, and it is named once, where the tally directory is claimed.
gate_log=""
log_line() { [ -z "$gate_log" ] || printf '%s\n' "$*" >> "$gate_log" 2>/dev/null || true; }

say() { log_line "$*"; [ "$quiet" -eq 1 ] || printf '%s\n' "$*"; }

# A step's output is followed in its file, not carried on a pipe (issue #315). `$cmd 2>&1 | tee "$stream"` reads to EOF,
# and EOF arrives only when *every* writer that inherited the write end has let go of it — so a suite that leaves a
# watcher behind (the per-case bound at `tools/loop/tests/loop-selftest.sh` did) spent the step's wall clock on that watcher's
# life: measured 2026-10-26, a `loop-selftest.sh` step printed its verdict 565 s in and its own line read `— 1237s`,
# ~670 s of gate after the verdict, ending a supervised gate that had capped the call at 900 s. The follower below
# reads what the file has gained since its last pass — byte for byte, `tail -c +N` — so a partially written line is
# printed as it is written and the console sees the suite's output while the suite runs (`issue #269`, the behaviour
# this keeps). It ends once `<stop>` exists *and* the file has been drained, so the last line of a suite's output is
# on the console before the gate moves on.
follow_stream() { # <file> <stop file> → the file's new bytes, as they arrive, until the stop is written
  local file=$1 stop=$2 have=0 size final=0
  while :; do
    size=$(wc -c < "$file" 2>/dev/null || printf '0')
    size=${size//[!0-9]/}
    if [ "${size:-0}" -gt "$have" ]; then
      tail -c +"$((have + 1))" "$file"
      have=$size
      # One more pass before believing the file is drained: the stop is written when the command has ended, and a
      # pass that started before the last write would otherwise end the follower on the bytes it had already read.
      continue
    fi
    [ "$final" -eq 1 ] && break
    if [ -e "$stop" ]; then final=1; continue; fi
    sleep 0.1
  done
}

# The profile this gate read is the rule its numbers attest, so the log names it (issue #277): the gate of a change
# whose delta edits `loop.conf` must read the profile of the tree it is measuring, and a profile read from outside
# that tree is named as pinned, beside the one this engine ships, instead of leaving a reader to recognise it by its
# numbers. `--plan` prints the commands a delta owes and nothing else — `measure.sh` reads them as that list — so the
# pin is written only when the gate is going to run something.
profile_beside_engine() { # the resolved profile is the one this engine ships
  local resolved engine
  resolved=$(cd "$(dirname "$LOOP_CONF_PATH")" 2>/dev/null && pwd -P) || return 1
  engine=$(cd "$here" 2>/dev/null && pwd -P) || return 1
  [ "$resolved/$(basename "$LOOP_CONF_PATH")" = "$engine/loop.conf" ]
}
if [ "$plan" -eq 0 ]; then
  if profile_beside_engine; then
    say "LOOP-GATE-PROFILE: $LOOP_CONF_PATH"
  else
    say "LOOP-GATE-PROFILE: $LOOP_CONF_PATH — pinned; not the profile beside this engine ($here/loop.conf)"
  fi
  # The clock a step is held to is on the console before the first step starts, so a log that ends without a verdict
  # still says which bound was in force (issue #311) — and when the caller's ceiling is the smaller of the two, the
  # line names it as such rather than reading as a project value the profile never recorded (issue #692).
  if [ "$step_max" -lt "$step_recorded" ]; then
    say "LOOP-GATE-STEP-BOUND: ${step_max}s per step — a step that reaches it is ended, named and counted as an error; the ceiling the caller named is smaller than the recorded ${step_recorded}s"
  else
    say "LOOP-GATE-STEP-BOUND: ${step_max}s per step — a step that reaches it is ended, named and counted as an error"
  fi
  # The pool is named for the same reason the bound is: a log that ends without a verdict still says which clock and
  # which wave were in force, and a pooled step that contends on a host is one key away from the serial gate.
  say "LOOP-GATE-POOL: at most ${pool_jobs} suite step(s) in flight at once — the first steps and the build run alone"
fi

# The paths the change touches: what it committed since the base, plus whatever is still uncommitted — a gate
# run before the run's own commit measures the same work. A base git cannot answer is named, never treated as
# "no change": a range that cannot be resolved is the one thing a gate must not read as green.
#
# The same base is what a suite can narrow itself with: a profile's command may carry the token `{base}`, which is
# replaced by this base before the command runs, so the self-test of `tools/loop/**` owes the cases the delta's own
# files declare instead of the whole set (issue #276 — a two-file delta paid 723 s). The token is the engine's, not a
# project fact: `gate.sh` does not know which suite narrows itself, only that a suite may ask for the base it measured.
# The base comes from the run, not from the remote's memory of the base branch. Measured 2026-11-14 on
# the run that worked #882: `origin/main` was 7 commits behind local `main`, so every gate of that run measured
# `HEAD..<stale sha>`, the self-test leg ran `--from-git <stale sha>` and selected all 427 of its cases (841 s per
# gate, 56 % of the item's wall clock). A tree that only lands never fetches, so the remote is the one ref that stops
# moving. The base is the first of these sources that is a commit this tree knows **and** an ancestor of HEAD: the
# `--base` argument, the base the run recorded, `git merge-base HEAD refs/heads/<the run's base branch>`, the same
# against `origin/main`, and `HEAD~1`. The base branch's own tip is read before the record when both answer, because
# a landing fast-forwards that branch and a recorded commit cannot move.
gate_base_ok() { # <sha> → 0 git knows the commit and HEAD carries it
  local sha="${1:-}"
  [ -n "$sha" ] && [ "$sha" != null ] || return 1
  git rev-parse --verify --quiet "$sha^{commit}" >/dev/null 2>&1 || return 1
  git merge-base --is-ancestor "$sha" HEAD 2>/dev/null
}
base_source=""
if [ -n "$base" ]; then
  if gate_base_ok "$base"; then
    base_source="--base"
  else
    say "gate: '$base' from --base is not a commit this tree knows on HEAD — reading the base from the run instead"
    base=""
  fi
fi
if [ -z "$base" ]; then
  recorded_base=$(loop_state get run.base 2>/dev/null || true)
  branch_base=$(git merge-base HEAD "refs/heads/$(loop_base_ref)" 2>/dev/null || true)
  if gate_base_ok "$recorded_base" && gate_base_ok "$branch_base" &&
    git merge-base --is-ancestor "$recorded_base" "$branch_base" 2>/dev/null; then
    base="$branch_base"; base_source="the base branch $(loop_base_ref)"
  elif gate_base_ok "$recorded_base"; then
    base="$recorded_base"; base_source="the run's record"
  elif gate_base_ok "$branch_base"; then
    base="$branch_base"; base_source="the base branch $(loop_base_ref)"
  else
    base=$(git merge-base HEAD origin/main 2>/dev/null || true)
    if gate_base_ok "$base"; then
      base_source="origin/main"
    else
      base=$(git rev-parse --verify --quiet 'HEAD~1^{commit}' 2>/dev/null || true)
      if gate_base_ok "$base"; then base_source="HEAD~1"; else base=""; fi
    fi
  fi
fi
[ -n "$base" ] || loop_die "gate: cannot resolve a base to compare against — pass --base <sha>"
# The base branch's current commit is the tree the request will merge into, not only the commit the run recorded:
# a base that moved while the item was worked is what CI merges, and the trial merge below must carry it (issue
# #1434). A branch that is absent or is not ahead of the resolved base leaves the base as it stands.
merged_base="$base"
if [ -n "$merged_steps" ]; then
  merged_base_ref=$(loop_base_ref)
  merged_base_tip=$(git rev-parse --verify --quiet "refs/heads/$merged_base_ref^{commit}" 2>/dev/null || true)
  if [ -n "$merged_base_tip" ] && [ "$merged_base_tip" != "$base" ] &&
    git merge-base --is-ancestor "$base" "$merged_base_tip" 2>/dev/null; then
    merged_base="$merged_base_tip"
  fi
fi
# Which of the five sources answered is on the console of a measuring gate, so a log that ends without a verdict still
# says which commit the delta was measured from and a stale one is visible in the line rather than in the seconds.
[ "$plan" -eq 1 ] || say "LOOP-GATE-BASE: $base (from $base_source)"
paths=$( { git diff --name-only "$base" 2>/dev/null; git status --porcelain 2>/dev/null | sed 's/^...//'; } | sort -u)
# The tree this run measures, named before the first step and written into the run's own record (issue #819): the
# commit it was taken on and a digest of the change itself, so a tree corrected after the gate is a record a reader
# can set apart from the tree the gate saw. `run.sh` derives the same identity for the diff a round is handed, through
# the same `loop_change_identity`, so the reviewer compares two recorded values instead of inferring one — and a
# `--plan` call measures nothing, so it names no tree and prints only the commands the delta owes.
tree_identity=""
if [ "$plan" -eq 0 ]; then
  tree_identity=$(loop_change_identity "$LOOP_ROOT" "$base")
  [ -n "$tree_identity" ] || tree_identity="head=unknown diff=unknown"
  say "LOOP-GATE-TREE: $tree_identity"
fi

# A pattern is data, and only the second argument is a path: unquoted, `for glob in $1` lets the shell expand the
# profile's *pattern list* against the directory the gate happens to run in, so a pattern that names a tree is
# replaced by the names it matched and then compared literally. Measured 2026-10-23 (issue #273): with the profile's
# own resource-tree pattern and a new file under that directory, the plan owed nothing, and with `set -f` here it
# owed the build — which is why two anchored patterns the profile already declared were dead weight.
matches() { # <space-separated globs> <path>
  local glob was_f=0
  case $- in *f*) was_f=1 ;; *) set -f ;; esac
  for glob in $1; do
    # shellcheck disable=SC2254 # the glob is the point: a pattern, not a literal
    case "$2" in $glob) [ "$was_f" -eq 1 ] || set +f; return 0 ;; esac
  done
  [ "$was_f" -eq 1 ] || set +f
  return 1
}

is_merged_step() { # <command> → 0 when the profile measures this step over a trial merge of the base
  local cmd=$1 entry
  [ -n "$merged_steps" ] || return 1
  while IFS=';' read -r entry; do
    [ -n "${entry:-}" ] || continue
    entry=${entry//\{base\}/$base}
    [ "$entry" = "$cmd" ] && return 0
  done <<< "$merged_steps"
  return 1
}

owed=""
# A pair list is read one `<glob>|<command>` pair at a time, in the order the profile wrote it, so the order of the
# owed steps is a value of the profile and not of this engine. Each owed step also carries *which* list owed it —
# `first`, `compiled` or `suite` — because the three lists are not run the same way (issue #801): a first step refuses
# a delta in seconds and runs alone, the build owns the build directory the suites read through the environment and
# runs alone, and the suites share nothing but the read-only engine, so they run together.
owe_pairs() { # <kind> <";"-separated `<glob>|<command>` pairs> [every] → every command this delta owes, appended in order
  local kind=$1 pairs=$2 every=${3:-} glob cmd p
  [ -n "$pairs" ] || return 0
  while IFS='|' read -r glob cmd; do
    [ -n "${glob:-}" ] && [ -n "${cmd:-}" ] || continue
    cmd=${cmd//\{base\}/$base}
    # The pre-flight asks for the list itself, not for the part of it a delta owes (issue #921): at the run's start no
    # delta is known, so the step set it measures is the profile's whole one — the set a delta touching every path owes.
    if [ -n "$every" ]; then owed="$owed$kind"$'\t'"$cmd"$'\n'; continue; fi
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      # shellcheck disable=SC2254 # the same: a pattern from the profile
      case "$p" in $glob) owed="$owed$kind"$'\t'"$cmd"$'\n' ;; esac
    done <<< "$paths"
  # The trailing newline is not cosmetic: `read` returns non-zero on a last line it did not delimit, so a
  # value printed without one loses its final pair — the last glob the profile names was never consulted
  # (measured 2026-10-21, issue #246: an 18-pair value iterated 17 times, a 2-pair value once).
  done < <(printf '%s\n' "$pairs" | tr ';' '\n')
}

# The compiled step may name one command per tree, and that is the granularity the whole gate had stopped at (issue
# #945): the profile may write `LOOP_GATE_COMPILED_CMD` itself as a `;`-separated list of `<glob>|<command>` pairs, read the
# way `LOOP_GATE_SUITES` is read. A compiled path owes the FIRST pair whose glob matches — the profile's order is the
# priority, which is what lets one flavour's source set ask one flavour's task instead of the build of every flavour.
# The command is the same shape `owe_pairs` writes, `<kind>` then a tab then the command, so the plan, the tally and the
# base-red record key it identically. `every` is the pre-flight's: it owes every pair and consults no delta, because a
# record keyed by the whole-repository command would never be subtracted from an item gate that ran a flavour's task
# and that task's red would be charged to the item.
compiled_is_pair_list() { # → true when the profile wrote the compiled step as `<glob>|<command>` pairs
  case "$compiled_cmd" in *'|'*) return 0 ;; esac
  return 1
}

compiled_pair() { # <path> → the command this compiled path owes
  local p=$1 glob cmd
  while IFS='|' read -r glob cmd; do
    [ -n "${glob:-}" ] && [ -n "${cmd:-}" ] || continue
    # shellcheck disable=SC2254 # the glob is the point: a pattern from the profile, not a literal
    case "$p" in $glob) printf '%s' "${cmd//\{base\}/$base}"; return 0 ;; esac
  done < <(printf '%s\n' "$compiled_cmd" | tr ';' '\n')
  return 1
}

owe_compiled() { # [every] → the compiled step this delta owes, one entry per distinct command
  local every=${1:-} glob cmd p
  if compiled_is_pair_list; then
    if [ -n "$every" ]; then
      while IFS='|' read -r glob cmd; do
        [ -n "${glob:-}" ] && [ -n "${cmd:-}" ] || continue
        cmd=${cmd//\{base\}/$base}
        case "$owed" in *$'compiled\t'"$cmd"$'\n'*) continue ;; esac
        owed="$owed"$'compiled\t'"$cmd"$'\n'
      done < <(printf '%s\n' "$compiled_cmd" | tr ';' '\n')
      return 0
    fi
    [ -n "$compiled_patterns" ] || return 0
    # One command per path, and a path owes the FIRST pair whose glob matches it — which is what makes the profile's
    # order the priority and one flavour's source set ask one flavour's task. Two paths under the same pair name the
    # same command once.
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      matches "$compiled_patterns" "$p" || continue
      cmd=$(compiled_pair "$p") || continue
      case "$owed" in *$'compiled\t'"$cmd"$'\n'*) continue ;; esac
      owed="$owed"$'compiled\t'"$cmd"$'\n'
    done <<< "$paths"
    return 0
  fi
  # The meaning this row had before the pair list existed: one command, owed by every path the compiled patterns make
  # compiled — and by the pre-flight unconditionally, which consults no delta at all.
  [ -n "$compiled_cmd" ] || return 0
  if [ -n "$every" ]; then
    owed="$owed"$'compiled\t'"${compiled_cmd//\{base\}/$base}"$'\n'
    return 0
  fi
  [ -n "$compiled_patterns" ] || return 0
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if matches "$compiled_patterns" "$p"; then owed="$owed"$'compiled\t'"${compiled_cmd//\{base\}/$base}"$'\n'; break; fi
  done <<< "$paths"
}

# The build is two invocations in a tree whose build says so: the compiled step is a test run, and `-PjvmTestsOnly`
# prunes the artefact path so the packaging has to be an invocation of its own — the build refuses the combination
# by name. The profile names the pipeline's packaging invocation in a row of its own, owed by every path the compiled
# patterns make compiled and run alone right after the compiled step, so a delta that breaks the Android build is
# refused in the run instead of on `main` (issue #1181).
owe_package() { # → the packaging step this delta owes, appended after the build
  local p
  [ -n "$package_cmd" ] && [ -n "$compiled_patterns" ] || return 0
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if matches "$compiled_patterns" "$p"; then
      owed="$owed"$'compiled\t'"${package_cmd//\{base\}/$base}"$'\n'
      return 0
    fi
  done <<< "$paths"
}

# A step that refuses a delta in seconds is owed before the steps that spend minutes: a delta that writes a case's
# `# files:` declaration is refused by the one case that reads it, and was refused only by the full suite twelve
# minutes into the gate (issue #792 — #790's attempt passed the 11 cases its own selection owed and died on a
# declaration one path token short). `LOOP_GATE_FIRST_STEPS` is read before the compiled step and before every suite,
# and it names no project fact here: which command is cheap, and which path owes it, are the profile's.
#
# The pre-flight (`--base-red`) owes every pair rather than the delta's, and substitutes `{base}` the same way, so a
# step it names is the byte-identical command the gate will name later: the record is keyed by that command.
if [ "$base_red_mode" -eq 1 ]; then
  owe_pairs first "$first_steps" every
  owe_compiled every
  [ -z "$package_cmd" ] || owed="$owed"$'compiled\t'"${package_cmd//\{base\}/$base}"$'\n'
  owe_pairs suite "$suites" every
else
owe_pairs first "$first_steps"
owe_compiled
owe_package
if [ -n "$suites" ]; then
  owe_pairs suite "$suites"
fi
fi
# One step per command, and the first list that named it owns how it runs: a command two pairs owe is one step and not
# two, so the dedupe is on the command alone.
#
# A measurement a gate takes for one step is this same call narrowed to it (issue #944): `--step` keeps the pairs whose
# command is exactly that one, so the command it measures is the byte-identical one the gate named, `{base}`
# substituted the same way. A command no pair of the profile owes is a refusal — a measurement of nothing would leave a
# record that reads as a base that was green.
if [ "$base_red_mode" -eq 1 ] && [ -n "$base_red_step" ]; then
  owed=$(printf '%s' "$owed" | awk -F'\t' -v c="$base_red_step" '$2 == c')
  [ -n "$owed" ] ||
    loop_die "gate: --step names a command no pair of this profile owes, so nothing would be measured: $base_red_step"
fi
owed=$(printf '%s' "$owed" | sed '/^$/d' | awk -F'\t' '!seen[$2]++')

owed_kind=()
owed_cmd=()
while IFS=$'\t' read -r kind cmd; do
  [ -n "${cmd:-}" ] || continue
  owed_kind+=("$kind")
  owed_cmd+=("$cmd")
done <<< "$owed"

if [ "${#owed_cmd[@]}" -eq 0 ]; then
  say "LOOP-GATE: nothing owed — no path this profile gates changed since $base"
  exit 0
fi
if [ "$plan" -eq 1 ]; then
  printf '%s\n' "${owed_cmd[@]}"
  exit 0
fi

# The refusal: a child that has already spent the runs its profile records is handed the commands its delta owes
# instead of a further full round. `--plan`'s list is that command set, so the refusal prints what that call prints
# — a scoped step, not a whole gate — and writes no `LOOP-GATE:` line, because a refused run measured nothing and a
# caller reading the log has to be able to tell that from a green one. The record is written only when this run is
# going to measure something: a refusal and a `--plan` call spend nothing and leave the file alone, and a run that is
# counted is a run the child paid for whether or not its suites passed.
if [ "$runs_max" -gt 0 ] && [ -n "${LOOP_CHILD_EVENTS:-}" ] && [ "$base_red_mode" -eq 0 ]; then
  session_key=$(session_key_of "$LOOP_CHILD_EVENTS")
  if [ -n "$session_key" ]; then
    # Beside the stream, and named after it: the record belongs to the same directory the run keeps an item's stream in,
    # and it is one directory the run already owns and sweeps. A child's session is the only thing that separates one
    # child's runs from the next's, so a line without a session is another child's and is not counted.
    runs_record="$LOOP_CHILD_EVENTS.gate-runs"
    earlier=$(awk -F'\t' -v k="$session_key" '$1 == k { print $2 "\t" $3 }' "$runs_record" 2>/dev/null) || true
    count=$(printf '%s\n' "$earlier" | grep -c . || true)
    case "$count" in ''|*[!0-9]*) count=0 ;; esac
    if [ "$count" -ge "$runs_max" ]; then
      printf 'LOOP-GATE-REFUSED: %s full runs of this gate were already started in this child (LOOP_GATE_RUNS_MAX=%s) — a further full run is not a measurement:\n' \
        "$count" "$runs_max"
      printf '%s\n' "$earlier" | while IFS= read -r line; do
        [ -n "$line" ] || continue
        cmd=${line%%$'\t'*}
        tree=${line#*$'\t'}
        [ "$tree" = "$line" ] && tree=""
        printf '  earlier run: %s — tree: %s\n' "$cmd" "${tree:-unrecorded}"
      done
      printf 'run the command this delta owes instead:\n'
      printf '%s\n' "${owed_cmd[@]}" | sed 's/^/  scoped: /'
      exit 3
    fi
    printf '%s\t%s\t%s\n' "$session_key" "$gate_argv" "${tree_identity:-head=unknown diff=unknown}" >> "$runs_record" 2>/dev/null || true
  fi
fi

cases=0
failures=0
errors=0
failed_suites=""
ran_entries=""
# What the run's base already carried, as a measurement recorded it (`run.baseRed`), and what this gate subtracted
# because of it — named in the verdict so a green carrier is not read as a clean step.
base_red_json=""
base_red_line_json=""
base_red_named=""
base_red_used_args=()
# A suite's output is read from the file the suite writes as the suite writes it, and that one file is what the
# summary is parsed from — one observation feeds the log and the tally. Measured 2026-10-23 (issue #269):
# `out=$($cmd 2>&1)` held the whole output until the command exited, so a gate that ran a suite for eleven minutes
# carried two lines, and neither an operator nor a worker could tell a long suite from a stopped one, nor see which
# case a failure was in.
#
# That file is per step (issue #801): a step that shares its output with the step beside it shares the summary its
# tally is derived from, so each slot of a wave gets its own output, its own completion record and its own stop.
# A gate's tallies belong to the run that wrote them (issue #848). The tally directory is one path the profile names
# — one per tree, not one per run — and until this pair of halves existed nothing made it one run's: a step file an
# earlier run left survived the next one, and a reader copying the directory as the gate's evidence copied a step the
# gate never ran. Measured 2026-11-10 (item #830): the green gate's directory held a carrier reading
# `tests="1" failures="1" time="1800"` with the `LOOP-GATE-STEP:` overrun of a run that had been red for the
# self-test suite's own lock, and `tools_tests_check-portability-selftest.sh.xml` reading `tests="31" failures="4"`
# — neither step ran that way in the run being archived, and excluding them by mtime window took three attempts.
#
# The first half is the rule the self-test suite already applies to itself (`tools/loop/tests/loop-selftest.sh`,
# "one suite per repository", issue #295), applied to the gate as a whole: the run holds the directory's lock for its
# whole life, so a second gate of this tree refuses by name before it runs a step. The second half is the sweep: a
# run clears every carrier the directory still holds before its first step writes one, so a run that crashed, or the
# run before, cannot be read as this one's. Each tally then carries the run that wrote it, and the console names the
# directory and that run, so a copy made mid-run is told apart from another run's without its mtime.
tally_lock=""
tally_owner="$$ $(date -u +%Y-%m-%dT%H:%M:%SZ)"
# The lock this gate holds is released, never left for the next run to find dead; only the record this gate wrote is
# removed, so a lock that changed hands is somebody else's and stays.
gate_release_tally() {
  [ -n "$tally_lock" ] || return 0
  [ "$(cat "$tally_lock/owner" 2>/dev/null)" = "$tally_owner" ] && rm -rf "$tally_lock" 2>/dev/null
  tally_lock=""
}
gate_take_tally() { # → the directory is this run's, or this gate has refused and measured nothing
  local holder holder_pid attempt
  [ -n "$tally_root" ] || return 0
  tally_lock="$tally_root/.gate.lock"
  mkdir -p "$tally_root" 2>/dev/null || true
  if ! mkdir "$tally_lock" 2>/dev/null; then
    holder=""
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
      holder=$(cat "$tally_lock/owner" 2>/dev/null || printf '')
      [ -n "$holder" ] && break
      sleep 0.1
    done
    holder_pid=${holder%% *}
    case "$holder_pid" in ''|*[!0-9]*) holder_pid=0 ;; esac
    if [ "$holder_pid" -gt 0 ] && kill -0 "$holder_pid" 2>/dev/null; then
      printf 'LOOP-GATE-REFUSED: another gate of this tree holds %s (owner %s) — one gate per tree, because two gates would write one tally directory and a step of one would be read as the other run (issue #848)\n' \
        "$tally_lock" "$holder"
      printf 'wait for it, run the gate in another worktree, or remove %s if that process is not a gate\n' "$tally_lock"
      tally_lock=""
      exit 4
    fi
    # A gate ended by a signal no trap can catch leaves its lock behind, and a lock whose owner is gone must not
    # refuse every run that follows it: the next one takes it over and says whose it was. Only the record this run
    # read is removed, and the `mkdir` below decides between two runs that took the same dead lock over at once.
    if [ "$(cat "$tally_lock/owner" 2>/dev/null)" != "$holder" ]; then
      printf 'LOOP-GATE-REFUSED: the lock %s changed hands while this gate read it — one gate per tree\n' "$tally_lock"
      tally_lock=""
      exit 4
    fi
    rm -rf "$tally_lock" 2>/dev/null || true
    mkdir "$tally_lock" 2>/dev/null || {
      printf 'LOOP-GATE-REFUSED: another gate took %s while this one read it — one gate per tree\n' "$tally_lock"
      tally_lock=""
      exit 4
    }
    say "LOOP-GATE-TALLY: took over the lock $tally_lock: its owner ${holder:-an unknown process} is not running any more"
  fi
  if ! printf '%s\n' "$tally_owner" > "$tally_lock/owner" 2>/dev/null; then
    # A lock that cannot say who holds it cannot be released by its holder, and leaving it behind would refuse the
    # next run as a dead owner's: remove what this run just made and refuse.
    rm -rf "$tally_lock" 2>/dev/null || true
    tally_lock=""
    printf 'LOOP-GATE-REFUSED: cannot write the owner of %s — no lock is held\n' "$tally_root"
    exit 4
  fi
  # Every carrier the directory still holds is an earlier run's — a run that crashed, or the one before this.
  rm -f "$tally_root"/*.xml 2>/dev/null || true
  # …and the log this gate writes is this run's too, so a red gate is never read through the previous run's failures.
  gate_log="$tally_root/gate.log"
  : > "$gate_log" 2>/dev/null || gate_log=""
  say "LOOP-GATE-TALLY: $tally_root run=${tally_owner%% *}"
  [ -z "$gate_log" ] || say "LOOP-GATE-LOG: $gate_log"
}

gate_tmp=$(mktemp -d "${TMPDIR:-/tmp}/loop-gate-steps.XXXXXX") \
  || loop_die "gate: cannot create the directory that carries the steps' output"
# A gate ended from outside takes its steps with it (issue #1265). The bound `gate_the_kept_work` holds the gate by
# is one `timeout` over the gate's shell (`tools/loop/leftovers.sh`), and the signal it sends reaches that shell —
# a shell `timeout` TERMs does run its EXIT trap — but never the groups `start_step` gave the steps (`set -m`,
# below): each of those is reparented to the user manager, where it keeps a core and the worktree long after the
# gate's lock and its temp tree are gone. So the trap ends every step group still standing, with the same
# `loop_end_group` a step that reaches its own bound is ended by, and only then releases the tally and the temp
# tree. The slot arrays are declared below, after the refusals that measure nothing: an exit that arrives before
# the first step was started has nothing to end and reads no unset name.
gate_end_steps() {
  local slot
  # The base-red measurement is a job of the gate's own and not a step in a slot (issue #1288): it is ended here with
  # the steps, because a measurement left running is a suite paying for an answer nobody reads.
  [ -z "${base_red_pid:-}" ] || loop_end_group "$base_red_pid"
  base_red_pid=""
  declare -p st_pid >/dev/null 2>&1 || return 0
  for slot in "${!st_pid[@]}"; do
    [ -n "${st_pid[slot]}" ] || continue
    loop_end_group "${st_pid[slot]}"
  done
}
gate_end_on_exit() {
  gate_end_steps
  gate_release_tally
  cleanup_merged_tree
  rm -rf "$gate_tmp"
}
trap gate_end_on_exit EXIT
# A signal takes the same path (issue #1288): without a trap the shell dies on TERM and never runs its EXIT trap, so
# the measurement and the step groups it would have ended are reparented and keep running. `exit 143` is the shape
# `run.sh` already uses, and it makes the trap above the one path every ending takes.
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP
# The directory is claimed before any step writes a tally into it, and after the refusals above: a gate that owes
# nothing, prints a plan or has spent its runs measures nothing and leaves no lock behind.
gate_take_tally

# ── What the base already carried (issue #921) ────────────────────────────────
# The failing case names a step's output states. The suite's own red line names them — `<group>#<name>` for the
# self-test harness, `<class> > <method>` for Gradle — and `tools/gate-attribute.sh` reads the same two shapes, so the
# record is keyed by a case name that the attribution of the same log reads.
failing_cases() { # <output> → one failing case name per line, as the output names it, sorted and deduped
  printf '%s\n' "$1" | awk '
    /^FAIL / { n = $0; sub(/^FAIL /, "", n); sub(/ \(exceeded [0-9]+ s\)$/, "", n); print n; next }
    /^[^ \t]/ && / > .* FAILED$/ && !/^> Task / { n = $0; sub(/ FAILED$/, "", n); print n }
  ' | sort -u
}
# The other pair a red offers when it names no case (issue #1391): the line it failed on. A step that names no case is
# a carrier only of a base red that quotes the same line, so both records keep the first non-empty line of the step's
# own output — the sentence `tools/check-openspec-hygiene.sh` prints, or a suite's own error before it could summarise.
first_error_line() { # <output> → the first non-empty line of it, without trailing whitespace
  printf '%s\n' "$1" | awk 'NF { sub(/[[:space:]]+$/, ""); print; exit }'
}
# A record read from the run, keyed by the step's command: `base_red_of` prints the case names it holds for one, and
# `base_red_had` says whether it holds that step at all — a step the base was green at is not a carrier, whatever it
# fails now.
base_red_had() { # <command> → 0 when the run's record holds this step
  [ -n "$base_red_json" ] || return 1
  printf '%s' "$base_red_json" | jq -e --arg c "$1" 'type == "object" and has($c)' >/dev/null 2>&1
}
base_red_of() { # <command> → the case names the record holds for this step, one per line
  [ -n "$base_red_json" ] || return 0
  printf '%s' "$base_red_json" | jq -r --arg c "$1" '.[$c] // [] | .[]' 2>/dev/null || true
}
base_red_line_of() { # <command> → the unnamed failure the record holds for this step, or nothing
  [ -n "$base_red_line_json" ] || return 0
  printf '%s' "$base_red_line_json" | jq -r --arg c "$1" '.[$c] // ""' 2>/dev/null || true
}
# The record and the lines beside it, read together: both load sites below reload the same two keys, and a reader that
# took only the case names would pair an unnamed red against a line the measurement never wrote (issue #1391).
base_red_load() {
  base_red_json=$(loop_state get run.baseRed 2>/dev/null || true)
  case "$base_red_json" in ''|null) base_red_json="" ;; esac
  printf '%s' "$base_red_json" | jq -e 'type == "object"' >/dev/null 2>&1 || base_red_json=""
  base_red_line_json=$(loop_state get run.baseRedLine 2>/dev/null || true)
  case "$base_red_line_json" in ''|null) base_red_line_json="" ;; esac
  printf '%s' "$base_red_line_json" | jq -e 'type == "object"' >/dev/null 2>&1 || base_red_line_json=""
}
# The base's red and this gate's, as pairs: a case the step failed on the base and fails again is one pair the tally
# subtracts, and a case it fails now only is not. A step whose failure names no case (a suite that died before its
# summary, a step that overran its bound) has no case name to pair, so it is a carrier only of a base record that named
# none either **and** recorded the same line: the count the step reports cannot tell one unnamed red from another, and
# two unnamed reds that quote different sentences are two reds (issue #1391).
shared_cases() { # <the step's failing cases now> <the record's> → the cases both name, one per line
  [ -n "$1" ] && [ -n "$2" ] || return 0
  printf '%s\n' "$1" | grep -x -F -f <(printf '%s\n' "$2") || true
}
if [ "$base_red_mode" -eq 0 ] && [ -n "${LOOP_STATE_FILE:-}" ] && [ -r "$LOOP_STATE_FILE" ]; then
  base_red_load
fi

# ── The step's base state, measured the first time this gate needs it (issue #944) ─────────────────────────────
# The measurement runs in a tree at the base, not in the tree the gate measures: a step re-run on the item's own delta
# fails exactly as it failed a moment ago, and subtracting that is the one outcome this must never have — every red
# would read as the base's. The tree is therefore one that is **clean and at the base commit**: the current tree when
# the gate is run on the base itself, otherwise the repository's main worktree, which is where the run keeps the base
# branch checked out and where a pre-flight measured before issue #944 (so the compiled step finds the build output
# the base already has, and pays a compile rather than a cold native build in a fresh checkout).
base_tree() { # → 0 and $base_tree_found when a tree at $base stands, making a detached worktree when it must
  local tree head tmp
  # The worktree it creates, when it creates one: `release_base_tree` removes it after the measurement, so a gate that
  # measures a moved base leaves no tree behind (issue #1236). It is a variable and not a second line of output: the
  # caller reads it in this shell, so a `tree=$(base_tree)` would set it in a subshell and lose it.
  base_tree_temp=""
  base_tree_found=""
  for tree in "$(git rev-parse --show-toplevel 2>/dev/null)" \
              "$(loop_main_worktree "$LOOP_ROOT" 2>/dev/null)"; do
    [ -n "$tree" ] && [ -d "$tree" ] || continue
    head=$(git -C "$tree" rev-parse HEAD 2>/dev/null) || continue
    [ "$head" = "$base" ] || continue
    [ -z "$(git -C "$tree" status --porcelain 2>/dev/null)" ] || continue
    base_tree_found="$tree"
    return 0
  done
  # Neither tree stands at the base: `main` moved while this gate ran, or its worktree carries work. A detached
  # worktree at the base is a tree at the base, and it is the one thing this needs — measured 2026-12-06, a gate whose
  # `main` had advanced between the item's start and its gate skipped the measurement entirely and left the base's red
  # with the item (`LOOP-GATE-BASERED-UNMEASURED`). It is the fallback and not the first choice: a fresh checkout has
  # no build output, so a compiled step measured here pays a cold build the main worktree would not.
  tmp="$(dirname "$LOOP_STATE_FILE")/base-red-tree"
  rm -rf "$tmp" 2>/dev/null || true
  git -C "$LOOP_ROOT" worktree add --detach "$tmp" "$base" >/dev/null 2>&1 || return 1
  base_tree_temp="$tmp"
  base_tree_found="$tmp"
  return 0
}
release_base_tree() { # remove the detached worktree `base_tree` made, when it made one
  [ -n "${base_tree_temp:-}" ] || return 0
  git -C "$LOOP_ROOT" worktree remove --force "$base_tree_temp" >/dev/null 2>&1 ||
    git -C "$LOOP_ROOT" worktree prune >/dev/null 2>&1 || true
  base_tree_temp=""
  return 0
}
# A trial merge of the base branch's current commit into a throwaway copy of the item worktree (issue #1434): a
# structural check that compares two files can pass on the item's tree and fail once the base it will merge with
# has moved. The copy is a detached worktree at HEAD, carries the item's uncommitted work, and merges the base
# branch's current commit with `--no-commit`; the gate removes it when it ends and never leaves it in the worktree
# list.
cleanup_merged_tree() {
  [ -n "${merged_tree:-}" ] || return 0
  git -C "$LOOP_ROOT" worktree remove --force "$merged_tree" >/dev/null 2>&1 ||
    git -C "$LOOP_ROOT" worktree prune >/dev/null 2>&1 || true
  rm -rf "$merged_tree" 2>/dev/null || true
  merged_tree=""
  merged_tree_ready=0
  return 0
}
prepare_merged_tree() { # → 0 when the trial merge tree is ready; merged_tree_error names a refusal
  local item_head patch f
  merged_tree_error=""
  if [ "${merged_tree_ready:-0}" -eq 1 ]; then return 0; fi
  [ -n "${merged_base:-}" ] || merged_base="$base"
  merged_tree="$gate_tmp/merged-tree"
  item_head=$(git rev-parse --verify --quiet 'HEAD^{commit}' 2>/dev/null) || {
    merged_tree_error="the item's HEAD could not be resolved"
    cleanup_merged_tree
    return 1
  }
  rm -rf "$merged_tree" 2>/dev/null || true
  git -C "$LOOP_ROOT" worktree add --detach --force "$merged_tree" "$item_head" >/dev/null 2>&1 || {
    merged_tree_error="a detached worktree at the item's HEAD could not be created"
    cleanup_merged_tree
    return 1
  }
  patch="$gate_tmp/merged-item.patch"
  if ! git -C "$LOOP_ROOT" diff --binary HEAD > "$patch" 2>/dev/null; then
    merged_tree_error="the item's uncommitted changes could not be read"
    cleanup_merged_tree
    return 1
  fi
  if [ -s "$patch" ] && ! git -C "$merged_tree" apply --binary "$patch" >/dev/null 2>&1; then
    merged_tree_error="the item's uncommitted changes could not be applied to the trial merge tree"
    cleanup_merged_tree
    return 1
  fi
  while IFS= read -r -d '' f; do
    mkdir -p "$merged_tree/$(dirname "$f")" 2>/dev/null || true
    cp -a "$LOOP_ROOT/$f" "$merged_tree/$f" 2>/dev/null || true
  done < <(git -C "$LOOP_ROOT" ls-files --others --exclude-standard -z 2>/dev/null || true)
  if ! git -C "$merged_tree" -c user.name=loop -c user.email=loop@localhost \
      merge --no-commit --no-ff "$merged_base" >/dev/null 2>&1; then
    git -C "$merged_tree" merge --abort >/dev/null 2>&1 || true
    merged_tree_error="the trial merge of ${merged_base:0:12} into the item conflicts"
    cleanup_merged_tree
    return 1
  fi
  merged_tree_ready=1
  return 0
}
# The record is written from the measurement's own output, and `state.sh base-red-step` merges it: the record a run
# already holds stays, one step wider, and `run.baseRedBase` names the commit this measurement was taken on. A step the
# base is green at records nothing (its absence is what the gate already reads as "the base carried no red here"), and
# a measurement that could not be taken, could not be read or could not be written leaves the step's red with the item.
measure_step_base() { # <command> → 0 when the run's record now holds this step's base state
  local cmd=$1 tree dir log status recorded
  local cache="" cached=""
  [ "$base_red_mode" -eq 0 ] || return 1
  [ "$base_red_on" -eq 1 ] || return 1
  [ -n "${LOOP_STATE_FILE:-}" ] && [ -f "$LOOP_STATE_FILE" ] || return 1
  # A step this run already paid for is not paid twice (issue #1290): the record `base-red-step` writes is an answer,
  # and a measurement that overran or was ended with its round gave none — so the attempt is noted before the child
  # starts, and a gate that finds the note measures nothing and says so.
  # A base that has already been measured is not measured again (issue #1333): the record is a file per (step, base),
  # beside the state, because `init` replaces `run.json` at every start and the whole cost of this is that the *next*
  # run pays it. The verdict is the measurement's own JSON — the cases the step has red at that commit — and the base
  # is in the key, so a base that moved cannot answer from a measurement of its predecessor.
  dir=$(dirname "$LOOP_STATE_FILE")
  cache="$dir/base-red-cache/$(printf '%s' "$cmd" | tr -c 'A-Za-z0-9._-' '_')-${base}.json"
  if [ -s "$cache" ]; then
    cached=$(cat "$cache" 2>/dev/null || true)
    if printf '%s' "$cached" | jq -e --arg c "$cmd" '.cases | type == "object" and has($c)' >/dev/null 2>&1; then
      base_red_json=$(printf '%s' "$cached" | jq -c '.cases' 2>/dev/null || true)
      base_red_line_json=$(printf '%s' "$cached" | jq -c '.lines // {}' 2>/dev/null || true)
      say "LOOP-GATE-BASERED-CACHED:$cmd — this step's base state on ${base:0:12} was measured already, so it is read from $cache rather than paid for again"
      return 0
    fi
  fi
  if [ "$(loop_state get run.baseRedTried 2>/dev/null | jq -r --arg c "$cmd" '.[$c] // ""' 2>/dev/null || true)" = "$base" ]; then
    say "LOOP-GATE-BASERED-PAID:$cmd — this run already measured this step on ${base:0:12} or tried to, so it is not measured again; its red stays with the item"
    return 1
  fi
  if ! base_tree; then
    say "LOOP-GATE-BASERED-UNMEASURED:$cmd — no clean tree at ${base:0:12} to measure it in, so its red stays with the item"
    return 1
  fi
  tree="$base_tree_found"
  dir=$(dirname "$LOOP_STATE_FILE")
  log="$dir/base-red.log"
  mkdir -p "$dir" 2>/dev/null || true
  say "LOOP-GATE-BASERED-MEASURE:$cmd — measuring this step on ${base:0:12} in $tree; its output joins $log"
  status=0
  # The profile is the one this gate read, passed explicitly: the step list that named the command is what makes the
  # measured command byte-identical to the one the gate ran, and a child that resolved a different profile would
  # measure a step of another rule. Its own steps run with the measurement switched off (`--base-red` above), so no
  # run is started inside one.
  loop_state base-red-attempt --step "$cmd" --base "$base" >/dev/null 2>&1 || true
  # The measurement is a job of the gate's own, in a group of its own (issue #1288): a suite run reparented to the user
  # manager keeps a core and the worktree long after the round that started it is gone, and a stop that ends the gate
  # leaves it standing. Held here, the exit trap below ends it with the gate.
  set -m
  ( cd "$tree" && LOOP_CONF="$LOOP_CONF_PATH" bash "$here/gate.sh" --base-red --step "$cmd" --base "$base" ) \
    > "$log.step" 2>&1 &
  base_red_pid=$!
  set +m
  wait "$base_red_pid" || status=$?
  base_red_pid=""
  # 0 is a base the step is green at and 1 is one it carries red at: both are a measurement. Any other status is a
  # measurement that did not run, and a record written from it would claim a base state nothing measured.
  case "$status" in
    0|1) ;;
    *)
      say "LOOP-GATE-BASERED-UNMEASURED:$cmd — the measurement could not be taken (exit $status), so its red stays with the item"
      ;;
  esac
  if [ "$status" = 0 ] || [ "$status" = 1 ]; then
    recorded=$(loop_state base-red-step --step "$cmd" --from "$log.step" --base "$base" 2>&1) || {
      say "LOOP-GATE-BASERED-UNMEASURED:$cmd — the measurement could not be written into the run's record, so its red stays with the item"
      [ -z "$recorded" ] || say "$recorded"
      status=2
    }
  fi
  # Kept either way: the output is what a reader attributes the measurement from, and a run whose record write failed
  # is the one whose log is read by hand.
  {
    printf '\n# %s — %s on %s, gate exit %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$cmd" "${base:0:12}" "$status"
    cat "$log.step" 2>/dev/null || true
  } >> "$log" 2>/dev/null || true
  rm -f "$log.step" 2>/dev/null || true
  [ "$status" = 0 ] || [ "$status" = 1 ] || { release_base_tree; return 1; }
  release_base_tree
  base_red_load
  [ -z "$recorded" ] || say "$recorded"
  # …and it is kept for the next run, which is where the saving is (issue #1333).
  if [ -n "$cache" ] && printf '%s' "$base_red_json" | jq -e --arg c "$cmd" 'type == "object" and has($c)' >/dev/null 2>&1; then
    mkdir -p "$(dirname "$cache")" 2>/dev/null || true
    [ -n "$base_red_line_json" ] || base_red_line_json='{}'
    printf '%s' "$base_red_json" | jq -c --argjson l "$base_red_line_json" '{cases: ., lines: $l}' > "$cache" 2>/dev/null ||
      say "LOOP-GATE-BASERED-UNCACHED:$cmd — the measurement stands in the run's record and could not be kept in $cache"
  fi
  return 0
}
if [ "$base_red_mode" -eq 1 ]; then
  say "LOOP-BASERED: measuring the profile's ${#owed_cmd[@]} step(s) on ${base:-the tree as it stands} — this pre-flight writes no tally"
fi

# One slot per running step: its command, its process, its output, its completion record, its clock, and the four
# facts a reader needs beside the status — whether the bound ended it, whether its bytes already reached the console,
# whether this wave already named it as a step that is stopped rather than running, and when its group was last
# looked at for that (issue #948).
st_cmd=(); st_pid=(); st_stream=(); st_status=(); st_started=(); st_ended=(); st_overran=(); st_announced=(); st_followed=()
st_named_stopped=(); st_state_at=(); st_dir=(); st_prefail_msg=()

# ── the environment a step is measured in (issue #980) ─────────────────────────────────────────────────────────
# A step is a project command, never a child of the item's session: the facts `tools/pi-child-events.sh` hands a
# *child* — the result bound, its arm and the age a result leaves a request after, the session's name, its trim record
# and its repeat ledger — the item's event stream, and this gate's own base-red switch are not the measured command's
# business, and are removed from its environment here. The class is closed at those nine names: `run.sh` also exports
# the run's `LOOP_STATE_FILE` and `LOOP_WORKTREE` to a child, and they stay — dropping them is a second change, with its
# own measurement of what a nested gate a step starts may write into the run's record.
#
# Measured 2026-11-21, and this is why the removal is a rule rather than a courtesy: a step that runs the loop's own
# suite inherits whichever session started the gate, and the suite's cases read those facts instead of their own. On
# the leg `tools/loop/tests/loop-selftest.sh --from-git {base}` the base tree ran with the item's ledger, so a read the
# case makes at `items/816/gate.log` came back as `LOOP-ALREADY-READ` (211 characters where 6 000 arrive when the name
# is not handed over), and with `LOOP_BASE_RED=off` in its environment the nested gate inside
# `gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt` could not measure the base state the case asserts it measured
# (`expected '0', got '1'`). Both are the same defect — the gate measured a command in the gate's own session — and it
# made the whole leg red at every base the run recorded, all six in `.pi/issue-loop/base-red.log`, 859–944 s each (#980):
# one leg that no clean tree is green at. `LOOP_CHILD_EVENTS` is cleared with them: the stream is the item's child's,
# and a step that wrote into it would put its own lines in the record a later reader attributes the item by.
item_session_vars=(LOOP_TOOL_RESULT_MAX_CHARS LOOP_TOOL_RESULT_AGE_TURNS LOOP_BATCH_NUDGE_TURNS LOOP_REPEAT_READ LOOP_REPEAT_READ_REFUSALS \
  LOOP_CHILD_SESSION \
  LOOP_TOOL_RESULT_TRIM_RECORD LOOP_TOOL_RESULT_LEDGER LOOP_CHILD_EVENTS LOOP_BASE_RED \
  LOOP_SLOT LOOP_SLOT_CATEGORIES)

start_step() { # <slot> <command> → the step is running, its own files written and its own clock started
  local i=$1 cmd=$2 stream status_file dir prefail
  dir=${st_dir[i]:-}
  prefail=${st_prefail_msg[i]:-}
  st_cmd[i]=$cmd
  stream="$gate_tmp/step-$i.out"
  status_file="$gate_tmp/step-$i.status"
  st_stream[i]=$stream
  st_status[i]=$status_file
  st_started[i]=$SECONDS
  st_ended[i]=0
  st_overran[i]=0
  st_announced[i]=0
  st_followed[i]=0
  rm -f "$status_file"
  # `set -m` on the one command that starts the step, immediately undone: a background job of a shell with job
  # control is its own process group, which is what gives the bound a handle on everything the step started — a suite
  # leaves its own watchers and workers behind, and those are the processes that held the gate open. Two steps of a
  # wave are two groups, so a step that reaches its bound is ended without ending its neighbours.
  #
  # The step's stdin is the empty device, never the gate's (issue #947). Every step inherited whatever the gate
  # inherited — a terminal, for a run started from a shell — and the group `set -m` gives it is a *background* group
  # there, so a read from it raises `SIGTTIN` and stops the child: measured 2026-11-16, the pre-flight's base-red step
  # was found in state `T` with its whole subtree, `kill -CONT` twice and `stty -tostop` did not resume it, and the
  # step was ended by its bound 30 minutes later — 75 minutes of a 600-minute budget, with the run looking like a slow
  # step because a stopped child prints nothing.
  set -m
  ( unset "${item_session_vars[@]}"
    if [ -n "$prefail" ]; then
      printf '%s\n' "$prefail"
      printf '1\n' > "$status_file"
      exit 0
    fi
    if [ -n "$dir" ] && ! cd "$dir"; then
      printf '1\n' > "$status_file"
      exit 0
    fi
    $cmd; printf '%s\n' "$?" > "$status_file" ) >"$stream" 2>&1 < /dev/null &
  st_pid[i]=$!
  set +m
}
# Whether a step is stopped rather than slow, from `/proc`: the poll cannot ask the leader alone, because a step is a
# subshell whose command is a child of it — the 2026-11-16 freeze was found in state `T` with its whole subtree. So the
# group is scanned, one builtin `read` per entry and no fork; only `T` counts, because a `Z` member is the ordinary
# churn of a step that is running and a step that is gone is the bound's business. Once a second rather than once a
# look: a state that changes does not need the poll's 0.1 s resolution (issue #948).
proc_group_stopped() { # <pgid> → `stopped` is `T` when a member of that group is stopped, empty otherwise
  local pgid=$1 d line rest
  stopped=""
  for d in /proc/[0-9]*; do
    { read -r line < "$d/stat"; } 2>/dev/null || continue
    case "$line" in
      *') '*) rest=${line##*') '} ;;
      *) continue ;;
    esac
    set -- $rest   # state, ppid, pgrp … — the third field is the group that owns the entry
    [ "$#" -ge 3 ] || continue
    [ "$3" = "$pgid" ] || continue
    case "$1" in
      T|t) stopped=T; return 0 ;;
    esac
  done
}

# One wave: the steps are started together, each is ended at its own bound, and the wave is over when every slot has
# written its own record or been ended (issue #801). One poll loop over the slots rather than one loop per step keeps
# a wave of four at the cost of a wave of one.
wave_wait() { # <slot> … → every step has ended, or was ended at its own bound
  local slot stream follow_stop follow="" done_all stopped
  # A wave of one keeps the follower (issue #269): one writer, so nothing can interleave with it and the console reads
  # the suite's lines while the suite runs. A wave of several does not stream: two writers on one console interleave
  # their bytes, and a failing case would belong to the step that happened to print next — the log's
  # `gate: <cmd>` … `— <n>s` block is what a reader, and `tools/gate-attribute.sh`, attribute a failure from. Those
  # steps are read from their own files, whole, under their own header, when the wave has drained.
  if [ "$#" -eq 1 ] && [ "$quiet" -eq 0 ]; then
    slot=$1
    stream=${st_stream[slot]}
    follow_stop="$stream.stop"
    follow_stream "$stream" "$follow_stop" &
    follow=$!
    st_followed[slot]=1
  fi
  # The bound is a whole-second clock like the run's own two, read once per look against `SECONDS`, the shell's own
  # integer counter: a `date` per 0.1 s look would spend on forks what the granularity buys back (issue #259).
  while :; do
    done_all=1
    for slot in "$@"; do
      # A step's own clock stops where the step ended, not where the wave drained (issue #801): a step that finished
      # first inside a slow wave cost what it cost, and a number that carried its neighbours' wait would be a cost
      # nobody spent. One look of the poll sets it.
      if [ -e "${st_status[slot]}" ]; then
        [ "${st_ended[slot]}" -ne 0 ] || st_ended[slot]=$SECONDS
        continue
      fi
      if [ "${st_overran[slot]}" -eq 1 ]; then
        [ "${st_ended[slot]}" -ne 0 ] || st_ended[slot]=$SECONDS
        continue
      fi
      if [ $((SECONDS - st_started[slot])) -ge "$step_max" ]; then
        st_overran[slot]=1
        st_ended[slot]=$SECONDS
        loop_end_group "${st_pid[slot]}"
        continue
      fi
      # A step that is stopped rather than slow satisfies none of the three arms above until its bound: it wrote no
      # status file, it has not overrun, and its clock is short of `step_max` — so without this look the wave is silent
      # for up to `step_max` seconds and the run is indistinguishable from one watching a slow step (issue #948: thirty
      # silent minutes of a base-red gate, ending in an overrun no case backed). One line per step names it; the bound
      # still ends it, because the bound is the only authority over a step's clock.
      if [ "${st_named_stopped[slot]:-0}" -eq 0 ] && [ $((SECONDS - ${st_state_at[slot]:-0})) -ge 1 ]; then
        st_state_at[slot]=$SECONDS
        proc_group_stopped "${st_pid[slot]}"
        if [ -n "$stopped" ]; then
          st_named_stopped[slot]=1
          say "gate: ${st_cmd[slot]} — the step is stopped, not running (state $stopped); the bound at ${step_max}s is the only thing that will end it"
        fi
      fi
      done_all=0
    done
    [ "$done_all" -eq 1 ] && break
    sleep 0.1
  done
  if [ -n "$follow" ]; then
    : > "$follow_stop"
    wait "$follow" 2>/dev/null
    rm -f "$follow_stop"
  fi
}

# One step's record: its console block, its summary, its tally and its contribution to the gate's totals, all read
# from the file this step wrote (issue #801). The wave has drained first, so the steps are recorded in the profile's
# order whatever order they ended in — which is what keeps a serial gate's log and its numbers the same bytes.
finish_step() { # <slot> → the step's block on the console and its numbers in the gate's totals
  local slot=$1 cmd stream status_file out n m f err rc took t0 name
  cmd=${st_cmd[slot]}
  stream=${st_stream[slot]}
  status_file=${st_status[slot]}
  # A step the bound answered names itself, in the stream the tally and the console are both read from (issue #311):
  # "the gate never returned" cannot say which suite overran, and the tally's last lines are where a reader looks.
  if [ "${st_overran[slot]}" -eq 1 ]; then
    printf 'LOOP-GATE-STEP: %s exceeded %s s — the gate ended it and everything it started\n' "$cmd" "$step_max" >> "$stream"
  fi
  # Nothing is left to a bare `wait`, the same rule the run's own cap follows: a step still standing after its own
  # record, or after the bound ended its group, is ended by pid.
  if kill -0 "${st_pid[slot]}" 2>/dev/null; then loop_end_pid "${st_pid[slot]}"; fi
  if [ "${st_overran[slot]}" -eq 1 ]; then
    rc=124
  else
    rc=$(cat "$status_file" 2>/dev/null || printf '1')
    case "$rc" in ''|*[!0-9]*) rc=1 ;; esac
  fi
  out=$(cat "$stream")
  t0=${st_started[slot]}
  took=$((st_ended[slot] - t0))
  [ "$took" -ge 0 ] || took=0
  # A step of a wave prints its block whole and header first, so its output is its own between its own header and its
  # own duration line — the shape `tools/gate-attribute.sh` reads a failure and its step from.
  if [ "${st_announced[slot]}" -eq 0 ]; then say "gate: $cmd"; fi
  if [ -n "$out" ]; then
    log_line "$out"
    if [ "${st_followed[slot]}" -eq 0 ] && [ "$quiet" -eq 0 ]; then printf '%s\n' "$out"; fi
  fi
  if [ "${st_overran[slot]}" -eq 1 ]; then
    say "gate: $cmd — ${took}s — the step overran its bound of ${step_max}s and was ended"
  else
    say "gate: $cmd — ${took}s"
  fi
  ran_entries="${ran_entries}${ran_entries:+, }$cmd ${took}s"
  step_red=0
  [ "$rc" -eq 0 ] || step_red=1
  # The suite's own summary line: `<name>: all N cases passed` or `<name>: M of N cases failed`.
  n=$(printf '%s\n' "$out" | sed -n 's/.*all \([0-9][0-9]*\) cases passed.*/\1/p' | tail -1)
  if [ -z "$n" ]; then
    m=$(printf '%s\n' "$out" | sed -n 's/.*: \([0-9][0-9]*\) of \([0-9][0-9]*\) cases failed.*/\2/p' | tail -1)
    n="${m:-}"
  fi
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  f=0
  [ "$rc" -eq 0 ] || f=$(printf '%s\n' "$out" | sed -n 's/.*: \([0-9][0-9]*\) of [0-9][0-9]* cases failed.*/\1/p' | tail -1)
  case "$f" in ''|*[!0-9]*) f=0 ;; esac
  # A step that names its failing tests reports them, and no summary shape carries that count for it (issue #916).
  # A JVM test task prints its `<task> FAILED`, one `<class> > <case> FAILED` per failing test and the
  # `AssertionError` that ended it, and never the `<name>: M of N cases failed` line this tree's own shell suites
  # print — so a change that broke two tests was tallied `failures=0 errors=2`, and the run read "my change broke a
  # test" as "the JVM fell over". The per-test line is a case the task named (the task's own line begins with `>`,
  # which is what keeps that header from being read as one) — and it is the one reading taken here: the throwable a
  # case failed on is not a case, so a step that named no per-test line keeps #268's error, `n` staying the case
  # count the suite reported, which is none of them here. A second arm once counted any `AssertionError` text as a
  # failing case, and it tallied a step that named nothing as one failure; it is retired (issue #916, case
  # `gate#aLoneAssertionErrorIsNotACase`, record `916.2`).
  if [ "$rc" -ne 0 ] && [ "$f" -eq 0 ] && [ "${st_overran[slot]}" -eq 0 ]; then
    f=$(printf '%s\n' "$out" | grep -c '^[^[:space:]>][^>]* > .* FAILED[[:space:]]*$')
  fi
  case "$f" in ''|*[!0-9]*) f=0 ;; esac
  # A failed suite's *absence of a summary* is not a failing case: `n` and `f` stay the suite's own numbers, and the
  # failure is kept apart as an error. Measured 2026-10-23 (issue #268): a compiled step that died at configuration
  # (`BUILD FAILED in 21s`, no test task reached its action) was tallied `tests="1" failures="1"`, because the
  # former `n=1`/`f=1` fallbacks stated a case and a failure the suite never reported — a tally meant to prove what
  # ran became evidence that something did.
  err=0
  [ "$rc" -eq 0 ] || [ "$f" -gt 0 ] || err=1
  cases=$((cases + n))
  failures=$((failures + f))
  errors=$((errors + err))
  # One tally per suite, under the directory the profile names (`*test-results*`, so the run's own check finds
  # it) and only when it names one: the engine may hold no project path, and the portability check is what says so.
  if [ -n "$tally_root" ]; then
    mkdir -p "$tally_root" 2>/dev/null || true
    # The name is the command, and a tally's name is never a dotfile: the profile's compiled command is the `./`-form
    # a program in the project root needs, and that leading `.` survived sanitising into `._<name>.xml`, so a plain
    # `ls` printed five files where the directory held six and the pattern a reader globs missed the one tally that
    # records the build — the round-3 reviewer of #273 read that copy as short and refused a round on a tally that
    # was present (measured 2026-10-23, issue #278).
    name=$(printf '%s' "${cmd#./}" | tr '/ ' '__' | cut -c1-80)
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<testsuite name="%s" tests="%s" failures="%s" errors="%s" time="%s" run="%s">\n  <system-out>%s</system-out>\n</testsuite>\n' \
      "$cmd" "$n" "$f" "$err" "$took" "${tally_owner%% *}" \
      "$(printf '%s' "$out" | tail -3 | tr '\n' ' ' | cut -c1-400)" \
      > "$tally_root/$name.xml" 2>/dev/null || true
  fi
  # The red the run's base already carried is not this delta's (issue #921), and it is subtracted as pairs, never as a
  # step: a case the step failed on the base and fails again leaves the tally, a case it fails only now stays, and the
  # step is a carrier — green — only when nothing of its red is left. A step that fails without naming a case is the
  # base's only when the base named none there either. The console names the pairs that left, so a green gate that
  # carried a red reads as one, and the tally keeps the step's own measurement either way.
  base_red_taken=0
  if [ "$step_red" -eq 1 ]; then
    now_cases=$(failing_cases "$out")
    if [ "$base_red_mode" -eq 1 ]; then
      say "LOOP-BASERED-STEP:${cmd}|$((f + err))"
      while IFS= read -r case_name; do
        [ -n "$case_name" ] || continue
        say "LOOP-BASERED-CASE:${cmd}|${case_name}"
      done <<< "$now_cases"
      # A red that names no case is compared by the line it failed on: no case name is available to pair it, and the
      # count the step reports is one for every unnamed red (issue #1391).
      [ -n "$now_cases" ] || say "LOOP-BASERED-LINE:${cmd}|$(first_error_line "$out")"
    else
      # The step's base state is measured here, the first time a gate needs it (issue #944): only a step that is red
      # needs it, so a night whose steps are green measures nothing, and the run pays for a step's measurement only in
      # the item whose gate hit it. A step the record already holds costs one `jq` and no step at all.
      if [ -n "$base_red_json" ] && base_red_had "$cmd"; then :; else measure_step_base "$cmd" || true; fi
      if [ -n "$base_red_json" ] && base_red_had "$cmd"; then
        step_base_red=$(base_red_of "$cmd")
        now_count=$(printf '%s\n' "$now_cases" | grep -c . || true)
        case "$now_count" in ''|*[!0-9]*) now_count=0 ;; esac
        shared=$(shared_cases "$now_cases" "$step_base_red")
        shared_count=$(printf '%s\n' "$shared" | grep -c . || true)
        case "$shared_count" in ''|*[!0-9]*) shared_count=0 ;; esac
        subtracted=0
        if [ "$now_count" -eq 0 ]; then
          # The step names no case and the base named none either: the red is the base's own only when it quotes the
          # same line, so a step that fails on something the base did not is charged to the item (issue #1391).
          now_line=$(first_error_line "$out")
          base_line=$(base_red_line_of "$cmd")
          if [ -n "$now_line" ] && [ "$now_line" = "$base_line" ]; then
            base_red_taken=1
            errors=$((errors - err))
            subtracted=$((f + err))
          else
            say "LOOP-GATE-BASERED-UNNAMED:$cmd — this step fails without naming a case and the base's unnamed red at it quotes another line, so its red stays with the item"
          fi
        elif [ "$shared_count" -gt 0 ]; then
          failures=$((failures - shared_count))
          subtracted=$shared_count
          [ "$shared_count" -eq "$now_count" ] && base_red_taken=1
        fi
        if [ "$subtracted" -gt 0 ]; then
          base_red_named="${base_red_named}${base_red_named:+, }${cmd}:${subtracted}"
          base_red_used_args+=(--step "$cmd" --count "$subtracted")
          say "LOOP-GATE-BASERED:${cmd}:${subtracted}"
        fi
      fi
    fi
  fi
  [ "$base_red_taken" -eq 0 ] || step_red=0
  [ "$step_red" -eq 0 ] || failed_suites="$failed_suites $cmd"
}

run_wave() { # <slot> … → the steps started together, waited for, then each recorded in the profile's order
  local slot
  for slot in "$@"; do start_step "$slot" "${owed_cmd[slot]}"; done
  if [ "$#" -eq 1 ]; then
    # A wave of one is announced before it runs, which is where the console carried the header before (issue #269).
    say "gate: ${owed_cmd[$1]}"
    st_announced[$1]=1
  else
    say "gate-pool: $# steps start together — at most ${pool_jobs} in flight"
  fi
  wave_wait "$@"
  for slot in "$@"; do finish_step "$slot"; done
}

# A structural step whose subject is two files compared with each other is measured over the merge the request will
# build, never the item's own tree alone (issue #1434): the profile names those commands in `LOOP_GATE_MERGED_STEPS`,
# and one trial merge of the base branch's current commit into a throwaway copy of the item worktree holds them.
run_merged_wave() { # <slot> → one step measured over a trial merge of the moved base
  local slot=$1 cmd="${owed_cmd[$1]}"
  say "LOOP-GATE-MERGE: $cmd"
  if prepare_merged_tree; then
    st_dir[slot]="$merged_tree"
  else
    st_prefail_msg[slot]="LOOP-GATE-MERGE-FAILED: $cmd — ${merged_tree_error:-the trial merge tree could not be prepared}"
  fi
  run_wave "$slot"
}

# The owed list is walked in the order the profile gave it, and the kind of the list that owed a step decides the
# wave: a first step and the build run alone, and a run of adjacent suites runs up to `LOOP_GATE_POOL_JOBS` at once.
slot_next=0
while [ "$slot_next" -lt "${#owed_cmd[@]}" ]; do
  if is_merged_step "${owed_cmd[slot_next]}"; then
    run_merged_wave "$slot_next"
    slot_next=$((slot_next + 1))
    continue
  fi
  if [ "${owed_kind[slot_next]}" != "suite" ] || [ "$pool_jobs" -le 1 ]; then
    run_wave "$slot_next"
    slot_next=$((slot_next + 1))
    continue
  fi
  wave_slots=()
  last=$slot_next
  j=$slot_next
  while [ "$j" -lt "${#owed_cmd[@]}" ] && [ "${#wave_slots[@]}" -lt "$pool_jobs" ] && [ "${owed_kind[j]}" = "suite" ] &&
    ! is_merged_step "${owed_cmd[j]}"; do
    wave_slots+=("$j")
    last=$j
    j=$((j + 1))
  done
  run_wave "${wave_slots[@]}"
  slot_next=$((last + 1))
done

# The verdict is the last line of the log as well, so a reader that only has the file still gets the numbers the
# console carried — and a `--quiet` gate writes no console at all but leaves a log a red run can be attributed from.
# A green carrier says what it carried (issue #921): the subtracted steps and their counts are part of the verdict, so
# a gate green because its base was red is not read as a gate green because nothing was wrong.
base_red_note=""
[ -z "$base_red_named" ] || base_red_note=" — base-red: $base_red_named"
# What this gate subtracted is also in the run's own record (issue #921), beside the pre-flight that recorded the red:
# the console and the log carry the line, and the state carries the pairs, so a report reads which reds were carried
# instead of charged without reading a log back. A gate typed in a tree with no run state records nothing there.
if [ "${#base_red_used_args[@]}" -gt 0 ] && [ -n "${LOOP_STATE_FILE:-}" ] && [ -f "$LOOP_STATE_FILE" ]; then
  loop_state base-red-used "${base_red_used_args[@]}" >/dev/null 2>&1 || true
fi
if [ "$base_red_mode" -eq 1 ]; then
  verdict_line=$(printf 'LOOP-BASERED: tests=%s failures=%s errors=%s (%s) — failing:%s' "$cases" "$failures" "$errors" "$ran_entries" "${failed_suites:-none}")
  printf '%s\n' "$verdict_line"
  [ -z "$failed_suites" ] || exit 1
  exit 0
fi
if [ -n "$failed_suites" ]; then
  verdict_line=$(printf 'LOOP-GATE: tests=%s failures=%s errors=%s (%s) — failing:%s%s' "$cases" "$failures" "$errors" "$ran_entries" "$failed_suites" "$base_red_note")
  log_line "$verdict_line"
  printf '%s\n' "$verdict_line"
  exit 1
fi
verdict_line=$(printf 'LOOP-GATE: tests=%s failures=%s errors=%s (%s)%s' "$cases" "$failures" "$errors" "$ran_entries" "$base_red_note")
log_line "$verdict_line"
printf '%s\n' "$verdict_line"
exit 0

