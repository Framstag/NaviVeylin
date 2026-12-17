#!/usr/bin/env bash
# The loop's self-test: the gate for the change that owns `tools/loop/**`.
#
# Every case drives the real scripts — the wrapper, the worktree, the branches, the commits, the label
# transitions and the closure — inside a throwaway git repository created per case, with the stub `gh`
# (change 1) and the stub `pi` on PATH. Nothing here needs a token, a network, a model, a device or a
# sandbox tool: git is never stubbed, because the git logic is part of what is being tested (D13).
#
# Usage: bash tools/loop/tests/loop-selftest.sh [--list] [--case <group#name|glob>] [--group <group>] [--jobs <n>]
#                                    [--shard <i/n>] [--files <path> ...] [--from-git <base>] [--case-files]
#                                    [--print-bound] [--times] [--allow-empty]
#        A run that may execute more than one case holds this tree's lock; `--list`, `--case-files` and one named
#        `--case` hold none. `--jobs` bounds how many cases run at once — the value the invocation names, else the
#        profile's `LOOP_SELFTEST_JOBS`, else the host's CPU count. Every case keeps a process group, a scratch root
#        and an output of its own, and what it left is ended before its slot is handed to the next case (issue #260).
#        `--shard <i/n>` runs the i-th of n round-robin shares of the selection — the axis a selection wider than one
#        runner is cut on, so the cases of a group are paid by several runners at once rather than by one.
# Exit:  0 every case passed (or there are no cases), 1 a case failed, 2 the environment is unusable — including a
#        second suite in this tree (issue #295) and a bash without `wait -n`, which is the pool's reaper.
set -uo pipefail

root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel 2>/dev/null) || root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)

# Milliseconds since the epoch, for the report this run makes of its own cost (issue #782). `date`'s sub-second field
# is a GNU extension, so a host whose `date` prints something else answers in whole seconds — a coarse figure rather
# than a wrong one.
now_ms() {
  local t
  t=$(date +%s%3N 2>/dev/null)
  case "$t" in
    ''|*[!0-9]*) t=$(( $(date +%s) * 1000 )) ;;
  esac
  printf '%s' "$t"
}

# A figure is printed in seconds with two decimals, from the milliseconds it was measured in: one shape for a case, a
# group and the selection, so a reader compares the lines without converting them (issue #782).
case_figure() { # <milliseconds> → e.g. 1.03
  printf '%s.%02d' $(( $1 / 1000 )) $(( ($1 % 1000) / 10 ))
}

# A case is named `<group>#<name>`, and the selection is a filter over that name: `--case` takes a name and,
# because a name may carry a glob, a pattern; `--group` takes the group alone. Both may be given at once, and
# then both have to hold, beside a file set (`--files`, or `--from-git`) that no case is owed for when its
# declaration does not name it. A filter that names nothing is a refusal (exit 2) and never a suite that selected
# no case and reported success — the rule `tools/loop/tests/loop-mutations.sh` already applies to a file filter.
#
# `--allow-empty` is the caller that has said which question it is asking: a CI step handed a real delta expects an
# empty intersection, because most paths in this repository are declared by no case. With the flag the same file set
# runs nothing, prints `LOOP-SELFTEST: no case declares the delta` beside the file set it read and the declared set it
# selected against, and exits 0, so the step is a skip that carries its line rather than a red one. It states
# emptiness and nothing else: a path the tree does not hold, and a file set no case declares given *without* the
# flag, are the refusal they are today, because a caller that has not declared that it expects emptiness cannot be
# told by this driver that emptiness is what it found.
#
# The file set is why the suite has a seventh of its usual cost available: a delta that touches one engine script
# owes the cases that declare it, not 190 cases (issue #276 — a two-file delta paid 723 s). The full set is still
# owed before a change that owns `tools/loop/**` is archived: a case reaches behaviour through the scripts they
# call, and only a hand-run of the whole set covers that.
#
# A cases file is read by its own hunks and not by its name (issue #917), and that holds for every file the profile's
# set names (issue #1123): it is a core file, so a delta that added two cases owed the whole set — 853 s (#890) and
# 883 s (#861) of a gate whose other legs are seconds. A hunk inside one `case_<group>_<name>() {` … `^}` span owes
# that case, and a hunk no case body holds (a shared helper, the top level) still owes the whole set; the mapping
# reads the base's own text and the working tree's, so the narrowing is the delta's, not a token the change declares.
list_only=0
only_case=""
only_group=""
# The cost tier a caller selects (issue #1401). A group is *slow* when its cases assert a wait — a heartbeat, a
# deadline, a poll, a child's end — and costs what the wait costs. The project declares those groups
# (`LOOP_CASE_SLOW_GROUPS`); this selects the side: `fast` skips them, `slow` runs only them, `all` (the default) is
# the suite a caller paid before this flag existed, so a project that declares no slow group is unchanged.
only_tier="all"
# The share of the selection this invocation runs, `<i>/<n>` (issue #1438's CI legs): a selection wider than one runner
# is cut round-robin over the *selected* set rather than by group, so a leg carries a fifth of every group's cases and no
# leg inherits the dearest one alone — and the cut is a filter over the declared set like every other, so a leg states
# in its own summary what it ran. Empty means the whole selection.
only_shard=""
# The file set, kept space-padded (` path path `) so a membership test is one `case` and no array expansion runs
# under `set -u`, exactly as `tools/loop/tests/loop-mutations.sh` carries its own: `--files` is repeatable and its value may
# hold several paths, so a caller can pass either shape without a rule. A path is repository-relative, never a
# basename, and a filter that names no case is a refusal rather than a suite that ran nothing and reported success.
only_files=" "
from_git=""
# A file set that names no case is a refusal unless the invocation says it expects one; see the header.
allow_empty=0
list_declared=0
# How many cases run at once: the invocation's `--jobs`, else the profile's `LOOP_SELFTEST_JOBS`, else the host's CPU
# count. Read into this variable here and resolved once the profile is sourced; only the value is checked below, so a
# refusal is a usage error and arrives before anything is started.
only_jobs=""
# `--times` asks for the per-case figure and is off by default: two callers parse the `PASS` line (the mutation
# harness and the leftovers cases), so the figure is asked for rather than always printed (issue #782).
times=0
while [ $# -gt 0 ]; do
  case "$1" in
    --list) list_only=1; shift ;;
    --case) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only_case="${2:-}"; shift 2 ;;
    --group) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only_group="${2:-}"; shift 2 ;;
    --tier) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only_tier="${2:-}"
      case "$only_tier" in fast|slow|all) ;; *) printf 'loop-selftest: --tier takes fast, slow or all, not %s\n' "$only_tier" >&2; exit 2 ;; esac; shift 2 ;;
    --files) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }
      for _wanted in ${2:-}; do only_files="$only_files$_wanted "; done; shift 2 ;;
    --from-git) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; from_git="${2:-}"; shift 2 ;;
    --allow-empty) allow_empty=1; shift ;;
    --jobs) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only_jobs="${2:-}"; shift 2 ;;
    --shard) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; only_shard="${2:-}"; shift 2 ;;
    --case-files) list_declared=1; shift ;;
    --print-bound) print_bound=1; shift ;;
    --print-pool) print_pool=1; shift ;;
    --times) times=1; shift ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    *) echo "loop-selftest: unknown argument $1" >&2; exit 2 ;;
  esac
done

# A `--jobs` value that names no worker count is refused before anything is started: a pool of zero runs nothing, and
# a suite that ran nothing and exited 0 is the one answer a selection must never give.
case "$only_jobs" in
  '') ;;
  *[!0-9]*) printf 'loop-selftest: --jobs takes a positive integer, got %s\n' "$only_jobs" >&2; exit 2 ;;
  *) [ "$only_jobs" -gt 0 ] || { printf 'loop-selftest: --jobs takes a positive integer, got %s\n' "$only_jobs" >&2; exit 2; } ;;
esac

# A shard is `<i>/<n>` and both numbers are read here, before the selection is built: a shape that names no share would
# otherwise be applied to nothing and read as a leg that ran its own fifth green. `1/1` is a shard like any other — the
# shape a caller keeps in the workflow while the legs it cuts are still one.
shard_i=0
shard_n=0
if [ -n "$only_shard" ]; then
  case "$only_shard" in
    */*) shard_i="${only_shard%%/*}"; shard_n="${only_shard#*/}" ;;
    *)
      printf 'loop-selftest: --shard takes <i>/<n>, got %s\n' "$only_shard" >&2
      exit 2 ;;
  esac
  case "$shard_i$shard_n" in
    ''|*[!0-9]*)
      printf 'loop-selftest: --shard takes two whole numbers as <i>/<n>, got %s\n' "$only_shard" >&2
      exit 2 ;;
  esac
  if [ "$shard_n" -lt 1 ]; then
    printf 'loop-selftest: --shard %s: n must be 1 or more — a selection cut into no share is no selection\n' "$only_shard" >&2
    exit 2
  fi
  if [ "$shard_i" -lt 1 ] || [ "$shard_i" -gt "$shard_n" ]; then
    printf 'loop-selftest: --shard %s: i must be between 1 and n, so every case lands in exactly one share\n' "$only_shard" >&2
    exit 2
  fi
fi

# `pgrep` is required because the attribution asks the kernel for the child's own process tree (run.sh,
# `loop_tree_pids`): a sweep over every process costs about a second, which is longer than the writer lives
# (issue #288). A host without procps must refuse the suite here rather than attribute nothing silently.
for tool in bash jq git java javac pgrep; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "loop-selftest: $tool is required" >&2
    exit 2
  }
done

# The pool below reaps with `wait -n`, which is bash 4.3: a barrier-shaped pool (wait for the whole batch) would hold
# every slot until the slowest case of the batch finished, and the `run#*` cases are the longest of the suite. A host
# whose bash is older is refused here rather than run serially under a name that says it was pooled.
if [ "${BASH_VERSINFO[0]:-0}" -lt 4 ] ||
   { [ "${BASH_VERSINFO[0]}" -eq 4 ] && [ "${BASH_VERSINFO[1]:-0}" -lt 3 ]; }; then
  echo "loop-selftest: bash 4.3 or newer is required (the pool reaps with 'wait -n'), found $BASH_VERSION" >&2
  exit 2
fi

feature=$(java -version 2>&1 | sed -n '1s/.*version "\([0-9][0-9]*\).*/\1/p')
if [ -z "$feature" ]; then
  echo "loop-selftest: could not read the JDK feature version from: $(java -version 2>&1 | head -1)" >&2
  exit 2
fi
if [ "$feature" -lt 17 ]; then
  echo "loop-selftest: JDK 17 or newer is required (the issue core is compiled with --release 17), found feature version $feature" >&2
  exit 2
fi

# The scratch tree goes under the gitignored `.pi/tmp/`, so a failed run leaves nothing in the diff.
#
# The root and the name one scratch tree carries are the loop's own definitions (`lib.sh`, `LOOP_TMP_DIR` in
# the configuration), so the trees a killed suite leaves behind are exactly the trees
# `tools/loop/loop-clean.sh` reports and removes.
# shellcheck source=tools/loop/lib.sh
source "$root/tools/loop/lib.sh"
LOOP_ROOT="$root"
export LOOP_CONF="${LOOP_CONF:-$root/tools/loop/loop.conf}"
[ -f "$LOOP_CONF" ] || {
  echo "loop-selftest: no loop configuration at $LOOP_CONF" >&2
  exit 2
}
# The pool an invocation asked for, read **before** the profile is sourced: the profile carries the project's default
# for `LOOP_SELFTEST_JOBS` (empty means "the host's CPU count"), so sourcing it would otherwise overwrite the caller's
# `LOOP_SELFTEST_JOBS=4` with nothing — measured 2026-11-04 (issue #766), where the documented escape hatch did nothing
# from the environment and only `--jobs` reached the runner. A caller's value wins over the profile's empty default and
# loses to the profile's recorded one only when the caller gave none.
caller_jobs="${LOOP_SELFTEST_JOBS:-}"
<<<<<<< HEAD
# The forge wait a case pays for a landing it does not assert, read **before** the profile is sourced for the reason the
# pool above is: `loop.conf` *assigns* this key, so a value read after that is the profile's own and the default below
# never applies — the first shape of this line (`${LOOP_PR_MERGE_WAIT_SECONDS-1}`) exported 900 and left the suite paying
# the wait it was written to remove (measured 2026-12-17).
=======
# The forge wait a case pays for a landing it does not assert, read before the profile is sourced for the reason the
# pool above is: the profile *assigns* `LOOP_PR_MERGE_WAIT_SECONDS` (900 s), so a value read after it would be the
# profile's and the suite's own default would never apply (the assignment `${VAR-1}` sees a set variable and keeps it —
# measured while fixing this, the first shape of the line below exported 900).
>>>>>>> 9b860b2a5 (fix: a suite case does not wait 900 s for a landing it does not assert (#1433))
caller_merge_wait="${LOOP_PR_MERGE_WAIT_SECONDS:-}"
# shellcheck source=tools/loop/loop.conf
source "$LOOP_CONF"
LOOP_SELFTEST_JOBS="${LOOP_SELFTEST_JOBS:-$caller_jobs}"

# A case never inherits the caller's own event stream (issue #756). `run.sh` exports `LOOP_CHILD_EVENTS` for every
# process of an item, so a suite started from a child would hand each of its cases that child's stream — and the gate
# counts the full runs of itself that were started in the session it is running in, which would make the *caller's*
# gate runs count against a case that runs the gate of its own. A case that wants a stream writes its own or passes
# one to `run.sh`, and a case that inherits the run's would be measuring the run and not the engine.
unset LOOP_CHILD_EVENTS

# A case never inherits the run's own *roots* either (issue #1009). `readRoots` (`tools/pi-trim-result.mjs`) spells a
# path under `LOOP_WORKTREE` relative to it — right for a child, which stands in that tree, and unassertable for a case
# that typed an absolute path, because the notice answers with a spelling the case never wrote. Measured 2026-11-22:
# started from inside `.pi/worktrees/loop`, `trim#aResultOlderThanTheAgeIsStubbedAndNamed` and three `repeat#…` cases
# went red on a tree whose plain run was green — item #1018's gate paid for it. `LOOP_WORKTREE_SCRATCH_PATHS` is on the
# list because the profile assigns it: it is exported again by the `source` above, so unsetting it earlier would be
# undone. `LOOP_STATE_FILE` is on the list for the same reason (issue #1066): `tools/loop/run.sh` exports it to every
# child and the record it names stands under this tree, so a case that inherited it wrote the suite's fixture items
# into the live `run.json` — the run of 2026-11-24 left `#22` and `#32` ahead of the item it worked, and the chain
# charged that item's attempt to `#22`. A case that wants a root sets it on its own command line, and
# `driver#theSuiteDoesNotInheritTheRunsRoots` holds this.
unset LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS LOOP_STATE_FILE

# How many cases run at once (issue #260, #1145). The value is the invocation's `--jobs`, else the profile's
# `LOOP_SELFTEST_JOBS`, else the count the host can carry *now* — its cores minus the load they already carry. A host
# that cannot answer is a pool of one, never a suite that runs nothing.
#
# Why the host is consulted at all (issue #1145): measured 2026-12-01, the pool was the number a caller typed and nothing
# related it to the machine. The full set takes 883 s quiet at 16 workers and 22 138 s under a load of 45–50, and on a
# loaded host the widest pool is the most flaky one — 25 `run#` cases failed at `--jobs 8` that all passed at 4. So a
# caller's number is honoured only up to what the host offers (a bigger one is refused, naming both), and the count that
# is *derived* leaves the room the host's own load already takes. `LOOP_SELFTEST_NPROC` and `LOOP_SELFTEST_LOAD1` are the
# readings a case sets to pin this, so the rule is testable without a host of a given size.
selftest_nproc() { # → the cores the host offers, 1 when it cannot answer
  local n="${LOOP_SELFTEST_NPROC:-}"
  case "$n" in
    ''|*[!0-9]*)
      n=$(nproc 2>/dev/null) || n=""
      case "$n" in ''|*[!0-9]*) n=$(getconf _NPROCESSORS_ONLN 2>/dev/null) || n="" ;; esac
      ;;
  esac
  case "$n" in ''|*[!0-9]*|0) n=1 ;; esac
  printf '%s' "$n"
}

selftest_load() { # → the whole-number load the host carries now, 0 when it cannot answer
  local l="${LOOP_SELFTEST_LOAD1:-}"
  case "$l" in
    ''|*[!0-9]*)
      l=$(awk '{ printf "%d", $1 + 0.5 }' /proc/loadavg 2>/dev/null) || l=""
      ;;
  esac
  case "$l" in ''|*[!0-9]*) l=0 ;; esac
  printf '%s' "$l"
}

selftest_workers() { # <value or nothing> → a positive worker count, or 2 with the refusal on stderr
  local typed="${1:-}" n load room
  n=$(selftest_nproc)
  case "$typed" in
    ''|*[!0-9]*) typed="" ;;
  esac
  if [ -n "$typed" ] && [ "$typed" -gt 0 ]; then
    if [ "$typed" -gt "$n" ]; then
      printf 'loop-selftest: --jobs %s is more workers than this host offers (%s cores) — a pool wider than the cores\n' "$typed" "$n" >&2
      printf 'loop-selftest: thrashes instead of running faster; name %s or fewer, or leave --jobs out and let the host decide\n' "$n" >&2
      printf 'refuse:%s' "$typed"
      return 0
    fi
    printf '%s' "$typed"
    return 0
  fi
  load=$(selftest_load)
  # Half the cores, not all of them: a case is heavier than a core — it starts engine scripts, children and a nested gate
  # of its own — and the measured width that survives a full set is half the host. 2026-12-01: 15 workers on 16 cores at
  # load 1 failed three cases (`core#aMissingCompilerIsOneRefusal`, `driver#theListIsFilteredTheSameWayASuiteRunIs`,
  # `driver#everyCaseDeclaresTheFilesItCanReach`) while 4 workers ran the same set green twice. The load takes its room
  # from the half, and two is the floor: the set is 22 138 s serially under load and the gate step's bound is 1 800 s.
  room=$(( n / 2 - load ))
  [ "$room" -ge 2 ] || room=2
  [ "$room" -le "$n" ] || room=$n
  printf '%s' "$room"
}
workers=$(selftest_workers "${only_jobs:-${LOOP_SELFTEST_JOBS:-}}")
# A pool the host cannot carry is refused before a case is started (issue #1145): the answer is `2`, the same status a
# malformed `--jobs` gets, and the two lines above it name the number typed and the number the host offers. The marker is
# a prefixed answer and not a bare number, because a pool of two is a pool like any other.
case "$workers" in
  refuse:*) exit 2 ;;
esac
# …and the pool is named only when asked, for the reason `--print-bound` is (issue #1145): `--list`'s output is parsed by
# the pipeline and by the suite's own cases, so a line a run always printed would land in a list nobody expected.
if [ "${print_pool:-0}" = 1 ]; then
  printf 'loop-selftest: pool %s of the %s core(s) this host offers (load %s)\n' \
    "$workers" "$(selftest_nproc)" "$(selftest_load)" >&2
  exit 0
fi
# How long one case may run before the suite ends it (issue #308). Whole seconds, validated like the profile's other
# bounds: empty, non-numeric or `0` is the default rather than a refused suite. Measured 2026-10-25: a case that
# never returned held a suite — and the gate behind it — for 56 minutes, and the item whose gate it was had to be
# repaired by hand afterwards. The suite's slowest case is 9–15 s and all 223 cases took 273 s the same day, so the
# default is 60× the slowest case; a case that needs more raises the key.
#
# The bound is multiplied by the pool, because it was measured on one case at a time and the cases that *wait* — for a
# child's timeout, a heartbeat interval, a report window — have their wall clock read by the scheduler, not by
# themselves. Measured 2026-11-04 (issue #766): three CI runs of one tree failed on a different case each time
# (`run#reviewBudgetIsARecordedValue`, then `run#aReviewerEndedAtItsTurnBoundIsNotARefusal` with three `report#*`
# cases), every one of them green when run alone, and `LOOP_SELFTEST_JOBS=4 bash tools/loop/tests/loop-selftest.sh` on a 16-vCPU
# host reproduced it — `FAIL run#aReviewerEndedAtItsTurnBoundIsNotARefusal (exceeded 900 s)`. A 4-vCPU runner is the
# default pool (`selftest_workers` falls back to the CPU count), so the default bound was the one shape that could not
# survive the runner it runs on. The pool is the bound's honest multiplier: each competing case can sit behind its
# peers for its own wall clock, so the pool's size is the ceiling of that wait.
case_max="${LOOP_CASE_MAX_SECONDS:-900}"
case "$case_max" in ''|*[!0-9]*|0) case_max=900 ;; esac
case_max=$((case_max * workers))
# How long a whole selection may be *projected* to cost before the suite refuses to start it (issue #1146). The
# per-case bound above ends a case that runs long; this one ends a run that has not started, because the set is the wall
# a `tools/loop/**` item pays: measured 2026-12-01 on 16 cores under load, all 597 cases were an elapsed sum of 22 138 s
# and the same set is 883 s quiet, while the gate's step bound is 1 800 s — so a step that ran the set blind outlived
# its bound and the gate was started again. Validated like the per-case bound: empty, non-numeric or `0` falls back to
# the gate's step bound, and the suite says which reading it used.
default_bound="${LOOP_GATE_STEP_MAX_SECONDS:-1800}"
case "$default_bound" in ''|*[!0-9]*|0) default_bound=1800 ;; esac
set_bound="${LOOP_SELFTEST_SET_MAX_SECONDS:-$default_bound}"
case "$set_bound" in
  ''|*[!0-9]*|0)
    set_bound="$default_bound"
    printf "loop-selftest: LOOP_SELFTEST_SET_MAX_SECONDS=%s is not a positive whole number — reading %s s (the gate's step bound)\n" \
      "${LOOP_SELFTEST_SET_MAX_SECONDS:-}" "$default_bound" >&2
    ;;
esac
# …and the pool's width is what a case's own waits are scaled by, the same multiplier and for the same reason (issue
# #949): `tools/loop/tests/loop-cases.sh`'s `stop_wait_deadline` reads it to derive how long a wait for a run the case
# signalled may take — 30 s for every case this pool starts beside that one. It is the one figure in a case's clock
# that the host's load cannot stretch, so it is exported rather than measured there.
export LOOP_SELFTEST_WORKERS="$workers"
# …and the run says which bound it applied only when asked: the line is on stderr and `--list` output is parsed by the
# pipeline and by the suite's own cases, so a run that always printed it would put a line into a list nobody expected
# (`driver#theListIsFilteredTheSameWayASuiteRunIs`). `--print-bound` is what `driver#theCaseBoundScalesWithThePool`
# reads; a run that wants it in its log passes it.
[ "${print_bound:-0}" = 1 ] && printf 'loop-selftest: %s case(s) at a time, %s s per case\n' "$workers" "$case_max" >&2
# The ceiling of whatever started this invocation (issue #692), read once here: a caller whose own per-call ceiling
# is smaller than this suite's bounds kills the call mid-run, and the item above it is left with its work
# uncommitted — measured twice on 2026-10-28 at `900000ms`, the second time 1 383 s after the child was gone (the
# tracker's own clock, issue #692). When it
# is named the suite ends itself at it, below, instead of being ended by the caller. Empty is no ceiling.
ceiling=$(loop_ceiling)
loop_tmp_resolve
mkdir -p "$LOOP_TMP_DIR" 2>/dev/null || true
# A host without space is not a case's failure (issue #1154). Two readers, one per half: the floor this run is
# refused under, read once here before any case's process group exists, and the write error a case's own failure text
# carries, so the count, the FAIL line and the exit status stop blaming a change for what the filesystem did.
selftest_free_kb() { # <path> → the free KiB the host reports under it, and nothing when it cannot answer
  df -Pk "$1" 2>/dev/null | awk 'NR == 2 { print $4 }'
}
selftest_write_error() { # <text> → 0 when the text carries a write error, 1 when it carries anything else
  case "$1" in
    *"No space left"*|*"Schreibfehler"*|*"Plattenplatz"*)
      return 0 ;;
  esac
  return 1
}
selftest_floor_refusal() { # <free kb> <floor kb> <root> → the refusal and 2 under the floor, 0 otherwise
  local free_kb="$1" floor_kb="$2" root="$3"
  case "${floor_kb:-x}" in *[!0-9]*) return 0 ;; esac
  [ "$floor_kb" -gt 0 ] || return 0
  # A reading that cannot be taken is no measurement either: a run that went ahead would report what it could not
  # write as what the change broke, so it is refused by the same status and the line names the reading, not a figure.
  case "${free_kb:-}" in
    ''|*[!0-9]*)
      printf 'loop-selftest: the free space under %s cannot be read, so LOOP_SELFTEST_DISK_FLOOR_KB=%s cannot be checked — no case of this run is run\n' \
        "$root" "$floor_kb" >&2
      return 2 ;;
  esac
  [ "$free_kb" -ge "$floor_kb" ] && return 0
  printf 'loop-selftest: %s KB free under %s is under LOOP_SELFTEST_DISK_FLOOR_KB=%s — a host that cannot hold this run\047s fixtures is not a red case of this tree, so no case of it is run\n' \
    "$free_kb" "$root" "$floor_kb" >&2
  return 2
}
selftest_environment_clause() { # <environment> → the summary's clause, and nothing when no case was the host's
  [ "${1:-0}" -gt 0 ] || return 0
  printf ' — %s of them environment (write error), not this change' "$1"
}
free_kb=$(selftest_free_kb "$LOOP_TMP_DIR")
selftest_floor_refusal "${free_kb:-}" "${LOOP_SELFTEST_DISK_FLOOR_KB:-0}" "$LOOP_TMP_DIR" || exit 2
tmp=$(mktemp -d "$LOOP_TMP_DIR/$LOOP_SELFTEST_PREFIX"XXXXXX) || {
  echo "loop-selftest: cannot create a scratch directory under $LOOP_TMP_DIR" >&2
  exit 2
}
# An interrupted suite removes its scratch tree the way a failing one does (issue #210): INT, TERM and HUP
# are trapped beside EXIT, and each leaves by `exit`, so the single removal below still runs. `SIGKILL`
# cannot be trapped — a `kill -9`ed suite *does* leave its tree behind, and that is one of the leftovers
# `tools/loop/loop-clean.sh` reports and removes after `LOOP_TMP_STALE_MINUTES`.
# An interrupted suite removes its scratch tree the way a failing one does (issue #210), and ends the case it was
# in together with every process that case started (issue #213): INT, TERM and HUP are trapped beside EXIT, and
# each leaves by `exit`, so the one `on_exit` below still runs. `SIGKILL` cannot be trapped — a `kill -9`ed suite
# *does* leave its tree, and the processes it leaves, behind; those are the leftovers `tools/loop/loop-clean.sh`
# reports and ends after `LOOP_TMP_STALE_MINUTES`.
# The slot a running case holds: its pid, the process group that pid leads, the case's name and its own directory
# under the suite's scratch root (`<dir>/tree` is the case's scratch root, `<dir>/status` how it ended, `<dir>/out`
# what it printed). A slot is free while its pid is empty, and `finish_case` empties it.
case_slot_pid=()
case_slot_pgid=()
case_slot_name=()
case_slot_dir=()
# …and the case's bound: when it started, and the watcher job that enforces it (issue #308).
case_slot_started=()
case_slot_ended=()
case_slot_watch=()
# What this run cost (issue #782): each finished case's elapsed time, and per group its case count and the time those
# cases paid. Kept beside the slots because a group has no wall clock of its own in a pool of jobs — the sum of its
# cases' own figures is the cost the group is owed for, and it is the number the summary states.
case_last_elapsed_ms=0
declare -A group_cases=()
declare -A group_ms=()
group_order=()

# One line per group this run executed, in the order the pool first started one of its cases (issue #782). A group's
# figure is the sum of its cases' own elapsed times: a pooled run has no wall clock per group, and that sum is the
# cost those cases paid for the group they were selected by.
print_group_report() {
  local g
  [ "${#group_order[@]}" -gt 0 ] || return 0
  for g in "${group_order[@]}"; do
    printf 'loop-selftest: %s %s cases %s s\n' "$g" "${group_cases[$g]:-0}" "$(case_figure "${group_ms[$g]:-0}")"
  done
}

# The figure this run paid, for its own summary line: the same shape as a group's, so the lines are read the same
# way (issue #782).
suite_figure() { case_figure $(( $(now_ms) - suite_started )); }
# The repository's lock, set only on the way through `selftest_lock_take` that took it (issue #295). Empty
# until then, and named here rather than beside the function because `on_exit` may run before that line.
selftest_lock=""
# The watcher that holds this invocation to the ceiling its caller named (issue #692), empty until the pool starts it
# and again once `on_exit` has ended it: a job of *this* shell, so an `exit` that leaves it running would leave a
# `sleep` behind to signal a pid the kernel has since handed to someone else.
ceiling_watch=""
on_exit() {
  local rc=$? slot
  trap - EXIT
  # The cases first, then their trees. Each case subshell has a process group of its own (`start_case` starts it
  # under `set -m`), so one signal per group ends the `run.sh` that case started, the stub child it waited for and
  # the `sleep` beside them — the processes that used to outlive their suite by hours, at a deleted directory.
  if [ "${#case_slot_pid[@]}" -gt 0 ]; then
    for slot in "${!case_slot_pid[@]}"; do
      [ -n "${case_slot_pid[$slot]:-}" ] || continue
      loop_end_group "${case_slot_pgid[$slot]:-}"
    done
  fi
  # …and the bound watcher each case started, which is a job of *this* shell and not a member of the case's group
  # (issue #308): a suite that takes a signal must not leave a `sleep` behind that would later end a group it no
  # longer owns. The watcher is a group of its own (`start_case` puts it there with `set -m`), and the *group* is what
  # has to be ended: `loop_end_pid` on the subshell left the `sleep` it had forked standing — one per case — which is
  # what `driver#aCeilingTheSuiteFitsInsideChangesNothing` and its mutation count (issue #692).
  if [ "${#case_slot_watch[@]}" -gt 0 ]; then
    for slot in "${!case_slot_watch[@]}"; do
      loop_end_group "${case_slot_watch[$slot]:-}"
    done
  fi
  # …and the ceiling's watcher, which is this shell's job and not a member of any case's group (issue #692): it sleeps
  # for the whole ceiling, and a suite that ended before it would otherwise leave a process whose one signal lands on
  # whatever pid its own has become. Started under `set -m` for the same reason as a case's watcher, and ended by its
  # group: ending only the subshell left the `sleep` for the whole ceiling behind, which is precisely the process the
  # clause "every watcher it started" is about.
  loop_end_group "${ceiling_watch:-}"
  ceiling_watch=""
  # …and then anything else that is still standing in the suite's own scratch root. A case that ends *normally*
  # while the `run.sh` it started is still polling leaves that run behind: it was started by the case, whose own
  # exit only ends the group the harness still remembers, and hours of suite runs left dozens of them (issue
  # #233 — 44 processes, 2 to 4.6 h old, a `sleep 1` child each, trees long deleted and `loop-clean.sh` blind to
  # them because the tree was gone). The sweep is the same test `loop-clean.sh` reports with, run before the tree
  # is removed, so a run still standing in it is named, ended and attributed to this suite.
  loop_end_pids_under "$tmp"
  # …then the write bit, before anything is removed (issue #1194): a case that clears a mode on the directory it made
  # leaves what `rm -rf` cannot empty — measured 2026-12-02, `.tmp/junit1/junit2/maps/berlin` at 0555, every entry
  # answering `Keine Berechtigung`, the suite removing nothing. The shape recurs with every case that chmods a fixture,
  # and the teardown is the one place that sees all of them.
  chmod -R u+w "$tmp" 2>/dev/null || true
  rm -rf "$tmp"
  # …and the repository's lock last, when nothing of this suite is left that a second one could be refused by.
  # Only the suite that took it releases it: the path is set on that one way through `selftest_lock_take`.
  [ -z "$selftest_lock" ] || rm -rf "$selftest_lock"
  exit "$rc"
}
trap on_exit EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# ── one suite per repository (issue #295) ───────────────────────────────────────────────────────────────
# Two suites in one repository redden different sets of cases: measured 2026-10-24, a run of 210 cases and a
# control run of the same suite from a pristine base, same host and same day, failed two triples of cases whose
# intersection was one case — and that one was another item's stable red. The victim moves between the runs, so
# the failing set of a suite depends on the other suite, and a red gate then reads as a defect in the change
# under test. What this refuses is a second *suite* in one repository, and the refusal names whose lock it found;
# that is the bound the issue states, and it is the whole of what a lock can give.
#
# The lock is a lease, not a tombstone, exactly as the loop's own run lock is (`state.sh lock`, D12): it names the
# pid that took it and the moment it did, a suite whose owner is not running any more takes it over and says so,
# and a live owner is the refusal. It stands in the scratch root this invocation resolved — so a suite in another
# repository, in another worktree of this one, or in a nested suite that resolves a root of its own, is not refused
# by it: two worktrees of one repository are one repository and two scratch roots, and the load a suite in the
# neighbouring tree puts on this one is the host's, not this lock's business.
#
# Three bounds, named rather than implied. (1) An unreadable owner is read again before it is read as "no owner",
# because the directory exists a moment before its owner file does; a lock that stays unreadable is taken over.
# (2) A stale lock is removed and re-created, so two suites that read the *same* dead owner and remove it in the
# same instant can both end up holding it — the gap between that removal and the `mkdir` is the bound, and it is the
# same shape and the same bound as the run's own lock; refusing instead of taking over would leave a repository
# blocked until a person removed the lock, which is the state the lease exists to avoid. (3) A `kill -9`ed suite
# whose pid is later reused by a long-lived process refuses this repository until that process exits; the refusal
# prints the repair. The lock is also not one of the leftovers `loop-clean.sh` reports — its glob is the
# `loop-selftest.` prefix of the scratch trees — which is why the takeover above has to recover it.
#
# An invocation that cannot run more than one case takes no lock, because it cannot be the suite the issue is
# about: `--list` and `--case-files` run no case at all, and one *named* case is one behaviour — the shape the
# mutation harness and the cases that start a nested suite use, and the shape the driver already treats as a
# single-case run when it prints no summary below. The selection decides, never a case's cost: a `--case` pattern,
# a `--group`, a `--files`/`--from-git` selection and an unfiltered run are all suites, and the gate's own
# `--from-git` run — the selection that was red on 2026-10-24 — is one of them.
is_glob() { # a filter value that carries a wildcard rather than a name
  case "$1" in *'*'*|*'?'*|*'['*) return 0 ;; esac
  return 1
}

selftest_runs_one_named_case() { # the shapes that are not a suite: a listing, and one named case
  if [ "$list_only" -eq 1 ] || [ "$list_declared" -eq 1 ]; then return 0; fi
  [ -n "$only_case" ] && ! is_glob "$only_case" || return 1
  [ -z "$only_group" ] && [ -z "$from_git" ] && [ "$only_files" = " " ]
}

selftest_lock_take() {
  local lock="$LOOP_TMP_DIR/.loop-selftest.lock" holder holder_pid attempt
  if ! mkdir "$lock" 2>/dev/null; then
    holder=""
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
      holder=$(cat "$lock/owner" 2>/dev/null || printf '')
      [ -n "$holder" ] && break
      sleep 0.1
    done
    holder_pid=${holder%% *}
    case "$holder_pid" in ''|*[!0-9]*) holder_pid=0 ;; esac
    if [ "$holder_pid" -gt 0 ] && kill -0 "$holder_pid" 2>/dev/null; then
      printf 'loop-selftest: another suite holds %s (owner %s) — one suite per repository: two suites in one repository make the failing set of each depend on the other (issue #295)\n' \
        "$lock" "$holder" >&2
      printf 'loop-selftest: wait for it, run this suite in another worktree, or remove %s if that process is not a suite\n' "$lock" >&2
      # A gate that runs this suite reads exit 2 as a refused suite, not as a failed case: it is the environment,
      # and the run that owes the gate is the one that reschedules it.
      exit 2
    fi
    # A suite ended by a signal no trap can catch leaves its lock behind, and a lock whose owner is gone must not
    # refuse every suite that follows it: the next one takes it over and says whose it was. Only a lock that still
    # carries the record this suite read is removed, and the `mkdir` below is what decides between two suites that
    # took the same dead lock over at once. The bound is the gap between that removal and that `mkdir` — the same
    # shape, and the same bound, as the run's own lock (`state.sh lock`); an advisory `flock` would close it and is
    # not a tool this suite may require of a host.
    if [ "$(cat "$lock/owner" 2>/dev/null)" != "$holder" ]; then
      printf 'loop-selftest: the lock %s changed hands while this suite read it — one suite per repository\n' "$lock" >&2
      exit 2
    fi
    rm -rf "$lock" 2>/dev/null || true
    mkdir "$lock" 2>/dev/null || {
      printf 'loop-selftest: another suite took %s while this one read it — one suite per repository\n' "$lock" >&2
      exit 2
    }
    printf 'loop-selftest: took over the lock %s: its owner %s is not running any more\n' "$lock" "${holder:-an unknown process}" >&2
  fi
  if ! printf '%s %s\n' "$$" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$lock/owner" 2>/dev/null; then
    # A lock that cannot say who holds it cannot be released by its holder, and leaving it behind would refuse the
    # next suite as a dead owner's: remove what this suite just made and refuse.
    rm -rf "$lock" 2>/dev/null || true
    printf 'loop-selftest: cannot write the owner of %s — no lock is held\n' "$lock" >&2
    exit 2
  fi
  selftest_lock="$lock"
}
selftest_runs_one_named_case || selftest_lock_take

mkdir -p "$tmp/classes"
# The two paths the compile uses are named for the driver, not `tmp`: a case may declare `local tmp` of its own (five
# do), and a `local` of that name shadows the driver's scratch directory for the function that calls `core_ensure` —
# measured in this change's first gate run, `tmp ist nicht gesetzt` out of `clean#reportsWithoutApplyAndRemovesWithIt`.
readonly selftest_classes="$tmp/classes"
readonly selftest_core_marker="$tmp/core-compiled"
readonly selftest_core_claim="$tmp/core-claim"

# The issue tooling's Java core is compiled when a case first asks for it, not before the case list is known: an
# invocation that narrowed one shell case paid a fixed second for a compile nothing used (issue #261). A case asks
# by calling `core_ensure` — `tools/loop/tests/loop-cases.sh` calls it at every place that starts the engine or the core — and
# the marker is how the case *after* it learns the classes are already there, because a case runs in a subshell of
# its own and what that subshell exports does not come back to the driver.
#
# The pool is what makes the claim necessary: two cases can ask in the same instant, and two `javac`s writing the same
# output directory is a class path neither of them can use. The claiming `mkdir` is the same shape the repository's
# lock uses, the wait is the marker (so the second asking case compiles nothing and is handed the same path), and the
# wait is bounded — a claim left by a case the kernel killed is removed after ~60 s and taken again.
#
# The marker is read in **one** place: the claim block below. A second, earlier read of it above that block was a fast
# path and nothing else — it skipped a `mkdir` the claim block would have taken and skipped again — and it left the
# invariant unfalsifiable: with both reads in place, mutating either one still made the second asking case compile
# nothing, so no record could prove the count (issue #1047, records `48.1` and `48.2`).
core_ensure() {
  local waited=0
  while ! mkdir "$selftest_core_claim" 2>/dev/null; do
    [ -f "$selftest_core_marker" ] && break
    sleep 0.05
    waited=$((waited + 1))
    [ "$waited" -lt 1200 ] || { rm -rf "$selftest_core_claim" 2>/dev/null || true; waited=0; }
  done
  if [ ! -f "$selftest_core_marker" ]; then
    javac --release 17 -d "$selftest_classes" "$root"/tools/issues/core/*.java || {
      rm -rf "$selftest_classes" "$selftest_core_claim"
      echo "loop-selftest: the issue tooling's Java core does not compile" >&2
      exit 1
    }
    : > "$selftest_core_marker"
  fi
  rm -rf "$selftest_core_claim" 2>/dev/null || true
  export ISSUES_CORE_CLASSES="$selftest_classes"
  # The loop's own core is compiled here too, beside the issue tooling's, and into the digest-keyed cache the engine
  # already uses (`tools/loop/lib.sh`, `loop_core_classes`): a case that asks for it runs the classes this driver
  # verified, and a second call — this suite's or the next run's — compiles nothing. One line, one refusal, when no
  # compiler answers, because an engine that carries the core and cannot compile it would run half of its cases and
  # report itself green. The core is read through the engine's own path, which this suite builds by
  # *linking* every engine file into a nested tree (`nested_tree`): `loop_core_digest` follows the link for exactly
  # that reason, and `core#theDigestReadsASymlinkedCore` holds it.
  # Asked for only when the engine carries a core. A fixture engine is a copy of the driver and of the shell it runs,
  # not of `tools/loop/core/` — and a driver that compiled the core of the tree it happens to sit in would refuse
  # every fixture suite with a missing compiler, for a core those cases never ask about (this change's third gate
  # run, `driver#theCoreIsCompiledOncePerSuite`). The engine's own directory is the question, not the project's:
  # `loop_core_classes` compiles `$LOOP_CORE_DIR`, so a tree without one has nothing to compile and nothing to say.
  if [ -d "$LOOP_CORE_DIR" ]; then
    LOOP_CORE_CLASSES=$(loop_core_classes) || {
      echo "loop-selftest: the loop's Java core does not compile — JDK 17 or newer (javac) is required" >&2
      exit 1
    }
    export LOOP_CORE_CLASSES
  fi
}

export LOOP_PROJECT_ROOT="$root"
# Overridable so the mutation harness can point a case at a mutated *copy* of the engine and confirm its own
# guards (`tools/loop/tests/loop-mutations.sh --engine <copy>`); the defaults are this repository.
export LOOP_ENGINE="${LOOP_ENGINE:-$root/tools/loop}"
export LOOP_ISSUES_ENGINE="$root/tools/issues"
export LOOP_FIXTURES="$root/tools/loop/tests/fixtures"
# The rolling state comment (issue #1182) is a tracker write at every transition, and a case that counts the writes it
# asked for must not be handed one it did not. Off here, on: a case that reads the roll sets `LOOP_ROLL_COMMENT=yes` in
# its own scope, and the engine's default (its profile) is what the loop itself runs with.
export LOOP_ROLL_COMMENT=no
export LOOP_ISSUE_FIXTURES="$root/tools/issues/tests/fixtures"
export LOOP_TMP="$tmp"
export GH_STUB_DIR="$LOOP_ISSUE_FIXTURES"
chmod +x "$LOOP_FIXTURES/pi" "$LOOP_ISSUE_FIXTURES/gh" 2>/dev/null || true
export PATH="$LOOP_FIXTURES:$LOOP_ISSUE_FIXTURES:$PATH"
# How long a case waits for the forge to report a landing it does not assert. The close arm re-asks the forge for
<<<<<<< HEAD
# `LOOP_PR_MERGE_WAIT_SECONDS` — 900 s in the profile — while the stub reports `mergeable: unknown`, and five cases that
# land one item were paying that wait whole: measured 2026-12-17 in this suite's own cost table,
# `clean#aConsumedChangeIsReported` 924.18 s and `state#anItemsClassSelectsTheWorkerCommand` 926.72 s, against 12.48 s
# and 26.51 s with the wait at zero — 4 623 s, 37 % of the set's 12 449 s, for a wait no case asserts. The two cases that
# read the arm's refusal already export their own value (`cases/run-4.sh`, `cases/worktree.sh`), so this is the same rule
# applied to the ones that never thought about it: one read, one ask, and a merge the stub answers at once. A case that
# ever does assert the wait sets the number it asserts, and a caller's value still wins (it is read above, before the
# profile is sourced, because the profile assigns this key).
=======
# `LOOP_PR_MERGE_WAIT_SECONDS` — 900 s in the profile — when the stub reports no checks yet, and five cases that land
# one item were paying that wait whole: measured 2026-12-17 in this suite's own cost table,
# `clean#aConsumedChangeIsReported` 924.18 s and `state#anItemsClassSelectsTheWorkerCommand` 926.72 s, against 12.48 s
# and 26.51 s with the wait at zero — 4 623 s, 37 % of the set's 12 449 s, for a wait no case asserts. The two cases
# that read the arm's refusal already export 0 for themselves (`cases/run-4.sh`, `cases/worktree.sh`), so this default
# is the same rule applied to the ones that never thought about it: one ask, and a stub that answers merges at once. A
# case that ever does assert the wait sets the number it asserts, and the caller's value still wins.
>>>>>>> 9b860b2a5 (fix: a suite case does not wait 900 s for a landing it does not assert (#1433))
export LOOP_PR_MERGE_WAIT_SECONDS="${caller_merge_wait:-1}"

# The cases files the suite sources — `LOOP_CASE_FILES`, repository-relative and space-separated, from the profile
# and read once, here and nowhere else (issue #1122). Each file is sourced in the order the value names it, and its own
# `loop_shell_cases` is read immediately after its own source: the file that answers for a row is the file that defines
# it, so a second cases file the group move (#1103) adds is a row of the suite the moment it is sourced, and never a
# second declaration of the set. The default is the one file the suite has today.
case_paths=()
case_rels=()
shell_cases=""
for case_rel in ${LOOP_CASE_FILES:-tools/loop/tests/loop-cases.sh}; do
  case_paths+=("$root/$case_rel")
  case_rels+=("$case_rel")
  # shellcheck source=tools/loop/tests/loop-cases.sh
  source "$root/$case_rel"
  rows=$(loop_shell_cases) || exit 1
  [ -n "$rows" ] || continue
  shell_cases="$shell_cases $(printf '%s' "$rows" | tr '\n' ' ')"
done
shell_cases="${shell_cases# }"
shell_cases="${shell_cases% }"

# ── the three sets that name a case, compared (issue #929) ──────────────────────────────────────────────────
# `LOOP_SHELL_CASES` *is* the declared set, so the selection list is the suite: a delta that replaces a row instead of
# inserting one leaves the case's body and its dispatch arm in place and no name any filter can reach, and every
# refusal the driver already carries is a filter *over* the declared set — so nothing goes red and the suite simply
# gets smaller. Measured 2026-11-15: branch 922's `1eddc98c` replaced `'state#aCutRecordsTheFilesItsPatchCarries'`
# with another row, its body (`tools/loop/tests/loop-cases.sh:13670`) and its arm (`:1239`) stayed, and five merges and
# every focused run by its author read green.
#
# The names are derived from the files that were just sourced, never from a second declaration of them: a body is a
# `case_<group>_<Name>() {` line, an arm is a `'<group>#<Name>') fn=case_<group>_<Name> ;;` line, and the declared set
# is what `loop_shell_cases` answered. The scan is handed every cases file the profile names (`LOOP_CASE_FILES`, issue
# #1122) and, when the tree carries one, the file a dispatch arm table of its own is read from
# (`tools/loop/tests/loop-case-index.sh`, issue #1102), so the three sets are compared once over the files the suite reads. Three shapes are not this suite's own and are not read: a cases file
# that defines no body at all dispatches by convention (`loop_run_shell_case` overridden, which is what the suite's own
# nested fixtures write), a body or an arm inside a heredoc belongs to the nested suite that heredoc writes, and the
# four `stub#owns*` bodies are inside a nested fixture's own quoted `LOOP_SHELL_CASES` string, so they are exempt by
# name. A file with bodies but no arm table is held only to the bodies and the rows, and a scan whose files carry no
# arm at all is that same tree: the bodies-only comparison is taken only when no scanned file carries an arm.
# `driver#aCaseWithNoSelectionRowIsRefused` is the case that holds the refusal to a cases file whose row was replaced,
# and `driver#anArmTableInASecondFileIsCompared` is the case that holds the scan to the second file the arms moved to.
# The set the suite sourced, not one path: a cases file the profile names second is a file whose bodies and rows are
# part of the comparison, where a scan over one hard-wired path left every row it declares held to nothing (#1122).
case_scan_files=("${case_paths[@]}")
# A path the tree does not have cannot be handed to awk — it exits 2 on a file it cannot open — so the arm table's
# own file is added only once the tree carries it (issue #1102's split is what writes it).
if [ -f "$root/tools/loop/tests/loop-case-index.sh" ]; then
  case_scan_files+=("$root/tools/loop/tests/loop-case-index.sh")
fi
registration=$(awk -v declared="$shell_cases" -v q="'" '
  BEGIN { n = split(declared, d, " "); for (i = 1; i <= n; i++) selected[d[i]] = 1 }
  {
    if (hd != "") { if ($0 == hd) hd = ""; next }
    if ((p = index($0, "<<")) > 0) {
      rest = substr($0, p + 2); sub(/^-/, "", rest)
      if (substr(rest, 1, 1) == q || substr(rest, 1, 1) == "\"") rest = substr(rest, 2)
      if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) { hd = substr(rest, 1, RLENGTH); next }
    }
    if ($0 ~ /^case_[a-z]+_[A-Za-z0-9_]+\(\) \{/) {
      fn = $0; sub(/\(\) \{.*/, "", fn); sub(/^case_/, "", fn)
      i = index(fn, "_"); nm = substr(fn, 1, i - 1) "#" substr(fn, i + 1)
      body[nm] = 1; bname[++nb] = nm; bfile[nm] = FILENAME; next
    }
    if (substr($1, length($1) - 1) == q ")" && $2 ~ /^fn=case_/) {
      key = substr($1, 2, length($1) - 3); fn = $2; sub(/^fn=/, "", fn)
      arm[key] = fn; akey[++na] = key; next
    }
  }
  END {
    if (nb == 0) exit 0
    for (i = 1; i <= nb; i++) {
      nm = bname[i]
      # The bodies a nested fixture holds in its own quoted case set: stub#owns* (selection and hunk), and
      # stub#tierFast / slowg#tierSlow (the tier fixture, issue #1401).
      if (nm ~ /^(stub#owns|stub#tierFast|slowg#tierSlow)/ || (nm in selected)) continue
      f = bfile[nm]; sub(/.*\//, "", f)
      printf "loop-selftest: case %s has a body in %s and no row in LOOP_SHELL_CASES — no selection can reach it (issue #929)\n", nm, f
    }
    for (nm in selected)
      if (!(nm in body)) {
        b = nm; sub(/#/, "_", b)
        printf "loop-selftest: %s is a row of LOOP_SHELL_CASES with no body case_%s in the cases files the suite reads (issue #929)\n", nm, b
      }
    if (na == 0) exit 0
    for (i = 1; i <= na; i++) {
      key = akey[i]
      want = "case_" substr(key, 1, index(key, "#") - 1) "_" substr(key, index(key, "#") + 1)
      if (!(key in selected))
        printf "loop-selftest: %s is a dispatch arm with no row in LOOP_SHELL_CASES — nothing can select it (issue #929)\n", key
      if (!(key in body))
        printf "loop-selftest: %s is a dispatch arm whose body %s is not in the cases files the suite reads (issue #929)\n", key, want
      else if (arm[key] != want)
        printf "loop-selftest: %s is reached by %s, which is not the body its name derives (%s) (issue #929)\n", key, arm[key], want
    }
    for (nm in selected)
      if (!(nm in arm))
        printf "loop-selftest: %s is a row of LOOP_SHELL_CASES with no dispatch arm — a filter can name it and nothing reaches it (issue #929)\n", nm
  }
' "${case_scan_files[@]}")
if [ -n "$registration" ]; then
  printf '%s\n' "$registration" >&2
  printf 'loop-selftest: the cases file names a case in one of its three sets and not in another, and a row a delta replaces instead of inserting shrinks the suite in silence (issue #929)\n' >&2
  exit 1
fi

# ── the files each case can be affected by ──────────────────────────────────────────────────────────────────
# A case declares them in the first line of its body, beside its name:
#
#   case_gate_theDeltaSelectsTheSuitesItTouches() {
#     # files: tools/loop/gate.sh tools/loop/loop.conf tools/tooling.json
#
# The tokens are repository-relative paths. A token ending in `/` is a directory, so a case that builds a throwaway
# project from `tools/loop/tests/fixtures/scenarios/` declares that directory rather than its every file, and a delta's
# path is matched by prefix against it. `*` means every file: a case that copies the whole engine, or one whose body
# names nothing this driver can see, is owed for any delta at all — the conservative side, because a selection that
# is too wide costs seconds and one that is too narrow hides a red case.
#
# The declaration is read from the file that was just sourced, never from a second copy of it, so it cannot drift
# from the case it belongs to. A case with no declaration is owed for nothing a file filter names and is counted as
# undeclared by `--case-files`; the suite's own case `driver#everyCaseDeclaresTheFilesItCanReach` is what refuses it.
declare -A case_files=()
while IFS=$'\t' read -r _decl_fn _decl_set; do
  [ -n "$_decl_fn" ] || continue
  _decl_name=${_decl_fn#case_}
  _decl_name="${_decl_name%%_*}#${_decl_name#*_}"
  case_files[$_decl_name]=$_decl_set
done < <(awk '
  FNR == 1 { want = 0 }
  /^case_[a-z]*_[A-Za-z0-9_]*\(\) \{/ { fn = $0; sub(/\(\) \{.*/, "", fn); want = 1; next }
  want { if ($0 ~ /^  # files: /) { sub(/^  # files: /, ""); printf "%s\t%s\n", fn, $0 } want = 0 }
' "${case_paths[@]}")

# The files a change must touch for every case to be owed: a case reaches behaviour through the suite's own
# driver, its case file and the library and profile every engine script sources, so a delta to one of them is
# owed the whole set. The project names them, because which paths those are is a fact about the project.
core_files=""
if declare -F loop_case_core_files >/dev/null 2>&1; then
  core_files=$(loop_case_core_files)
fi

# `--from-git <base>` adds the paths a change touched to the file set, from the same two sources the loop's gate
# reads: the diff against the base, and the working tree's own state (a change that is not committed yet). A base
# git cannot diff is named and refused, never read as "no path changed" — that is the one answer a selection must
# not mistake for a green suite.
if [ -n "$from_git" ]; then
  git_paths=$(git diff --name-only "$from_git" 2>/dev/null) || {
    printf 'loop-selftest: --from-git %s is not a base git can diff this working tree against\n' "$from_git" >&2
    exit 2
  }
  status_paths=$(git status --porcelain 2>/dev/null | sed 's/^...//')
  while IFS= read -r _wanted; do
    [ -n "$_wanted" ] || continue
    case "$only_files" in *" $_wanted "*) continue ;; esac
    only_files="$only_files$_wanted "
  done < <(printf '%s\n' "$git_paths" "$status_paths")
fi

# ── the case file's own hunks name the cases they sit in (issue #917) ───────────────────────────────────────
# A cases file is a core file, so a delta that touched it owed the whole set: a change that added two cases and
# rewrote nothing paid `--from-git` over every case the suite holds — 853 s (#890) and 883 s (#861) of a gate whose
# other legs are seconds, and the run's own suite asked 445 questions where the delta declared ten. The declaration
# is fine enough for a hunk: one inside a `case_<group>_<name>() {` … `^}` span belongs to that case and owes that
# case, while one anywhere else — a shared helper, the top level — owes the whole set, because nothing says which
# cases reach that line. The spans and the hunks are read once per path the delta names, for every cases file the
# profile's set holds, so a body a split puts in a second file keeps naming the case it sits in (issue #1123)
# instead of leaving that file to owe the whole set. The mapping reads the base's own text and the working tree's,
# never a token the change declares: a gate that trusts the change's declaration is a gate the change can narrow
# (issue #917, rejected option B). A delta that names no declared case this way — a case body deleted, a hunk no span
# holds — keeps the leg whole, which is the answer before this narrowing and the cheap side to be wrong on.
narrow_files=""
from_git_narrowed=0
narrow_cases=""
case_spans() { # < a cases file → "<first line>\t<last line>\t<group#name>" per case-body span
  awk '
    /^case_[a-z]+_[A-Za-z0-9_]+\(\) \{/ {
      if (in_case) printf "%s\t%s\t%s\n", start, NR - 1, name
      fn = $0; sub(/\(\) \{.*/, "", fn); sub(/^case_/, "", fn)
      i = index(fn, "_"); name = substr(fn, 1, i - 1) "#" substr(fn, i + 1)
      start = NR; in_case = 1; next
    }
    in_case && /^}/ { printf "%s\t%s\t%s\n", start, NR, name; in_case = 0 }
    END { if (in_case) printf "%s\t%s\t%s\n", start, NR, name }
  '
}
# The index is narrowable by the same reading (issue #1399). Its two regions name one case per line — the declared
# row `  'group#name'` and the dispatcher's arm `    'group#name') fn=case_group_name ;;` — so a hunk inside either
# line belongs to that case, while a hunk in the header, a helper or the closing brace belongs to the file and keeps
# the leg whole, exactly as a hunk outside every case body does in a cases file. Read here without the arm table's
# meaning: what a line names is what it owes, and the line the hunk sits in is the whole of the evidence.
index_spans() { # < the case index's text → "<line>\t<line>\t<group#name>" per row and per arm
  awk -v q="'" '
    {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      if (substr(line, 1, 1) != q) next
      rest = substr(line, 2)
      e = index(rest, q)
      if (e == 0) next
      name = substr(rest, 1, e - 1)
      if (name ~ /^[a-z][a-z-]*#[A-Za-z0-9_]+$/) printf "%s\t%s\t%s\n", NR, NR, name
    }
  '
}
# The index the tree carries, and nothing when it carries none: a project whose arms sit in its cases file has no
# second file to read, which is the state before the arm table moved (issue #1102).
index_rel=""
if [ -f "$root/tools/loop/tests/loop-case-index.sh" ]; then
  index_rel="tools/loop/tests/loop-case-index.sh"
fi
# The spans of one file on one side of the delta: a cases file's case bodies, or the index's rows and arms.
file_spans() { # <relative path> <file to read> → the spans of that text
  if [ -n "$index_rel" ] && [ "$1" = "$index_rel" ]; then
    index_spans < "$2"
  else
    case_spans < "$2"
  fi
}
# the profile names. One file is the tree the suite has today; a delta with one hunk in each of two cases files is
# two files here, and its leg is the union of the cases the two files' hunks name (issue #1123).
narrow_files=""
for _case_rel in ${case_rels[@]+"${case_rels[@]}"} ${index_rel:+"$index_rel"}; do
  case " $only_files " in *" $_case_rel "*) narrow_files="$narrow_files$_case_rel " ;; esac
done
narrow_files="${narrow_files% }"
if [ -n "$from_git" ] && [ -n "$narrow_files" ]; then
  # A hunk carries both sides: its new lines live in the working tree and its deleted ones only in the base, so a
  # hunk with no new line is placed in the base's spans and its names are then looked up in the declared set.
  # One hunk row per hunk of every changed cases file, each carrying the path it came from: a hunk is placed in the
  # spans of its own file and no other, because a line number means nothing without the file it counts in.
  hunks=""
  for _case_rel in $narrow_files; do
    # A file's own rows are kept apart from the next file's: a command substitution drops its output's last newline,
    # so a chunk appended without one runs this file's last row into the next file's first (issue #1123).
    _file_hunks=$(git -C "$root" diff -U0 "$from_git" -- "$_case_rel" 2>/dev/null | awk -v f="$_case_rel" '
      /^@@ / {
        o = substr($2, 2); n = substr($3, 2)
        oc = (index(o, ",") ? substr(o, index(o, ",") + 1) : 1); sub(/,.*/, "", o)
        nc = (index(n, ",") ? substr(n, index(n, ",") + 1) : 1); sub(/,.*/, "", n)
        printf "%s\t%s\t%s\t%s\t%s\n", f, o, oc, n, nc
      }')
    [ -n "$_file_hunks" ] || continue
    hunks="$hunks$_file_hunks
"
  done
  if [ -n "$hunks" ]; then
    # Each file's spans are its own: the marker rows carry the path, and a hunk is looked up in the spans of the file
    # its row names, in the working tree when it adds a line and in the base when it only deletes one.
    narrow_cases=$(
      {
        for _case_rel in $narrow_files; do
          printf 'W\t%s\n' "$_case_rel"
          file_spans "$_case_rel" "$root/$_case_rel"
          printf 'B\t%s\n' "$_case_rel"
          _base_text="$root/.pi/tmp/.selftest-base-spans.$$"
          if git -C "$root" show "$from_git:$_case_rel" > "$_base_text" 2>/dev/null; then
            file_spans "$_case_rel" "$_base_text"
          fi
          rm -f "$_base_text"
        done
        printf 'H\t-\n'
        printf '%s' "$hunks"
      } | awk -F'\t' '
        $1 == "W" { rev = "W"; file = $2; next }
        $1 == "B" { rev = "B"; file = $2; next }
        $1 == "H" { rev = "H"; next }
        rev != "H" { k = rev SUBSEP file; n[k]++; first[k, n[k]] = $1 + 0; last[k, n[k]] = $2 + 0; nm[k, n[k]] = $3; next }
        {
          if ($5 + 0 > 0) { r = "W"; a = $4 + 0; b = a + $5 - 1 }
          else { r = "B"; a = $2 + 0; b = a + $3 - 1 }
          k = r SUBSEP $1
          hit = ""
          for (i = 1; i <= n[k]; i++) if (a >= first[k, i] && a <= last[k, i]) hit = nm[k, i]
          same = 0
          for (i = 1; i <= n[k] && hit != ""; i++) if (b >= first[k, i] && b <= last[k, i] && nm[k, i] == hit) same = 1
          if (hit == "" || !same) exit 1
          if (!seen[hit]++) printf "%s\n", hit
        }'
    ) || narrow_cases=""
    declared=" $(printf '%s ' $shell_cases)"
    kept=""
    for _narrowed in $narrow_cases; do
      case "$declared" in *" $_narrowed "*) kept="$kept$_narrowed " ;; esac
    done
    if [ -n "$kept" ]; then
      from_git_narrowed=1
      narrow_cases="${kept% }"
    fi
  fi
fi

if [ "$list_declared" -eq 1 ]; then
  for case_name in $shell_cases; do
    [ -n "$case_name" ] || continue
    printf '%s\t%s\n' "$case_name" "${case_files[$case_name]-<undeclared>}"
  done
  exit 0
fi

# ── the pool: each case in a process group and a scratch root of its own (issue #260) ─────────────────────────
# Measured 2026-10-22 (issue #260): 163 cases ran strictly one after another, 723 s, and the serialization was the
# whole of what that cost — every case already owned a throwaway repository, a scratch tree under `.pi/tmp/` and a
# process group of its own, and they share nothing but the read-only engine. The driver starts `$workers` cases and
# starts the next as one finishes; a case's group, its scratch root and the processes standing in it are ended
# before its slot is handed on, which is the sweep `on_exit` makes for the suite, made per case (the exit trap's
# `/proc` sweep is what a pool has to take apart first: beside a running case it would end that case's processes).
#
# What a case keeps unchanged: the `PASS`/`FAIL` line, the counts, the summary line and the exit status, and a
# `--case` run of one case is still one case. What it gains: a scratch root of its own (`LOOP_CASE_TMP`, which
# `scratch()` creates the case's trees under), an output of its own — so two cases' lines never interleave, and a
# case's lines arrive prefixed with its own name as they are written (issue #308: a case that hung used to be named
# nowhere while it hung) — and a claim on the one compile (`core_ensure` above).
selftest_case_root="$tmp/cases"
mkdir -p "$selftest_case_root" || {
  echo "loop-selftest: cannot create $selftest_case_root" >&2
  exit 2
}

start_case() { # <slot> <case name> → the case is running in that slot
  local slot="$1" name="$2" dir case_group
  # The slot's number is zero-padded to a fixed width (issue #1115). This directory is the one path segment the
  # driver owns, and it is the root every case's trees sit under: ten of the composed worker prompt's substitutions
  # are absolute paths beneath it, so a slot named `5` and a slot named `15` render the same template ten bytes apart
  # and the guard that reads that render against `LOOP_WORKER_PROMPT_MAX_BYTES` measures the pool, not the template.
  dir="$selftest_case_root/$(printf '%03d' "$slot")"
  rm -rf "$dir"
  mkdir -p "$dir/tree" || {
    printf 'loop-selftest: cannot create the scratch directory of %s\n' "$name" >&2
    exit 2
  }
  case_slot_name[slot]="$name"
  case_slot_dir[slot]="$dir"
  # `set -m` makes the case's subshell a group leader, which is what lets one signal reach the case and everything it
  # started (issue #213). The inner subshell is what keeps a case's own `exit` — which is how `fail` fails a case —
  # from taking the record of how it ended with it. The stdin is closed for the same reason `run_child` closes its
  # child's: a member of a background group that reads a terminal is stopped, not run.
  #
  # A case's output is relayed **while it runs** (issue #308): each line reaches the suite's own output as it
  # arrives, prefixed with the case's name, and is appended to `$dir/out` byte for byte for the case's failure text.
  # Measured 2026-10-25, a hung case's gate held 222 `PASS` lines and then fifty minutes of nothing, because a case's
  # output was held in that file until the case ended. fd 3 is the suite's own stdout, taken before it is replaced
  # by the relay's sink.
  #
  # The case is run **in the foreground of its subshell** and the status is written straight after it returns — a
  # pipeline (`( case ) | relay`) would make the subshell wait for the relay to reach EOF, and a case's own
  # descendants inherit that pipe and can hold it open, which is the hang this relay must not reintroduce (measured
  # on the first shape of this change: the whole `driver#*` group stood at its 900 s bound). The relay reads a fifo
  # of its own instead: it is a child of the case's subshell and therefore a member of its process group, so
  # `finish_case` ends it with the group, and the case's status never waits for it.
  case_slot_started[slot]=$(now_ms)
  # The group the case belongs to is named in a line of the summary, and its first case is what puts it in that
  # summary's order (issue #782).
  case_group="${name%%#*}"
  [ -n "${group_cases[$case_group]+set}" ] || { group_order+=("$case_group"); group_cases[$case_group]=0; group_ms[$case_group]=0; }
  set -m
  ( LOOP_CASE_TMP="$dir/tree"; export LOOP_CASE_TMP
    mkfifo "$dir/stream" 2>/dev/null || exit 1
    ( while IFS= read -r line; do
        printf '%s| %s\n' "$name" "$line" >&3
        printf '%s\n' "$line" >> "$dir/out"
      done < "$dir/stream" ) &
    relay=$!
    ( loop_run_shell_case "$name" ) > "$dir/stream" 2>&1
    rc=$?
    # The relay is given a short, bounded grace **before the status is written**, so what the case printed is read
    # before the pool can end the group: a case whose descendants hold the fifo open (the sweep case leaves exactly
    # one) never gives the relay EOF, and a grace in `finish_case` instead would sit between a case's end and the
    # sweep that ends what it left — measured, that made `driver#aCaseThatLeavesAProcessBehindIsSweptWithIt` see
    # the leaked process still running. The pool's own order is untouched.
    for ((g = 0; g < 20; g++)); do
      kill -0 "$relay" 2>/dev/null || break
      sleep 0.05
    done
    printf '%s\n' "$rc" > "$dir/status" ) 3>&1 >/dev/null 2>&1 < /dev/null &
  case_slot_pid[slot]=$!
  set +m
  case_slot_pgid[slot]=$!
  # The case's bound is a watcher, and it is a job of *this* shell rather than a member of the case's group (issue
  # #308): it writes the case's `status` and `bound` **before** it ends the group, so a case that recorded nothing
  # is a failure answered by its bound — and the group it signals does not contain the writer. `$token` keeps a
  # watcher that fires late out of a slot the pool has since handed on: the slot directory is recreated per case,
  # and a token that no longer matches stops the watcher without writing. The check that no status exists narrows
  # the one race left — a case that finishes in the same instant its bound fires — to a case that was at its bound
  # anyway.
  token="${case_slot_pid[$slot]}-${case_slot_started[$slot]}"
  printf '%s\n' "$token" > "$dir/token" 2>/dev/null || true
  # …and its own stdin, stdout and stderr are `/dev/null`, not the suite's: the watcher outlives every case until
  # it fires or is ended, so a suite whose output is captured in a command substitution (`$( … )`, which three of
  # the driver's own cases do) would never see EOF while a watcher held the write end of that pipe — the whole
  # nested-suite group of cases hung on exactly that. Its writes are files it names, and its one signal is a pid.
  set -m
  ( sleep "$case_max"
    [ "$(cat "$dir/token" 2>/dev/null)" = "$token" ] || exit 0
    [ -s "$dir/status" ] && exit 0
    printf '%s\n' "$LOOP_CHILD_TIMEOUT" > "$dir/status"
    printf '%s\n' "$case_max" > "$dir/bound"
    kill -TERM -- -"${case_slot_pgid[$slot]}" 2>/dev/null || true ) < /dev/null > /dev/null 2>&1 &
  case_slot_watch[slot]=$!
  set +m
}

# Reap the case, end what it left, print what it printed and answer its own status. The record of how it ended is
# written by the subshell that ran it, so a case whose subshell the kernel killed records nothing — and a case that
# recorded nothing is a failure, never a pass.
finish_case() { # <slot> → the case's own status
  local slot="$1" dir status elapsed case_group
  dir="${case_slot_dir[$slot]}"
  # The bound's watcher first, while the slot directory is still the one it was started for (issue #308): a watcher
  # that outlived its case would otherwise fire into the slot the pool hands to the next one. Its group, not its
  # subshell: the `sleep` that holds the bound is a child of the subshell, and ending the subshell alone left one
  # per case standing for the rest of its bound (issue #692).
  loop_end_group "${case_slot_watch[$slot]:-}"
  case_slot_watch[slot]=""
  wait "${case_slot_pid[$slot]}" 2>/dev/null
  case_slot_pid[slot]=""
  # The case's own cost, recorded before its start is cleared (issue #782): the group it belongs to pays it, and
  # `--times` prints it beside the case's name.
  case_slot_ended[slot]=$(now_ms)
  elapsed=$(( case_slot_ended[slot] - case_slot_started[slot] ))
  case_slot_started[slot]=""
  case_last_elapsed_ms=$elapsed
  case_ms[${case_slot_name[$slot]}]=$elapsed
  case_group="${case_slot_name[$slot]%%#*}"
  group_cases[$case_group]=$(( ${group_cases[$case_group]:-0} + 1 ))
  group_ms[$case_group]=$(( ${group_ms[$case_group]:-0} + elapsed ))
  status=$(cat "$dir/status" 2>/dev/null)
  case "$status" in
    ''|*[!0-9]*) status=1 ;;
  esac
  # The group first, then the case's own scratch root: whatever the case left inside its group is ended by one signal,
  # and whatever took a group of its own is what the sweep finds. The suite-level sweep in `on_exit` remains for a
  # process that stood in the suite's root itself (issue #233).
  loop_end_group "${case_slot_pgid[$slot]:-}"
  case_slot_pgid[slot]=""
  loop_end_pids_under "$dir/tree" --quiet
  # What the case printed is its failure text (issue #308): the relay has already sent every line to the suite's own
  # output as it arrived, so the file is repeated here only for a case that failed — a reader of the transcript finds
  # a failed case's text together and in order, and a passing case is not printed twice.
  # The failure text is classified here, before the slot directory is removed (issue #1154): the caller reads the
  # answer as a flag, because a reader after `rm -rf` reads nothing at all.
  case_last_write_error=0
  if [ "$status" -ne 0 ] && [ -s "$dir/out" ]; then
    printf '%s\n' "--- $case_slot_name[$slot] (exit $status)"
    cat "$dir/out"
    selftest_write_error "$(cat "$dir/out")" && case_last_write_error=1
  fi
  rm -rf "$dir"
  case_slot_name[slot]=""
  case_slot_dir[slot]=""
  return "$status"
}

selftest_free_slot() { # → the first slot no case holds
  local i
  for ((i = 0; i < workers; i++)); do
    [ -z "${case_slot_pid[$i]:-}" ] && { printf '%s' "$i"; return 0; }
  done
  return 1
}

# `matches <case> <pattern>` — the case's name against a filter value, where the value is a glob and not a
# quoted literal: `run#*` is a pattern, `run#recordsAFailedReviewOnTheBranch` a name that matches itself.
matches() {
  # shellcheck disable=SC2254 # the pattern is the point, exactly as in `gate.sh`'s `matches`
  case "$1" in $2) return 0 ;; esac
  return 1
}

count_matching() { # <pattern> → how many declared cases it names
  local pattern="$1" n=0 case_name
  for case_name in $shell_cases; do
    [ -n "$case_name" ] || continue
    matches "$case_name" "$pattern" && n=$((n + 1))
  done
  printf '%s' "$n"
}

# A path the narrowing answers for: a cases file the delta carried. It is not a path that owes the whole set through
# the core set, because its own hunks already named the cases it owes (issue #917, and every file of the set since
# issue #1123).
is_narrow() { # <path> → the hunk→case map answers for this path
  case " $narrow_files " in *" $1 "*) return 0 ;; esac
  return 1
}

# A changed path owes a case when the case declares it. `*` owes every case, a token ending in `/` owns the paths
# below it, and a core file owes the whole set whatever the cases declare — the three rules are read in that order
# because the widest of them decides. A cases file is the token whose own hunks are answered instead of its name:
# when `--from-git` placed every one of them in a case body, that file owes the cases they sit in and nothing more —
# for each cases file the delta carried, not one of them (issue #917, issue #1123).
files_select() { # <case> → the file set names this case
  local tok p
  [ "$only_files" = " " ] && return 0
  # A core token ending in `/` names a directory and owns the paths below it — the rule a case's own declaration is
  # read with below, applied to the suite's core set as well, so a cases file a split puts under it still owes the
  # whole set (issue #1104). Anything else is equal-or-nothing, exactly as it was.
  for tok in $core_files; do
    case "$tok" in
      */) for p in $only_files; do
            [ "$from_git_narrowed" -eq 1 ] && is_narrow "$p" && continue
            case "$p" in "$tok"*) return 0 ;; esac
          done ;;
      *) [ "$from_git_narrowed" -eq 1 ] && is_narrow "$tok" && continue
         case " $only_files " in *" $tok "*) return 0 ;; esac ;;
    esac
  done
  for tok in ${case_files[$1]:-}; do
    [ "$tok" = '*' ] && return 0
    for p in $only_files; do
      [ "$from_git_narrowed" -eq 1 ] && is_narrow "$p" && continue
      case "$tok" in
        */) case "$p" in "$tok"*) return 0 ;; esac ;;
        *) [ "$p" = "$tok" ] && return 0 ;;
      esac
    done
  done
  return 1
}
# The second source beside the declarations: a case one of the cases files' own hunks sits in is owed by that hunk,
# whether or not any path of the file set declares it (issue #917, issue #1123).
narrowed_select() { # <case> → a case-file hunk sits in this case body
  [ "$from_git_narrowed" -eq 1 ] || return 1
  case " $narrow_cases " in *" $1 "*) return 0 ;; esac
  return 1
}
delta_select() { files_select "$1" || narrowed_select "$1"; }
count_files_matching() { # → how many declared cases the delta names, ignoring the name filters
  local n=0 case_name
  for case_name in $shell_cases; do
    [ -n "$case_name" ] || continue
    delta_select "$case_name" && n=$((n + 1))
  done
  printf '%s' "$n"
}

# A filter is refused before anything runs, and each one is checked against the whole declared set: an
# intersection that came out empty would otherwise blame whichever filter was read second.
if [ -n "$only_group" ] && [ "$(count_matching "$only_group#*")" -eq 0 ]; then
  printf 'loop-selftest: no case carries the group: %s (--list prints every case, its group being the prefix)\n' "$only_group" >&2
  exit 2
fi
if [ -n "$only_case" ] && [ "$(count_matching "$only_case")" -eq 0 ]; then
  printf 'loop-selftest: no such case: %s\n' "$only_case" >&2
  exit 2
fi
# The file set is refused on its own, against the whole declared set: a caller who named the wrong script would
# otherwise read a suite that executed nothing as "the change's cases all held". It is the rule the mutation
# harness applies to its own `--files`, and the reason the declaration exists. The one caller that has declared it
# expects an empty intersection (`--allow-empty`) is answered with a statement instead: nothing runs, and the line
# names the file set it read and the declared set it selected against, so the log says which delta was covered by
# nothing rather than saying nothing at all — a step that skipped silently is the bug this line exists to prevent.
if [ "$only_files" != " " ] && [ "$(count_files_matching)" -eq 0 ]; then
  if [ "$allow_empty" -eq 1 ]; then
    # `only_files` is space-padded at both ends (` path path `), and the line names the file set the way a caller
    # wrote it.
    delta="${only_files# }"
    delta="${delta% }"
    printf 'LOOP-SELFTEST: no case declares the delta (files: %s) — 0 of %s declared, nothing ran\n' \
      "$delta" "$(count_matching '*')"
    exit 0
  fi
  printf 'loop-selftest: the file set names no case of the %s declared — a run that executes nothing would report success, so this is a refusal (--case-files shows what each case declares)\n' "$(count_matching '*')" >&2
  exit 2
fi

selected=""
# The project's slow groups, read once: the groups whose cases assert a wait. Empty for a project that records none,
# and then every tier selects the whole set — the shape before this flag existed.
slow_groups=$(loop_conf_value LOOP_CASE_SLOW_GROUPS)
is_slow_case() { # <case> → its group is one the project declares slow
  local group="${1%%#*}"
  [ -n "$slow_groups" ] || return 1
  case " $slow_groups " in *" $group "*) return 0 ;; esac
  return 1
}
for case_name in $shell_cases; do
  [ -n "$case_name" ] || continue
  if [ -n "$only_case" ] && ! matches "$case_name" "$only_case"; then continue; fi
  if [ -n "$only_group" ] && ! matches "$case_name" "$only_group#*"; then continue; fi
  if [ "$only_tier" = fast ] && is_slow_case "$case_name"; then continue; fi
  if [ "$only_tier" = slow ] && ! is_slow_case "$case_name"; then continue; fi
  if ! delta_select "$case_name"; then continue; fi
  selected="$selected$case_name"$'\n'
done

# The share, cut round-robin over the selection and not by group: a leg's cases are the 1st, (n+1)th, (2n+1)th … of what
# the other filters selected, so every group is spread over every leg and the dearest case of a group cannot become one
# leg's whole clock (issue #1438: the `run` group alone was 5 732 s of a 12 449 s set, and a group-shaped cut would have
# handed one runner all of it). Round-robin also needs no cost table, so a leg is balanced on a fresh checkout — the one
# place the table does not exist. The order is the declared order, so two legs of one commit cut the same slices.
if [ "$shard_n" -gt 0 ]; then
  shard_kept=""
  shard_pos=0
  for case_name in $selected; do
    [ -n "$case_name" ] || continue
    shard_pos=$((shard_pos + 1))
    [ $(( (shard_pos - 1) % shard_n )) -eq $((shard_i - 1)) ] || continue
    shard_kept="$shard_kept$case_name"$'\n'
  done
  shard_held=$(printf '%s' "$selected" | grep -c . || true)
  selected="$shard_kept"
  shard_took=$(printf '%s' "$selected" | grep -c . || true)
  if [ "${shard_took:-0}" -eq 0 ]; then
    # The rule every empty selection answers to: a step that ran nothing and said nothing reads as a green one. A
    # caller with a delta in hand (`--allow-empty`, the pipeline's) is told the share held nothing and may go on; a
    # plain run is refused, because more shares than cases is the caller's arithmetic and not a covered delta.
    if [ "$allow_empty" -eq 1 ]; then
      printf 'LOOP-SELFTEST: shard %s of a %s-case selection names no case — nothing ran\n' "$only_shard" "${shard_held:-0}"
      exit 0
    fi
    printf 'loop-selftest: shard %s names no case of the %s the selection holds — a run that executes nothing would report success, so this is a refusal (fewer shares, or --allow-empty for a delta that owes none)\n' \
      "$only_shard" "${shard_held:-0}" >&2
    exit 2
  fi
  printf 'loop-selftest: shard %s — %s of %s selected case(s)\n' "$only_shard" "$shard_took" "${shard_held:-0}" >&2
fi

# The tier is named before anything runs: a fast selection that reads like the whole suite is the shape that let a
# slow-tier regression land green (issue #1401).
if [ "$only_tier" != "all" ]; then
  printf 'loop-selftest: tier %s — %s case(s) selected, slow groups: %s\n' "$only_tier" \
    "$(printf '%s' "$selected" | grep -c . || true)" "${slow_groups:-none declared}" >&2
fi

# The selection is stated against the declared set before anything runs, so a green suite that ran a seventh of its
# cases never reads like the whole one.
if [ "$only_files" != " " ]; then
  printf 'loop-selftest: selected %s of %s cases (files:%s)\n' "$(printf '%s' "$selected" | grep -c . || true)" \
    "$(count_matching '*')" "${only_files% }" >&2
fi
# A narrowed leg says so beside the file set: `tools/loop/tests/loop-cases.sh` is in that line and is not what the
# leg asked, so the cases its hunks named are named here (issue #917).
if [ "$from_git_narrowed" -eq 1 ]; then
  # One file reads as the sentence that stood before the second file could be narrowed (issue #1123); two or more
  # say so, because the line names where the hunks were read from and the file set it stands against.
  if [ "$(printf '%s\n' $narrow_files | wc -l)" -eq 1 ]; then
    if [ -n "$index_rel" ] && [ "$narrow_files" = "$index_rel" ]; then
      hunk_subject="the case index's"
    else
      hunk_subject="the case file's"
    fi
  else
    hunk_subject="the cases files'"
  fi
  printf 'loop-selftest: %s hunks name %s case(s): %s\n' "$hunk_subject" \
    "$(printf '%s\n' $narrow_cases | wc -l)" "$narrow_cases" >&2
fi

if [ "$list_only" -eq 1 ]; then
  printf '%s' "$selected"
  exit 0
fi

total=0
failed=0
environment=0
# The ceiling the caller named was reached: the pool cannot finish the selection inside it, so this invocation ends
# itself and names what it covered, rather than being killed by its caller with the item's work uncommitted (issue
# #692). It leaves by `exit`, so `on_exit` ends the cases still running, their watchers and this suite's scratch tree:
# nothing of a cut suite outlives it, and a cut suite is never a green one.
ceiling_end() {
  printf "LOOP-SUITE-CEILING: the caller's ceiling of %ss was reached — %s of %s cases started, %s never started; the suite ended itself and what did not run is covered by nothing\n" \
    "$ceiling" "$total" "$queued" "$((queued - total))"
  printf 'loop-selftest: %s of %s cases ran before the ceiling the caller named (%ss)\n' \
    "$total" "$queued" "$ceiling"
  exit 1
}
# One watcher for the ceiling, started beside the per-case ones and ended by `on_exit` on every path (issue #692). It
# signals rather than writes because the pool is inside `wait -n` for most of the suite's life, and a trapped signal is
# what interrupts that wait: a case still running when the ceiling arrives is answered by this clock, not by its own
# `LOOP_CASE_MAX_SECONDS`, which may be another 897 s away.
if [ -n "$ceiling" ]; then
  # Its own process group (`set -m`, as `start_case` starts a case's watcher), so `on_exit` can end the `sleep` in it
  # with one signal rather than leaving the `sleep` behind the subshell it was forked from (issue #692).
  set -m
  ( sleep "$ceiling"; kill -USR1 $$ 2>/dev/null || true ) < /dev/null > /dev/null 2>&1 &
  ceiling_watch=$!
  set +m
  trap 'ceiling_end' USR1
fi
# The selection, one case per element, and the pool that runs them: a case starts while fewer than `$workers` are
# running, and the next one starts the moment one finishes — no barrier, because a batch waits for its slowest case
# and the `run#*` cases are the suite's longest. `wait -n` is the reaper; which slot finished is read from the record
# the case's subshell wrote, so a status is never attributed to the wrong case.
# --- what a selection costs, and the bound it may not exceed (issue #1146) ---
# The suite has always measured what it ran — `--times` prints the figure beside a case, the summary names what each
# group cost — and thrown the figure away, so every selection was paid blind. One row per case is kept beside the
# suite's scratch root, keyed by the case and by a digest of the files its `# files:` declaration names, so a figure is
# reused only while that case's own inputs stand unchanged.
declare -A case_ms=()   # each case's own figure this run, keyed by `<group>#<name>`

selftest_costs_path() {
  # The figures live beside the *run's* state when the suite is a run's gate step (issue #1150): `LOOP_STATE_FILE` is
  # exported into every child the run starts, so the project's own `.pi/issue-loop/selftest-costs.tsv` is the table a gate
  # step in a fresh worktree reads. Without that, the table sat in the worktree's scratch root, a gate started with no
  # figures at all ("set unpriced: 607 of 607"), and the step that priced itself was exactly the one that could not —
  # measured on the night of 2026-12-01, two items died on a `--from-git` step that overran its 1 800 s bound.
  if [ -n "${LOOP_STATE_FILE:-}" ]; then
    printf '%s/selftest-costs.tsv' "$(dirname "$LOOP_STATE_FILE")"
    return 0
  fi
  printf '%s/selftest-costs.tsv' "$LOOP_TMP_DIR"
}

# One path's content id. A tracked path is the blob its index entry already names, so no file is read; a path the index
# does not hold is the sha256 of its bytes, which is what a nested tree the suite built carries (it tracks nothing) and
# what a case that edits one of its own inputs must still move. A directory is its index listing, and a path that is
# not there is named absent rather than read as an empty file.
selftest_path_id() { # <path> → "<source>:<id>"
  local p="$1" s
  case "$p" in
    */) printf 'tree:%s' "$(git -C "$root" ls-files -s -- "$p" 2>/dev/null | LC_ALL=C sort | sha256sum | cut -c1-16)"
        return 0 ;;
  esac
  if [ -d "$root/$p" ]; then
    printf 'tree:%s' "$(git -C "$root" ls-files -s -- "$p" 2>/dev/null | LC_ALL=C sort | sha256sum | cut -c1-16)"
    return 0
  fi
  s=$(git -C "$root" ls-files -s -- "$p" 2>/dev/null | awk -v p="$p" '$NF == p { print $2; exit }')
  if [ -n "$s" ]; then printf 'blob:%s' "$s"; return 0; fi
  if [ -f "$root/$p" ]; then printf 'file:%s' "$(sha256sum < "$root/$p" 2>/dev/null | cut -c1-16)"; return 0; fi
  printf 'absent:'
}

selftest_tree_id=""   # the whole tree's id, hashed once per run for the cases that declare `*`
selftest_tree_digest() {
  [ -n "$selftest_tree_id" ] ||
    selftest_tree_id=$(git -C "$root" ls-files -s 2>/dev/null | LC_ALL=C sort | sha256sum | cut -c1-16)
  [ -n "$selftest_tree_id" ] || selftest_tree_id=empty
  printf 'tree:%s' "$selftest_tree_id"
}

# The digest a case's figure is recorded under: its declared set, each token spelled to its own id, sorted and hashed.
# Empty when the case declares nothing, and a case nothing prices is never priced from another case's figure.
selftest_case_digest() { # <case> → 16 hex, or empty
  local case_name="$1" tok toks lines=""
  toks=$(printf '%s\n' ${case_files[$case_name]:-} | LC_ALL=C sort)
  for tok in $toks; do
    if [ "$tok" = '*' ]; then selftest_tree_digest; return 0; fi
    lines="$lines$tok	$(selftest_path_id "$tok")"$'\n'
  done
  [ -n "$lines" ] || return 0
  printf '%s' "$lines" | sha256sum | cut -c1-16
}

declare -A cost_digest=()
declare -A cost_seconds=()
selftest_read_costs() {
  local file case_name digest seconds
  file=$(selftest_costs_path)
  [ -f "$file" ] || return 0
  while IFS=$'\t' read -r case_name digest seconds; do
    [ -n "$case_name" ] || continue
    cost_digest[$case_name]="$digest"
    cost_seconds[$case_name]="$seconds"
  done < "$file"
}

# The wall the pool implies: the measured work split over the workers, and never less than the dearest case, because a
# pool of four cannot finish three cases in less than the slowest of them.
selftest_projection_ms() { # <sum ms> <dearest ms> <pool> → the wall in ms
  local sum="$1" dearest="$2" pool="$3" p
  p=$(( sum / pool ))
  [ $(( sum % pool )) -gt 0 ] && p=$(( p + 1 ))
  [ "$p" -lt "$dearest" ] && p=$dearest
  printf '%s' "$p"
}

# What this selection is projected to cost, stated before the first case's process group exists — or the refusal of a
# selection that cannot fit the bound, which names both pools so the cost is read as the pool's and not as the set's.
selftest_price_selection() {
  local case_name digest ms priced=0 unpriced="" n sum=0 dearest_ms=0
  local projection_ms projection_nproc_ms nproc_n dearest raised=""
  local estimate_ms=0 estimated=0 group gdearest fallback group_est
  local -a unpriced_cases=()
  local -A group_dearest=()
  selftest_read_costs
  n=${#selftest_queue[@]}
  : > "$tmp/priced"
  for case_name in "${selftest_queue[@]}"; do
    digest=$(selftest_case_digest "$case_name")
    if [ -n "$digest" ] && [ -n "${cost_seconds[$case_name]:-}" ] && [ "${cost_digest[$case_name]:-}" = "$digest" ]; then
      priced=$(( priced + 1 ))
      ms=$(awk -v s="${cost_seconds[$case_name]}" 'BEGIN { printf "%d", s * 1000 + 0.5 }')
      sum=$(( sum + ms ))
      [ "$ms" -gt "$dearest_ms" ] && dearest_ms=$ms
      group="${case_name%%#*}"
      [ "${group_dearest[$group]:-0}" -ge "$ms" ] || group_dearest[$group]=$ms
      printf '%s\t%s\t%s\n' "$ms" "$case_name" "${cost_seconds[$case_name]}" >> "$tmp/priced"
    else
      unpriced="$unpriced${unpriced:+, }$case_name"
      unpriced_cases+=("$case_name")
    fi
  done
  # An unpriced case is counted at the dearest case of its own group, and a group with no priced case at the dearest
  # case of the selection (issue #1398). It is the conservative reading and the only one the figures support: a group's
  # cases share the fixture they build and the engine they drive, so a case nobody measured is not cheaper than the
  # dearest of its group's that were. Without it the projection was a floor and the ceiling was applied to a seventh of
  # the set — the shape that ran 6 900 s against a 3 000 s bound on 2026-12-15 and was ended by the step bound instead.
  for case_name in ${unpriced_cases[@]+"${unpriced_cases[@]}"}; do
    group="${case_name%%#*}"
    gdearest="${group_dearest[$group]:-}"
    [ -n "$gdearest" ] || gdearest="$dearest_ms"
    case "$gdearest" in ''|*[!0-9]*) gdearest=0 ;; esac
    estimate_ms=$(( estimate_ms + gdearest ))
    estimated=$(( estimated + 1 ))
    [ "$gdearest" -gt "$dearest_ms" ] && dearest_ms=$gdearest
  done
  sum=$(( sum + estimate_ms ))
  projection_ms=$(selftest_projection_ms "$sum" "$dearest_ms" "$workers")
  if [ "$priced" -eq 0 ]; then
    printf 'loop-selftest: set unpriced: %s of %s case(s) carry no figure — running %s s of measured cases, ceiling %s s\n' \
      "$n" "$n" "$(case_figure "$projection_ms")" "$default_bound" >&2
    return 0
  fi
  if [ "$priced" -lt "$n" ]; then
    # The line states measured from estimated, and the figure an estimate used, so a reader can tell a measurement
    # from a reading the table did not hold (issue #1398).
    printf 'loop-selftest: set estimated: %s of %s case(s) carry no figure, counted at the dearest case of their group — projection %s s at %s worker(s), ceiling %s s (%s)\n' \
      "$estimated" "$n" "$(case_figure "$projection_ms")" "$workers" "$default_bound" "$unpriced" >&2
  fi
  if [ "$set_bound" -ne "$default_bound" ]; then raised=" (raised: $set_bound s accepted)"; fi
  if [ $(( (projection_ms + 999) / 1000 )) -gt "$set_bound" ]; then
    nproc_n=$(selftest_nproc)
    projection_nproc_ms=$(selftest_projection_ms "$sum" "$dearest_ms" "$nproc_n")
    dearest=$(LC_ALL=C sort -rn "$tmp/priced" |
      awk -F'\t' 'NR <= 3 { printf "%s%s=%s s", (NR > 1 ? ", " : ""), $2, $3 }')
    printf 'LOOP-SELFTEST-SET: a projection of %s s at %s worker(s) over the %s s bound — %s case(s), dearest: %s; the same selection at %s worker(s) is %s s — raise LOOP_SELFTEST_SET_MAX_SECONDS to run it\n' \
      "$(case_figure "$projection_ms")" "$workers" "$set_bound" "$n" "$dearest" "$nproc_n" \
      "$(case_figure "$projection_nproc_ms")" >&2
    exit 2
  fi
  if [ "$priced" -eq "$n" ]; then
    printf 'loop-selftest: set priced: %s case(s) at %s worker(s) — projection %s s, ceiling %s s%s\n' \
      "$priced" "$workers" "$(case_figure "$projection_ms")" "$default_bound" "$raised" >&2
  fi
}

# One row per case this run measured, merged into the table: a row for a case this run did not run is kept, so a
# filtered iteration never throws away the figures the whole set paid for. A run that holds no lock measures nothing
# that outlives it (a single named case) and writes nothing.
selftest_record_costs() {
  local file staging case_name digest seconds
  [ "$total" -gt 0 ] || return 0
  [ -n "$selftest_lock" ] || return 0
  file=$(selftest_costs_path)
  staging="$file.new.$$"
  {
    if [ -f "$file" ]; then
      while IFS=$'\t' read -r case_name digest seconds; do
        [ -n "$case_name" ] || continue
        [ -n "${case_ms[$case_name]:-}" ] && continue
        printf '%s\t%s\t%s\n' "$case_name" "$digest" "$seconds"
      done < "$file"
    fi
    for case_name in "${selftest_queue[@]}"; do
      [ -n "${case_ms[$case_name]:-}" ] || continue
      printf '%s\t%s\t%s\n' "$case_name" "$(selftest_case_digest "$case_name")" "$(case_figure "${case_ms[$case_name]}")"
    done
  } > "$staging" 2>/dev/null && mv "$staging" "$file" || rm -f "$staging"
}

# The selection's own clock (issue #782): the summary states what the whole run cost, which is the number a reader
# used to take off a person's stopwatch or off the CI UI's step durations.
suite_started=$(now_ms)
declare -a selftest_queue=()
while IFS= read -r _case_name; do
  [ -n "$_case_name" ] || continue
  selftest_queue+=("$_case_name")
 done <<< "$selected"
queued=${#selftest_queue[@]}
# The selection is priced before its first case starts, and one that cannot fit the bound is refused here — no case's
# process group, no case scratch tree (issue #1146). A listing and a single named case are not selections and are not
# priced here.
selftest_runs_one_named_case || selftest_price_selection
started=0
running=0
while [ "$started" -lt "$queued" ] || [ "$running" -gt 0 ]; do
  while [ "$running" -lt "$workers" ] && [ "$started" -lt "$queued" ]; do
    slot=$(selftest_free_slot) || break
    start_case "$slot" "${selftest_queue[$started]}"
    started=$((started + 1))
    running=$((running + 1))
    total=$((total + 1))
  done
  [ "$running" -gt 0 ] || break
  wait -n
  finished=0
  for ((slot = 0; slot < workers; slot++)); do
    [ -n "${case_slot_pid[$slot]:-}" ] || continue
    [ -f "${case_slot_dir[$slot]}/status" ] || continue
    case_name="${case_slot_name[$slot]}"
    # The bound's answer is read before the slot is emptied (issue #308): a case that recorded nothing because its
    # watcher ended it is a failure, and the line says which clock answered it.
    bound=$(cat "${case_slot_dir[$slot]}/bound" 2>/dev/null)
    if finish_case "$slot"; then
      if [ "$times" -eq 1 ]; then
        printf 'PASS %s (%s s)\n' "$case_name" "$(case_figure "$case_last_elapsed_ms")"
      else
        printf 'PASS %s\n' "$case_name"
      fi
    else
      failed=$((failed + 1))
      if [ -n "$bound" ]; then
        printf 'FAIL %s (exceeded %s s)\n' "$case_name" "$bound"
      elif [ "${case_last_write_error:-0}" -eq 1 ]; then
        environment=$((environment + 1))
        printf 'FAIL %s (environment: write error)\n' "$case_name"
      else
        printf 'FAIL %s\n' "$case_name"
      fi
    fi
    running=$((running - 1))
    finished=$((finished + 1))
  done
  # A child that exited between the reaper and the scan writes its record before it exits, so this is the wait for
  # that write and not a busy loop: it costs one pass over the slots and at most one short sleep.
  [ "$finished" -gt 0 ] || sleep 0.02
done

selftest_record_costs

if [ "$total" -eq 0 ]; then
  echo "no cases"
  exit 0
fi
# What the run cost is stated beside its verdict (issue #782): one line per group this run executed, and the
# selection's own figure on the summary line. One case named with `--case` and no pattern keeps the output every
# caller already reads — the `PASS` line and the exit status, with no summary and no figure — because the mutation
# harness and the leftovers cases invoke exactly that shape and read nothing else, so the bypass is answered once,
# for the failing and the passing verdict alike.
if [ "$total" -eq 1 ] && [ -n "$only_case" ] && [ -z "$only_group" ] && ! is_glob "$only_case"; then
  quiet_summary=1
else
  quiet_summary=0
fi
if [ "$failed" -gt 0 ]; then
  [ "$quiet_summary" -eq 1 ] || print_group_report
  if [ "$quiet_summary" -eq 1 ]; then
    echo "loop-selftest: $failed of $total cases failed$(selftest_environment_clause "$environment")"
  else
    echo "loop-selftest: $failed of $total cases failed — $(suite_figure) s$(selftest_environment_clause "$environment")"
  fi
  # A run whose every failure is the host's leaves by 2, which no caller reads as the change's red (issue #1154).
  [ "$environment" -lt "$failed" ] || exit 2
  exit 1
fi
# A filtered run names its selection beside the count, so a green suite that ran a seventh of its cases never reads
# like the whole one.
selection=""
[ -n "$only_group" ] && selection=" --group $only_group"
[ -n "$only_case" ] && selection="$selection --case $only_case"
[ -n "$from_git" ] && selection="$selection --from-git $from_git"
[ "$only_files" != " " ] && [ -z "$from_git" ] && selection="$selection --files$only_files"
[ "$shard_n" -gt 0 ] && selection="$selection --shard $only_shard"
if [ "$quiet_summary" -eq 1 ]; then
  exit 0
fi
print_group_report
echo "loop-selftest: all $total cases passed (JDK $feature, offline, no token, no sandbox) — $(suite_figure) s${selection:+, selection:$selection}"
exit 0
