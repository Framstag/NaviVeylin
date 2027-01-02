#!/usr/bin/env bash
# The loop's shell cases: every case drives the real scripts against the stub `gh` (change 1) and the stub
# `pi`, inside a throwaway git repository created per case, so the queue, the branches, the worktree, the
# commits, the label transitions, the closure, the stop conditions and the refusals are exercised for real
# with no token, no network, no model and no device (design D13).
#
# Sourced by `tools/loop/tests/loop-selftest.sh`, which provides the environment:
#   LOOP_ENGINE          the loop's own directory (`tools/loop`)
#   LOOP_FIXTURES        `tools/loop/tests/fixtures` (the stub `pi` and the scenario issues)
#   LOOP_ISSUE_FIXTURES  `tools/issues/tests/fixtures` (the stub `gh`, the profile)
#   LOOP_PROJECT_ROOT    the real repository (for the profile and the structural checks)
#   ISSUES_CORE_CLASSES  the Java core, once a case has asked for it (`core_ensure`)
#   LOOP_TMP             a scratch directory under the gitignored `.pi/tmp/`
# and puts the stub `pi` and the stub `gh` first on PATH.
#
# The driver compiles nothing until a case asks for it (issue #261), so **a case that starts the engine or the issue
# tooling calls `core_ensure` first** — `run_loop` does it for the cases that go through it. A case that reaches the
# tooling without asking is served by the tooling's own on-demand compile, at the price of a second compile rather
# than of a red suite.
#
# A case runs in a subshell; it prints nothing on success and a reason on failure, exiting non-zero.
#
# **The first line of a case body declares the files the case can be affected by** — `# files: <token> …`, tokens
# being repository-relative paths, a token ending in `/` for a directory and `*` for "any file at all".
# `tools/loop/tests/loop-selftest.sh --files <path> …` / `--from-git <base>` selects the cases a delta's paths declare, which
# is what lets the gate of a `tools/loop/**` delta run a handful of the 190 cases instead of all of them (723 s,
# measured 2026-10-23; issue #276). The declaration is over-approximated on purpose — a case costs seconds, a
# missed red case costs a landing — and a case that names nothing is declared `*`, so it is owed for any delta.
# This file is the one path a hunk is placed in rather than named (issue #917): a hunk inside a case body owes that
# case, and a hunk outside every body owes the whole set, so adding two cases no longer pays the suite from the base.
# `driver#everyCaseDeclaresTheFilesItCanReach` is what keeps a new case from arriving without one.
set -uo pipefail

# The declared set and the arm table are the suite's index, in its own file (issue #1108): the two regions a
# case-adding change must read to add or select a case, kept out of the file that holds every case body.
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"

loop_shell_cases() {
  # This file's own rows: the groups a move took into their own files are left to those files, and each of them reads
  # the same one declaration (issue #1129).
  loop_shell_cases_kept run report
  # The core's own case list, asked of the core itself rather than spelled a second time here: two spellings of one
  # list is exactly how a case comes to exist and not run (the change's requirement, "the core's cases are the
  # core's own, and the suite lists them with the shell's"). One line, one refusal, when no compiler answers.
  loop_core --cases
}

# The files a delta must touch for the *whole* case set to be owed, whatever the cases declare. Every engine script
# sources `lib.sh` and the profile, every case is dispatched by the suite's index and run by the driver, so a delta to
# one of them is owed everything: the declaration narrows a script's own cases, never the suite's own machinery. A core token
# ending in `/` is the directory it names and owns the paths below it, which is how a cases file a split puts beside
# the one the suite reads today is owed the whole set too (issue #1104).
loop_case_core_files() {
  printf '%s\n' 'tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-cases.sh tools/loop/tests/cases/ tools/loop/tests/loop-selftest.sh'
}

# The engine paths a case inherits by calling one of this file's helpers — `run_worktree` starts `worktree.sh`,
# `new_project` copies these two. The declaration above is what the driver selects on; this map is what
# `driver#everyCaseDeclaresTheFilesItCanReach` compares it against, so a helper that starts a new script, or a case
# that calls a helper and declares nothing it reaches, is named instead of silently narrowing the gate.
loop_case_helper_files() {
  printf '%s\n' \
    'run_state|tools/loop/state.sh' \
    'run_prescreen|tools/loop/prescreen.sh' \
    'run_worktree|tools/loop/worktree.sh' \
    'run_clean|tools/loop/loop-clean.sh' \
    'run_labels|tools/loop/labels.sh' \
    'run_report|tools/loop/report.sh' \
    'run_loop|tools/loop/run.sh' \
    'init_state|tools/loop/state.sh' \
    'new_project|tools/pi-child-events.sh tools/tooling.json' \
    'phase_fixture|tools/loop/state.sh' \
    'emit_driver|tools/loop/lib.sh' \

}

# The repository paths a case body names, with the engine's own variables read as the paths they stand for — the same
# reading the declaration `# files:` line was written with, so the two can be compared. Kept out of the case that
# compares them: a table of substitutions inside a case body is a table of paths that case would have to declare.
loop_case_body_paths() { # stdin: a case body → the paths it names, one per line, unsorted
  sed -e 's#\${LOOP_ENGINE}/#tools/loop/#g' -e 's#\$LOOP_ENGINE/#tools/loop/#g' \
      -e 's#\${LOOP_FIXTURES}/#tools/loop/tests/fixtures/#g' -e 's#\$LOOP_FIXTURES/#tools/loop/tests/fixtures/#g' \
      -e 's#\${LOOP_ISSUE_FIXTURES}/#tools/issues/tests/fixtures/#g' -e 's#\$LOOP_ISSUE_FIXTURES/#tools/issues/tests/fixtures/#g' \
      -e 's#\${LOOP_PROJECT_ROOT}##g' -e 's#\$LOOP_PROJECT_ROOT##g' \
      -e 's#\${root}##g' -e 's#\$root##g' |
    grep -o 'tools/[A-Za-z0-9_./-]*[A-Za-z0-9_-]' | sort -u
}

# ── the quota: the one condition outside the run that a wait clears ─────────────────────────────

# The reader is the project's and the engine knows only its **exit status**, so a case needs no provider and no
# network: a stub written into the throwaway project answers with the status and the lines a real reader would. It
# is written under the project's `.pi/` because that directory is gitignored — a plain file beside the tree would
# make the project dirty, which the run refuses before its pre-screen (issue #284).
# The switch has to be **explicit**, because the reader belongs to one provider: a run whose children are configured
# for another provider spends that provider's quota and nothing of the reader's, so a reader left armed would hold the
# run for a window it is not spending (measured on this reader: six hours of "the weekly quota has 0 % left"). Which
# provider a run spends is a project value the engine may not name (D1), so the operator says it — and the header is
# where the run records which of the three ways it took: the configuration, `--no-quota`, or the environment.
quota_stub() { # quota_stub <project> <status> [reason] [resume-at] → the LOOP_QUOTA_CMD value
  local p="$1" status="$2" reason="${3:-quota: the window is short}" resume="${4:-}"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'printf "%%s\\n" '
    printf "'%s'\n" "$reason"
    [ -z "$resume" ] || { printf 'printf "resume-at %%s\\n" '; printf "'%s'\n" "$resume"; }
    printf 'exit %s\n' "$status"
  } > "$p/.pi/quota-stub.sh"
  printf 'bash .pi/quota-stub.sh'
}

# A window the reader holds on is not a stop: the run pauses, which is why the status is its own (6) and the reason
# and the instant travel on stdout. An engine that read a hold as a refusal would count it towards the streak a run
# stops on — and two holds in a row would end a run that has budget and a queue.

# The rule the run's memory reading and its floor already follow: a check that cannot be made is not a refusal. A
# hold is a decision about the provider's answer, and an answer nobody received is not one — refusing on it would
# end a run because a socket was slow, which is the failure mode the rule exists to prevent.

# An empty key is the state the engine was in before the check existed: no command, no question, and the run's own
# bounds are the whole authority. The stub would touch a file if it were started, so the case asserts the absence of
# the call rather than the absence of an effect.

# A pause is not spent budget. Without this the whole hold would be a decoration: a window that returns in six hours
# would be waited for past the run's own deadline, the run would wake, read "deadline passed" and end — the very
# thing the hold was taken to avoid. The case spends the budget first, so the deadline is the only condition that
# could stop it, and reads the state after the hold.

# --------------------------------------------------------------------------- helpers

fail() {
  printf '  %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  [ "$1" = "$2" ] || fail "$3: expected '$1', got '$2'"
}

assert_contains() {
  case "$1" in
    *"$2"*) ;;
    *) fail "$3: '$2' not found in: $1" ;;
  esac
}

assert_not_contains() {
  case "$1" in
    *"$2"*) fail "$3: '$2' should not appear in: $1" ;;
  esac
}

assert_matches() { # assert_matches <text> <ere> <message> — the *shape* of a line, not a substring of it
  printf '%s\n' "$1" | grep -qE -- "$2" || fail "$3: no line matching /$2/ in: $1"
}

assert_line_count() { # assert_line_count <text> <ere> <expected> <message> — one line per boundary crossing
  local n
  n=$(printf '%s\n' "$1" | grep -cE -- "$2" || true)
  assert_eq "$3" "$n" "$4"
}

# The scratch tree of the one case being run: the driver gives every case a root of its own (`LOOP_CASE_TMP`, a
# directory below the suite's `LOOP_TMP`), so a tree a case leaves behind is inside the root that case's own sweep
# reads — and a tree that outlives the case is never another case's to trip over (issue #260). When the variable is
# not set the suite's root is used, which is the shape a hand-run of one case function keeps.
scratch() { mktemp -d "${LOOP_CASE_TMP:-$LOOP_TMP}/case.XXXXXX"; }

# A case's own remote replaces the one `new_project` provides (issue #1351 made the run push, so every throwaway
# project carries an `origin`): `remote add` refuses an existing name, and a case that failed on that refused for a
# reason of the harness's making rather than of the thing it measures.
set_origin() { # <project> <bare repository> → 0 the project's origin points here
  git -C "$1" remote set-url origin "$2" >/dev/null 2>&1 ||
    git -C "$1" remote add origin "$2" >/dev/null 2>&1
}

# A throwaway project: enough of this repository's shape that the loop's own scripts run unchanged — the
# profile the issue tooling discovers, a directory standing in for the submodule, a `local.prop*` the
# worktree does not inherit, and the gitignored skills it does not inherit either. `core/build` is ignored by
# its whole path and not by `build/`, so a *symlink* at that recorded scratch path is untracked and the
# removal has to refuse it on its own account (`worktree#keepsSourcesNotBuildOutput`).
# How long a case waits for a stub child to appear (issue #308): a host fact with a wide margin, not a property of
# the loop. Measured 2026-10-25, two Gradle compiles of a second session on the same host pushed an engine's first
# child past the 20 s that four of these waits allowed, and `run#childOutlastingTheWallClockIsCut` then read it as
# "the stub child never started" — a host's slowness reported as a defect in the engine. 60 s is three times the
# worst reading and still ends a case that is genuinely stuck.
STUB_READY_TICKS=600   # 60 s at 0.1 s per tick
wait_for_stub_child() { # wait_for_stub_child <ready file> → 0 when it appeared
  local i
  for i in $(seq 1 "$STUB_READY_TICKS"); do
    [ -e "$1" ] && return 0
    sleep 0.1
  done
  return 1
}

# A case that waits on a process it started bounds that wait itself (issue #860). The suite's own case bound is
# `LOOP_CASE_MAX_SECONDS` times the pool's width (`tools/loop/tests/loop-selftest.sh:196-198`), so a case whose run
# never takes the signal it was sent holds its slot — and the suite, and the gate behind it — for hours rather than
# for the fact it waits on. The tick is the one `wait_for_stub_child` above uses. The status the process ended with
# is kept in `WAIT_PID_STATUS`, because `wait` has to run in the case's own shell: a subshell cannot reap its
# parent's child, and a `$( … )` around the wait would answer the helper's status instead of the process's.
CASE_WAIT_TICKS=300   # 30 s at 0.1 s per tick — thirty times the 1 s TERM→KILL grace a run's trap gives its child
# The handshake a case waits on when it ends an item through the run's own ceiling (issue #1407): the worker, the
# continuation, the crossing and the run's record are four processes deep, and the case that watches them waited 60 s.
# That bound was the flake — `run#aContinuationEndedOnTheSameCeilingStopsTooWide` failed in CI on three branches and
# never on this host, because a pool of four on a small runner takes longer than 60 s to reach the record the case
# reads. 300 s is inside the suite's own case bound (`LOOP_CASE_MAX_SECONDS`), and it is still a bound: a run that never
# reaches the handshake fails the case, only later than it used to.
CONTINUATION_WAIT_TICKS=3000   # 300 s at 0.1 s per tick
wait_for_pid_end() { # wait_for_pid_end <pid> [ticks] → 0 it ended (WAIT_PID_STATUS), 124 it outlived them
  local pid="$1" ticks="${2:-$CASE_WAIT_TICKS}" i
  WAIT_PID_STATUS=124
  for i in $(seq 1 "$ticks"); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  kill -0 "$pid" 2>/dev/null && return 124
  wait "$pid" 2>/dev/null
  WAIT_PID_STATUS=$?
  return 0
}

# The wait for a run a case signalled is decided by the state that run writes, under a ceiling that is the pool's
# width and no duration this host measured (issues #928, #949). The tick ceiling above is a statement about the *run*
# — thirty times the 1 s grace its trap gives its child — spent as one about the machine: every case creates git
# repositories and forks a run, and a host carrying four sibling suites stretches those same one-second operations
# past thirty seconds. #928 answered that by measuring the staging a case pays before it signals and taking ten times
# it. Measured 2026-11-17, that derivation ran out anyway: in the `--from-git 5330313b` leg of a base-red whose gate
# pool carried four steps (`./gradlew test`, `loop-mutations --check`, `mutations-selftest`), the HUP case's staging
# came to 10 286 ms, the wait therefore allowed 1 020 ticks, and at that deadline the run's stop and its item were
# still empty (`.pi/issue-loop/base-red.log:1029`) while the same case passed alone on the same tree. A factor of a
# duration the load has already stretched is not a bound: the host that stretched 10.3 s of staging stretches the
# run's end by however much it likes, and the figure says nothing about by how much.
#
# What the load cannot stretch is *how many cases the suite starts beside this one* — the pool's width is the number
# of runs that can sit in front of this one's, and it is the same multiplier the suite's own case bound uses
# (`tools/loop/tests/loop-selftest.sh`: `LOOP_CASE_MAX_SECONDS` times the pool). So the ceiling is the 30 s a quiet
# host needs for every case the pool starts beside this one, read off `LOOP_SELFTEST_WORKERS`, which the suite
# exports; a case that runs with no pool named keeps the 30 s. The wait itself still ends on the state the run
# writes, so a run that recorded its stop and its item and ended answers at once; the ceiling only bounds a hang. At
# 30 s against the suite's 900 s per pool slot, such a wait has spent a thirtieth of the slot the suite would have
# given the case anyway, so it can never be red for a reason the case's own bound would not also report.
STOP_WAIT_TICK_FLOOR=300      # 30 s: what a quiet host needs, and what each case the pool starts beside this one adds
STOP_WAIT_END_TICKS=50        # 5 s: the grace the tail after the run's last state write gets, the case's own figure
STOP_WAIT_STATE_EVERY=3       # read the state every third tick: two `jq` processes ten times a second is load the host
                              # this wait exists for cannot spare, and the two facts are written once

# stop_wait_deadline → the ticks its wait allows, 0.1 s each: 30 s for every case the pool starts beside this one
stop_wait_deadline() {
  local workers="${LOOP_SELFTEST_WORKERS:-1}"
  case "$workers" in ''|*[!0-9]*|0) workers=1 ;; esac
  printf '%s' $(( STOP_WAIT_TICK_FLOOR * workers ))
}

# The two facts a signalled run's case asserts, read off the state that run writes: the stop it recorded and its item's
# result. A read that fails answers empty — a state caught mid-replacement is the state of a run still working, and the
# wait reads it again on its next tick.
run_stop_reason() { jq -r '.run.stop.reason? // ""' "$1" 2>/dev/null; }
run_item_result() { jq -r '.items[0].result? // ""' "$1" 2>/dev/null; }

# wait_for_run_stop <state file> <pid> [ticks] → 0 the run ended (WAIT_PID_STATUS is the status it took), 124 it did
# not inside <ticks>, which defaults to `stop_wait_deadline`'s ceiling. WAIT_STOP_SEEN and WAIT_ITEM_SEEN hold the last
# state read either way.
# The wait is spent on the state, not only on the clock: once both facts are there, the rest of the run's end — the
# in-progress label's removal, its item's record, the unlock and the exit — gets the small grace above instead of the
# whole deadline. That is what tells the two loaded-host readings apart: the state carrying both facts at a deadline
# with the process still standing is a trap that recorded everything and did not end, and the state empty at the same
# deadline is a trap that never ran. The process's own end still answers the wait, so a trap that ended without
# recording what it was supposed to end with is left to the caller's assertion to name rather than reported here.
wait_for_run_stop() {
  local f="$1" pid="$2" ticks="${3:-$(stop_wait_deadline)}" i
  WAIT_PID_STATUS=124
  WAIT_STOP_SEEN=""
  WAIT_ITEM_SEEN=""
  for i in $(seq 1 "$ticks"); do
    kill -0 "$pid" 2>/dev/null || break
    if [ $(( i % STOP_WAIT_STATE_EVERY )) -eq 1 ]; then
      WAIT_STOP_SEEN=$(run_stop_reason "$f")
      WAIT_ITEM_SEEN=$(run_item_result "$f")
      if [ -n "$WAIT_STOP_SEEN" ] && [ -n "$WAIT_ITEM_SEEN" ]; then
        if wait_for_pid_end "$pid" "$STOP_WAIT_END_TICKS"; then return 0; fi
        WAIT_STOP_SEEN=$(run_stop_reason "$f")
        WAIT_ITEM_SEEN=$(run_item_result "$f")
        return 124
      fi
    fi
    sleep 0.1
  done
  # Either it ended or the ticks ran out: the state is read once more, after the last thing the run writes, so what the
  # caller names is the state at the answer and not the one a tick before it.
  WAIT_STOP_SEEN=$(run_stop_reason "$f")
  WAIT_ITEM_SEEN=$(run_item_result "$f")
  kill -0 "$pid" 2>/dev/null && { WAIT_PID_STATUS=124; return 124; }
  wait "$pid" 2>/dev/null
  WAIT_PID_STATUS=$?
  return 0
}

new_project() {
  local dir repo
  dir=$(scratch); repo="$dir/repo"
  mkdir -p "$repo/tools" "$repo/app/src/main/cpp/libosmscout" \
           "$repo/.pi/skills/fix-loop" "$repo/.pi/skills/openspec-apply-change" \
           "$repo/openspec/changes/archive"
  cp "$LOOP_PROJECT_ROOT/tools/tooling.json" "$repo/tools/tooling.json"
  # The child adapter the configuration names is the project's own tooling, started relative to the project
  # root the way `LOOP_GATE_CMD` is: a project that wants the child's event stream copies this file beside
  # its own tools. Absent is a state a case can still run in (a plain-text agent command needs none).
  if [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ]; then
    cp "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" "$repo/tools/pi-child-events.sh"
  fi
  printf '.pi/\napp/build/\nbuild/\ncore/build\nlocal.prop*\n' > "$repo/.gitignore"
  printf 'cmake_minimum_required(VERSION 3.22)\n' > "$repo/app/src/main/cpp/libosmscout/CMakeLists.txt"
  printf '# machine-local SDK/NDK/Java paths\n' > "$repo/local.properties"
  printf -- '---\nname: fix-loop\n---\nfixture skill\n' > "$repo/.pi/skills/fix-loop/SKILL.md"
  # The fixture keeps a second gitignored skill directory beside the generated one so the seeding case can assert
  # what the engine does *not* copy: only `openspec-*` is seeded, and a versioned skill arrives with the checkout
  # (issue #255 — the retired `fix-loop` skill was the one that was copied and nothing read it).
  printf 'fixture skill\n' > "$repo/.pi/skills/openspec-apply-change/SKILL.md"
  git -C "$repo" init -q -b main >/dev/null 2>&1 || fail "could not create the throwaway repository"
  git -C "$repo" config user.email selftest@example.invalid
  git -C "$repo" config user.name selftest
  git -C "$repo" add -A >/dev/null 2>&1
  git -C "$repo" commit -qm init >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  # ...and the remote stands at that commit, because a forge merges on the remote and a clone of it must find a branch
  # (`--branch main`) to merge into. A case that never pushes pays one push.
  # A remote, because since #1351 the base moves when the forge merges a request — and a forge merges on the remote.
  # It is created *after* the repository: `git remote add` before `init` writes nothing, and the run's push then fails
  # with `'origin' does not appear to be a git repository` (the sentence this cost).
  git init -q --bare "$dir/origin.git" >/dev/null 2>&1 || true
  git -C "$repo" remote add origin "$dir/origin.git" >/dev/null 2>&1 || true
  git -C "$repo" push -q origin main >/dev/null 2>&1 || true
  printf '%s\n' "$repo"
}

state_file() { printf '%s\n' "$1/.pi/issue-loop/run.json"; }

# A nested tree that drives a copy of this driver: a git repository of its own, because the driver resolves the tree
# it sits in with `git rev-parse --show-toplevel` and must find the nested tree, not the one it was copied from; a
# `tools/loop/` of links to this project's engine with a `tests/` of its own beside them, because the driver copy and
# the case's stub cases file land beside the engine and never through a link into this suite's own test directory;
# and the issue tooling linked in. Prints the tree's root.
nested_tree() { # <dir> → "<dir>/nested"
  local d="$1/nested" f
  mkdir -p "$d/tools/loop/tests" || fail "could not create the nested tree"
  # The profile names every path the suite sources, and the nested suite fills the cases file itself: a path the profile
  # names is sourced, never skipped, so each of the others is written here and declares nothing (issue #1130).
  for rel in $(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1 | sed -e 's/^[^"]*"//' -e 's/"$//'); do
    case "$rel" in tools/loop/tests/loop-cases.sh) continue ;; esac
    mkdir -p "$d/${rel%/*}" || fail "could not create the nested cases directory for $rel"
    printf '%s\n' 'loop_shell_cases() { :; }' > "$d/$rel" \
      || fail "could not write the nested cases file $rel"
  done
  for f in "$LOOP_ENGINE"/*; do
    [ "${f##*/}" = tests ] && continue
    ln -s "$f" "$d/tools/loop/${f##*/}" || fail "could not link ${f##*/} into the nested tree"
  done
  ln -s "$LOOP_PROJECT_ROOT/tools/issues" "$d/tools/issues" || fail "could not link the issue tooling into the nested tree"
  git -C "$d" init -q >/dev/null 2>&1 || fail "could not make the nested tree a repository"
  cp "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" "$d/tools/loop/tests/loop-selftest.sh" \
    || fail "could not copy the driver"
  printf '%s\n' "$d"
}

run_state() { local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/state.sh" "$@" ); }
run_prescreen() {
  local p="$1"; shift
  ( cd "$p" && GH_STUB_RECORD="${GH_STUB_RECORD:-$p/gh.log}" bash "$LOOP_ENGINE/prescreen.sh" "$@" )
}
run_worktree() { local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/worktree.sh" "$@" ); }
run_clean() { local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/loop-clean.sh" "$@" ); }
run_labels() { local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/labels.sh" "$@" ); }
run_report() { local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/report.sh" "$@" ); }
# A case that starts the engine asks for the core first: the engine writes through `tools/issues/*.sh`, whose Java
# core the driver compiles on request rather than before the case list is known (issue #261).
# A run starts on a **published** base (issue #1351): the forge merges onto the remote's base, and the base it merges
# onto is the one the run's own tree holds only once it has been pushed. A case that commits on the base after
# `new_project` — a fixture's `.gitignore`, a hand-landing — would otherwise diverge from the remote, the forge's merge
# would not descend from the local tip, and the fast-forward into the project tree would fail on a landing that had in
# fact happened (measured 2026-12-14: `run#childWriteOutsideTheWorktreeIsNoted` read `landing local` on a merged
# request). The publish is the harness's, so every case pays it once and none has to remember it.
publish_base() { # <project> — the base the run will land onto is the one the remote holds
  local p="$1" ref local_tip remote_tip
  ref=$(git -C "$p" rev-parse --abbrev-ref HEAD 2>/dev/null) || return 0
  local_tip=$(git -C "$p" rev-parse --verify --quiet "$ref" 2>/dev/null) || return 0
  # The remote is read first, and pruned: a case that re-points `origin` at a fresh bare keeps the tracking refs of the
  # remote it replaced, and a stale one reads as "already published" — the bare then stays empty and the forge has
  # nothing to clone (measured 2026-12-14: `merge-refused` on a request whose head was never pushed).
  git -C "$p" fetch -q --prune origin >/dev/null 2>&1 || true
  remote_tip=$(git -C "$p" rev-parse --verify --quiet "refs/remotes/origin/$ref" 2>/dev/null || true)
  # Only a base that is *behind* is published: a case that traces git's own calls (`noPushWithoutTheFlag`) counts a
  # push as the run's, and a publish of a base that is already there would be the harness's.
  [ "$local_tip" = "$remote_tip" ] || git -C "$p" push -q origin "$ref" >/dev/null 2>&1 || true
}
# The phases the case's own run reached, recorded for the one check that reads them (issue #1778). A run reports every
# boundary it crosses with `progress <phase>` (lib.sh), and those lines are the run's own event file — so what the case
# did is a fact the engine keeps, not something a helper has to guess from the call it made.
loop_case_record_phases() { # <project> — appends `<case>	<phase>` for every phase this run reported
  local p="$1" events case_name trace phase
  case_name="${LOOP_CASE_NAME:-}"
  trace="${LOOP_CASE_PHASES:-}"
  [ -n "$case_name" ] && [ -n "$trace" ] || return 0
  events="${LOOP_RUN_EVENTS:-$p/.pi/issue-loop/run-events.jsonl}"
  [ -f "$events" ] || return 0
  # The run's own record names each boundary it crossed: `{"kind":"progress","phase":"<name>",…}` (events.tsv's
  # `progress` row). One name per line, deduplicated, and the phase name is the row `phases.tsv` owns.
  for phase in $(sed -n 's/.*"kind":"progress".*"phase":"\([a-z-]*\)".*/\1/p' "$events" 2>/dev/null | sort -u); do
    [ -n "$phase" ] || continue
    grep -qx "$case_name	$phase" "$trace" 2>/dev/null && continue
    printf '%s	%s\n' "$case_name" "$phase" >> "$trace"
  done
}

# The run's own status is what the caller reads (a refused run exits 2, and a case asserts exactly that), so the phase
# recording happens beside it and never in place of it.
run_loop() {
  core_ensure
  local p="$1" rc=0
  shift
  publish_base "$p"
  ( cd "$p" && bash "$LOOP_ENGINE/run.sh" "$@" ) || rc=$?
  loop_case_record_phases "$p"
  return "$rc"
}
# The same run, with one signal's disposition put back to the default in the process that becomes `run.sh` (issue
# #978). A suite that was started detached — `nohup`, which is how the gate starts its own steps — hands every case
# `SIGHUP` **ignored**, and no process in that tree can install a trap for it: POSIX says a shell cannot trap or reset
# a signal it inherited ignored, so `trap … HUP` succeeds and does nothing. The reset has to happen where the process
# is started, which is here; `env`'s `--default-signal` is the one caller-side lever a shell has for it.
run_loop_resetting_hup() { core_ensure; local p="$1"; shift; ( cd "$p" && env --default-signal=HUP bash "$LOOP_ENGINE/run.sh" "$@" ); }

# A profile whose child may run `<seconds>` and no longer (issue #663). The bound the run gives a child is the
# larger of the floor and what one item's gate owes, so a case that shortens the floor alone would still be given
# the gate's seconds: this writes both — the floor as asked, and the gate's number blank, which is what a project
# with no build system records. The case keeps its own `grep -qx` on the floor it asked for.
conf_with_child_cap() { # <seconds> <out file>
  sed -e "s/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=$1/" \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=/' "$LOOP_CONF" > "$2"
}

scenario() { printf '%s\n' "$LOOP_FIXTURES/scenarios/$1"; }

# A project that carries the readiness checker its profile names and one prepared change in the *source* tree — the
# shape a tier-B item is filed with (`finding-shape-at-filing`). The change passes the checker unless the case asks
# for the unready one, whose `## Open decisions` names a fork. Nothing is committed: an unarchived change is
# gitignored, which is why the run has to copy it in.
tier_b_change() { # <project> <change name> [ready|unready]
  local p="$1" name="$2" ready="${3:-ready}"
  cp "$LOOP_PROJECT_ROOT/tools/check-change-readiness.sh" "$p/tools/check-change-readiness.sh" ||
    fail "could not copy the readiness checker into the project"
  # The checker is tracked and the live change is **not** ignored (issue #1455): a change is committed with the item's
  # first work, so the fixture project carries the rule this project carries.
  git -C "$p" add .gitignore tools/check-change-readiness.sh >/dev/null 2>&1 &&
    git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
      commit -qm 'the readiness checker for the prepared change' >/dev/null 2>&1 ||
    fail "could not commit the project's readiness checker"
  mkdir -p "$p/openspec/changes/$name/specs/demo" "$p/openspec/changes/$name/evidence" ||
    fail "could not create the prepared change"
  printf '# Proposal — the prepared change\n\nsurface: 1 case added — `grep -c demo tools/loop/tests/loop-cases.sh`\n' \
    > "$p/openspec/changes/$name/proposal.md"
  if [ "$ready" = ready ]; then
    printf '# Design — the prepared change\n\n## Open decisions\n\nnone\n' > "$p/openspec/changes/$name/design.md"
  else
    printf '# Design — the prepared change\n\n## Open decisions\n\n- which bound does the row ship with?\n' \
      > "$p/openspec/changes/$name/design.md"
  fi
  printf '## ADDED Requirements\n\n### Requirement: demo\n\nThe demo exists.\n\n#### Scenario: the demo\n\n- **WHEN** x\n- **THEN** y\n- **Case**: `demo#theCase`\n' \
    > "$p/openspec/changes/$name/specs/demo/spec.md"
  printf 'the evidence the change cites\n' > "$p/openspec/changes/$name/evidence/readme.txt"
}

init_state() { # a run state the pre-screen needs before it can write its queue
  run_state "$1" init --items "${2:-1}" --minutes "${3:-90}" >/dev/null || fail "state init failed"
}

gh_log() { printf '%s\n' "$GH_STUB_RECORD"; }
pi_log() { printf '%s\n' "$PI_STUB_LOG"; }

# The stub child's fixtures. `worker` is the report the worker prints, `reviewer` the reviewer's, and the
# action leaves a real change in the tree so the wrapper's own commit and verification run for real.
#
# The tree work belongs to the **change** child and not to the tail child the run starts after the gate (issue #744):
# the tail's job is the archive the gate child already left, and a fixture that wrote the change a second time would
# overwrite it — measured on `run#aCorrectiveRoundIsHandedTheCorrections`, whose round-2 worker's content was
# rewritten by the round-2 tail before the run measured the round's diff. It does not belong to the **gate** child
# either (issue #758): that child is started on a change already in the tree, so an action that rewrote it would
# replace the diff the pre-gate round has just read.
stub_write() { # stub_write <dir> <worker-report> <reviewer-report> [extra-action]
  local dir="$1" worker="$2" reviewer="$3" extra="${4:-}"
  printf '%s\n' "$worker" > "$dir/worker-report.txt"
  printf '%s\n' "$reviewer" > "$dir/reviewer-report.txt"
  printf '%s\n' "$STUB_GATE_REPORT" > "$dir/gate-report.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker-tail*) ;;\n'
    printf '  worker-gate*) ;;\n'
    printf '  worker*)\n'
    printf '    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence\n'
    printf '    printf "archived\\n" > openspec/changes/archive/2026-01-01-fix-demo/proposal.md\n'
    printf '    mkdir -p app/build/test-results/loop-gate\n'
    printf '    printf "<testsuite tests=\\"1\\" failures=\\"0\\"></testsuite>\\n" > app/build/test-results/loop-gate/TEST-demo.xml\n'
    printf '    cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml\n'
    printf '    printf "the fix\\n" > demo-fix.txt\n'
    printf '    ;;\n'
    printf 'esac\n'
    [ -z "$extra" ] || printf '%s\n' "$extra"
  } > "$dir/worker-action.sh"
  export PI_STUB_REPORT_WORKER="$dir/worker-report.txt"
  export PI_STUB_REPORT_REVIEWER="$dir/reviewer-report.txt"
  export PI_STUB_REPORT_GATE="$dir/gate-report.txt"
  export PI_STUB_ACTION="$dir/worker-action.sh"
  export PI_STUB_LOG="$dir/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$dir/gh.log"; : > "$GH_STUB_RECORD"
}

# The report the **change** child prints when the run has deferred the gate to a child of its own (issue #758): the
# diff marker in place of a gate line, and no verdict — the child that runs the gate prints the gate line and the tail
# after it writes the verdict. A case that models a gated item under the pre-gate shape uses this one.
STUB_CHANGE_REPORT='LOOP-DIFF-READY: fix-demo
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)'

STUB_WORKER_REPORT='LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 (fixture)'

# The report the child that **ran the gate** prints since issue #744: the gate line, and no verdict — the verdict is
# the tail child's to write. A case that models a real gated item uses this one, so the arm that starts the tail from
# a report that answers nothing itself is the arm the case exercises.
STUB_GATE_REPORT='LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 (fixture)'

# A falsified skip: the worker measured that the item's premise does not hold. Both halves are there — what the
# item blames and what was measured instead, with how it was taken — and the tree is untouched.
STUB_FALSIFIED_REPORT='LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: falsified
LOOP-FALSIFIED: the acquire await the item blames
LOOP-MEASURED: 12-17 ms measured by MapCanvasViewModelNavEndRestoreTest, probe reverted
LOOP-ROOT-CAUSE: the acquire await the item blames
LOOP-RED-TEST: none — nothing was changed
LOOP-GATE: not run — the tree is unchanged'

stub_success() { # stub_success <dir> — a run that produces a change and a passing review
  stub_write "$1" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The tracker's writes are recorded into the case's own directory unless the case named one (issue #1351): the stub
  # refuses a write it cannot record, and since the forge is the only road into the base a refusal there is a landing
  # that never happens. `export` because the stub is a separate process.
  export GH_STUB_RECORD="${GH_STUB_RECORD:-$1/gh.log}"
  : >> "$GH_STUB_RECORD" 2>/dev/null || true
}

# A worker action that differs per *invocation*. The stub is handed one action for every worker process, so a case
# whose second item must not repeat its first — two merges, a stale gate result — needs the tree to carry something
# of its own per item. The action counts its own calls first and the body may name that count as `$n`.
#
# The count is per **item**, and the worker phase is two children since issue #744: the gate child increments it and
# the tail child of the same item — the prompt whose name carries `-tail` — reads the value it left, so a body keyed
# on `$n` writes item n's tree once and the tail sees the same n instead of starting item n+1.
stub_per_item_worker() { # stub_per_item_worker <dir> <worker-report> <reviewer-report> <body>
  local dir="$1"
  printf '%s\n' "$2" > "$dir/worker-report.txt"
  printf '%s\n' "$3" > "$dir/reviewer-report.txt"
  {
    printf 'n=$(cat "%s" 2>/dev/null || printf 0)\n' "$dir/per-item-count"
    printf 'case "$1" in\n'
    printf '  worker-tail*) ;;\n'
    printf '  worker-gate*) ;;\n'
    printf '  worker*)\n'
    printf '    n=$((n + 1)); printf "%%s\\n" "$n" > "%s"\n' "$dir/per-item-count"
    printf '%s\n' "$4"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$dir/worker-action.sh"
  export PI_STUB_REPORT_WORKER="$dir/worker-report.txt"
  export PI_STUB_REPORT_REVIEWER="$dir/reviewer-report.txt"
  export PI_STUB_ACTION="$dir/worker-action.sh"
  export PI_STUB_LOG="$dir/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$dir/gh.log"; : > "$GH_STUB_RECORD"
}

run_one_item() { # run_one_item <project> <dir> [run.sh args…]
  local p="$1" d="$2"; shift 2
  # Since #1350 the forge is the only road into the base, so a case that expects a landing needs a forge that really
  # merges: the scenario is copied (the shared directory is not written), a bare remote stands beside it, and the stub
  # is told to land the request with a real commit. A case that wants the forge to refuse stages that itself.
  mkdir -p "$d/fixture" 2>/dev/null || true
  cp -r "$(scenario one)"/. "$d/fixture"/ 2>/dev/null || true
  : > "$d/fixture/forge-merge"
  if ! git -C "$p" remote get-url origin >/dev/null 2>&1; then
    git init -q --bare "$d/origin.git" >/dev/null 2>&1 || true
    git -C "$p" remote add origin "$d/origin.git" >/dev/null 2>&1 || true
    git -C "$p" push -q origin main >/dev/null 2>&1 || true
  fi
  export GH_STUB_DIR GH_STUB_REPO GH_STUB_RECORD
  GH_STUB_DIR="$d/fixture"
  GH_STUB_REPO="$p"
  # The forge's writes are writes: the stub refuses one with no record file, so a run asked for a change request would
  # stop at `pr create` and never reach the merge (the reason #1350's landing needs this beside the marker).
  GH_STUB_RECORD="${GH_STUB_RECORD:-$d/gh.log}"
  : >> "$GH_STUB_RECORD" 2>/dev/null || true
  # The forge merges the way the profile asks (issue #1351), and a case that reads the base's history reads the
  # commits the item made — a squash collapses them into one and the subjects the run wrote are gone. The shipped
  # profile's choice is the project's; the suite hands this run a profile that keeps them, so a landing case asserts
  # what the run committed and not how the host merges. A case that wants the shipped method hands its own
  # `LOOP_CONF`, and this leaves it alone.
  # The profile's own name, and not `$d/loop.conf`: a case that hands the cleaner or the suite a profile of its own
  # writes `$d/loop.conf` too, and `sed … "$LOOP_CONF" > "$d/loop.conf"` then truncated the file it was reading, so
  # that case ran on an **empty** profile — no `LOOP_WORKTREE_SCRATCH_PATHS`, no `LOOP_TMP_DIR` — and reported nothing
  # while its fixture stood in place (measured 2026-12-15: `clean#reportsWithoutApplyAndRemovesWithIt` red on every tree
  # since the forge landed, with six more cases writing their profile the same way).
  if [ -z "${LOOP_CONF:-}" ] || [ "$LOOP_CONF" = "$LOOP_ENGINE/loop.conf" ]; then
    sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$LOOP_ENGINE/loop.conf" > "$d/run-one-item.conf" \
      2>/dev/null && export LOOP_CONF="$d/run-one-item.conf"
  fi
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 "$@"
}

# ----------------------------------------------------------------------------- cases: state



# The streak a run stops on is read for one prediction: a **refusal** predicts the next item's failure — the same
# gate, the same provider, the same tree — and a block the run's own bound caused predicts nothing, because the next
# item starts a fresh worker on a fresh tree (issue #786). Measured 2026-11-05: five of six runs stopped on the
# streak with 758 of 3 211 budgeted minutes used, and six of that day's eight blocks were bound cuts — the first run
# that carried the per-role turn bounds ended after 156 of its 480 minutes, with three of six items' workers ended
# at exactly 110 turns. The pair therefore holds refusals only, and a state written before the mechanism existed
# (two `blocked` items and no `stopReason`) still stops the run, which is the reading it always had.

# The streak is the run's own recorded count, not the pair the engine shipped with (issue #804). A pair is the
# shortest evidence a prediction can rest on, and over 2026-11-05/06 it was the one thing that ended eight of twelve
# runs with 55–90 % of their budget unused; a project that knows its refusals are one item's bad luck, not its tree's
# state, raises the count and the run keeps working. The case writes a count of its own — one the configuration does
# not carry would satisfy an assertion read from today's value and still be wrong.

# The floor a caller is refused by is the run's own measurement (issue #206): the cheapest wall time of the
# items this run has finished, times the spread the measurements show (1.5). Both numbers the refusal compared
# are named, so an operator can see whether the floor is honest. The configured minimum is not a lower bound of
# a derived floor any more — it governs only a run with no history (issue #674): one constant for every item
# made a run of 10-15 min skips stop up to ~50 min before its deadline.



# A run that finds another run's lock is refused — and the refusal has to come *before* the run writes
# anything, so the live run's record is still the live run's. The lock was taken at the end of the
# start-up, so the refused run had already replaced the state, rewritten the queue and merged a branch
# (measured 2026-10-22: the run that started at 19:34 replaced the state of the run that started at 18:46,
# merged that run's unfinished item into main, closed it, and was refused at the lock two minutes into a
# 240-minute budget).

# The lock is a lease, not a tombstone. A run that was killed with a signal no trap can catch leaves its
# lock behind, and a lock whose owner is not running any more must not refuse every run that follows it:
# the next run takes it over and says so (measured 2026-10-22: the run killed at 19:19 left the lock, and
# the run that started at 19:34 was refused by it after having replaced the live run's state).

# A finished run's counters, verdicts and stop reason live in one file, and `init` writes over it: the file is
# kept first, under the start time it carries itself, so a run that has ended can still be asked what it did
# after the next run has started (issue #207).

# A run that was killed or crashed recorded no stop, and restarting over it must stay possible — a flag to
# confirm would make a crashed run unstartable — but the state it loses is announced on stderr, not dropped
# silently (issue #207).

# The base a run records is the base *branch*'s commit, not the commit the project tree happens to have checked
# out. A machine somebody works on is on a feature branch, so recording `HEAD` made the run refuse its own first
# item as a stale base — after the whole pre-screen had been paid for (issue #301, measured 2026-10-24: a run on
# `fix/issue-44-…` recorded `a0ca0f35` while `main` was `a0a15fe0`, 12 commits ahead since before the run opened;
# 0 items and 0 steps in 3 minutes of an 8 h budget, with the stop reason claiming `main` had advanced while the
# run was open). Every other reader of the base names the base branch — `run.sh` after a merge, `loop-clean.sh`,
# and `worktree.sh`'s `check_base` that refuses a stale one — so `init` was the only place that read `HEAD`.

# The base branch is one of *this project's* values, so it is a `loop.conf` key rather than a literal in the shared
# library: a project whose base branch is not `main` edits the key where it edits its gate command, and an inherited
# `LOOP_BASE_REF` only overrides it, because the configuration is sourced after the environment and fills what the
# environment left unset (issue #303).

# What a run's numbers were measured against travels with them (issue #815). The item that prices the result cap
# (#791: 69 trims cut 817 168 characters down to 552 000 and the item still died at a 200 104-token context) asks for
# one run at another `LOOP_TOOL_RESULT_MAX_CHARS`, judged against the 8 000 baseline — and the state of neither run
# named the bound it ran under. The value has one home, `tools/loop/loop.conf`, which is a line a person edits between
# runs, so the comparison was read off that file at the time somebody read it rather than off the record. The run now
# records the four numbers an item's figures are read against: the character bound a result is cut at, the warning and
# stop bounds on the context an item's turns cost, and the byte bound on the composed worker prompt every turn of the
# item re-sends (issue #1082). The case pins each to the file's own number rather than to a literal, so a key that
# moves and a record that stops following it are the same failure.




# A role can be started by a command of its own — how a project puts its reviewer on a cheaper model without
# touching a phase. The key is derived from the prompt's name, so the case asserts both halves: the reviewer's
# child went through the configured command, and no child of the roles that record nothing did. What the header says
# changed with issue #821: it names the roles that do not run on the project's command, and the round before the gate
# is one of them, because it inherits the reviewer's key rather than falling to the project's one.


# A role the engine starts is never left on the project's one command when the role it belongs to records a command
# (issue #821): the pre-gate round reads the largest diff of an item and is a `REVIEWER_*` role, so it inherits
# `LOOP_AGENT_CMD_REVIEWER` — the key of the role its name qualifies — rather than the project's command, and the
# header names it, because a run that spends a different command on part of its work is not the same run as one that
# does not.

# The round a refusal buys answers a findings list and plans nothing, so it is a role of its own and not the worker's
# second pass (issue #821): it is started on `LOOP_AGENT_CMD_WORKER_REWORK` and ended at
# `LOOP_CHILD_TURNS_MAX_WORKER_REWORK`, both read through the same `child_role` indirection the other roles use.

# The item's class is a work input the run reads before any child starts (`run.sh`'s label read), so a project can
# price a feature's worker pass apart from a bug's (issue #821): the class refines the key of the role it is spelled
# after, and a role's own key still wins over its head's class key.

# An item that ends `blocked` records **which mechanism** stopped it — a review round that refused the change,
# or a base the branch could not be merged onto — instead of the single word `blocked` that stood for both
# (issue #280, the decision recorded on it: keep both stop rules, make their spend attributable). Measured over the
# archive on 2026-10-23: the 10 refusing rounds and the 1 unmergeable attempt cost 221.7 M tokens, 19 % of every
# archived run, and the note's prose was the only thing that said which mechanism each one was, so neither a
# report nor a person could total one mechanism's spend without parsing that prose.

# An adoption — the run finding a finished branch an earlier attempt left, merging it and starting no child of its
# own — is a fact of the record and not of its note (issue #1064). The closure `adopt_finished_attempt` wrote carried
# the branch, the commits, the change, the evidence and the landed sha, and nothing that said the item was landed
# from a previous attempt's work rather than worked by a child of this run, so a figure derived from `.items` read the
# two closures alike. `done --adopted yes` records it beside `merged`; a record written without the flag carries it
# null, so a state written before the field existed keeps the reading it has, a second account of the item merges
# the fact the way it merges the note, and a value that is not `yes` is refused before anything is written.


# An adoption the tree refused is recorded on the pre-screen's own entry for that item, never on a record of the
# run's — the item was not worked, so there is no block to carry the mechanism (issue #794). The writer therefore
# keeps the verdict, the reason and the branch the pre-screen read, adds the mechanism and the refusal beside
# them, and refuses an item that is not one of this run's exclusions or one the run has already recorded: a
# mechanism belongs to one record, and a second one would double-count the item as two kinds of stop.

# A child is started with the run's identity in its environment (`run_child` exports `LOOP_STATE_FILE` and
# `LOOP_WORKTREE` so all of the run's children agree on it), and the gate of any change that touches
# `tools/loop/**` is this very suite. Measured 2026-10-20 (issue #214): a live run's state was replaced five
# times — each time with a fixture's base, queue and budget — while its worker was still working the item, and
# the run then walked the fixture's queue. The rule that stops it is `lib.sh`: a path the environment names
# outside the tree this process resolved is not this tree's run, and is ignored. `run_child` keeps exporting
# them, because a fixture's run is a real run and its stub child reads them too.

# A landing's own commit is what attaches it to the pipeline run it caused, and the record has no field for one
# until `done` is handed one (issue #709). Two facts: the commit is stored beside the branch, the count and the
# evidence, and a value that is not a commit is refused rather than stored — a wrong commit would score a run that
# belongs to nobody.

# The score is read once per landing and stored, so the report prints a number without a network read of its own
# (issue #709). The fixture carries both facts a naive read gets wrong: the commit's push run failed while a
# scheduled run of the *same* commit succeeded and is newer, so a scorer that takes the newest run calls this
# landing green.

# "No run" is not "the build was fine". A landing whose commit the tracker answers no finished push run for stays
# unscored and names its reason, so the report counts it apart instead of as a landing that did not redden `main`
# (issue #709, and the rule `report#noRoundOrWallPrintsDashNotZero` keeps for every other figure).

# A close over a gate that did not pass is a judgement, and the record keeps it (issue #811): the clause the item
# was waived with and the suite that clause names land beside the tally, and the report counts them. Measured
# 2026-11-06: 3 of the 7 items that run closed carry `errors=1` / `failures=1` beside `verdict: closed`, each waived
# in the prose of its closing child's transcript, so the same flake was diagnosed twice and counted zero times.

# The other half of the same rule: an item closed over a red tally with no waiver is refused, because the judgement
# then exists only inside the child's transcript — the item reads `closed` with `errors=1` and no report can count
# it. The refusal is the closed vocabulary the run's own writing keeps (issue #811).

# ----------------------------------------------------------------------------- cases: prescreen


# One harness improvement after every four other items: it is mixed in, never leading, and it does not push an
# app bug back. The fixture has one harness improvement and nine app bugs, so the improvement takes rank 5.

# A profile may still refuse a class, and then the pre-screen refuses it exactly as before: the feature path is
# this project's configuration, not an assertion of the engine.

# The verdict names the judgement, not a value of the project's class namespace (issue #1030). The case above
# refuses `feature`, the one class for which the old word happened to read true, so it was green over a verdict that
# spelled a class the refused item need not carry and that the portability rule forbids the engine to name.

# A missing citation is reported, not refused (#281): a path the tree does not hold has several legitimate
# causes — a path the change itself creates, a deleted path the body says was deleted, a run's own artefact —
# and the refusal that read every one of them as a lost citation cost 35 items their place in the queue, 18 of
# them for a citation that was no longer stale at all. The token is named in the item's record and the item is
# work.

# The refusal is not a line in a machine-local file (issue #163): the verdict an item cannot escape by
# itself is written to the tracker by the run's own script, the authorisation label is left as the owner
# put it, and a dry run writes nothing. A citation is no longer one of those verdicts (#281), so the case
# rides the refused class, which is.

# A fix that has to be committed inside the submodule is not work this loop can deliver: the run and
# `worktree.sh end-item` may neither commit nor push there, so the item is a person's patch plus the gitlink bump
# that follows it (issue #254). Measured 2026-10-22: #30, #60 and #122 each spent a worker phase to reach exactly
# that question, and the owner's answer on #60 was a pre-screen rule as the durable guard. The signal is the
# author's **stated claim** — a line of its own beginning `The fix lands in the submodule` — and never the
# submodule's path or name, which a body quotes as evidence (issue #314).

# The other half of the same rule, and the defect #314 measured: the signal is the author's claim and never the
# submodule's path. Three items of the loop's own tooling — #309, #310 and #305 — were parked as submodule patches
# because their bodies quote `app/src/main/cpp/libosmscout` as the file a dirty tree was seen on. Evidence is not
# the claim, and neither is the marker quoted back at the reader: the phrase has to stand on a line of its own.

# One candidate the tracker refuses to answer for is an unknown, not a verdict and not the end of the screen
# (issue #231's rule, applied per read). Until 2026-10-27 the first failed `gh issue view` ended the pre-screen —
# `loop_die`, exit 2 — and the run with it, so a 321-candidate screen was worth one flaky answer; the reason was not
# even recorded, because `loop_issue_json` sent the seam's retry and `tracker-unreachable` lines to /dev/null.

# The other side of the same rule: when *nothing* answered, an empty queue is not "nothing eligible". The screen
# stops with a reason instead of reporting a tracker that refused every item (issue #231: an outage is not a verdict).





# The tracker's dependency edge (#919): a candidate the tracker holds blocked is not work, and the verdict names the
# predecessor so the next run re-reads the same edge. No label is written for it — the edge is already visible on the
# tracker — and the predecessor's *state* is what clears it, so landing it unblocks the child with no write of ours.

# #913: a run that recorded an item blocked must not start the items that name the same change. Measured
# 2026-11-14T13:41:53Z: the run recorded #898 blocked (its `child-blocked` prerequisite never landed), then started
# the six items of the same change's task list — 160 turns, 254 tool calls and 4.97 M tokens for 0 landings. Those
# items carry no edge to each other; what they share is the change, whose earlier task was the prerequisite.

# The verdict is a role key, so a project that declares none blocks nothing — and a profile written before the key
# existed is read the same way, which is why `LOOP_OPTIONAL_ROLE_KEYS` carries it and an omitted key is not a
# half-adapted profile.


# The pre-screen's verdicts ARE values of the profile's vocabulary, so the profile's `roles` section is
# where they are read: rename the device verdict there and the pre-screen's verdict for a device-gated item
# changes with it, which is what tells a literal from a value read at run time (issue #162, D16).

# A branch whose work landed as a *new* commit. The loop lands an item's work as `fix: … (#N)`, and a branch
# that was landed by hand is re-landed as a fresh commit, so the branch is never an ancestor of the base while
# its patch is in it. What decides whether the work is there is the patch, not the commit object (#228).
landed_branch() { # <repo> <issue> <slug> → the branch the base's history carries by patch, not by ancestry
  local p="$1" branch="fix/issue-$2-$3" base
  base=$(git -C "$p" rev-parse HEAD)
  git -C "$p" checkout -q -b "$branch" "$base" || fail "could not create the attempt branch"
  printf 'the landed work\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the attempt's own work" >/dev/null 2>&1 || fail "could not commit the attempt"
  git -C "$p" checkout -q main || fail "could not return to the base branch"
  git -C "$p" cherry-pick "$branch" >/dev/null 2>&1 || fail "could not land the attempt's patch as a new commit"
  # a landing is its own commit: `fix: <slug> (#N)`. Amending the message is what makes the object differ from
  # the attempt's commit while its patch stays the same — the case is about identity, not about content.
  git -C "$p" commit -q --amend -m "fix: the landed work (#$2)" >/dev/null 2>&1 || fail "could not amend the landing"
  # …and the base it landed on is published, because since #1351 a base that never reached the remote is a base no
  # forge merged onto, and the sweep reads the base the run will build on (the published one).
  git -C "$p" push -q origin main >/dev/null 2>&1 || true
  printf '%s\n' "$branch"
}

# Whether an item was already attempted is held by git, not by the tracker, so the pre-screen asks git the
# same question `worktree.sh start-item` asks — asked on the branch *prefix*, because the slug is not known
# before the title is read (issue #175). A branch that carries a **finished** attempt — one archived change of
# its own plus a green verification record — is the owner's decision: the run may adopt it, and redoing it
# would throw a reviewed change away. The decision is recorded where a person reads it, before any item is
# picked and before a budget slot is spent on it; the start's own check stays the authoritative one.

# A branch that carries commits but no archived change of *its own* is a blocked attempt, not a finished one:
# nothing on it states a question a person could answer, and the work it holds is not thrown away by starting
# over because the run renames the branch aside (`start-item`). The pre-screen therefore queues the item.
# #230 is the measured shape (issue #232): its branch carried four commits, nothing in `openspec/changes/archive`
# of its own — and the one archived change its history did add came in on an unrelated item's commit, which made
# the adoption refusal name a change with no relation to the item.

# A refund the reviewer refused and whose rework the run's own bound ended is the same kind of thing (issue #788):
# nothing on the branch states a question a person could answer — the round was asked and answered, and the phase
# that did not finish is the answer to the refusal — so the item is work the next run resumes, not a decision it
# asks its owner for. Read as the refusal (or as a round that passed), the branch spends a slot of the decision cap
# on a question the loop itself created: measured 2026-11-05, 8 of the 14 eligible decisions read "retry the item, or
# abandon it — the child reached the recorded turn bound", against a cap of 10, and the 12:45:35Z run never started.


# An answer a person recorded is the item's next phase, not a question to ask again (issue #847).
# `answer.sh --continue` removes `agent/needs-decision` and the hold, and the next pre-screen read the branch
# again — a reviewer's refusal is its owner's (#185) — and wrote both back with a fresh escalation comment, so the
# answer was recorded and re-asked for ever: measured 2026-11-10 on #830, whose answer at 05:40:15Z was re-escalated
# at 08:20:31Z with the same sentence, and on #845 `review-refused`, #832 and #837 `archived-not-green` under the
# identical reason. The item is worked again on its own branch, the shape a blocked attempt's branch already gets
# (#232): its commits are kept under a leftover name and the branch is cut fresh from the base.
#
# What binds the answer to the attempt is the question it quotes: the branch rule's question names the branch and
# the head commit it carries, so an answer that quotes *this* attempt's question is the owner speaking about this
# attempt, and an answer to an earlier attempt's question leaves the current one standing.

# The other half of the same reading: an answer binds to the attempt whose question it quotes, so an answer to an
# earlier attempt's question does not rework the attempt standing on the branch now. Read as "answered" by the
# branch name alone, the second attempt's own refusal — which reached a person as a fresh escalation — would be
# reworked without ever being read (issue #847).


# The same question is asked of *patch* identity. A branch the base's history carries by patch is a leftover,
# and a leftover is not a decision: the item is startable, and a run's own branch that was landed by hand stops
# spending one of the run's decision slots (#228).

# An item the loop itself escalated is its owner's until a person decides: the run writes
# `agent/needs-decision` and `status/on-hold`, and the next pre-screen read only the in-flight status, so #110
# was analysed and escalated three times with one conclusion (comments on 2026-10-18 and 2026-10-19). The
# verdict is the run's own decision verdict, but marked as already escalated so the run does not post the same
# comment again.

# A hold states no question (#193): the worker's skip verdicts, the device verdict, the stale-citation repair's
# park and a person's own hold all write the same state, and none of them is a decision. The pre-screen reports
# the hold as what it is, writes nothing, and the run therefore spends no decision on it — before this, every
# held item was escalated with a boilerplate sentence and counted against `--max-decisions` until the cap
# stopped every future run (measured 2026-10-20: 12 items against a cap of 3).

# A hold states no question (#193), and a hold the loop itself wrote to ask for a split is not silent either
# (#1067): `status/on-hold` is left by both a reshape request and a person's own park, so the shaping label is the
# only thing that tells them apart — and the report reads the run's state and never the tracker. The pre-screen
# therefore records that label in the held item's evidence, and only when the tracker carries it.

# An item the run escalated *and* whose branch carries a finished attempt is the one the adopt path exists for
# (#176): the branch is the evidence `adopt_finished_exclusions` reads, so the awaiting-decision clause must not
# overwrite it with a label name. Before this ordering the two fixes together made adoption unreachable (#185
# review): every escalated item lost the only field the adoption path selects on.

# A harness defect is paid again by every item after it — a broken `prescreen.sh`, `labels.sh`, `close.sh` or a
# sensor can make the run's own report false — so the profile's leading categories rank ahead of every other
# category in the classes `firstCategoryClasses` names (here, bugs). A harness improvement is not another
# harness defect: it is mixed in after every `firstCategoryEvery` other item instead of leading.

# The rank is the order the run works, not a field beside it: `state.sh next` reads the head of the queue, so the
# pre-screen emits its records in rank order. Measured 2026-11-07 (issue #824's first live run): without this the run
# took the head of the tracker's newest-first answer and started #823 (rank 29) while a next-up item stood at rank 1.

# A pin is the queue's one per-item override: the item a person pinned leads, in the class and issue order the
# rest of the queue keeps, and nothing else about the queue moves. It is a rank like the category key, so a pinned
# item that is on hold or whose author is unauthorised is excluded exactly as it would be without the label — the
# pin can never queue work the gate refused.

# The pin is the profile's value like every other decision: a project that declares no pin label ranks on the
# category key, the class order and the issue number alone, exactly as it did before the key existed.

# A renamed set is ordered on, not merely scanned: the profile declares `ui` as its leading category and the
# fixture's `category/ui` bug leads the queue, above a harness bug — the key is the declared value, not a
# spelling this change happens to ship. Its improvement is mixed in, not led.

# The leading categories are the profile's values, read through the roles section like every other decision: an
# empty list is a project that wants no category priority, and an absent key is a half-adapted profile that
# must stop the script rather than silently rank by class.

# The category key is a rank, not a gate: an item in a leading category that is on hold is excluded exactly as
# any other held item, writes no label and takes no rank, so the priority can never queue work the gate refused.

# Every role the script reads is required, not merely the one this change added: a half-adapted profile that
# omits the hold verdict would otherwise report an empty verdict instead of stopping with a named reason.

# The mixing interval is a role too: a profile that omits it is half-adapted and stops, rather than ranking
# silently on a default the engine invented.

# ----------------------------------------------------------------------------- cases: worktree

# The throwaway repository has no submodule and no vendored dependency, so the seed's submodule step is a
# no-op there (it is exercised only against this repository); what the case asserts is the state after
# seeding — the directory populated, the local properties and the gitignored skills present, none of
# which a fresh worktree inherits.

# The evidence check is the loop's tool, and the two paths it reads in a project are that project's configuration
# (issue #255): the engine names no project root of its own, so the same tool runs unchanged in another tree and
# reports a marker planted under whatever path the configuration names — and refuses to pass when it names none.

# A part a round is handed is cut by `head -c`, which keeps a partial line at the cap and nothing beside it says
# which of the two cases the bytes ended in. The findings quote then dropped its last retained line **whatever it
# held**, so a cap that landed on a newline lost a whole `BLOCKING:`/`NOTE:` line of the reading while the
# `[LOOP-CUT: …]` marker under it accounted for nothing, and a cap inside a line left a headless fragment of the next
# finding that a reader could not tell from a short line (issue #1046). The cut is taken at a line boundary now, and
# the marker says how many of the report's finding lines the quote carries.



# A kept worktree is reused by switching it to the new base, and the switch moves the superproject's gitlink
# while the module's own worktree stays on the pin the previous branch recorded. The tree is dirty the moment it is
# switched: `start-item` refuses it, `run.sh` records the stop, and the run ends with no item the dirt can be
# attributed to (issue #309). The fresh path places the module it inherits nothing of
# (`worktree#checksOutTheSubmoduleTheLoopConfigNames`); the reused path owes the same placement for the module it
# does inherit.

# The pin a base records may be a commit only the root tree's module holds — a bump landed before its submodule
# branch was pushed. The module inside a worktree is a clone of its own, with the project's URL, so the update ends
# in `upload-pack: not our ref`, the module stays on its old pin and the superproject reports that as dirt under no
# item: the whole run ends on it (measured 2026-10-28 — a run with 600 minutes of budget stopped after 69 seconds
# on `M app/src/main/cpp/libosmscout`). The placement fetches the pin from the root tree's module, which is a clone
# the worktree can read (measured 2026-10-28).



# A branch that carries an archived change of its own is the one `start-item` must not overwrite: the change
# and whatever evidence it holds are an attempt's verdict, and only a finished change may be adopted — a blocked
# one (no green verification, or a reviewer's refusal in the change) is the owner's decision.
# The reuse is decided by patch identity too: a branch whose every commit the base carries by patch carries no
# work of its own, however it was landed, so the item starts instead of blocking for ever (#228).


# A branch that carries commits and no archived change of its own is a *blocked* attempt: starting over throws
# nothing away, because the branch is renamed aside rather than deleted — so the item is worked instead of being
# parked on a decision nobody stated (#232). #230 was parked this way from 2026-10-21 and its fix stayed on the
# branch while `main` kept the defect.

# The same branch rule for the phase a bound cut (issue #788): a reviewer's refusal whose rework the run ended is
# nothing a person can answer, so the branch is set aside and the item is worked — never parked as a question the
# loop asked itself, which is the shape that refused the next run at the decision cap.

# A branch the run set aside is a previous attempt's only copy, and what protects it is the reading every other
# branch gets — patch identity, never ancestry. Nothing enumerated the set-aside namespace, so a set-aside branch
# whose work had landed by hand stayed for ever: measured 2026-11-06, eight such branches of one to four commits
# each, and neither removal path named one of them (issue #803).

# The other half of the same reading: a set-aside branch whose patches the base does not have is the attempt's
# only copy, so both removal paths keep it — and name it, which is what nothing did before. The attempt's own
# branch is deleted here, so the set-aside ref is the only thing that reaches its commit.

# `carried_change` asks which archived change the branch is *credited* with. A stale branch inherits the files
# another item's commits added, so counting every archive directory the base does not have credits the branch
# with work it never did — and the refusal then names a change that belongs to another issue. Measured on #230:
# its branch held #126's commit, and the adoption refusal named 2026-10-19-fix-i18n-gate-state-field-text
# (issue #232).

# `tools/**` is the class the loop works most, and its gate is the shell suites: a green gate leaves the suite's
# console log, a `PASS <group>#<case>` line and the exit status, and no JUnit file a worker copies by hand. The
# verification record adoption reads was the JUnit shape alone, so such a branch read `archived-not-green` however
# green its gate was — measured 2026-11-21 on three branches one run left behind, each carrying one archived change
# and its `PASS` log, and the two branches of the same run that carried an XML read `adoptable` (issue #997). The
# `PASS` line is the suite's own case verdict and the line the gate derives its tally from, so a log carrying a suite's
# worth of them, and naming no failing case, is a measurement and not prose — one case's own log is not (issue #1036).

# A suite log is the verification because it carries the suites the change touches; one case's own log is the other half
# of a red proof — the case the blocked attempt's focused run happened to pass beside the gate that refused the change.
# The `.log` arm accepted any such file, so a branch whose own gate read `failures=1` was adopted on the strength of the
# one case its run had passed (issue #1036, measured on #1006's branch: nine evidence files, three one-line logs
# accepted, `gate-red-policy-case.log` and `red-on-HEAD.log` beside them, and its tail reading `LOOP-VERDICT: blocked`).


# The item a run blocked is its owner's, and the branch that run left must not be adopted by the next one (#1035).
# The verdict is a line in the run's own tail report, under the item's own directory — machine-local — so `end-item`
# carries it onto the branch as the archived change's `evidence/gate-red.log`, and the state reads that record before it
# asks whether the change is verified: a blocked attempt's evidence holds the logs its focused runs made, and a green
# one among them is exactly what made the branch adoptable.



# A kept worktree is the next run's warm *checkout* — the sources and the git state — and not a warm
# *build* (issue #210): the run removes the module build directories the project records
# (`LOOP_WORKTREE_SCRATCH_PATHS`) when it keeps the tree. Measured 2026-10-20: the kept worktree was 3.2 GB,
# of which `app/build` alone was 1.9 GB, and nothing removed it. The removal is confined to the tree: a
# recorded path that is a symlink out of it is left exactly where it is, and so is everything git holds.


# The push runs after the item is done, and a closed item's branch is gone by then: the run merged it and the
# release deleted it. `git push origin fix/issue-N-…` with no such local ref fails with `src refspec … does not
# match any`, so a run asked to publish printed git's two error lines for the branch it had removed itself
# (measured 2026-10-23 on #277, in a run that read green everywhere else). The flag publishes what still exists;
# a merged and released branch is a named skip.

# A landing merges into the **project tree's local base** (`tools/loop/worktree.sh:772`), and the run's only push
# published the item's branch, so `--push yes` left `main` local while `origin/main` stood where a person's last push
# left it: measured 2026-11-22, 29 commits over six hours that CI's `Build Debug APK` never compiled, and the
# `broken-main` sensor read that remote failure back as today's condition (#1011, and #986 before it). The fixture is
# the remote those landings left behind: a bare remote whose base stands at the commit the run starts from.

# A publish the remote refused was one stderr event nothing read (issue #1027): `push_branch` ended on its
# `publish-failed` arm with a success status, `run.sh` read nothing back, and the item was closed on a head no remote
# carried while the report called its branch removable. The refusal is read at the call site, written beside the
# landing's sha and printed where the leftovers are named — so a reader comparing a closure's sha with the remote has
# the sentence that explains the difference.

# A refusal a later round did not repeat is not the branch's verdict (issue #975). The sweep read the branch for
# *any* `review-failed-round-*.md`, which was sound while only a last-round refusal was written: with every round's
# answer recorded, a branch that refused round 1 and passed round 2 would be kept for ever and named refused,
# though the base carries its work and the branch's own last answer says it passed.


# A round the reviewer *never answered* looks exactly like a round that passed, from outside: the run writes a
# verdict on the branch only when the reviewer refuses, so a reviewer killed mid-answer leaves no trace at all.
# Measured 2026-10-22: the round-2 reviewer of item #249 was killed, its report was 0 bytes, the next run read the
# branch as a finished attempt, merged it into `main` and closed the item — although no reviewer had graded the
# change (issue #262). The round is therefore announced on the branch *before* the reviewer starts, so an answer
# that never arrives is a fact a later run reads: the branch is not adopted, and its silence is the owner's.







# ----------------------------------------------------------------------------- cases: prompts


# A feature is work too, and its prompt says how it enters: the run hands the item's class to the child, the
# child plans `add-<slug>` before production code, and the acceptance scenario is its red case.


# The change child grades the diff it hands over against the review contract's own three predicates (issue #812).
# Measured over the loop's item archive: 103 of 165 round-1 reports refuse, and their blocking findings are
# dominantly a scenario clause the case that names it does not exercise, or a `design.md`/`tasks.md` claim the
# diff contradicts — both readable by the writer, who holds the diff before anybody else does.

# A recorded decision is the owner's policy, not a claim to re-verify (issue #196: a fresh worker spent a run
# re-deriving a fork a person had already answered, and asked it again with a different option list).


# Issue #236: the reviewer's task said what to judge and nothing about what it may run, so the natural-looking
# first move — "run the tests" — is the expensive one. The #232 reviewer held one suite open for 4 min 1 s of a
# 4 h 40 m change and the parent had to steer it back to reading. The case asserts the bound the task states,
# because "read-only" alone was not enough to stop it: the gate and the suite have to be named.

# Issue #924: the round's input set had no ceiling, and the round paid for it by paging — over the eight rounds of
# the run the item records the reviewer spent 46.1 M tokens (22.5 % of the run's 204.7 M, 5.8 M a round for the six
# that reported), and two rounds ended with no verdict at all: one at `LOOP_ITEM_CONTEXT_MAX_REVIEWER` (#883, 250 418)
# and one at `LOOP_CHILD_TURNS_MAX_REVIEWER` (#898, a 262 411 B diff). A turn bound decides when to stop reading an
# unbounded input, so what is bounded is the input: each of the round's three parts is capped at
# `LOOP_REVIEW_INPUT_MAX_BYTES`, and what the cap cuts is named — by path and line range — in a file the round reads
# by path, so a finding can still point at a line the head did not carry. The figures reach the round's prompt and
# the item's state, which is where the report prints them from.
#
# Two runs: the recorded cap, which the stub item's round is far under, and a cap small enough that the round's parts
# are over it. The under-cap run is the one that says a round nobody cut is byte for byte the round it always was.

# The same bound reaches a session that spawns its own reviewer (issue #236): the loop's prompt is the one
# skeleton, and the iteration protocol is where a session is told to hand it over. Two surfaces, one rule.

# Issue #238: the #232 change was planned as "one attribution fix plus one verdict split" — two functions in
# `tools/loop/worktree.sh` — and landed 292 insertions over six files, ~60 % of it test surface: two cases
# added, two rewritten, one renamed and four fixtures re-aligned. Nobody asked how many places asserted the
# rule before the plan was fixed, and the answer was one `grep -l` away. The protocol measured the symptom and
# the iteration levers, never the surface of the change itself, so this case holds the rule to the two surfaces
# it needs: the worker prompt a run renders, and the guideline that owns the text.

# The rule has one home for its text (`guidelines/BuildGate.md` §2a, the iteration protocol) and one for the act
# (the worker prompt above). A session that plans a change outside the loop reads the first, so both are asserted.



# A child is started without the project's context files (issue #661, `adapter#theChildIsStartedWithoutContextFiles`),
# so what `AGENTS.md` used to hand it — the document map, the recipe for a document's section list, where the rules,
# the capabilities and the change artifacts live — has to be in its own prompt. The second half is that every
# repository path a skeleton names resolves: a route the prompt states and the tree does not hold is a child sent to
# a file that is not there, and an offline case is the only thing that can see it before a run pays for the trip.

# Issue #799: a child learned what its own shell and tools refuse by being refused — 55 of one day's 161 tool errors
# were 17 approvals no unattended process can be asked for (`git stash` 6, `git apply` 3, `git checkout` 2, `git add`
# 2, `git worktree` 1, and 3 for a path outside the working directory), 16 refusals of inline code (13 `python3 <<`,
# 1 `python3 -c`, 2 command substitutions) and 22 `edit` calls rejected for text that had moved or was not unique.
# The block belongs where the project's context files would have been — in the phase prompt, once — and the verbs it
# names are the policy's own list, read out of `REFUSED_VERBS`, so a verb the policy gains is a case that fails rather
# than a child that learns it by being refused (#687 is that policy, #796 the recipe one section up).

# The gate is handed to a child as one line, and a line names no wall it must survive (issue #957). A gate whose
# suites outlast one tool call ends with no `LOOP-GATE:` line, so the diff under review carries no gate execution and
# the round after the gate refuses it — measured 2026-11-17, three of a run's fourteen items recorded no gate result
# and the item whose second attempt was cut at the child's ceiling blocked with 7 commits unlanded and 29.4 Mtok
# spent. Two skeletons hand a child its gate, `worker-gate.md` in the deferred shape and `gate-own.md` in the
# one-child shape, so both state the wall and the way through it: the gate started detached with its output in the
# evidence directory, that log polled with a read the child's own shell allows, and the resume-by-polling that the
# engine's own lock refusal makes the only alternative to starting a second gate.

# The classification line is due while a change is open and red at the gate when it is missing: the check reads an
# open change's delta specs as well as the shipped set (`tools/gen-feature-list.sh`, the `delta_origins` block), so a
# change that introduces a capability owes the row before it archives. #898's gate went red on exactly that line —
# `every shipped spec id must be named by tools/feature-list/specs.json … was:<[settings-surface,
# settings-taxonomy]>`, two capability specs the change itself had added — and no phase was told to write it. The
# tail may not repair (issue #914), so the line belongs to the gate child, the last child that writes the tree before
# the gate, whose completion named no classification at all.

# The arm is bounded, and the bound is what keeps a repair from becoming a re-plan: an id the change does not
# introduce, a second failing check or an area the catalogue does not hold stays the gate's red and the item's
# `blocked` verdict. The tail keeps its refusal to write — its brief repairs nothing, and the tree the gate measured
# and the tree a round reads have to be one (issue #837) — so the write is the gate child's and no case hands it to
# the child that stands after the gate.

# A value a prompt skeleton is rendered with arrives as the text the run handed it (issue #957). `loop_render` is one
# pattern substitution per pair, and bash 5.2 gave the *replacement* a meaning of its own: a `&` stands for the text the
# pattern matched (`patsub_replacement`), so a section holding a shell command — `cd x && nohup … 2>&1 &` — was rendered
# as two copies of the placeholder and a redirection into one, and the child was handed a sentence it could not run.
# The renderer therefore turns that option off around its own loop: the skeleton's text is data, not a pattern.

# A closure ends an item's life as an open question, so the label that made it one has to go with it: an item
# that carries `agent/needs-decision` and is closed stays in the decision queue for ever, and the ceiling that
# counts the queue then refuses runs over an item nobody can answer — measured 2026-10-20 on #81, which was
# closed and still listed (issue #225).

# A closure records one settled state and may displace the *other* one: an item a person retired that a run's
# fix closes, or a fixed item closed as not to be done. Recording a settled state is the `close` verdict's own
# purpose, exactly as it is `close.sh`'s (`tools/issues/close.sh` passes `--displace-settled` for that reason),
# so the verdict names the transition to the guard every routine writer meets (#684). Without it the first of
# the closure's two writes is refused with exit 3 `status-settled` and the item is left half attempted (#699).
# A closure takes the shaping label off in the same write that records the settled state (capability
# `shaping-inbox`): a closed item the inbox kept is work it says a person owes and nobody can do, exactly as a
# closed item in the decision queue is (#225). The removal is `update.sh`'s, implied by the state this call writes.


# A closure is a claim that the fix is in the base branch, and the loop writes `status/fixed-by` *before* it reaches
# `close.sh`: a refusal that arrived at the closure left the item settled on a commit the base does not carry, and
# `prescreen.sh` reads a settled item as one nobody revisits (issue #715). The loop therefore asks the question
# itself, of the commit its landing made, and a refused closure writes nothing at all — no state, no comment, no
# close. `--landed` belongs to the `close` verdict: another verdict asserts nothing about a commit, so the flag is a
# usage error there rather than a claim quietly ignored.

# ----------------------------------------------------------------------------- cases: run

# The gate a delta owes is the one its pathspec asks for (issue #242). A change that only touches a note runs the
# check that reads notes; a change that touches a compiled path runs the build's gate. The profile owns the
# mapping — `LOOP_GATE_COMPILED_PATTERNS` and `LOOP_GATE_SUITES` in `loop.conf` — and the engine names neither a
# project path nor a suite of its own.

# The profile's suite map is a *copy* of the shell commands the pipeline's checks run, and a copy nobody
# compares reddens `main` again the next time the pipeline grows a step (issue #242). On 2026-10-21 the
# pipeline ran thirty-one such commands and the map reached ten of them, so a landing the pipeline refused went
# green in the run — a merge passed the build's gate and broke `tools/tests/check-portability-selftest.sh`, and the
# pipeline found the red `main` instead. The profile names the pipeline it is pinned to, and every `bash`/`sh`
# command under a `Check …` step has to be a value of the map. The pin closes the *command* side; the map's
# *path* side — which paths a step's tools read — is a measured, hand-kept edge set, pinned by
# `gate#aPathACheckReadsOwesThatStepsCommandSet`, and the residual both pins cannot see is a step added later
# (with the reader edges it brings); the comments in `loop.conf` and `guidelines/Build.md` §3 state it. A profile
# that names no pipeline cannot be pinned and says so — a new step escapes until someone adds it, the cost the
# map's owner accepted over running every step for every item. A step that runs a script the map carries with a
# *selection* the pipeline varies is that entry, not a new command: the loop's suite runs as one leg per group
# selection (`--group run`, issue #781), and a leg runs fewer of the cases the map's own driver entry runs, so
# the pin strips a `--group <selection>` from both sides before comparing, and a selection the map does not cover
# any other way still names its script as missing.

# The map is worth its lines only if the gate reads it: a delta touching a path the pipeline's checks gate owes
# that step's commands. Before the map was completed this path owed *nothing* and the gate exited 0 — the shape
# of the 2026-10-21 landing that reddened `main` (issue #242).

# The map's path side is a hand-kept copy of which files each step's tools open (issue #289). A path a check
# *reads* — its configuration, or one of the engines it scans — has to owe the whole step that reads it, not only
# the tool whose glob names it: otherwise a delta that puts a project value into `tools/loop/loop.conf` is green
# in the run while `Check portability` reddens, which is the shape that reddened `main` on 2026-10-21. Measured
# on #289: of the reader edges measured for `Check portability` and `Check issue tooling`, none was owed by a
# command of the reading step.

# The gate's log moves while a suite runs (issue #269). A suite's output was captured into a variable
# (`out=$($cmd 2>&1)`) and replayed only after the command exited, so a suite that ran for a quarter of an hour
# left the gate's console at two lines for the whole of its wall clock: an operator could not tell a long suite
# from a stopped one, and the failure text of a red one survived only as the last three lines of a tally. The
# stream is `tee`d, so the console and the tally read the one observation.
#
# The reading *waits* for the suite's own first line instead of taking it at an instant fixed before the gate can
# have reached the suite (issue #296, the same defect #287 fixed in the run's pre-screen case, measured
# 2026-10-24). The gate's own start-up — `loop_resolve`, the four profile reads, `git diff --name-only` beside
# `git status --porcelain`, the awk pipeline that de-duplicates the owed commands — is unbounded and is *not* the
# streaming this case is about; a sample at a fixed 1.5 s is a bound on the host, not on the stream, so a loaded
# host (a second suite in the repository, a busy machine — the interference #295 owns) reported the gate's start-up
# cost as a verdict about its stream. The wait has a bound of its own (30 s), so a gate whose suite's text never
# reaches the console still fails here — the mutation record `46.1` is what keeps that half honest — and so does
# one that replays the whole output after the command returned, because the moment the waited-for line is read
# then already carries the summary the suite had not printed yet.

# A gate's tallies belong to the run that wrote them (issue #848). The tally directory is one path the profile names
# — one per tree, not one per run — and the gate neither claimed it for the length of a run nor cleared what the run
# before it left, so a step file an earlier run wrote survived the next one. Measured 2026-11-10 (item #830): the
# green gate's directory held a carrier reading `tests="1" failures="1" time="1800"` with a `LOOP-GATE-STEP:`
# overrun of a run that was red for the self-test suite's own lock, and `tools_tests_check-portability-selftest.sh.xml`
# reading `tests="31" failures="4"` — neither step ran that way in the run being archived, and copying the directory
# by mtime window took three attempts to exclude them. The gate now clears every carrier the directory still holds
# before its first step writes one, so a reader copying it copies exactly the steps the gate ran.

# The other half of the same rule (issue #848): the directory is one per tree, so two gates must not share it at
# once — the rule the self-test suite already applies to itself (`tools/loop/tests/loop-selftest.sh`, one suite per
# repository, issue #295), applied to the gate as a whole. A gate that is refused has measured nothing, so it must
# not print a `LOOP-GATE:` line a reader could take for a green one.

# A step ends when the command it started has ended, not when everything that inherited the step's output has let go
# of it (issue #315). The step was `$cmd 2>&1 | tee "$stream"`, so the pipeline — and the step's own wall clock,
# which is taken after it — stayed open while any writer that outlived the command still held the write end: measured
# 2026-10-26, a `tools/loop/tests/loop-selftest.sh` step printed its verdict 565 s in and its own line read `— 1237s`, ~670 s of
# gate after the verdict, with the case bound's watchers the observed concurrent population. The case below is that
# shape and nothing about the loop's own suites: a step whose command printed its verdict, left one writer behind,
# and exited.

# A step is given a stdin of its own (issue #947). Every step inherits whatever the gate inherited, and for a run
# started from a shell that is the terminal. The gate starts a step as its own process group (`set -m`), so on a
# terminal with job control that group is a *background* group, and a read from it raises `SIGTTIN`: measured
# 2026-11-16, the pre-flight's base-red step `tools/tests/check-dex-gate-graph-selftest.sh` was found in state `T`
# (`do_signal_stop`) with its whole subtree, and `kill -CONT` twice, then `stty -tostop`, left all three stopped
# within two seconds — the stop was the read, not the terminal's write rule. The step was ended only by its bound
# 30 minutes later, 75 minutes of a 600-minute budget, and nothing in the engine diagnosed it: a step whose child is
# stopped prints nothing, so the run looked like a slow step. The case below is that shape and nothing about a
# terminal: a caller whose stdin delivers nothing, and a suite whose first act is a read.

# A gate step is bounded (issue #311). The gate was the one clock inside a child that no recorded value answered: the
# run bounds a child with `LOOP_CHILD_MAX_SECONDS`, the suite bounds one case with `LOOP_CASE_MAX_SECONDS`, and a step
# of the gate had no bound at all — measured 2026-10-25, one `tools/loop/tests/loop-selftest.sh` step held a worker for its whole
# wall-clock, and the run ended that worker while its gate log already read `LOOP-GATE: tests=558 failures=0 errors=0`
# and its evidence check already read PASS. The case below is that shape and nothing about the loop's own suites: a
# suite that never returns, a profile whose step bound is two seconds, and a console and a tally that must name the
# step the bound answered.

# The tally is derived from the streamed output and not from a second observation of it (issue #269): the numbers
# the run's check reads and the lines an operator saw are the same bytes. A failing suite keeps the gate's exit
# status and its own failing line, so the verdict is still the suite's and the failure text is not lost.

# A suite that reported nothing is recorded as an error, never as one failing test (issue #268). The gate's tally
# said `tests="1" failures="1"` for a compiled step that died at configuration (`BUILD FAILED in 21s`, no test task
# reached its action), because `n=1` and `f=1` existed so a failing suite could not contribute zero — a number the
# suite never reported, so a tally meant to prove what ran became evidence that something ran. The two facts are
# kept apart: the case and failure counts are the suite's own, and a suite that failed without a summary carries
# `tests="0"` with `errors="1"`.

# The tally of the profile's own compiled command is a dotfile (issue #278): a tally's name is the command
# sanitised, and `./gradlew test -PforceTests --no-build-cache` keeps its leading `.`, so the one tally that
# records the build was `._gradlew_test_-PforceTests_--no-build-cache.xml` — a plain `ls` printed five files where
# the directory held six, and `tally/*.xml` missed it. The round-3 reviewer of #273 read that copy as short and
# refused a round on a tally that was present. The `./` prefix is stripped before the name is built, so every
# reader that lists or globs finds the file.

# A step that names its failing tests reports a failure, not an environment fault (issue #916). `finish_step` read a
# suite's numbers out of the summary shape this tree's own shell suites print (`<name>: M of N cases failed`) and
# counted everything else as an error, so a compiled step reported `failures=0 errors=1` however many of its tests
# had failed — the shape a JVM test task writes is `<task> FAILED`, one `<class> > <case> FAILED` per failing test
# and the error that ended it, and no summary at all. Measured 2026-11-14 (issue #916): a gate over two broken
# tests recorded `tests=46 failures=0 errors=2`, and the run read "my change broke a test" as "the JVM fell over".
# The step's own named cases are its failures; a step that named none stays the error #268 made it.

# A step that named no failing case is the error #268 made it, whatever text it printed (issue #916). The failures
# `finish_step` reads are the `<class> > <case> FAILED` lines the step itself named, and a second arm counted any
# `AssertionError` text as a failing case — so a stream that carried a test task's own `FAILED` header and the
# throwable under it, and no per-test line, was tallied `failures=1`: a case the step never reported, in the record
# the run's own check reads for a red claim. Measured 2026-11-18 (base 7aea9b5d): the shape below tallies
# `LOOP-GATE: tests=0 failures=1 errors=0` against an engine at that base, and the change deleted the arm.

# The log a red gate is attributed from is the gate's own (issue #853): the run reads the failing case and its rerun
# command out of that file through `tools/gate-attribute.sh`, and a log the gate did not write leaves every red
# `unattributable`. The file is written beside the tallies the profile names and carries the step block and the
# verdict the console printed, so the reader has one source for the case.

# The gate reports what an iteration cost (this change): a suite's wall clock used to be invisible, so "the
# self-test costs twelve minutes" could only be established with a stopwatch and a `ps` over a running process,
# and an iteration that has to be made cheaper could not say which suite it was paying for. Each suite's seconds
# are printed beside its own command, carried in the summary the run records as its gate claim, and written into
# the tally the run's own check reads.

# The gate owes one step per owed command and ran them one after the other (issue #801): `run_step` owned one
# `$stream`, one status file and one clock, so the four shell suites a `tools/loop/**` delta owes waited behind each
# other and behind the build even though they share nothing but the read-only engine. The case names three stub
# suites that share nothing, each with an output file of its own, and reads the gate's own wall clock out of the run:
# nearer the longest step than the sum is the whole claim.

# A pooled wave must not lend one step another's numbers: a step's tally is its own summary, read from the file that
# step wrote, and the verdict is the sum of those summaries. The failure mode this refuses is the shared `$stream`
# the serial engine could afford (issue #801) — it is the guard the item asks for beside the timing case, and it is
# green on the base by construction, because one step at a time shares nothing either.
# A gate step that was already red on the base the run started from is a carrier, not the delta's fault (issue #921).
# A measurement of the step on that base is recorded as `run.baseRed` and every gate subtracts exactly the step-and-case
# pairs that record holds — naming what it subtracted on its console, in its log and in the run's record
# (`run.baseRedUsed`), and quoting it in the verdict so a green carrier is not read as a clean step. Both halves are one
# rule: a step red on the base *and* red for a case the base never had is still red, so the subtraction is case by case
# and never by step alone. Since issue #944 the run takes no pre-flight at its start — the gate measures the one step it
# has just found red (`gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt`) — so what this case takes by hand is the
# record's whole-set writer, `gate.sh --base-red` over a profile's step set, which `state.sh base-red` records: the
# reading of the shape both writers share, and the subtraction these two halves assert is unchanged by where the record
# came from.

# A step's base state is measured the first time a gate needs it, not for every step of the profile at the run's start
# (issue #944). Measured 2026-11-16: `gate.sh --base-red` over the profile's whole set cost 1 772 s of step time, and
# 1 251 s of that were steps no item of the night would consult — the run paid both giants before its first item,
# whether or not a delta touched `tools/loop/tests/loop-cases.sh` or a compiled path. What the case holds is the trade
# the change makes: a step that is red is measured on the base *by the gate that found it red*, that measurement is
# recorded against the commit it was taken on, and the next gate reads it instead of measuring again. The item's tree
# is a worktree of the project (as the run's own worktree is), so the measurement has to find the base tree, and the
# record it writes is the run's — which is the half that did not work before this change: a gate in the worktree
# resolved no run state at all, so the subtraction #921 added never fired for a gate (measured 2026-11-17: the live
# run's record held `run.baseRedUsed: null` while its base carried a red step).

# A step is measured in the *project's* environment, never the item session's (issue #980). The gate is a child of the
# item like every other, and until this case existed it handed the step its own environment: the result bound and the
# repeat arm, the session's name, its trim record and its repeat ledger, its event stream, and — in a measurement —
# `LOOP_BASE_RED=off`. A step that runs the loop's own suite therefore ran with the item's session facts in it, and two
# of the suite's cases read them instead of their own: measured 2026-11-21, on the leg
# `tools/loop/tests/loop-selftest.sh --from-git {base}`, red at all six bases the run's log holds, 859–944 s each — a leg
# no clean tree was ever green at. `adapter#theResultBoundExemptsGateEvidence` was answered `LOOP-ALREADY-READ` (211
# characters where the 6 000 arrive when the ledger is not handed over) and
# `gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt` could not measure because the switch told its nested gate not to
# (expected '0', got '1'). The case reads the gate's own declaration and asserts each name on one cheap step, so a fact
# added to the list is covered the moment it is declared, and a fact the adapter exports without the list carrying it
# is named before any step runs.


# A wave of several steps prints each step's output whole when the wave ends, and nothing of it while the wave runs
# (issue #801). Two writers on one console interleave their bytes, and the `gate: <command>` … `— <n>s` block is what
# a reader — and the attributing tool beside the engine — attributes a failure and its step from, so the pooled path
# buffers each step in the file that step owns and prints it under its own header once the wave has drained, in the
# profile's order. A wave of one still streams its lines as it writes them (issue #269); the narrower stream a wave
# of several gets is stated in this change's delta, `## MODIFIED Requirements` — "The gate streams a suite's output
# while it runs".

# One call answers what the worker used to spend a run of calls finding out (issue #246): the change's pathspec,
# the checks that pathspec owes, and the tallies the tree already carries. The block is what the item's bound
# asks for — one call per measurement, not one call per file.

# The numbers a reviewer asks for by item: a scenario that names no case is a plan defect, and the tally a green
# claim quotes has to be in the block the worker holds, or the reviewer has to reconstruct it (issue #246).

# Two changes open at once are not the block's to choose between (issue #246, review round 1). It measured the
# alphabetically last open change, so a worker correcting one change read the other's scenario count and was
# never told; and the `--change` it documents resolved to nothing at all, because a bare name is not a directory.
# A name resolves under the open changes and, because a correction round works on a change that is already
# archived, under the archive too.

# A directory of more tallies than the block prints is not a directory of twenty (issue #246, review round 1): the
# block stopped at its limit and said nothing, so a reader took the silence for the whole tree. The line that
# says how many it withheld is what makes the cap a fact rather than a truncation.

# The two facts a change used to take by hand and a reviewer could not check: the suite's declared case count and
# the gate's own timing (issue #244). The count is a command's output — the profile's case-listing command, named
# beside the number so it can be reproduced — and the timing is summed from the `time` the gate's own tallies
# carry, so a change quoting "the gate took 12 s" quotes a measurement and not a stopwatch nobody kept. A profile
# that names no case-listing command says so rather than leaving the line out, because a missing line reads as a
# count of zero.


# The split between the two children, which neither prompt named before issue #816: the block's `LOOP-MEASURE-CHECK`
# lines are the gate's selection, and the change child's own selection is the named red case plus the cases its delta
# reaches. Item #798's change child ran 129 cases in 219.93 s and 349 cases in 446.01 s inside its own session
# (`items/798/scoped-run-group.log:394-395`, `items/798/scoped-from-git.log`), and the round before its gate still
# graded the four checks it had not run `UNPROVEN` for want of a carried log (`items/798/pre-gate-review.md:83`) — the
# same round the gate child then answered by running both selections again.

# The other half of the same rule (issue #816): the round before the gate may refuse a claim the gate cannot settle,
# and a check the gate will run is not one of them — graded `UNPROVEN` for want of a log, it is the refusal that sends
# the change child back to run the selection the gate owns. The prompt rendered here is the one the run hands that
# round, so the section `pre-gate-review.md` is the text under test.

# The floor `next` refuses by is the other clock the run answers "may this item start?" with, and it is the same
# measurement as the child's bound: an item started with the floor's minutes left can pay for its gate and lose the
# phases after a green round — the loss the child's bound no longer takes, through the other door (issue #663, found
# in the review of the change that fixed the bound). The case reads the two recorded numbers, because that is where
# the relation lives; `state#floorWithNoHistoryIsTheConfiguredMinimum` and its neighbours read the floor's *use*.

# ── the host the run works on (issue #209) ──────────────────────────────────────────────────────────
# The reading is driven through the recorded keys — the floor (`LOOP_MIN_FREE_MIB`) and the file the number is
# read from (`LOOP_MEMINFO_PATH`) — so these cases never depend on how much memory the machine running the
# suite happens to have, and the third one can point the reading at a file that does not exist.


# The success path's merge is a fast-forward in the project's own tree, where the base branch is checked out,
# so it is refused when that tree is not clean — merging over uncommitted work would attribute it to the item —
# and when the branch does not descend from the base the run recorded. A refusal moves nothing, and a run that
# read the refusal as a closure would say `status/fixed-by` about a fix only a branch has; the same command on a
# clean tree is the merge the run's own success path takes (issue #229). What the dirt *is* is the reading the case
# beside this one hands in (issue #862).

# A landing is handed the run's own reading of the project's tree (issue #862): both merges used to refuse any
# `git status` output with no attribution clause, while the run's rule for that same tree is that a difference it can
# tie to no process of its own is recorded and decides nothing (#286, #274). So a difference one of its readings *did*
# place still refuses — the arm that keeps a merge from swallowing work a child is writing there — and one it placed
# in nothing of its own is recorded, with the paths, and merged over.

# The refusal's other arm: a branch whose commits are not on top of the base the run recorded is a tree nobody
# reviewed. The recorded base is what decides, so a base that moved under the branch — a person's commit, a
# hand-merged attempt — refuses it instead of replaying the change onto the moved tree (issue #229).
# A path no child of the run could have written is not a write, and the landing has to read that too (issue #962): a
# language server compiles into `bin/` at a module root, `.gitignore` does not cover it, and `git status --porcelain`
# calls the tree dirty for as long as the IDE is open — so `merge-item` refused a landing on `?? architecture/bin/`
# while the extension recreated the directory inside the same command. The item's work is on the base, and the tree the
# IDE is writing in is left exactly as it was.


# …and the filter is not a licence: a tracked file a child modified is a write whatever its name, so the landing still
# refuses, with the reason it always gave (issue #962).


# The landing step merges into the project's **own tree**, and what a merge there moves is the branch that tree has
# checked out — never "the base" in the abstract. `check_base` compares the base *ref* with the base this run
# recorded, which answers nothing about the checkout: a person switching the project tree while the run is open
# either gets a failed fast-forward at the merge (an item's whole budget spent for a refusal a guard could have
# taken first) or, when the checkout merely fast-forwards to the item's branch, has the merge absorbed by that
# branch while the base stays where it was — the run then re-reads the unchanged base, records it, and closes the
# item with its fix on neither (issue #308, from the read-only review of #301, 2026-10-24). The merge verifies the
# precondition it depends on and names both branches it found; the pre-screen's adoption merges into the same
# tree, so its refusal is this one and is taken before the evidence it would check the branch for. A detached HEAD
# is the same refusal with no branch to name: the guard reads the checkout, so the state is named instead.

# The base a run records is the commit every later item descends from, and the closure that follows a merge is
# recorded against it — so a commit the base branch does not carry is a closure against a tree that never had the
# fix. `set-base` accepted any commit the run computed (`tools/loop/state.sh`), the ancestry of the base branch
# being nobody's question, which is what let the absorbed merge of issue #308 be recorded as an advance: the run
# re-read the unchanged base, `set-base` took it, and the item closed with `status/fixed-by` on a fix the base never
# had. The command refuses such a commit, naming the branch it asked, and the base it recorded stays where it was.

# A fixture project whose configured submodule path is a real module of two commits, the second of which the
# superproject records (issue #310). The module's checkout can then be left on `$SUB_FIRST`, which is the dirt neither
# `reset --hard` nor `clean -fd` reaches. Its URL is a local path, so the checkout the engine's fresh-worktree step
# makes is best-effort and git refuses it (`transport 'file' not allowed`) — a case that needs the module places it
# itself, with `submodule_in_worktree`.
submodule_fixture() { # <project> <scratch dir> → $SUB_FIRST, $SUB_SECOND
  local p="$1" d="$2" sub
  sub="$d/sub"
  mkdir -p "$sub"
  printf 'the submodule\n' > "$sub/CMakeLists.txt"
  git -C "$sub" init -q -b main >/dev/null 2>&1 || fail "could not create the throwaway submodule repository"
  git -C "$sub" config user.email selftest@example.invalid
  git -C "$sub" config user.name selftest
  git -C "$sub" add -A >/dev/null 2>&1
  git -C "$sub" commit -qm one >/dev/null 2>&1 || fail "could not commit in the throwaway submodule repository"
  SUB_FIRST=$(git -C "$sub" rev-parse HEAD)
  printf 'the submodule, a second commit\n' >> "$sub/CMakeLists.txt"
  git -C "$sub" commit -qam two >/dev/null 2>&1 || fail "could not commit the second time in the submodule"
  SUB_SECOND=$(git -C "$sub" rev-parse HEAD)
  rm -rf "$p/app/src/main/cpp/libosmscout"
  git -C "$p" rm -q -r --cached app/src/main/cpp/libosmscout
  git -C "$p" -c protocol.file.allow=always submodule add "$sub" app/src/main/cpp/libosmscout >/dev/null 2>&1 ||
    fail "could not add the submodule to the fixture project"
  git -C "$p" commit -qm 'the submodule the loop configuration names' >/dev/null 2>&1 ||
    fail "could not commit the submodule in the fixture project"
}

# That project's module, checked out inside a worktree of it and left on <commit>.
submodule_in_worktree() { # <worktree> <commit>
  git -C "$1" -c protocol.file.allow=always submodule update --init app/src/main/cpp/libosmscout >/dev/null 2>&1 ||
    fail "could not check the submodule out in the kept worktree"
  git -C "$1/app/src/main/cpp/libosmscout" checkout -q "$2"
}

# ── a value flag's value (issue #190) ──────────────────────────────────────────────────────────────
# A value flag whose value is missing is a usage error, named, *before* the arm consumes the two words. The
# shape it replaces was `--push) push="${2:-}"; shift 2 ;;`: `shift 2` on a one-word tail fails, leaves `$#`
# at 1 and re-enters the same iteration for ever, so `run.sh --items 100 --minutes 480 --push` printed nothing
# and never returned (measured 2026-10-20: `timeout 5 …` exited 124 with empty stdout and stderr), and the
# validation that would have refused the empty value sits after the loop. Every call below is bounded, so a
# parser that hangs again fails this case instead of taking the suite with it. Each assertion names the flag
# too: `needs a value` alone would also pass if the refusal named the *next* flag.


# The harnesses that are engines in their own right — seven self-tests and the three mutation harnesses — parse
# `--case`/`--only` once, with no loop and no library, and the same bare flag used to run the whole set instead
# of failing: measured 2026-10-20, `bash tools/sensors/tests/sensor-selftest.sh --case` exited 0 after all 43 cases, and a bare
# `--only` runs the whole mutation set, which rewrites and restores the tree. The assertion is the refusal
# before anything starts, and it is separate from the sweep because the sweep can only read the shape.

# The rule is one line per value flag, so the sweep is a check over the tree rather than a case per script: a
# new value flag written the old way is a red case on the next run, not a hang discovered by an operator. It
# reads *arm* lines only (`:--flag) …`), so a function's `local x="${2:-}"` is not a flag, and it scans the
# harnesses too — the earlier version excluded every `-selftest.sh` and so could not see the ten arms that
# still swallowed a bare `--case` (review of #190, B1). Only the `*-cases.sh` files are excluded: they are
# harness, and this file quotes the shape it looks for. An arm is guarded when it carries `need_value "$@"`,
# the inline `[ $# -ge 2 ]` check, or the message it produces.

# The adapter the configuration names (`tools/pi-child-events.sh`) is the one place this project's agent and
# its output mode are a fact, and it appends that flag immediately before the prompt. The child has to see it
# as **words of its own** — `--mode`, then `json` — because that is what an option parser reads. Handed over as
# one quoted string the agent rejects the whole argv, exits in seconds, and the run records an item it never
# worked: measured 2026-10-20, every child of a run died with `Error: Unknown option: --mode json`, two in a
# row, and the run stopped after 3 min of an 8 h budget with nothing merged (its state: `.pi/issue-loop/run.json`).
#
# The case drives the real adapter against a child that only records its argv, so the assertion is on the
# adapter and not on an agent, a model or a token. A project that has no adapter — the porting recipe deletes
# it and names a plain command — has nothing to assert here.

# The child inherits the run's environment and nothing between the two guarantees it carries the directory this
# project's agent keeps its own tools in (issue #796): 36 of 36 `ctx_grep` calls a child made on 2026-11-06 answered
# `zsh:1: command not found: rg` although the binary is in that directory (`evidence/ctx-grep-census.py`: 282 of 482
# `ctx_grep` calls over this archive), and a run started from a context whose `PATH` lacks it hands every worker no
# `rg` — the binary `ctx_grep` and the agent's own subprocesses look for. The adapter is the one place a fact about
# this project's agent may live (design D16), so the directory is prepended there — idempotent, and only when it
# exists.

# What the adapter keeps is bounded (issue #802). The stream it writes grew for the item's whole life and across
# attempts, with no bound of any kind — measured 2026-11-06, 254 streams held 3 483 MiB and one file 63 MiB — so a
# stream past `LOOP_CHILD_EVENTS_MAX_BYTES` drops its oldest half and records the drop: the first line says how many
# lines, bytes and `turn_end`s went, and the newest event survives. A reader that counts turns adds what the record
# says it dropped (`run.sh`'s `child_turns` does), which is the invariant the `run#` case beside this group drives
# through a child.

# A rotation keeps the records the spend is computed from (issue #840). Keeping the newest half of the lines dropped
# whatever happened to be old, and the old lines are where `turn_end` and `tool_execution_end` live — the records
# `state.sh`'s `child_usage_json` sums an item's `turns`, `tokens`, `phases`, `roles` and `afterGate` from. Measured on
# the run started 2026-11-09T21:42:41Z: nine of fifteen item streams rotated and dropped 1 697 `turn_end` records
# against the 1 372 turns the state recorded. What fills a stream is not records but deltas — 16 662 of the ~17 400
# lines surviving in `items/833/events.jsonl` are `message_update` — so a rotation drops those first and keeps every
# record line. A stream still over its bound after that pass is cut at all, which is what the case beside this one
# pins (`adapter#aStreamStillOverItsBoundAfterTheDeltaPassIsCutAndRecorded`).

# An update-only stream keeps the usage records it has (issue #840). The delta pass drops `message_update` only when
# every `turn_end` of the stream carries a usage for the turn to fall back on, and on a stream that holds **no**
# `turn_end` that condition is vacuously true — so the pass dropped every update a 57-line update-only stream had and
# `state.sh`'s `turns` read 1 → 0 for it, where the parent stream kept 28 updates. No turn record means no fallback: the
# updates are the only usage the stream reports, and they stay.

# The spend survives the loss of the delta lines it is read from (issue #840). A turn's usage is
# `message_update.usage` — cumulative within a response, so the last update before the `turn_end` is the turn's
# record — and every `turn_end` carries that same object as `message.usage`; measured over six archived item streams
# (833, 830, 835, 100, 831, 807): 747 of 747 turns carry it, and 746 of 747 are byte-identical to the last update
# before them (the 747th has no update at all, so its `turn_end` is the only record of what it spent). So a stream
# whose deltas are gone — which is what a rotation leaves — must record the same turns, tokens and context as the
# stream it was cut from, or the item's cost is a lower bound printed as a measurement.

# The whole-line pass is the fallback, not the rule (issue #840): a stream the delta pass cannot bring under its
# bound — the records alone outgrow it — has its oldest half passed again, and since issue #971 that pass
# **summarises** the turns instead of cutting them: one `turn_end` per turn survives, carrying what the spend is
# counted in and not the payload it was counted from. What this case pins is the fallback's own trigger and its
# cumulative shape — the stream is rotated, it still answers every turn of the item, and the record accounts for both
# sides of the pass. The case that reads the figures off the summary itself is `run#aRotatedStreamKeepsEveryTurn`
# beside this one; the name here is the one the shipped spec points at.

# The child is started in the project, so the agent would turn the `AGENTS.md` it discovers there into a
# `project_context` section of its system prompt — 25 624 of the 33 088 characters of the system prompt on the
# stream of one item (probe `sections-probe.py`), re-read on every turn of a child whose whole work is one
# item (issue #661). The adapter therefore starts it with `--no-context-files`, and with nothing else that
# would move the policy the flag must not take with it: the start directory is what resolves this project's
# tool policy, so a word that changes the trust (`-a`, `-na`), replaces the prompt (`--system-prompt`) or
# narrows the tools (`-t`, `-ns`) is the defect this case exists for. That the children still start in the
# project is `run#childStartsInTheProjectRoot`, which this flag must leave green.

# A child's tool result enters its context whole and is re-read by every later turn (issue #660): the archive's
# 22 901 results carried 59.2 M characters, and the 9.0 % of them above 8 000 characters carry 14 % of the loop's
# whole spend (`python3 tools/loop-spend.py`: `LOOP-SPEND-CAP8K saved=228988001`). Prose does not bound that: the
# worker prompt has asked a child to read the section it needs and to cite a file rather than read it again since
# #246, and `ctx_read` still hands 6.7 k characters per call with a 116.6 k maximum. So the bound is applied where
# the result passes: `tools/pi-trim-result.mjs` is one rule with two entry points — the `tool_result` hook the
# adapter loads with every child, and the CLI these cases drive. What it keeps is the first `<bound>` characters
# and one line naming the tool, the size and the bound, with the line naming how to read the rest; the size it cut
# is recorded for the item, so a reader can re-read the range the notice names instead of the cut line.

# The bound is a rule about the tail, not about reading (issue #660): most of what a child is handed is small —
# the archive's median result is 825 characters, its p75 2 917, and only 9.0 % of its 22 901 results are above
# 8 000 (`evidence/result-sizes.log` in the change `2026-10-27-fix-a-tool-result-over-its-bound-is-trimmed`). A
# bound that touched an ordinary result would buy a saving with the content an item is worked from.
#
# The arm is driven at the value `tools/loop/loop.conf` records and not at a literal (issue #1004): the result that
# must stay whole is the one a looser recorded bound would also hand over, so a case carrying its own number would go
# on passing while the tree answered a result this case calls small with a cut.

# The rule decides by the number the configuration holds and not by a figure any case remembers (issue #1004): a
# result above the recorded bound arrives cut even when it is under the bound this tree recorded before it, so the
# looser number it shipped is not one a result can shelter under. The fixture is 3 003 characters — above the 2 000
# this change records and under the 4 000 it replaces — and the marker a cut leaves out sits at the second mark,
# which is the distance a bound that only ever trimmed the far tail would not reach.

# What was cut is a fact of the item, not of the child's memory (issue #660): the record lands beside the child's
# own event stream, so a reviewer of the item can see that a claim stands on a trimmed result and re-read the range
# it needs instead of reading a cut line as the whole answer. This case asserts the line; that it lands *beside the
# stream* is the path the adapter names, asserted by `adapter#theChildIsStartedWithTheResultBound`.

# The two rules above decide what a result puts into the context **when it arrives**, so neither of them can take one out
# again: a result a child was handed at turn 3 is still in its transcript at turn 40, and every turn of that session pays
# to re-read it — 57 % of the 871 Mtok this archive spent is `toolResults`, 496.9 Mtok of it re-read (issue #1002). So the
# third rule drops a result older than the recorded number of turns out of the **request**, on pi's `context` hook, which
# is handed a copy of the messages: the transcript the item's evidence reads keeps the whole text, and what replaces it is
# one line naming the tool, the path it read, its size and the range that reads it again. The case drives the extension
# itself — the file the adapter loads — because the rule lives on a hook the CLI has no path through.

# The bound reaches a child only if the process that starts it loads the extension (issue #660): the adapter is
# the one place this project's agent flags live, and every child goes through it, so the word is asserted there
# and not in a phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). What
# the child is handed as the bound is the recorded value, not a second copy of it: the adapter reads it from
# `tools/loop/loop.conf`, and a number that drifts from that file is a red case. The record of a trim is a fact of
# the item and not of the child's memory, so the second half asserts where it lands: the adapter names
# `<item dir>/tool-result-trims.log` beside the event stream the run gave that child, and names nothing when it was
# started by hand. That export was the one line no case and no mutation touched in the first round — deleting it
# left all four other cases green while every trim record silently vanished (review of #660).

# The bound cuts every result but one class: `guidelines/BuildEvidence.md` §4d's diagnosis reads a gate log and the
# suite XMLs whole — the failing case's `file:line`, the JUnit `timestamp` order a failing set is bisected in, the
# failed step and the flake line — and a cut there withholds the fact the next round attributes the run with. So
# the trimmer holds gate/evidence output to `GATE_EVIDENCE_BOUND` (4 000) instead of the recorded bound, by content
# (`LOOP-GATE` line, `<testsuite` root) or by path (`gate.log`, `.xml`), which are the two things a hook event
# carries — and it keeps both ends of the exempt class, because §4d reads the verdict line at the head and the failed
# step at the tail. The cases below drive the trimmer's own CLI, so the rules they prove are the hook's
# (issue #660, #1044).

# ----------------------------------------------------------------------------- cases: report

# A branch the loop made is a leftover like any other: the one command that answers "what has the loop left
# behind" removes the branches whose patches are in the base, and keeps the ones that carry work and the ones
# a worktree holds.

# The run keeps one worktree, and a tree under `.pi/worktrees/` that no configuration, no state field and no branch
# marker names is named by nothing at all — the report had no arm for it, which is how the per-item trees of the
# runs that kept one tree per item accumulated unmeasured (issue #803; measured 2026-11-06, `.pi/worktrees/` held
# ten directories and one of them was the run's). A tree is a leftover by what it *holds*, the same reading a
# branch gets one level down: uncommitted changes are somebody's work and keep the tree, a base or a HEAD that
# cannot be read keeps it for the same reason, and everything else is `--apply`'s — which the report names and never
# removes without it.

# The decision list is what the run *wrote*, not the verdict a worker chose (issue #177): a skip whose
# verdict means a decision ends on `agent/needs-decision` while the state records `needs-diagnosis`, and
# the run that fills the cap has to show the cap coming in its own report.
decisions_line() { printf '%s\n' "$1" | sed -n 's/^decisions the owner owes: //p'; }
reshape_line() { printf '%s\n' "$1" | sed -n 's/^reshape requests: //p'; }

# The report's tail, read from its `actions the caller owes:` heading to its end: the tail is what a caller
# acts on, so a case about the tail has to look at the tail and not at a line that happens to echo it.
actions_block() { printf '%s\n' "$1" | sed -n '/^actions the caller owes:/,$p'; }

# One cell of a table row, by the column's 1-based index in the row's own cells. A row starts and ends with `|`,
# so `awk -F'|'`'s field `n+1` is cell `n`. A case that asserts "the mechanism column" has to read that column:
# a substring taken from the whole row also matches a neighbour that happens to print the same word, which is how
# the round-1 assertion for `-` matched the reason column instead of the stop column (issue #280, review round 1).
table_cell() { printf '%s' "$1" | awk -F'|' -v n="$2" '{c=$(n+1); gsub(/^[ ]+|[ ]+$/,"",c); print c}'; }

# The state both cases of #973 read: one escalation, one branch the base does not carry and one item a bound cut, so
# every class the header counts has rows of its own in the list below it.
project_with_every_action_class() {
  local p
  p=$(new_project)
  init_state "$p" 3 90
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not create the attempt branch"
  git -C "$p" push -q origin fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not publish the attempt branch"
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked \
    --note "two mechanisms explain the symptom" --decision-label agent/needs-decision >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 100 --change fix-demo \
    --gate "tests=1 failures=0" >/dev/null
  run_state "$p" done 23 --result cut --verdict cut --stop-reason bound >/dev/null
  printf '%s' "$p"
}

# What a bound ended is priced, not only named (issue #809): the record kept the path of the patch a cap-ended
# child's work was written to and not how much of it the patch carries, so an item's kept work sat in its directory
# and in no figure the report could print. The count is read from the file the caller names — the patch states how
# many files it carries and a number passed in beside it is a second account that can disagree — and a path that does
# not resolve records nothing, because `0 files` would read as a patch that was measured and was empty.

# The epic a run's items belong to is the fact the record did not hold (issue #920): an item recorded its class, its
# change and its spend, and the epic itself is never worked — the screen refuses a container — so six children of one
# epic printed six rows and nothing said they were one epic's work. Measured on the run of 2026-11-14T12:19:45Z: six
# children of epic #906 (#899–#904) each recorded `skipped`, and the 4.97 M tokens and 529.364 s of wall they cost was
# reachable only by summing `.items[]` by hand. The parent enters the state through the pre-screen — `loop_issue_json` already
# asks the tracker for `parent` beside `issueType`, so it is a field of an answer the screen holds — and the writer
# carries it from the queue into the item's own record, which is what the report groups by.

# ----------------------------------------------------------------------------- cases: the leftovers

# A suite ended by a signal removes its scratch tree the way a failing one does (issue #210): INT, TERM and
# HUP are trapped beside EXIT. The suite is this project's own driver, driven with a cases file of its own
# whose one case sleeps — a suite in the middle of a case is exactly that — and it is ended with TERM in that
# window. The scratch root is the loop's recorded one (`LOOP_TMP_DIR`, a temporary directory of this case's
# own), which is also the root `loop-clean` reports; `SIGKILL` is not tested because nothing can trap it, and
# those trees are what `loop-clean` is for.

# `loop-clean` is the one command that answers "what did the loop leave, and how much is it": it reports
# without removing, removes with `--apply`, removes only the recorded build paths and only scratch trees old
# enough that no suite can be writing into them, and finds nothing on a second run (issue #210).

# The item directories are the loop's largest leftover: one per item, holding the stream every child of it appended to,
# and no arm of this report named them (issue #802; measured 2026-11-06, `.pi/issue-loop/` held 3.6 GB over 264 of
# them). They are also the loop's evidence, so a directory is released only when nothing inside it has been written
# for `LOOP_ITEM_ARCHIVE_DAYS` **and** the run recorded the item landed and its issue closed — an item whose issue is
# still open, or whose landing the run was not allowed to close, is kept and named. `--apply` is still the only path
# that removes one, and a `0` retention releases nothing.

# ------------------------------------------------------------- cases: the change an item names (`agent-issue-loop`)

# The worktree is cut from the base and an unarchived change is gitignored, so the change a person wrote and gated
# reaches the worker only because the run copies it in at the item's start. The copy is whole, is recorded in the
# state, and follows no symlink out of the source directory.

# A change name no directory holds is a refusal before a branch or a child exists — never an empty directory, which
# would hand a worker a change with nothing in it.

# A tier-A item names no change and is worked exactly as it was: the pre-screen queues it and the run plans it.

# #931: two sessions wrote a change for one item in one afternoon, and the archive of the second replaced the
# requirement the first modified, so the first then failed `openspec validate --strict` with no sign of why. The
# item's number is read against the open set in the pre-screen — the reading is the artifact check's own fifth class,
# so the case copies the real checker into the throwaway project instead of describing it — and an item whose number
# two open changes carry is refused before a branch is cut. One claim on the number is the state every item is in and
# changes nothing, which is what the control keeps honest.


# The two script-decidable facts about a tier-B item are asked before any worktree is cut: the change directory is
# there, and the profile's readiness checker still reports `ok`. Either failing is a refusal with the checker's own
# verdict line on the item, not a hold.

# The closure, not the leftover's absence, is what stops a second consume: a consumed item is not selected again
# while its source directory is still on disk.

# The change reaches the child as a block of its own, never in an instruction position, and the recorded decision
# travels inside it.

# A tier-A item's package says so, because an absent block is a half-prepared package a reader cannot tell from a
# missing one.

# The source a landed item consumed is reported by the clean command, with its size, and removed only by `--apply`.


# The record that names a consumed source outlives the run that consumed it, and the run's own state does not: the
# next run's `init` replaces `.changeCopies` and `.items` with its own, and the item's durable record is
# `items/<issue>/change-copy.json`, which this arm never read (issue #1114). Measured 2026-11-27 in this project's
# tree: `openspec list` reports eight sources as in-progress whose archived twin is complete and whose own tasks are
# all unchecked — `the-displayed-viewport-is-one-projection`, `the-loop-core-exists-and-compiles` and six more.

# The other reading the same record owes: a prepared change whose own tasks are partly checked is being worked in
# slices, and its archived twin is the earlier slice's, not this one's. Measured 2026-11-27:
# `openspec/changes/settings-taxonomy-and-surface` carries 11 checked and 24 open tasks and two archived twins, and an
# item landed from it — a rule that read the twin alone would delete the change the next slice is prepared from.

# ------------------------------------------------------------------- cases: the processes a suite leaves

# A suite ended by a signal ends the case *and every process that case started* (issue #213). The scratch-tree
# case above proves the tree goes; the processes still polling inside it did not. Measured 2026-10-20: five
# `tools/loop/run.sh --items 1 --minutes 90 --review off` processes, each with its `sleep 1` child, still running
# 55 to 100 min after their suites had ended, every one of them at a working directory that had already been
# deleted. The driver starts a case in a process group of its own (`set -m`) and signals that group, so a case
# that leaves a child of its own behind is the proof: both pids it wrote down must be gone when the suite is.

# A tree is not all a killed suite leaves: the processes working in it keep running, and nothing reported or ended
# them (issue #213). `loop-clean` reads a process's working directory, reports the ones standing inside a scratch
# tree it would remove, and ends them with `--apply` — and never signals a process inside a tree it keeps, which
# is a live suite's.

# The scratch trees a suite leaves are made under the root of the tree the suite runs *in*, and the gate runs
# `tools/loop/tests/loop-selftest.sh` inside the kept worktree — so the trees that accumulate are under the worktree's own
# `.pi/tmp`, which a report run from the project never looked in (issue #274). Measured 2026-10-23: four
# `loop-selftest.*` trees there, 305 MB in total, three of them past the 120-minute threshold, and
# `loop-clean` printed `self-test scratch trees under .pi/tmp` with no entry; four `run.sh` poll loops stood in
# them at 6 h 53 min to 8 min of age, three long past their 90-minute budget. The report scans both roots with
# the same age rule and the same process evidence, so a tree a live suite is writing into is still kept.

# `--worktree .` names the tree the report is run from, and then the invocation's scratch root and the one that tree
# resolves are one directory written two ways (`$LOOP_ROOT/.` against `$LOOP_ROOT`). Compared as strings the two never
# match, so the same trees would be listed twice and their bytes counted twice while `--apply` removes them once — a
# report whose total is a lie (issue #274, round-1 review). `--apply` hides it (the second pass finds the tree already
# gone), so the report is what this case reads: one heading, one entry, one count.

# A process still standing in a scratch tree is a leftover whatever its tree's state, and the kernel shows a
# deleted tree with ` (deleted)` appended to the cwd it reports. That suffix is why the leftovers of a killed
# suite matched neither `loop-clean.sh`'s tree test nor its process test (issues #213, #233): the run was there,
# at a path that no longer existed, and was invisible to both.

# A suite that ends *normally* left the `run.sh` its case had started behind (issue #233): `run_case` clears
# `case_pgid` once the last case has been waited for, so the normal exit had no group left to signal, and a process
# the case had put in a group of its own — the shape `run_child` needs for the wall-clock cap — outlived its suite
# by hours at a tree that was then removed (44 of them, 2 to 4.6 h old, a `sleep 1` child each). `on_exit` now sweeps
# the suite's own scratch root on every exit path; this case is the normal one, with no signal at all: the nested
# case starts a process in a group of its own at a working directory inside the suite's scratch root and returns
# while it polls, and the suite must end it before it removes the tree.


# A declared mutation record quotes one line of one engine file, and nothing compared the two until issue #264:
# `9.9` and `12.2` had quoted `run.sh`'s child-start line as #227 wrote it before that line was given the child's
# own completion record, so both records reported `MUTATION-DID-NOT-APPLY` and the two invariants they own — the
# single agent-command indirection, the child started in the project — were asserted by nothing. The check reads
# the set the engine declares and the files that set names. It runs no case, which is what lets the gate owe it.

# …and the check has to be able to fail, on the shape the defect had: a record whose expression names no line of
# the file it is pointed at mutates less than it declares, and `RED` for a partly applied mutation is the silent
# half of the same lie. The stale record is built in a throwaway copy of the set, so no case edits the project's
# own records.

# The file-set leg costs what the file it scopes by owns, and #235's bound was pointed at the file the declaration
# gives nearly all of: `tools/loop/state.sh` owns 39 of the 401 declared records and the harness runs each record
# twice, so the leg spent its own `timeout 900` before the selection finished and reported a red step on every delta —
# including one that touches nothing the leg reads (issue #934). The pick is held to the declaration here rather than
# trusted, so a record that moves off the scoped file reds this case and names the file the leg is to be pointed at,
# instead of rotting into a leg that spends its bound again.

# The check is the gate's, not a hand-run's (issue #264): `tools/loop/gate.sh` ran the harness's own cases for a
# path under the engine and never the records against the files they name, so a record that stopped applying sat
# unnoticed until somebody ran the whole set by hand. The profile's suite map is what owes it for an engine path.

# ------------------------------------------------------- cases: the driver's own Java core

# The driver compiles the issue tooling's Java core when a case asks for it, not before the case list is known
# (issue #261: a `--case` run that narrowed one shell case paid a fixed second for a compile nothing used). The
# probe proves the compile did not happen rather than timing it: `javac` is a shim that records the invocation and
# fails, so a compile the selection does not need shows up as a failed run, and a compile that should have
# happened cannot pass silently.

# The laziness removes neither the classpath nor the refusal: a case that asks for the core is handed the classes
# the driver compiled for it, and when the core cannot compile the suite ends the way it did before — exit 1, with
# the line that names the cause. The case runs in the driver's own scratch tree, so the compile is the only thing
# under test.

# The compile is once per *suite*, not once per asking case: the marker in the suite's own scratch tree is what a
# later asking case reads, because a case runs in a subshell of the driver and a variable that subshell exports
# does not come back to it. A suite with no marker is still green — every asking case would simply compile again —
# so the number of invocations has to be counted: `javac` on PATH is a probe that records each invocation, writes
# the class file the two stub cases look for, and exits 0.

# ------------------------------------------------------- cases: the suite's own selection

# A suite that selected nothing and reported success is the one answer the driver must not give (this change):
# `--group` names a group, `--case` takes a name or a pattern, and a filter that names no case is refused with
# exit 2 rather than running an empty suite that exits 0. The cases below drive a *copy* of the driver over a
# declared set of three cases in two groups, one of which fails if it is ever executed — so a selection that
# leaks is a red case, never a claim about one.
driver_selection_probe() { # <dir> → a nested suite whose cases record themselves and whose beta case fails
  local d="$1" nested
  nested=$(nested_tree "$d")
  # The cases file is the driver's only input about the set: every case records that it ran, and the two the
  # group filter must never reach fail loudly.
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<CASES
LOOP_SHELL_CASES=('alpha#one' 'alpha#two' 'beta#three')
loop_shell_cases() { printf '%s\n' "\${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf '%s\n' "\$1" >> "$d/ran"
  case "\$1" in beta#*) printf 'the selection leaked into beta\n'; return 1 ;; esac
  return 0
}
CASES
}

# `--group` runs that group's cases and no other group's, and `--case` with a pattern selects the same set: the
# two filters are one mechanism, so a change that narrows an iteration with either pays for what it selected.

# A filter that names nothing is a refusal, and it is refused before a case runs: a caller who mistyped a group
# would otherwise read exit 0 as "the cases I asked for all passed" — the same rule `tools/loop/tests/loop-mutations.sh`
# applies to a file filter that names no record.

# The list answers the same question the run does (this change): `--list --group` prints what that group would
# run, so a worker can size an iteration before paying for it, and an unfiltered list still prints the whole
# declared set.


# A suite that has a cost of its own (issue #782): two groups of green stub cases in a nested copy of the driver, one
# case in each group paying a second of sleep, so a group's figure is a number a claim can be made about rather than
# a zero every shape satisfies.
driver_cost_probe() { # <dir> → a nested suite of two groups whose cases record themselves
  local d="$1" nested
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<CASES
LOOP_SHELL_CASES=('alpha#one' 'alpha#two' 'beta#three')
loop_shell_cases() { printf '%s\n' "\${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf '%s\n' "\$1" >> "$d/ran"
  case "\$1" in alpha#one|beta#three) sleep 1 ;; esac
  return 0
}
CASES
}

# The figure a report line carries, read back out of the text: `figure_of <line prefix> <output>` → e.g. 1.03, and
# empty when no line starts with that prefix or the line carries no figure.
figure_of() {
  printf '%s\n' "$2" | sed -n "s/^$1\([0-9][0-9]*\)\.\([0-9][0-9]\) s\$/\1.\2/p" | head -1
}

# The summary states what the run cost and what it ran (issue #782): one line per group this run executed, carrying
# that group's case count and the time its cases paid, and the selection's own figure on its summary line. Before
# this the suite named its count, its JDK and its selection and nothing about time, so a case's cost was invisible
# at the place it is paid and every addition to the set was unpriced.

# A passing case's line keeps its shape (issue #782): the figure is added to it only when the invocation asks with
# `--times`, because two callers parse `PASS <name>` — the mutation harness's records and the leftovers cases — and a
# number in the middle of that line is a contract change for a figure a reader needs only while investigating.

# One value of the profile the engine under test carries. A case that asked the gate with a profile of its own
# could not catch a wrong pattern, and the mutation harness points `LOOP_ENGINE` at a mutated copy of the engine.
profile_value() { # <key>
  ( . "$LOOP_ENGINE/loop.conf"; eval "printf '%s' \"\${$1:-}\"" )
}

# A compiled file is one a tree the build reads holds, so where a path sits decides it — never what its name ends
# in (issue #273). `*.xml` matched `openspec/changes/archive/<x>/evidence/gate-tallies/a.xml` and the gate-timings
# fixture that mimics a test report, so a delta that touches no compiled file owed the full Kotlin suite: measured
# 2026-10-23 finishing #262, `LOOP-GATE: tests=202 failures=0 (tools/loop/tests/loop-selftest.sh,
# tools/loop/tests/loop-mutations-selftest.sh, tools/check-doc-routes.sh)` in 13 min 15 s before the archive commit, and
# `./gradlew test -PforceTests --no-build-cache` first on the same tree after it, whose only matching paths were
# four evidence `.xml`.

# The other half of the same rule: bounding the patterns to the trees the build reads must lose no tree a module
# compiles — and an anchored pattern is only a pattern when the matcher does not expand the list against the
# directory the gate runs in. Measured 2026-10-23 (issue #273): with the profile's own `app/src/main/res/*` in a
# tree that holds that directory, the plan owed `fake-build` with `set -f` in the matcher and nothing at all
# without it, because `for glob in $1` had already replaced the pattern with the names it matched.

# The gate's log names the profile it read (issue #277). A gate measures a rule, and its log said nothing about
# which one: the round-3 log of #273 carried no pin and named the compiled command first, while the very tree it
# was gating owed five shell checks and no build, so only a reader who knew the replaced profile by heart could
# tell the numbers came from it. The pin is a line of the log, and a profile read from outside the tree the engine
# sits in is named as pinned beside the one the engine ships.

# The gate is the loop's most expensive single action and the only one a child runs rather than the run, so nothing
# bounded how many times one child could pay for it: measured 2026-11-03 over the archive's 227 items and 558 child
# sessions (`.pi/issue-loop/items/*/events.jsonl`, durations from each `tool_execution_end`), the gate was started
# 910 times and spent 35.1 h — 60 % of all tool wall clock — 245 sessions ran it at all, and **117 of those (48 %)
# ran it three or more times** (#670 44 times in 174 turns). A full round is 600–1 100 s, so a run can spend its
# whole budget on gate rounds and never reach the review (issue #756).
#
# The count is a run's own record: the gate writes one line per full run beside the child's event stream
# (`<events>.gate-runs`) and reads the lines that carry the id of the session it is running in, because the stream
# carries every child the item has had and the counts have to be a child's. Reading the stream's own tool calls
# instead was the first shape of this rule and it does not hold: a command that merely *mentions* the gate's file
# cannot be told from one that runs it.
# The third full run is refused with the command the delta owes instead, because a second full round repeats the
# suites the first one already passed.

# A gate's record names the tree it measured and the diff a round is handed names the tree it was written from (issue
# #819) — but the reviewer's item 3 refuses a gate whose digest is not its diff's, so the two moments have to derive
# *one* digest and not two. The gate measures before its first step has written anything; the round derives its
# identity after the gate's own evidence is already in the change directory. A digest that took the generated trees
# would therefore make the ordinary flow read as a corrected one, and item 3 would refuse every change the loop gates
# (found in the round-1 review of this change, `openspec/changes/fix-a-gate-record-names-the-tree-it-measured`).
# One derivation, `loop_change_identity`, both callers, over the paths the round's diff carries.

# The half the case above cannot see (issue #837): an open change is gitignored (`.gitignore:76-77` —
# `openspec/changes/*/`, with `!openspec/changes/archive/`), so the listings the digest is taken over name
# *nothing* of a change being worked while every path of its archived self is named by the base's diff. The
# archive's rename therefore moved the digest of a change nobody corrected, and the run's own tail — which repaired
# a change directory after the gate — moved it again. Measured on the item's own probe (2026-11-09): the tree as it
# stood read `diff=e3b0c44298fc1c14` — the sha256 of the empty string — one file under `archive/` read
# `diff=5439d8da57fe3501`, and the same file under the unarchived name read the empty tree again.
#
# So the derivation takes the change's own files as the working tree holds them, tracked or not, under the one name
# a change has before it is archived, and re-applies the evidence exclusion the round's diff carries: the gate
# writes its own `evidence/` after it has named its tree. A file of the change that is *not* generated output,
# rewritten after the gate, still moves the digest — that is item 3's signal and this change keeps it.

# The order is the item's own defect (issue #837): the run gated a tree and then let the tail write the change
# directory, so the gate's `LOOP-GATE-TREE` and the round's `.identity` could only agree when the tail wrote
# nothing. The owner's recorded decision, 2026-11-11T06:04:18Z, is that the change is **completed before the
# gate** and that a red gate **restores it to its unarchived name** — so the restore is the run's, not a child's
# prose, and it is one helper a case can call.

# What the two phases above cannot see from a helper: which child writes the change directory (issue #837). A tail
# that repairs `design.md` or archives the change after the gate produces a tree the gate never measured, and the
# item's Expected is that the gated tree and the round's tree are one. So the completion — the mechanical pointer
# check, the archive and the delta — belongs to the phase that stands before the gate, and the tail writes no path
# outside the generated trees the round's diff leaves out.

# A child works in the worktree and runs the worktree's own engine, so the profile its gate reads is the one beside
# that engine — never the run's (issue #277). Measured 2026-10-23 finishing #273: the run exported the profile of the
# project it was started in, so an item whose delta rewrote `LOOP_GATE_COMPILED_PATTERNS` was gated by the rule it was
# replacing (its round-3 log owed the build where the tree's own profile owed five shell checks and no build), the
# log could not say so, and the repair was a hand-pinned re-run.

# ── the file set a delta's paths select (issue #276) ─────────────────────────────────────────────────────────
# A case declares the files it can be affected by in the first line of its body (`# files: …`, see the header), and
# `tools/loop/tests/loop-selftest.sh --files <path> …` / `--from-git <base>` selects what declares one of those paths. The
# three cases below observe the selection through a nested copy of the driver whose cases file is a stub of four
# cases with declarations of their own — the shape `driver#aCaseThatAsksForNoCoreCompilesNothing` established — so
# what is asserted is the rule and not the cost of running the real 190.

# A nested copy of the driver beside a cases file of the case's own: the engine and the issue tooling are symlinks
# into this tree, and the configuration is this suite's with a scratch root inside `<dir>`. Prints the driver and the
# configuration it must be run with; the cases file is read from stdin.
nested_suite() { # nested_suite <dir> → "<driver>\n<conf>"
  local d="$1" nested
  mkdir -p "$d/tmp" || fail "could not create the nested suite's directory"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$d/loop.conf" \
    || fail "could not write the loop configuration"
  printf '%s\n%s\n' "$nested/tools/loop/tests/loop-selftest.sh" "$d/loop.conf"
}

# Four stub cases, one declaration each: a script, a second script, a directory and a path no case owns. `*` is not
# among them, because a case declared `*` is owed for any delta and would make every selection below read as `4 of 4`.
STUB_SELECTION_CASES='LOOP_SHELL_CASES=("stub#ownsGate" "stub#ownsRun" "stub#ownsFixtureDir" "stub#ownsNothing")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh"; }
stub_ran() { printf "%s\n" "$1" >> "$STUB_RUN_LOG"; }
case_stub_ownsGate() {
  # files: tools/loop/gate.sh
  stub_ran "stub#ownsGate"
}
case_stub_ownsRun() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh
  stub_ran "stub#ownsRun"
}
case_stub_ownsFixtureDir() {
  # files: tools/loop/tests/fixtures/scenarios/
  stub_ran "stub#ownsFixtureDir"
}
case_stub_ownsNothing() {
  # files: tools/elsewhere.sh
  stub_ran "stub#ownsNothing"
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'

# The same four stub cases, with the core-file list naming a **directory** instead of one cases file (issue #1104):
# a split puts the suite's cases files beside one another, so the set's core side is the directory they live in.
STUB_CORE_DIR_CASES='LOOP_SHELL_CASES=("stub#ownsGate" "stub#ownsRun" "stub#ownsFixtureDir" "stub#ownsNothing")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh tools/loop/tests/cases/"; }
stub_ran() { printf "%s\n" "$1" >> "$STUB_RUN_LOG"; }
case_stub_ownsGate() {
  # files: tools/loop/gate.sh
  stub_ran "stub#ownsGate"
}
case_stub_ownsRun() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh
  stub_ran "stub#ownsRun"
}
case_stub_ownsFixtureDir() {
  # files: tools/loop/tests/fixtures/scenarios/
  stub_ran "stub#ownsFixtureDir"
}
case_stub_ownsNothing() {
  # files: tools/elsewhere.sh
  stub_ran "stub#ownsNothing"
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'

# Two stub cases and the helper both of them call, for a delta whose case-file hunk sits inside one case body and one
# whose hunk sits in the helper beside them (issue #917). The cases file is a core file here, as it is in this
# project's own profile, so both answers are observable: the whole set a case-file delta owed until the narrowing,
# and the one case its hunk names after it.
STUB_HUNK_CASES='LOOP_SHELL_CASES=("stub#ownsGate" "stub#ownsRun")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh tools/loop/tests/loop-cases.sh"; }
stub_ran() {
  printf "%s\n" "$1" >> "$STUB_RUN_LOG"
}
case_stub_ownsGate() {
  # files: tools/loop/gate.sh
  stub_ran "stub#ownsGate"
}
case_stub_ownsRun() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh
  stub_ran "stub#ownsRun"
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'

# The same two stub cases with the arm table read from the index (issue #1399): a delta that touches one arm's line is
# that case's, exactly as a delta that touches one case body is that case's. The index is named in the core set, which
# is what makes it the interesting case — without the narrowing it would owe every case.
STUB_INDEX_CASES='LOOP_SHELL_CASES=("stub#ownsGate" "stub#ownsRun")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh tools/loop/tests/loop-case-index.sh"; }
stub_ran() {
  printf "%s\n" "$1" >> "$STUB_RUN_LOG"
}
case_stub_ownsGate() {
  # files: tools/loop/gate.sh
  stub_ran "stub#ownsGate"
}
case_stub_ownsRun() {
  # files: tools/loop/child.sh tools/loop/run.sh
  stub_ran "stub#ownsRun"
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'

# The index those two cases are declared in and dispatched from: the two regions the real one carries, one case per
# line, so a hunk inside either line names that case.
STUB_INDEX_TABLE="LOOP_SHELL_CASES=(
  'stub#ownsGate'
  'stub#ownsRun'
)
loop_run_shell_case() {
  case \"\$1\" in
    'stub#ownsGate') case_stub_ownsGate ;;
    'stub#ownsRun') case_stub_ownsRun ;;
  esac
}"

# Two cases in two groups, for the tier selection (issue #1401): the project declares `slowg` slow, so `--tier fast`
# selects only `stub#tierFast` and `--tier slow` only `slowg#tierSlow`. What makes a group slow is that its cases assert
# a wait; here the assertion is only the selection, so neither stub body has anything to wait for.
STUB_TIER_CASES='LOOP_SHELL_CASES=("stub#tierFast" "slowg#tierSlow")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh"; }
case_stub_tierFast() {
  :
}
case_slowg_tierSlow() {
  :
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'

# Three cases in one group, one of them slow enough to be measured (issue #1398): the suite records a figure only for a
# case whose wall clock is above zero, so a stub body that returns at once leaves the table empty and the estimate
# this fixture exists for would have nothing to stand on. The names keep the `stub#owns` prefix the scan exempts.
STUB_COST_CASES='LOOP_SHELL_CASES=("stub#ownsCostA" "stub#ownsCostB" "stub#ownsCostC")
loop_shell_cases() { printf "%s\n" "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf "%s\n" "tools/loop/lib.sh"; }
case_stub_ownsCostA() {
  # files: tools/loop/lib.sh
  sleep 1.2
}
case_stub_ownsCostB() {
  # files: tools/loop/lib.sh
  :
}
case_stub_ownsCostC() {
  # files: tools/loop/lib.sh
  :
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'



# The refusal above is written for a caller who mistyped a path, and it is right there. A caller handed a real delta
# asks a different question — "does this delta owe any case?" — and "no" is its ordinary answer: most paths in this
# repository are declared by no case, because a case declares the engine scripts it can be reached through. The two
# answers share one status and one sentence, so a caller that narrows cannot tell them apart and must refuse both.
# `--allow-empty` is the caller saying which question it is asking: the empty intersection becomes a statement that
# names the delta and the declared set, runs nothing and exits 0, while the same file set without the flag is the
# refusal it always was. The flag states emptiness; it does not make a file set valid, and it does not swallow a
# selection that is not empty.


# A hunk a delta adds inside one case body is that case's and no other's (issue #917). The cases file is a core file,
# so the whole set it owed is the suite's longest leg — 853 s (#890) and 883 s (#861) of a gate whose other legs are
# seconds — paid to prove two added cases. The delta here is one line inside `case_stub_ownsGate`'s body, against the
# commit the nested tree was staged in, and what it owes is that case alone.

# The other half of the same rule: a hunk no case body holds owes the whole set, because nothing says which cases
# reach that line — a shared helper, or the top level of the file. The delta here adds one line to `stub_ran`, which
# both stub cases call, and the answer is the one this leg gave before the narrowing.

# A delta that lands in a body the split put in a second file (#1103) is a delta the map could not place: it read
# one hard-wired path for its spans and one for its hunks, so a two-file delta narrowed to nothing, `--files`
# selected nothing, and the focused run degraded to "no case owns this path" instead of the cases the hunks sit in
# (issue #1123). The fixture is the shape the split produces: two cases files, each holding a body of its own, and a
# delta that adds one line inside each — the leg is the union of the two cases and nothing else.

# The declaration is only worth what it covers: a case that declares `tools/loop/gate.sh` and then starts the
# worktree is owed for a `gate.sh` delta and skipped for a `worktree.sh` one, and a gate narrowed that way is green
# on the delta that broke it (issue #276). So the declaration is checked against the case and not trusted: the
# driver's `--case-files` is the declaration, the case's own body is the case, and the two must agree on every path
# the body names — after the same `$LOOP_ENGINE/…` normalisation the declaration was written with — and on every
# engine script one of the helpers it calls starts. A path the body names and the declaration lacks is the defect;
# a declaration wider than the body is the over-approximation the rule is allowed to make.

# `LOOP_SHELL_CASES` is the declared set, so a row a delta *replaces* instead of inserting leaves a case that parses,
# has an arm, has a body and is selectable by nothing — and every refusal the driver carried was a filter over the
# declared set, so the suite simply got smaller (issue #929: branch 922's `1eddc98c` swapped
# `state#aCutRecordsTheFilesItsPatchCarries` for another name and five merges read green). The driver now derives the
# three sets from the cases file it sourced and refuses a file they disagree about; this case holds that refusal to
# the shape the commit wrote, in a nested suite whose cases file is two bodies, two arms and one row.

# The three sets are compared over every file the suite reads, not over one path (issue #1107): a tree that moves the
# dispatch arm table out of its cases file — the direction issue #1102's change takes, the declared set and the arm
# table moving to `tools/loop/tests/loop-case-index.sh` — leaves a scan that finds bodies and no arms, and the arm half
# of the guard then compares nothing and exits 0. This case holds the scan to both files: the same nested suite twice,
# its arm table in the second file beside its cases file, complete in the first run and one arm short in the second.


# ── the cases files the profile names (issue #1122) ─────────────────────────────────────────────────────────────
# The two readers the suite runs before it executes a case — the row/body/arm comparison (issue #929) and the
# `# files:` declaration map — took one hard-wired path, and the profile named no set at all, so a second cases file
# was invisible to both before any body moved: its cases read back as `undeclared`, `--list` never printed them and a
# `--files` selection over them named nothing. The fixture below is the shape the group move (#1103) needs. The first
# file keeps the one arm table and the row it owns; the second holds a row and a body of its own and no arm, because a
# body is reached by name whichever file defines it.

# ------------------------------------- cases: the engine's size bound, its order and the names it shares
#
# An engine file had no number to grow past, so the suite could not say what the growth cost (issue #890): `run.sh` was
# 410 lines on 2026-10-17 and 3793 four weeks later, with nothing in the tree to refuse the next spurt. These helpers
# are the static readers the cases below compare the two tables with. None of them starts a script, compiles anything
# or asks the network, and each is handed the directory it reads, so a case points the same rule at a fixture of three
# lines and at the engine itself.
#
# The words the refusals rest on are stated once, here, because a table is worth nothing if the rule behind it lives
# only inside a case body:
#   assigned   a line at column 0 defines the name — `NAME=…`, `export NAME=…`, `readonly NAME=…`, or `name() {`. A
#              `local`, and an assignment inside a body, is not state a second file can read, so it needs no row: the
#              function a mention sits in is what decides whether the mention is a read of another file's name.
#   read       the file's code uses the name as what the definition says it is: a variable as `$name` or `${name…}`, a
#              function at a command position (`; name`, `| name`, `$(name`, `if name`). A comment is cut before the
#              test, and so is text a shell never scans — a single-quoted run, however many lines it spans, and a
#              double-quoted one with no command substitution in it — so a word in prose, a flag that spells the name
#              and a jq field are not reads.
#   own        a name the mention's own function declares `local`, or binds as the variable of its `for` loop, is that
#              file's state and not a read of another file's assignment: a value handed across a process boundary on a
#              command line is the receiving function's `local`, so a handoff needs no row.
#   shared     exactly one file assigns the name and a different file reads it.
#
# The approximation is deliberate and it is the same reader on both sides of every comparison: a name it reads as shared
# that is not costs a row, while a read it misses reddens the commit that adds it, because the declaration then no
# longer equals the scripts.

layout_rows() { # <engine dir> → the table's rows, its comment lines dropped
  awk -F'\t' '$0 !~ /^#/ && $1 != ""' "$1/layout.tsv"
}

layout_shared_awk() { # <engine dir> <rows|doubles> → the names the scripts share, read statically, one row each
  local dir=$1 mode=$2 prog out
  prog=$(mktemp)
  cat > "$prog" <<'SHARED_AWK'
# Every file is read twice inside one invocation — the assignments have to be known before a mention can be called a
# read — by appending the same argument list to ARGV, so one call answers without a temporary file.
BEGIN {
  count = ARGC - 1
  for (i = 1; i <= count; i++) ARGV[ARGC++] = ARGV[i]
}
# A single-quoted run outlives the line it was opened on — a jq program is one — so its state is carried, and the
# function a line belongs to is reset, at the head of every file and of every pass over it.
FNR == 1 { pass++; sq = 0; fn = "" }

# The position of the `#` that opens a comment — at the head of a line, or after whitespace — or 0 when the line has
# none. An apostrophe in a comment is not a quote, which is why the comment goes before the runs are read.
function comment_at(line,   pos, from) {
  from = 1
  while ((pos = index(substr(line, from), "#")) > 0) {
    pos = from + pos - 1
    if (pos == 1 || substr(line, pos - 1, 1) ~ /^[ \t]$/) return pos
    from = pos + 1
  }
  return 0
}

# How many double quotes a run of text holds — an escaped one is not a quote — because an apostrophe inside one of them
# is not the start of a single-quoted run (`"the author's"` is a string, not a run).
function quotes_before(s,   n, i) {
  n = 0
  while (s != "") {
    i = index(s, "\"")
    if (i == 0) break
    if (i == 1 || substr(s, i - 1, 1) != "\\") n++
    s = substr(s, i + 1)
  }
  return n
}

# A run opens where a word can begin; an apostrophe in the middle of one (`don't`) is a letter, not a quote.
function opens_run(head) {
  if (head == "") return 1
  return substr(head, length(head), 1) ~ /^[ \t=(|;&<>]$/
}

# The line with everything a shell never scans dropped: the comment, and the single-quoted runs, wherever they open and
# close. `''` stands in for a dropped run so two words never merge into one.
function drop_single_quoted(line,   out, cut, head, dq) {
  out = ""
  dq = 0
  while (line != "") {
    if (sq) {
      cut = index(line, "'")
      if (cut == 0) return out
      line = substr(line, cut + 1)
      sq = 0
    } else {
      cut = index(line, "'")
      if (cut == 0) return out line
      head = substr(line, 1, cut - 1)
      dq += quotes_before(head)
      out = out head
      line = substr(line, cut + 1)
      if (dq % 2 || !opens_run(head)) { out = out "'"; continue }
      out = out "''"
      sq = 1
    }
  }
  return out
}

# The line as the mention pass reads it: a comment cut first, and again after the runs are dropped, because a line can
# hold a run and a comment on either side of it.
function line_for_scan(line,   h, q) {
  if (!sq) {
    h = comment_at(line); q = index(line, "'")
    if (h && (q == 0 || h < q)) line = substr(line, 1, h - 1)
  }
  line = drop_single_quoted(line)
  if (!sq) { h = comment_at(line); if (h) line = substr(line, 1, h - 1) }
  return line
}

# The names a function declares its own: `local`'s words without its flags, and the variable its `for` loop binds.
function own_names(rest, f,   n, w, i, v) {
  n = split(rest, w, /[ \t]+/)
  for (i = 1; i <= n; i++) {
    v = w[i]
    if (v ~ /^-/) continue
    sub(/=.*/, "", v)
    if (v ~ /^[A-Za-z_][A-Za-z0-9_]*$/) own[f, v] = 1
  }
}

function own_counter(line, f,   rest) {
  rest = line
  sub(/^[ \t]*for[ \t]+/, "", rest)
  sub(/^\(\([ \t]*/, "", rest)
  if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) own[f, substr(rest, 1, RLENGTH)] = 1
}

# What a shell scans for a name: the line without its single-quoted text (already dropped), and — for a function —
# without the part of a double-quoted run that holds no command substitution.
function scanned(line, unquoted,   out, head, tail, quote, pos) {
  sub(/[ \t]#.*/, "", line)
  if (!unquoted) return line
  out = ""
  while ((head = index(line, "\"")) > 0) {
    out = out substr(line, 1, head - 1)
    line = substr(line, head + 1)
    tail = index(line, "\"")
    if (tail == 0) { out = out line; line = ""; break }
    quote = substr(line, 1, tail - 1)
    pos = index(quote, "$(")
    out = out (pos ? substr(quote, pos) : "")
    line = substr(line, tail + 1)
  }
  return out line
}

# A call is the name as the first word of a simple command: the separators read as the whitespace they are, and the word
# after one of them starts a command. A command substitution is such a boundary too, so `$(` is stood in for by a word
# that opens a command — the `$` is the only thing left of it once the variable references are gone.
function is_call(line, name,   n, w, i, prev) {
  gsub(/\$\{[^}]*\}/, " ", line)
  gsub(/\$[A-Za-z_][A-Za-z0-9_]*/, " ", line)
  gsub(/\$\(/, " CMDSUB ", line)
  # A list separator opens a command, so the word after it is at a command position: `a | name`, `a && name`,
  # `a || name` and `a; name` are calls of `name`. Read as the whitespace it sits in, the separator leaves the
  # previous command's last word in front of the name, and a call in pipeline position is no call at all (#963).
  gsub(/[;|&]+/, " SEP ", line)
  gsub(/[(){}[\]\t"']/, " ", line)
  n = split(line, w, / +/)
  for (i = 1; i <= n; i++) {
    if (w[i] != name) continue
    if (i == 1) return 1
    prev = w[i - 1]
    # Indentation is an empty first field and not a word before the command.
    if (prev == "") return 1
    if (prev ~ /^(CMDSUB|SEP|if|then|elif|else|while|until|do|time|!)$/) return 1
    if (prev ~ /[=$]$/) return 1
  }
  return 0
}

pass <= count { # the assignment pass
  line = line_for_scan($0)
  # The function this line belongs to, and the names it declares its own: the engine opens a body with `name() {` at
  # column 0 and closes it with `}`.
  if (line ~ /^[A-Za-z_][A-Za-z0-9_]*\(\)/) { fn = line; sub(/\(\).*/, "", fn) }
  if (line ~ /^}/) fn = ""
  if (fn != "" && line ~ /^[ \t]*local[ \t]/) own_names(substr(line, index(line, "local") + 5), fn)
  else if (fn != "" && line ~ /^[ \t]*for[ \t]/) own_counter(line, fn)

  if (match(line, /^export[ \t]+[A-Za-z_][A-Za-z0-9_]*=/)) {
    s = substr(line, 8, RLENGTH - 8); sub(/=.*/, "", s); kind[s] = "var"
  } else if (match(line, /^readonly[ \t]+[A-Za-z_][A-Za-z0-9_]*=/)) {
    s = substr(line, 10, RLENGTH - 10); sub(/=.*/, "", s); kind[s] = "var"
  } else if (match(line, /^[A-Za-z_][A-Za-z0-9_]*=/)) {
    s = substr(line, 1, RLENGTH - 1); kind[s] = "var"
  } else if (match(line, /^[A-Za-z_][A-Za-z0-9_]*\(\)/)) {
    s = substr(line, 1, RLENGTH - 2); kind[s] = "fn"
  } else {
    next
  }
  f = FILENAME; sub(/^.*\//, "", f)
  if (!((s, f) in assigned)) { assigned[s, f] = 1; files[s] = files[s] " " f; nfiles[s]++ }
  next
}

{ # the mention pass
  line = line_for_scan($0)
  if (line ~ /^[ \t]*#/) next
  if (line ~ /^[A-Za-z_][A-Za-z0-9_]*\(\)/) { fn = line; sub(/\(\).*/, "", fn) }
  else if (line ~ /^}/) fn = ""
  for (name in kind) {
    # A name the function this line is inside declares its own is that file's state, not a read of another file's.
    if (fn != "" && ((fn, name) in own)) continue
    # `index` is the cheap guard the regex would otherwise pay for on every line: a name this line does not spell is
    # not a read of it, so the engine is read in about a second instead of in twenty.
    if (kind[name] == "var") {
      if (!index(line, "$" name) && !index(line, "${" name)) continue
      if (!(scanned(line, 0) ~ ("\\$(\\{)?" name "([^A-Za-z0-9_]|$)"))) continue
    } else {
      if (!index(line, name)) continue
      if (!is_call(scanned(line, 1), name)) continue
    }
    f = FILENAME; sub(/^.*\//, "", f)
    seen[name, f] = 1
  }
}

END {
  for (name in nfiles) {
    a = files[name]; sub(/^ /, "", a)
    n = split(a, fl, " ")
    if (n == 1) {
      readers = ""
      for (k in seen) {
        split(k, p, SUBSEP)
        if (p[1] == name && p[2] != fl[1]) readers = readers " " p[2]
      }
      if (readers == "") continue
      m = split(substr(readers, 2), rs, " ")
      # A selection sort from the FIRST reader. Starting at 2 leaves the first element in the order awk's hash
      # iteration happened to produce it, so the row's text depended on the awk build and not on the names: the
      # comparison refused HEAD's text for this case's own fixture, and the runner's row differed (#1048).
      for (i = 1; i <= m; i++) for (j = i; j <= m; j++) if (rs[j] < rs[i]) { t = rs[i]; rs[i] = rs[j]; rs[j] = t }
      out = ""
      for (i = 1; i <= m; i++) out = out (i > 1 ? " " : "") rs[i]
      if (mode == "rows") print name "\t" fl[1] "\t" out
    } else if (mode == "doubles") {
      third = ""
      for (k in seen) {
        split(k, p, SUBSEP)
        if (p[1] != name) continue
        found = 0
        for (i = 1; i <= n; i++) if (fl[i] == p[2]) found = 1
        if (!found) third = p[2]
      }
      if (third != "") print name " is assigned by " fl[1] " and by " fl[2] ", and " third " reads it"
    }
  }
}
SHARED_AWK
  out=$(awk -v mode="$mode" -f "$prog" "$dir"/*.sh)
  rm -f "$prog"
  printf '%s\n' "$out"
}

layout_shared_refusals() { # <engine dir> → one line per name the declaration and the scripts disagree about
  local dir=$1 declared computed name by readers
  if [ ! -f "$dir/shared.tsv" ]; then
    printf 'shared.tsv: the engine has no declaration (%s)\n' "$dir/shared.tsv"
    return 0
  fi
  # The reader column is a set, not a sequence: the declaration is normalised to the derivation's sorted order
  # before the two are compared, so a row whose readers are written in any order declares the same share (#1048).
  declared=$(awk -F'\t' '
    $0 ~ /^#/ || $1 == "" { next }
    {
      n = split($3, r, " ")
      for (i = 1; i <= n; i++) for (j = i; j <= n; j++) if (r[j] < r[i]) { t = r[i]; r[i] = r[j]; r[j] = t }
      s = ""
      for (i = 1; i <= n; i++) s = s (i > 1 ? " " : "") r[i]
      print $1 "\t" $2 "\t" s
    }' "$dir/shared.tsv" | sort)
  computed=$(layout_shared_awk "$dir" rows | sort)
  while IFS=$'\t' read -r name by readers; do
    [ -n "$name" ] || continue
    printf 'shared.tsv: %s is read by %s and no row declares it\n' "$name" "${readers// /, }"
  done < <(comm -13 <(printf '%s\n' "$declared") <(printf '%s\n' "$computed"))
  while IFS=$'\t' read -r name by readers; do
    [ -n "$name" ] || continue
    printf 'shared.tsv: %s is declared and no file a second one reads assigns it\n' "$name"
  done < <(comm -23 <(printf '%s\n' "$declared") <(printf '%s\n' "$computed"))
}

engine_sources() { # <script> → the engine files it sources, one per line, in the order it sources them
  grep -oE 'source "\$here/[^"]+\.sh"' "$1" | sed -e 's/^source "\$here\///' -e 's/"$//'
}

layout_order_refusals() { # <engine dir> → one line per defect in the source order the table declares
  local dir=$1 table declared entry want f target order prev
  table="$dir/layout.tsv"
  if [ ! -f "$table" ]; then
    printf 'layout.tsv: the engine has no layout table (%s)\n' "$table"
    return 0
  fi
  declared=$(layout_rows "$dir" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $3 "\t" $1 }' | sort -n)
  # One position per file: two rows claiming the same one is not an order.
  prev=$(printf '%s\n' "$declared" | cut -f1 | uniq -d | tr '\n' ' ')
  for order in $prev; do printf 'layout.tsv: two files claim order %s\n' "$order"; done
  ordered=$(printf '%s\n' "$declared" | cut -f2 | tr '\n' ' '); ordered=${ordered% }
  # The entry's chain is the **head** of the declared order (issue #1503). Until the engine had a second entry the two
  # were the same list, and the order was checked by asking whether `run.sh` sourced it whole; `state.sh` now sources a
  # block of its own (its five families) after the entry's ten, so the head is what `run.sh` sources and the rest is a
  # second entry's, and a row no script sources at all is the row that lies about the chain.
  entry=$(engine_sources "$dir/run.sh" | tr '\n' ' ')
  entry=${entry% }
  want=$(printf '%s\n' "$ordered" | tr ' ' '\n' | head -"$(printf '%s\n' "$entry" | wc -w)" | tr '\n' ' ')
  want=${want% }
  [ "$entry" = "$want" ] \
    || printf 'layout.tsv: run.sh sources "%s" and the table declares "%s"\n' "$entry" "$want"
  # Every other script sources a declared file, and in the declared order — and every ordered row is sourced by a
  # script, so a block of the order nobody reads is refused here rather than standing as a chain of its own.
  sourced=""
  for f in "$dir"/*.sh; do
    [ -e "$f" ] || continue
    case "${f##*/}" in run.sh) continue ;; esac
    prev=0
    for target in $(engine_sources "$f"); do
      sourced="$sourced $target"
      order=$(printf '%s\n' "$declared" | awk -F'\t' -v t="$target" '$2 == t { print $1 }')
      if [ -z "$order" ]; then
        printf 'layout.tsv: %s sources %s, which the table gives no order\n' "${f##*/}" "$target"
        continue
      fi
      [ "$order" -gt "$prev" ] \
        || printf 'layout.tsv: %s sources %s (order %s) after order %s\n' "${f##*/}" "$target" "$order" "$prev"
      prev=$order
    done
  done
  sourced="$sourced $(engine_sources "$dir/run.sh" | tr '\n' ' ')"
  for order in $ordered; do
    case " $sourced " in
      *" $order "*) ;;
      *) printf 'layout.tsv: %s carries order %s and no script sources it\n' "$order" \
           "$(printf '%s\n' "$declared" | awk -F'\t' -v t="$order" '$2 == t { print $1 }')" ;;
    esac
  done
}

layout_call_refusals() { # <engine dir> → one line per call to a function of the chain the caller has not sourced yet
  local dir=$1 ordered prog out
  ordered=$(layout_rows "$dir" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $1 }' | tr '\n' ' ')
  prog=$(mktemp)
  cat > "$prog" <<'CALLS_AWK'
# Only a function a file of the chain defines is read this way. A script that is an entry of its own defines words its
# process never shares, so a word in its text that happens to spell another entry's function is not a call of it; the
# table says which files the chain holds, and `ordered` is that list.
BEGIN {
  count = ARGC - 1
  for (i = 1; i <= count; i++) ARGV[ARGC++] = ARGV[i]
  nordered = split(ordered, o, " ")
  for (i = 1; i <= nordered; i++) in_order[o[i]] = 1
}
FNR == 1 { pass++ }

function scanned(line,   out, head, tail, quote, pos) {
  sub(/[ \t]#.*/, "", line)
  gsub(/'[^']*'/, "''", line)
  out = ""
  while ((head = index(line, "\"")) > 0) {
    out = out substr(line, 1, head - 1)
    line = substr(line, head + 1)
    tail = index(line, "\"")
    if (tail == 0) { out = out line; line = ""; break }
    quote = substr(line, 1, tail - 1)
    pos = index(quote, "$(")
    out = out (pos ? substr(quote, pos) : "")
    line = substr(line, tail + 1)
  }
  return out line
}

function is_call(line, name,   n, w, i, prev) {
  gsub(/\$\{[^}]*\}/, " ", line)
  gsub(/\$[A-Za-z_][A-Za-z0-9_]*/, " ", line)
  gsub(/\$\(/, " CMDSUB ", line)
  # A list separator opens a command, so the word after it is at a command position: `a | name`, `a && name`,
  # `a || name` and `a; name` are calls of `name`. Read as the whitespace it sits in, the separator leaves the
  # previous command's last word in front of the name, and a call in pipeline position is no call at all (#963).
  gsub(/[;|&]+/, " SEP ", line)
  gsub(/[(){}[\]\t"']/, " ", line)
  n = split(line, w, / +/)
  for (i = 1; i <= n; i++) {
    if (w[i] != name) continue
    if (i == 1) return 1
    prev = w[i - 1]
    # Indentation is an empty first field and not a word before the command.
    if (prev == "") return 1
    if (prev ~ /^(CMDSUB|SEP|if|then|elif|else|while|until|do|time|!)$/) return 1
    if (prev ~ /[=$]$/) return 1
  }
  return 0
}

pass <= count { # the definitions and the source lines
  line = $0
  if (match(line, /^[A-Za-z_][A-Za-z0-9_]*\(\)/)) {
    s = substr(line, 1, RLENGTH - 2)
    f = FILENAME; sub(/^.*\//, "", f)
    if (!(f in in_order)) next
    if (!((s, f) in def)) { def[s, f] = 1; where[s] = where[s] " " f; ndef[s]++ }
    next
  }
  if (match(line, /^[ \t]*source[ \t]+"\$here\/[^"]+"/)) {
    t = substr(line, RSTART, RLENGTH)
    sub(/^[ \t]*source[ \t]+"\$here\//, "", t); sub(/"$/, "", t)
    f = FILENAME; sub(/^.*\//, "", f)
    if (!((f, t) in src)) src[f, t] = FNR
  }
  next
}

{
  if ($0 ~ /^[ \t]*#/) next
  f = FILENAME; sub(/^.*\//, "", f)
  line = $0
  for (name in ndef) {
    if (ndef[name] != 1) continue
    d = where[name]; sub(/^ /, "", d)
    if (d == f) continue
    if (!index(line, name)) continue
    if (!is_call(scanned(line), name)) continue
    if (!((f, d) in src)) { print f " calls " name " at line " FNR ", which " d " defines and it never sources"; continue }
    if (src[f, d] > FNR) print f " calls " name " at line " FNR ", which " d " defines and it only sources at line " src[f, d]
  }
}
CALLS_AWK
  out=$(awk -v ordered="$ordered" -f "$prog" "$dir"/*.sh)
  rm -f "$prog"
  printf '%s\n' "$out"
}

layout_table_refusals() { # <engine dir> → one line per row without a script, and per script without a row
  local dir=$1 table f
  table="$dir/layout.tsv"
  if [ ! -f "$table" ]; then
    printf 'layout.tsv: the engine has no layout table (%s)\n' "$table"
    return 0
  fi
  layout_rows "$dir" | cut -f1 | while IFS= read -r f; do
    [ -n "$f" ] || continue
    [ -f "$dir/$f" ] || printf 'layout.tsv: the row %s names a file the engine does not have\n' "$f"
  done
  for f in "$dir"/*.sh; do
    [ -e "$f" ] || continue
    layout_rows "$dir" | cut -f1 | grep -qxF -- "${f##*/}" \
      || printf 'layout.tsv: %s is an engine script with no row\n' "${f##*/}"
  done
  # The case files are rowed too (issue #1105): a cases file is a file the suite sources, so it grows by the same
  # appetite as an engine script and against nothing unless a number says where it may stop. A group split (#1130) and
  # a chunk (#1106) both add files, and an unrowed one would be the size nobody measures. Only the cases files are
  # counted — the suite's own scripts under `tests/` are its tools, rowed as engine scripts above.
  for f in "$dir"/tests/cases/*.sh "$dir"/tests/loop-cases.sh; do
    [ -e "$f" ] || continue
    rel=${f#"$dir"/}
    layout_rows "$dir" | cut -f1 | grep -qxF -- "$rel" \
      || printf 'layout.tsv: %s is a cases file with no row\n' "$rel"
  done
}

layout_bound_refusals() { # <engine dir> → one line per row whose bound is unusable, or already passed
  local dir=$1 table f bound rest row n
  table="$dir/layout.tsv"
  if [ ! -f "$table" ]; then
    printf 'layout.tsv: the engine has no layout table (%s)\n' "$table"
    return 0
  fi
  layout_rows "$dir" | while IFS= read -r row; do
    # The fields are cut by tab here and not by `read`: a tab is IFS whitespace, so two of them in a row are one
    # delimiter and `a.sh<TAB><TAB>-` would arrive as a bound of `-` instead of as no bound at all.
    case "$row" in
      *$'\t'*) f=${row%%$'\t'*}; rest=${row#*$'\t'}; bound=${rest%%$'\t'*} ;;
      *) f=$row; bound="" ;;
    esac
    [ -n "$f" ] || continue
    case "$bound" in
      ''|*[!0-9]*) printf 'layout.tsv: %s carries no usable bound (%s)\n' "$f" "${bound:-none}"; continue ;;
    esac
    if [ "$bound" -le 0 ]; then printf 'layout.tsv: %s carries no usable bound (%s)\n' "$f" "$bound"; continue; fi
    if [ ! -f "$dir/$f" ]; then printf 'layout.tsv: the row %s names a file the engine does not have\n' "$f"; continue; fi
    n=$(wc -l < "$dir/$f"); n=${n// /}
    [ "$n" -le "$bound" ] || printf 'layout.tsv: %s is %s lines, past its bound of %s\n' "$f" "$n" "$bound"
  done
}

# ── the split's own cases (issue #892, change `run-sh-is-split-along-the-stream`) ────────────────────────────
# The table carries, per file, the functions that file owns (column 5) and the event kinds it prints (column 6).
# A kind is the phase token a `progress` line carries — `progress <kind> <what>`, the one event one line the run
# crosses a boundary with (`lib.sh`); the record a change of kinds would come from is not in this tree, so the
# vocabulary is the one the engine already prints.

layout_source_owner_refusals() { # <engine dir> → one line per file an engine script sources that the table does not name
  local dir=$1 f sourced rows
  sourced=$(grep -hoE 'source "\$here/[^"]+\.sh"' "$dir"/*.sh | sed -e 's/^source "\$here\///' -e 's/"$//' | sort -u)
  rows=$(layout_rows "$dir" | cut -f1)
  for f in $sourced; do
    [ -n "$f" ] || continue
    printf '%s\n' "$rows" | grep -qxF -- "$f" \
      || printf 'layout.tsv: %s is sourced by an engine script and has no row\n' "$f"
  done
}

layout_owned_refusals() { # <engine dir> → one line per function whose definition and whose row's owner disagree
  local dir=$1 f owns defined n seen=""
  layout_rows "$dir" | while IFS= read -r row; do
    f=${row%%$'\t'*}
    # A cases file's functions are its case bodies, and its own rows are what declare them (#1105): the owner column is
    # the engine's, where a function is machinery one file may reach for. So a case file is held to being rowed and
    # bounded, never to naming every case body in a column.
    case "$f" in tests/*) continue ;; esac
    owns=$(printf '%s\n' "$row" | cut -f5)
    defined=$(awk '/^[A-Za-z_][A-Za-z0-9_]*\(\) *\{/ { n=$1; sub(/\(\).*/, "", n); print n }' "$dir/$f" 2>/dev/null | sort -u)
    for n in $defined; do
      printf '%s\n' "$owns" | tr ' ' '\n' | grep -qxF -- "$n" \
        || printf 'layout.tsv: %s defines %s and its row does not own it\n' "$f" "$n"
    done
    for n in $owns; do
      [ "$n" = '-' ] && continue
      printf '%s\n' "$defined" | grep -qxF -- "$n" \
        || printf 'layout.tsv: %s owns %s and does not define it\n' "$f" "$n"
    done
  done
}

print_site_refusals() { # <engine dir> → one line per line the run's five files print and do not record
  local dir=$1 files declared f n defined
  if [ ! -f "$dir/events.tsv" ]; then
    printf 'events.tsv: the run has no vocabulary (%s)\n' "$dir/events.tsv"
    return 0
  fi
  declared=$(print_declared_names "$dir")
  # The files the run is made of: the chain the entry sources, and the entry itself. A print site in one of them is a
  # line the run makes visible, so the record owes an event for it. The chain and not every ordered row (issue #1503):
  # the engine has a second entry since the state's verbs were split, `state.sh` is a command a caller runs and its
  # answers are a CLI's, and a rule written for the run must not be widened onto it by an order number.
  files=$(printf '%s\n%s\n' "$(engine_sources "$dir/run.sh")" run.sh)
  for f in $files; do
    awk -v DECL="$declared" -v F="$f" "$(print_site_awk)" "$dir/$f" 2>/dev/null
  done
  # The other direction: a name declared as a composer or a renderer that no file the run is made of defines is a
  # licence to print granted to nothing, which is how the declaration stops matching the engine it describes.
  defined=$(for f in $files; do
    awk '/^[A-Za-z_][A-Za-z0-9_]*\(\)/ { n = $1; sub(/\(.*/, "", n); print n }' "$dir/$f" 2>/dev/null
  done | sort -u)
  for n in $declared; do
    printf '%s\n' "$defined" | grep -qxF -- "$n" \
      || printf 'events.tsv: %s is declared as a composer or a renderer and no file the run is made of defines it\n' "$n"
  done
}

block_class_refusals() { # <engine dir> → one line per site the block table and the engine's calls disagree on
  local dir=$1 table calls declared cls site file named
  table="$dir/block-classes.tsv"
  if [ ! -f "$table" ]; then
    printf 'block-classes.tsv: the engine carries no such table\n'
    return 0
  fi
  # Every `<class> <site>` an engine script calls, with the file that calls it.
  calls=""
  for file in "$dir"/*.sh; do
    [ -f "$file" ] || continue
    calls="$calls$(awk -v f="$(basename "$file")" '
      { line = $0; while (match(line, /step_classify [a-z-]+ [a-z0-9-]+/)) {
          n = split(substr(line, RSTART, RLENGTH), a, " "); print a[2] "\t" a[3] "\t" f
          line = substr(line, RSTART + RLENGTH) } }' "$file")"$'\n'
  done
  # Every `<class> <site>` the table declares, with the files its row names.
  declared=$(awk -F'\t' '$0 !~ /^#/ && NF >= 3 && $1 != "" {
      n = split($2, s, " "); for (i = 1; i <= n; i++) print $1 "\t" s[i] "\t" $3
    }' "$table")
  while IFS=$'\t' read -r cls site file; do
    [ -n "${cls:-}" ] || continue
    named=$(printf '%s\n' "$declared" | awk -F'\t' -v c="$cls" -v s="$site" '$1 == c && $2 == s { print $3 }')
    if [ -z "$named" ]; then
      printf 'block-classes.tsv: %s calls step_classify %s %s and the table has no row for that site\n' \
        "$file" "$cls" "$site"
    elif ! printf '%s\n' "$named" | tr ' ' '\n' | grep -qxF -- "$file"; then
      printf 'block-classes.tsv: the row for %s declares %s, which does not carry the site %s\n' \
        "$cls" "$named" "$site"
    fi
  done <<< "$calls"
  while IFS=$'\t' read -r cls site file; do
    [ -n "${cls:-}" ] || continue
    if ! printf '%s\n' "$calls" | awk -F'\t' -v c="$cls" -v s="$site" '
        $1 == c && $2 == s { f = 1 } END { exit !f }'; then
      printf 'block-classes.tsv: the row for %s declares the site %s and no engine file calls step_classify %s %s\n' \
        "$cls" "$site" "$cls" "$site"
    fi
  done <<< "$declared"
}

print_declared_names() { # <engine dir> → the composer and renderer names events.tsv declares, one per line
  awk -F'\t' '$0 ~ /^# (composers|renderers)\t/ {
    for (i = 2; i <= NF; i++) { n = split($i, a, " "); for (j = 1; j <= n; j++) print a[j] }
  }' "$1/events.tsv"
}

print_site_awk() { # → the program `print_site_refusals` reads a file with: a print site and its function
  cat <<'SITE_AWK'
BEGIN {
  n = split(DECL, names, " ")
  for (i = 1; i <= n; i++) decl[names[i]] = 1
}
{ L[FNR] = $0 }
# A command substitution, parentheses and all — `$( … )` nests, `$(( … ))` doubly — so the text is walked rather
# than matched: what is left is the statement's own shape.
function strip_subs(s,   out, i, rest, k, c, depth, end) {
  out = ""
  while ((i = index(s, "$(")) > 0) {
    out = out substr(s, 1, i - 1)
    rest = substr(s, i + 1)
    depth = 0; end = 0
    for (k = 1; k <= length(rest); k++) {
      c = substr(rest, k, 1)
      if (c == "(") depth++
      else if (c == ")") { depth--; if (depth == 0) { end = k; break } }
    }
    if (end == 0) { out = out s; break }
    s = substr(rest, end + 1)
  }
  return out s
}
END {
  fn = "(top level)"
  for (i = 1; i <= FNR; i++) {
    line = L[i]
    if (line ~ /^[A-Za-z_][A-Za-z0-9_]*\(\)/) { fn = line; sub(/\(.*/, "", fn) }
    else if (line == "}") fn = "(top level)"
    if (line ~ /^[ \t]*#/) continue
    # A `printf` or an `echo` in command position: at the head of the line, after a `;`, an `&`, a `|`, a `(`, or the
    # `then`/`do`/`else` of a one-line block. A name that merely spells one of them is not a print.
    if (line !~ /(^|[ \t;&|()])(printf|echo)[ \t]/) continue
    stmt = line; j = i
    while (stmt ~ /\\$/ && j < FNR) { j++; stmt = stmt " " L[j] }
    # A command substitution hands the value to the statement around it and a pipeline hands it to the next command:
    # neither is a line the run makes visible, so neither is owed an event. Quoted literals go first, so a `|` or a
    # `>` a format carries is not read as shell syntax.
    body = strip_subs(stmt)
    if (body != stmt) continue
    shape = body
    gsub(/\047[^\047]*\047/, "\"Q\"", shape)
    gsub(/"[^"]*"/, "\"Q\"", shape)
    sub(/^.*(printf|echo)[ \t]+"Q"/, "", shape)
    if (shape ~ /\|/) continue
    # `>`/`>>` to a path is that path's content (a transcript, a prompt, a patch), not a line of the run.
    if (shape ~ /(^|[^>])>>?[ \t]*[^&]/) continue
    if (fn in decl) continue
    printf "%s:%d\t%s\t%s\n", F, i, fn, line
  }
}
SITE_AWK
}

layout_kind_refusals() { # <engine dir> → one line per event kind whose emit site and whose row's owners disagree
  local dir=$1 f kinds emitted n
  layout_rows "$dir" | while IFS= read -r row; do
    f=${row%%$'\t'*}
    kinds=$(printf '%s\n' "$row" | cut -f6)
    emitted=$(awk '$0 ~ /^[ \t]*progress[ \t]/ { print $2 }' "$dir/$f" 2>/dev/null | sort -u)
    for n in $emitted; do
      printf '%s\n' "$kinds" | tr ' ' '\n' | grep -qxF -- "$n" \
        || printf 'layout.tsv: %s emits %s and its row does not own that kind\n' "$f" "$n"
    done
    for n in $kinds; do
      [ "$n" = '-' ] && continue
      printf '%s\n' "$emitted" | grep -qxF -- "$n" \
        || printf 'layout.tsv: %s owns the kind %s and emits it nowhere\n' "$f" "$n"
    done
  done
}

phases_rows() { # <engine dir> → the table's rows, its comment lines and its header dropped
  awk -F'\t' '$0 !~ /^#/ && $1 != "" && $1 != "name"' "$1/phases.tsv"
}

phases_sites() { # <engine dir> → the entry's `progress` sites as `order<TAB>kind`, `note` excluded
  awk '$0 ~ /^[ \t]*progress[ \t]/ && $2 != "note" { n++; print n "\t" $2 }' "$1/run.sh"
}

phases_row_refusals() { # <engine dir> → one line per row the entry's own sites or the layout table contradict
  local dir=$1 table rows sites row f n o
  table="$dir/phases.tsv"
  if [ ! -f "$table" ]; then
    printf 'phases.tsv: the engine has no phase table (%s)\n' "$table"
    return 0
  fi
  rows=$(phases_rows "$dir")
  sites=$(phases_sites "$dir")
  o=$(printf '%s\n' "$rows" | grep -c . || true)
  n=$(printf '%s\n' "$sites" | grep -c . || true)
  [ "$o" -eq "$n" ] \
    || printf 'phases.tsv: %s row(s) and the entry prints %s phase line(s)\n' "$o" "$n"
  printf '%s\n' "$rows" | while IFS= read -r row; do
    [ -n "$row" ] || continue
    f=$(printf '%s\n' "$row" | cut -f2)
    case "$f" in
      '') printf 'phases.tsv: the row %s names no owner\n' "$(printf '%s\n' "$row" | cut -f1)"; continue ;;
      run.sh) printf 'phases.tsv: the row %s names the entry as its owner, and the entry reports a phase rather than performing one\n' "$(printf '%s\n' "$row" | cut -f1)"; continue ;;
    esac
    [ -f "$dir/$f" ] \
      || printf 'phases.tsv: the row %s names a script the engine does not have (%s)\n' "$(printf '%s\n' "$row" | cut -f1)" "$f"
    layout_rows "$dir" | cut -f1 | grep -qxF -- "$f" \
      || printf 'phases.tsv: the row %s names %s, which layout.tsv does not carry\n' "$(printf '%s\n' "$row" | cut -f1)" "$f"
  done
}

phases_owner_refusals() { # <engine dir> → one line per phase whose owner holds no body of its own
  local dir=$1 row name f owns
  if [ ! -f "$dir/phases.tsv" ]; then
    printf 'phases.tsv: the engine has no phase table (%s)\n' "$dir/phases.tsv"
    return 0
  fi
  phases_rows "$dir" | while IFS= read -r row; do
    [ -n "$row" ] || continue
    name=$(printf '%s\n' "$row" | cut -f1)
    f=$(printf '%s\n' "$row" | cut -f2)
    owns=$(layout_rows "$dir" | awk -F'\t' -v f="$f" '$1 == f { print $5; exit }')
    case "$owns" in
      '') printf 'phases.tsv: %s is owned by %s, which the layout table does not carry\n' "$name" "${f:-<none>}" ;;
      -) printf 'phases.tsv: %s is owned by %s, which holds no function of its own\n' "$name" "$f" ;;
    esac
  done
}

phases_order_refusals() { # <engine dir> → one line per row whose order or name the entry's own sites contradict
  local dir=$1 row name order i=0 kind
  if [ ! -f "$dir/phases.tsv" ]; then
    printf 'phases.tsv: the engine has no phase table (%s)\n' "$dir/phases.tsv"
    return 0
  fi
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    i=$(( i + 1 ))
    name=$(printf '%s\n' "$row" | cut -f1)
    order=$(printf '%s\n' "$row" | cut -f6)
    if [ "$order" != "$i" ]; then
      printf 'phases.tsv: %s carries order %s and stands at position %s\n' "$name" "${order:-<none>}" "$i"
      continue
    fi
    kind=$(phases_sites "$dir" | awk -F'\t' -v n="$i" '$1 == n { print $2; exit }')
    [ "$kind" = "$name" ] \
      || printf 'phases.tsv: position %s stands for %s and the entry prints %s there\n' "$i" "$name" "${kind:-<none>}"
  done < <(phases_rows "$dir")
}

layout_declaration_refusals() { # <engine dir> → stdin: `name<TAB>files` → one line per engine file the table does not name
  local dir=$1 name files tok f rows
  rows=$(layout_rows "$dir" | cut -f1)
  while IFS=$'\t' read -r name files; do
    [ -n "$name" ] || continue
    for tok in $files; do
      case "$tok" in
        */) continue ;;
        tools/loop/*/*) continue ;;
        tools/loop/*.sh) f=${tok#tools/loop/} ;;
        *) continue ;;
      esac
      [ -n "$f" ] || continue
      printf '%s\n' "$rows" | grep -qxF -- "$f" \
        || printf 'declaration: %s declares %s, which layout.tsv does not carry\n' "$name" "$tok"
    done
  done
}




# Every line the run makes visible is one the record carries (the change `the-print-sites-are-converted`, D2). The
# case reads the five files the run is made of for a `printf` or an `echo` that is neither an emit nor a rendering
# the vocabulary declares, and reads the declaration the other way round too, so a composer named for a function the
# engine no longer has is red as well.















# ------------------------------------------------------- cases: one suite per repository

# Two suites in one repository redden a different set of cases each run — measured 2026-10-24, a run of 210 cases
# and a control run of the same suite from a pristine base, same host and same day, failed two triples of cases
# whose intersection was one case, and that one was another item's stable red (issue #295). The victim moves
# between the runs, so the failing set of a suite depends on the other suite, and a red gate reads as a defect in
# the change under test. The driver therefore refuses the second suite in one repository and names the lock it found
# — the interference is never silently attributed to the change — takes a lock over when its owner is gone, and
# keeps the shape that runs one named case working, which is what the mutation harness and the cases that start a
# nested suite use.

# A profile's suite command may carry `{base}`, and the gate replaces it with the base it resolved — the same base
# whose diff produced the pathspec — so a suite narrows itself to the delta being measured. The engine knows no
# suite by name: it hands over the base and nothing else.
# A case that stages a child blocked on a fifo holds the fifo's writer side for its whole life, and the child is the
# only reader. A write-only open waits for that reader: when the run has already ended the child — which is exactly
# what a case about a child the run ended stages — no reader will ever arrive, so the case waits on the harness's
# per-case bound, and an hour of runner time is reported as `exceeded 3600 s` instead of as the defect (issue #774,
# main's run 41828847613). The read-write open never waits, still holds the writer side the case needs, and still
# blocks the child in its `read`.


# `origin/main` is a remote a landings-only tree leaves behind: measured 2026-11-14, on the run that
# worked #882, `origin/main` stood 7 commits behind local `main`, so every gate measured `HEAD..<stale sha>` and the
# self-test leg ran `--from-git <stale sha>` — 427 of 427 cases selected, 841 s a gate, 56 % of the item's wall clock.
# The fixture is that shape and nothing else: a remote ref frozen at the first commit, a run record at the second, the
# base branch fast-forwarded to the third. The branch's tip is the base, the record answers when the branch cannot,
# and no source in the line is the stale remote.

# A case's first-line declaration had one reader, and it was the full suite (issue #792). #790's attempt passed the
# 11 cases its own `--case` selection owed and was refused by `driver#everyCaseDeclaresTheFilesItCanReach`, one path
# token short, twelve minutes into its gate — and the attempt was recorded `blocked` with nothing archived. The same
# case alone is 10 s (measured by the item on `528d8e2a`), so a delta that writes a declaration owes that case first,
# before the suite that would refuse it at the end and before the build, and the child's own step sends it to that
# plan line: the gate's order saves the gate's tail, the child's step saves the attempt. The prompt is asserted for the
# pointer, never for this case's name or command — the prompt is an engine template and a case name there would order
# another project's child to run a case that project does not have.

# ------------------------------------------------------- cases: the pool of cases (issue #260)

# The suite ran one case after another (issue #260). Measured 2026-10-22: 163 cases, 723 s, and the serialization was
# the whole of that cost — every case already owned a throwaway repository, a scratch tree under `.pi/tmp/` and a
# process group of its own, and they share nothing but the read-only engine. The probe is four stub cases that each
# record `start` and `stop` around a one-second sleep: the log arrives in real order, so the largest running count
# over it is how wide the pool ran, and no timestamp is read. With the suite's own worker count at least two cases
# run at once; `--jobs 1` bounds the same selection to one case at a time, and both runs print one `PASS` line per
# case, the same summary and the same exit status.

# A case that never returns held a whole suite — and the gate behind it — for **56 minutes** on 2026-10-25, and the
# work of the item whose gate it was had to be repaired by hand afterwards. The pool started the case and then
# waited for it with no clock of its own (`grep -n 'timeout ' tools/loop/tests/loop-selftest.sh` → no hit), so nothing could
# end it. The bound belongs to the pool and not to the case: this case drives the pool with a stub case that blocks
# far past `LOOP_CASE_MAX_SECONDS` and asserts that the suite answers it, keeps counting and runs the case queued
# behind it — and the `timeout` around the nested suite is the case's own guard, because a case that hangs the
# suite it is testing would repeat the defect it exists to catch.

# The bound must answer only a case that outran it: a case that finishes inside its clock keeps its own verdict —
# including a failure of its own — and no line of the bound's appears. This case is green against the unfixed driver
# by construction: it is the guard that a bound cannot be turned into "everything failed", and mutation `61.2` is
# what makes it red (`tools/loop/tests/loop-mutations.sh`).

# The harness a child runs under kills one tool call at a ceiling of its own — `Error: Tool 'ctx_shell' exceeded its
# timeout of 900000ms.` — and no project file can see it (issue #692). Measured twice on 2026-10-28: a suite call the
# project budgets at 500 s was killed mid-run with the child's work uncommitted, and the project's own bounds (900,
# 1 800, 2 700, 3 900 s) were every one of them above that ceiling. So the caller names its ceiling at the call site
# and the suite ends itself at it, naming what it covered, instead of being killed with the pool still running. This
# case gives four cases of 6 s to a caller ceiling of 3 s: on the base the suite runs all 24 s of them and reads
# green, because nothing read a ceiling.

# The ceiling is a bound only when it is the smaller one: a caller that names a ceiling the whole selection fits
# inside gets exactly the suite it got before, green summary and all. This case is green against the unfixed driver by
# construction — it is the guard that a ceiling cannot be turned into "everything ended early" — and the mutation
# `70.2` is what makes it red.
# The bound a case may run is measured on **one** case at a time, and the pool is one case per CPU, so on a 4-vCPU
# runner the cases that wait — for a child's timeout, a heartbeat interval, a report window — are starved past a bound
# that never moved. Measured 2026-11-04 (issue #766): three CI runs of one tree, a different case red in each, every
# one of them green when run alone, and `LOOP_SELFTEST_JOBS=4 bash tools/loop/tests/loop-selftest.sh` reproduced it on a 16-vCPU
# host (`FAIL run#aReviewerEndedAtItsTurnBoundIsNotARefusal (exceeded 900 s)`). The bound therefore follows the pool,
# and the run says which bound it applied: a run whose bound nobody can read cannot be told from one that applied the
# serial value on a machine four times slower.


# A case's output was held in a file until the case ended (`loop-selftest.sh`'s `finish_case` cat-ed it), so the log of
# the hung gate was 222 `PASS` lines and then fifty minutes of nothing, and the case that hung was named nowhere —
# reconstructing which case it was took a session (issue #308). The line must reach the suite's own output as it
# arrives, prefixed with the case's name, while the case is still running, and the case's own file must still carry
# it unaltered for its failure text.

# The exit trap's `/proc` sweep was per suite, and a suite that runs its cases at once cannot keep it there: a process
# a case left behind would stand beside every case after it, at a scratch root its suite had already given away
# (issue #213 left 44 of them, 2 to 4.6 hours old, at trees that no longer existed). The probe leaves one behind on
# purpose — a `sleep` in a process group of its own (`set -m`, the shape `run_child` uses) at the case's own scratch
# root — and the second stub case waits for the first to end, then polls for that process. What the driver owes is
# that the answer arrives when the case ends, not when the suite does.

# ── one call answers a tree question (issue #687) ────────────────────────────────────────────────────────────────
# 9 338 of the archive's 16 987 `ctx_shell` calls (55 %) carry a search or read verb, at a p50 of 52 per item, and they
# chain: `grep -> grep` 1 017x in 132 items, `grep -> read` 508x, `grep -> sed` 385x (`python3 tools/loop-spend.py`).
# Neither half of the cure is prose — the tool a question needs is `tools/look.sh` for the whole tree at once, and the
# policy that sends a child there is `tools/pi-shell-refusal.mjs`, loaded by the adapter every child is started
# through. These cases are the two halves' own rules: that one call covers the worktree and the submodule and stays
# inside the bound, and that a shell tree search is refused while a range read and a stream filter are not.

# The question this answers is the one the measurement shows costing three calls: "where does this pattern occur" —
# over the whole tree at once, the submodule included, with the per-file counts and the matched lines in one answer.
# The walk is from the root, so every path in the answer is relative to it and can be cited as it stands, and the trees
# that are generated or machine-local (`.pi`, `build`, …) are not the tree a search is answered from.

# The bound is a rule about the tail (issue #660), and this tool owes the same one: the answer is printed once and
# re-read by every later turn, so one pattern that matches a thousand lines would cost what the three calls it
# replaced cost together. The number is the project's recorded `LOOP_TOOL_RESULT_MAX_CHARS` — one home for it — and a
# cut says it is a cut, because a reader who cannot tell a short answer from a truncated one re-runs the call.

# A section list is a search of **one document** (issue #796): every phase prompt names the recipe "a guideline's
# section list is its own", and the tree-wide walk prints every other document's headings beside it. `--path` scopes
# the same walk to one file or one directory, so the call a child needs is one call that answers the question, and it
# is the call each prompt skeleton names — the shell `grep -n '^## '` it named before is refused by the policy the
# child is started with (`tools/pi-shell-refusal.mjs`), which left the child with a recipe it could not run.

# A section list is a search of **one document**, and what a child was routed to is **one section** of it (issue
# #1005): the listing names the heading, and nothing printed the section under it, so the routing's own unit was read
# back as a page range — over 47 items the archive's nine most-read paths carry 2 224 `sed` calls, `sed -> sed` in 46
# of the 47. `--section` prints the heading the listing already showed and its body, sub-sections included, and stops
# at the document's next heading of its own level: the unit is the section, and the other sections are not in the
# answer.

# A suite is organised by case, and the unit a reader was routed to is one `case_*` body: `tools/loop/tests/
# loop-cases.sh` was read 47 times inside one item because nothing printed one of them (issue #1005). `--case` prints
# that body by its name — from its `case_<name>() {` line through the `}` that closes it — so the range a reader had to
# guess is a call whose answer is the case and one line past it.

# The other half of the cure, and the one prose has failed at since #246: the refusal is a policy at the seam where
# every loop child is started (`tools/pi-child-events.sh` loads `tools/pi-shell-refusal.mjs`), so the rule is asserted
# on the file that carries it rather than on a sentence a child may follow. What it must leave alone is as much a part
# of the rule as what it refuses: `guidelines/Build.md` §10 reads a log by range (`sed -n 'N,Mp'`, `tail -n`), and the
# verdict of a build is read back from `/tmp/build-app.log` by a `grep` whose output a `head` filters.

# The policy reaches a child only if the process that starts it loads the extension (issue #687): the adapter is the one
# place this project's agent flags live, and every child goes through it, so the word is asserted there and not in a
# phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). The refusal is the
# *second* extension, so it must not move the first: `adapter#theChildIsStartedWithTheResultBound` reads the first `-e`.

# --------------------------------------------------------------------------- the gate log's attribution (issue #689)
# Reading a red gate log is what an item keeps paying for after its first gate call (#682 47+30 of 186 shell calls,
# #50 24+25 of 234), so the failing case's mechanical facts come from one command over a log the script does not own.
# Every case below builds its log as a fixture: no gate log from a real run is copied into the repository, and the
# shape is the one `tools/loop/gate.sh` writes and the suites themselves print.






# A gate step is the unit this project bounds (`LOOP_GATE_STEP_MAX_SECONDS`, 1 800 s), and the harness that started
# the gate kills the call at a ceiling below it (issue #692). A step bound above the caller's ceiling is not a bound:
# the caller dies first, mid-step, and the gate never says which step it was in. The caller names its ceiling and the
# step's clock is the smaller of the two — on the console before the first step starts, and in the line the overrun
# writes — so the gate ends the step itself and answers instead of being killed.

# ── one call prints where the phase stands (issue #688) ─────────────────────────────────────────────────────────
# The archive records `read:own-prompt -> read:own-prompt` 485x across 162 of 164 items and
# `read:own-prompt -> read:own-prompt -> sh:git` 146x across 116 — three calls a round (the phase prompt, the work
# package, `git`), re-injecting 8-17 kB at a context already at 85 k, 369 calls and 2.5 M characters over the archive
# (`python3 tools/loop-spend.py`, 2026-10-28). `tools/loop/phase.sh` answers those three in one call from the state
# the run already records and decides nothing. These cases are its two rules: the printed shape on a fixture state,
# and the bound it owes like every other result of the loop's tools.

# The state a phase boundary is read from: a throwaway project whose run state names an item, the item's own worktree
# one commit ahead of the base with a dirty file in it, the work package the run rendered, and the event stream its
# child left behind. It prints the project; the item's worktree is `<project>/.pi/worktrees/item`.
phase_fixture() {
  local p wt
  p=$(new_project)
  init_state "$p" 1 90
  run_state "$p" start 688 --change fix-issue-688-loop-spend >/dev/null || fail "state start failed"
  wt="$p/.pi/worktrees/item"
  git -C "$p" worktree add -q "$wt" -b fix/issue-688-loop-spend >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'the change\n' > "$wt/one.txt"
  git -C "$wt" add -A >/dev/null 2>&1
  git -C "$wt" commit -qm 'the item commit' >/dev/null 2>&1 || fail "could not commit in the item's worktree"
  printf 'dirty\n' > "$wt/dirty.txt"
  mkdir -p "$p/.pi/issue-loop/items/688"
  cat > "$p/.pi/issue-loop/items/688/work-package.md" <<'PKG'
---- issue work package ----
fingerprint: 0123456789abcdef
provenance: issue #688
issue: #688
title: the phase state is three calls away
<<<ISSUE_TEXT
- **What it owes**: a case for the printed shape, on a fixture state, and a bound on the result.
ISSUE_TEXT
---- end issue work package ----
PKG
  # Two gate lines and a step line between them: what the phase state prints is the *last* verdict, and a bound that
  # ended a step is not one.
  {
    printf '{"type":"tool_execution_end","text":"LOOP-GATE: tests=200 failures=3 errors=0 (an earlier focused run)"}\n'
    printf '{"type":"tool_execution_end","text":"LOOP-GATE-STEP: ./gradlew test exceeded 600 s — the gate ended it"}\n'
    printf '{"type":"tool_execution_end","text":"LOOP-GATE: tests=256 failures=0 errors=0 (tools/loop/tests/loop-selftest.sh 40s)"}\n'
  } > "$p/.pi/issue-loop/items/688/events.jsonl"
  printf '%s\n' "$p"
}

# One call carries what the child re-reads its prompt and the work package to rebuild: the phase's own checklist, the
# item and the change the run asked for, where the tree stands, the last gate verdict with its case counts, the paths
# the phase is expected to change, and the item's own text inside the delimiters it was rendered with. The checklist is
# the prompt's own section — one home for it — so what the call prints is what a second read of that file would say.

# The bound is a rule about the tail (issue #660), and this tool owes it like the others: the answer is printed once and
# re-read by every later turn, so one long work package would cost what the three calls it replaced cost together. The
# number is the project's recorded `LOOP_TOOL_RESULT_MAX_CHARS` — one home for it — and a cut says it is a cut, because
# a reader who cannot tell a short answer from a truncated one re-runs the call.
#
# What the answer keeps is the phase state and the package's head, so the fixture is asked of a phase whose state leaves
# room for that head (issue #915). Phase A prints its own checklist — 2 630 bytes of the 4 000 the project then recorded — and
# with the ten state lines before it the kept window (the bound less the 262-byte notice) ends inside the package's
# `<<<ISSUE_TEXT` delimiter: 3 696 bytes reach the delimiter and its line plus `PKG-LINE-001` need 27 bytes more than
# the window has, so the
# head this case asserts could not be there whatever the fixture's package said. A phase the prompt carries no section
# for prints one line instead of a checklist, which is the same answer at 2.6 kB less, and the rule asserted is unchanged —
# the state survives, the package's head survives, the tail it could not show is not there.

# The bound may take the tail and never the identity (issue #927). A child handed an answer whose `fingerprint` never
# printed cannot tell which package it works from, and the answer cannot either: on a deep worktree root the head was
# absolute paths — the checklist's, the gate's stream, the package and the evidence directory — so the 4 000 the
# project then recorded ran out inside the `PACKAGE:` line and the fingerprint line never printed. The same case passed on
# a short project root and was red in every worktree the loop runs in, so the verdict was decided by the length of a
# root. Two halves are asserted here, on the same fixture at two root depths:
#
#   the identity  the phase, the item, the package's fingerprint, provenance and acceptance title, its path, the gate
#                 line and the paths a phase writes are printed before the two sections a cut may take, so a bound the
#                 case pins itself leaves them all in the answer.
#   the root      every path under the root is printed relative to the `ROOT:` line, which is the only line that
#                 carries the root at all — so a deeper root costs the answer one line and not one prefix per path, and
#                 the absolute form is that line's value plus any path printed below it.
#
# The bound is pinned here rather than inherited from `loop.conf`: a case that reads the recorded figure measures
# whatever number the project last wrote, which is how this one measured nothing on the short root (issue #915's rule
# from the other side). 2 000 is 1.7 times the identity's measured head — 872 bytes on a 35-character fixture root —
# so it is loose enough that a root several times deeper than any this suite creates still leaves the identity inside
# it, and tight enough that the order cannot be the pre-#927 one: the checklist alone is over 2 600 bytes, so an
# answer that printed it before the identity has no fingerprint at 2 000 whatever the root.

# A child that reads the same file twice is handed the same text twice (issue #685): `LOOP-SPEND-READS calls=6021
# duplicate=2847` over the archive the loop reads — 47 % of its reads are a second read of a path that session already
# had, and each one is injected once more and re-read by every turn after it. The bound of `trim#*` does not know the
# child holds that text. So a repeat is replaced by one line — the path, the size, the turn the text came in at, and
# the range syntax that asks for part of it — which is the rule `tools/pi-trim-result.mjs`'s `tool_result` hook
# applies, driven through the same file's CLI so the case and the child cannot drift.

# What the rule withheld was written nowhere (issue #831): `repeatResult` replaced a repeat with its one line and
# appended no record, so an item's evidence held the trims and not the repeats — and the one reader that could relate
# them, the report, read the repeat's *own result* out of the event stream and called that raw volume `re-injected` — a
# volume the child may never have seen. The line is the one the bound already writes, one shape further: the size the
# result had and the size the child was handed, so the difference is the volume withheld. It names no path — the notice
# the child reads carries the path, and a record line that carried one would be a coordinate in a log.

# The repeat rule's ledger was one child process deep (issue #858): the hook keeps it in a `Map` that lives as long as
# the process, so an item split at its gate starts its gate child on an empty ledger and every path the worker read is a
# *first* read again — handed over whole. Measured on the run of 2026-11-11T11:37:08Z: 90 of 251 file reads repeated a
# path at 486 700 characters, and the rule withheld 1 370 of them, 0.3 %; the two items that read most are #848 (31 of 83
# reads) and #849 (27 of 77). So the ledger is the **item's**: the adapter names one file beside
# the item's event stream (`LOOP_TOOL_RESULT_LEDGER`, which `adapter#theChildIsStartedWithTheItemsLedger` proves), every
# child of the item opens it and writes back what it read, and the line a repeat is replaced by names the session that
# read the path — the child that follows is not that session, and a line claiming "this session" would be false.

# …and the **hook** — the path a real child takes — is not the CLI's path: the hook opens the item's ledger when the
# extension is loaded and writes it back after every read, while the CLI reads and writes its own. The case above
# drives the CLI, so deleting the hook's own write left every case green while the item's ledger stood empty and every
# child of the item met every earlier read as a first read (issue #858). This case loads the extension itself — the
# file the adapter loads — and asserts that the ledger the environment named exists after the worker's read and that
# the next child of the item is handed the one line naming the session that read the path.

# The arm a child applies has one home (issue #925): `LOOP_REPEAT_READ` in `tools/loop/loop.conf` — `refuse`, the
# recorded value since #976, or `measure` — and the adapter exports it into every child it starts, the way it exports the
# result bound: read, never sourced, so the value a run applied is the value a person can find. A key this rule does not declare,
# or none at all, hands the child `measure`, because the arm that serves the read is the one that cannot break a child.
# The case copies the three files the adapter stands on into a scratch tree so it can edit that tree's own configuration:
# the recorded arm and the missing key are the same export's two halves.

# The value the file records is the arm that withholds (issue #976). `measure` was the recorded arm while the arm
# itself existed, and the archive's own number held anyway: 25 to 76 % of every item's file reads were a second read,
# a median of 66 %, so two thirds of the text a child is handed is text that item already had. A re-read that is
# needed is not lost — one whose content changed is the child's own edit and is answered with the changed region, and
# an unchanged one is answered with the earlier turn and line range the notice names — and the arm still gates nothing:
# it decides what a result is *answered with*, never a verdict. So the recorded value is `refuse`, and `measure`
# remains the fallback for a value nobody declares and for a project that records none.

# What a repeat is measured against is the item, so one file has to be named for it (issue #858). The adapter is where
# the item's own paths are named — the trim record already lands beside the child's event stream — so the ledger does
# too, and the child is named by the prompt the run handed it: the line a repeat is replaced by has to say which session
# read the path, and "this session" is false for every child but the first.

# …and a repeat whose content changed is bounded, not handed over whole (issue #886). A read after the session's own
# edit is a verification — the child is checking what its own edit did, so withholding it would cost a turn or a wrong
# edit — and the rule therefore compares the content and not the path. But the branch that compares it returned the
# whole text, so the file a child had just edited was injected again in full: 604 of 1 281 file reads in the run behind
# the issue (47 %) were a second read of a path the session already held, their results carrying 2 838 881 characters
# against 200 379 withheld. The edit a session makes is small and the file it lands in is not, so the read is handed the
# file's head — `VERIFICATION_READ_BOUND`, 2 000 characters — with one line naming the edit and the range that reads the
# rest, and what it withheld is the record line the bound already writes.

# A repeat read was the one rule the loop stated and never counted (issue #925). The worker prompt has asked for the
# citation rather than the second read since #246, and over the run behind #925 the children issued 2 987 reads of which
# 2 167 (72.5 %) were a second read of a path the item had already read, while `#872` alone read four paths 283 to 295
# times each across 226 turns — a prose rule is not a bound. So a second read of a path **this child** was handed is
# counted every time, and the arm `LOOP_REPEAT_READ` records decides what it is answered with: `refuse`, the recorded
# value since #976, answers it with the earlier result's line range and a refusal line instead of the text, and `measure`
# serves the read and counts it. The rule is per child and lives in the process's own tally, so the case drives the **hook** — the
# one place two reads meet one process; the CLI is a child that reads one path once, whose arm can never fire.
#
# Three arms are the same rule's three edges: the counted read under `measure`, the withheld one under `refuse`, and the
# read a child was never handed — a path the item's own ledger had already withheld — which `refuse` **serves**, because
# a notice naming lines the child does not hold would send it to read what it cannot.

# The arm bounds what a repeat is answered **with**, and nothing bounded how often one path may be asked (issue #989):
# `#943` asked for `.pi/issue-loop/items/943/gate.log` 2 372 times over 245 turns and was ended at the context bound with
# that one path as the cause, because the characters the rule withheld were paid for again as turns. So a path is refused
# after its repeat bound whatever arm the run records, and the notice names the count and the turn of the result the child
# may quote instead. The bound is the run's (`LOOP_REPEAT_READ_REFUSALS`, read here out of `loop.conf` and handed over by the
# adapter, never pinned), so a configuration that records `0` — the mutation — refuses nothing and this case is red.

# The recorded `0` is the switch (issue #685): `LOOP_TOOL_RESULT_MAX_CHARS` recording `0` leaves the whole file off, as
# it leaves the size bound off, so a session can be handed every read whole when a repeat costs more than it saves.
# What is asserted is both halves — the repeat is not replaced, and no ledger is kept for it to be recognised by.

# The ledger is bookkeeping and never the answer (issue #685): the rule must not be able to fail a tool mid-item,
# because a read a child cannot get costs a turn and a stub that withholds what it asked for costs a wrong edit. A
# ledger this process can neither read nor write — a directory where the file belongs — therefore leaves the result
# exactly as the tool returned it, and the call still exits 0.

# A read is keyed by the file it names and not by the spelling the child typed (issue #1009): over the run's archive,
# 6 261 of 9 811 read-verb shell calls named a file of the item's tree, and the two spellings of one file sat beside each
# other in the tally — 1 075 turns in the first ten days of November, 284 of them repeats. The key is the path relative
# to the root it sits under, and a path under no root keeps its spelling, so a scratch file is not renamed by a root it
# merely shares a prefix with.

# The tally is fed by the shell a child reads a range with (issue #1009): 6 261 read-verb shell calls named a file of the
# item's tree and not one of them entered the tally, because the hook ran for the read tools alone. A `sed -n '<N>,<M>p'
# <path>` names a path and the lines it read, which is the shape the tally already keeps for `ctx_read`; what it does not
# name is the file, so the read that follows is counted and served — the child holds those lines, not the text, and a
# refusal pointing it at `lines:1-<M>` would name lines it was never handed.

# The environment a kept worktree carries is the gate's own, not only its children's (issue #267): `worktree.sh`
# writes `.pi/loop-env.sh` instead of a `vcpkg` symlink — a symlink is untracked and pollutes the `git status` the
# run reads for evidence — and until this case existed only `run.sh` sourced it. A gate typed by hand in that tree
# therefore gated without the dependency root and failed at configuration, in 21 s, having executed no test; the
# red is indistinguishable from a real one and arrives faster than a working gate, which is the trap.

# The tracker's own classification is an axis of its own (`guidelines/Backlog.md` §3, capability `issue-backlog`):
# an item whose issue type the profile declares a container is a real, open, authorised item that is never *work*,
# because its children carry the work and are selected on their own labels. The guard is the reader's half of the
# pair whose writer is `create.sh --type` / `update.sh --type`; the type it compares against is
# `roles.containerType`, so no engine spells a type name (D16) and a profile that names none refuses nothing.

# --------------------------------------------------------------------------- the guard census (issue #893)
# The census is a reader over the engine's own guard comments and the suite's own case text. These cases use a
# fixture engine and a fixture cases file, so they need no tracker credential and no network; the one tracker
# question is answered by the same stub `gh` the issue tooling uses.

census_fixture() { printf '%s/%s' "$LOOP_FIXTURES/census" "$1"; }









# ── the run's own record: one writer, one vocabulary (issue #894) ─────────────────────────────────────────

# The writer is `lib.sh`'s, so a case drives it from a script written into the throwaway project that sources the
# engine the case is selected on — a copy of the writer would prove nothing about the writer. The record path and the
# bound come from the environment, the way a caller of `run.sh` hands them over, so a case can bound the file small
# enough to rotate it in three events instead of four megabytes of them.
emit_driver() { # <project> <record path> — `.pi/emit.sh` in the project, calling `loop_emit` with the arguments it is
  local p="$1" rec="$2"
  cat > "$p/.pi/emit.sh" <<EOF
#!/usr/bin/env bash
set -uo pipefail

# The declared set and the arm table are the suite's index, in its own file (issue #1108): the two regions a
# case-adding change must read to add or select a case, kept out of the file that holds every case body.
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"
source "$LOOP_ENGINE/lib.sh"
LOOP_RUN_EVENTS="$rec"
LOOP_RUN_EVENTS_MAX_BYTES="\${LOOP_RUN_EVENTS_MAX_BYTES:-4194304}"
loop_emit "\$@"
EOF
}

recorded_line() { # <record> <kind> → the vocabulary row's line, rendered from the last event of that kind
  local rec=$1 kind=$2 row fields fmt f
  local -a values=()
  row=$(awk -F'\t' -v k="$kind" '$1 == k { print }' "$LOOP_ENGINE/events.tsv")
  [ -n "$row" ] || return 1
  fields=$(printf '%s\n' "$row" | cut -f2)
  fmt=$(printf '%s\n' "$row" | cut -f3)
  [ -n "$fields" ] && [ "$fields" != '-' ] || fields=''
  for f in ${fields//+/ }; do
    values+=("$(jq -sr --arg k "$kind" --arg f "${f%%:*}" \
      '[.[] | select(.kind == $k)][-1] | .[$f] | tostring' "$rec")")
  done
  # The format is the vocabulary's, which is the point: a printf's argument is a value the record carries.
  # shellcheck disable=SC2059
  printf "$fmt" "${values[@]}"
}

# The rule has two surfaces, and the vocabulary is the one a reviewer cannot read at a glance: a row declaring a
# latitude-, longitude-, pixel-, magnification-, accuracy- or bearing-shaped field is a position in the record before
# any call site can hand it one.

# A container whose children cannot close is a slot the run spends and cannot collect (#938). Measured on the run of
# 2026-11-15T19:32:41Z: `by epic: epic #895: 0 of 2 children closed · 27.4 Mtok · 28 m 11 s · epic #906: 0 of 1 child
# closed · 23.9 Mtok · 47 m 50 s` — 51.3 of the run's 175.0 Mtok (29 %) bought no close, and the one child #906
# counted was cut at `LOOP_CHILD_CHECKS_MAX=40` while 7 of the epic's items sat in the run's `needs-decision`
# exclusion. The screen refuses the container itself and refuses each child that awaits a decision, and nothing joins
# the two: a child of a container the run cannot advance is handed a slot it cannot return.
#
# The refusal is the container's, not the child's, so it names what it waits for and is cleared by no write of ours:
# the decision arm clears when the label it names is gone, and the bound arm clears with the run that recorded the cut.

# The second arm of the same rule: a container that already spent this run's slot and whose child a bound ended has
# nothing the run can collect from a second child, so the children it still holds are refused — the one the bound cut
# included, because re-queuing it in the same run is the same slot spent twice.

# The range read the policy left to the shell (issue #1006). `sed -n 'N,Mp'` was exempt because `guidelines/Build.md` §10
# reads a build log back by range, and the exemption is about **which file** while the rule is about the verb: a range
# read of a tracked file and of a log under `/tmp` are the same command, so `sed` became the archive's largest call
# class — 3 545 calls (33.7 %) at 3 041 characters each, against `ctx_read`'s 6 284 at 1 500. The arm that reads the tree
# is refused and names the call that answers it; the arm the exemption was written for stands, and so do the item
# artefact, the pipe's filter and the write.

# The allowance `sed`'s case leaves behind (issue #1083, on issue #1006's rule): a `tail` with a range flag was let
# through whatever it named, so the way `guidelines/Build.md` §10 reads a build log back by range —
# `tail -n 200 /tmp/build-app.log` — was also the shortest way to read a tracked file, and 58 of the 155 `tail` calls
# over the 8 newest items named one. The rule is the file and not the verb: a range `tail` of a tracked file is refused
# with the reason `sed`'s range arm carries, and what that reason still names as the shell's stays the shell's — a log
# outside the tree, an item's own artefact, the pipe tail, and the count a range flag takes, which is a number and no
# path of the tree (`-n <N>` and `-N` are the two spellings, and reading the number as an operand refused the very log
# recipes the exemption exists for).

# --------------------------------------------------------------------------- the core's own cases
#
# The loop's typed core (`tools/loop/core/`, `lib.sh`'s `loop_core`) is the change
# `the-loop-core-exists-and-compiles`' subject: it compiles once per source digest, it answers one JSON document and
# refuses a malformed input rather than half of one, and the suite lists its cases with the shell's. Every case here
# drives the compiled binary the way a script does, because that boundary is what the sibling change keeps — no case
# calls a library, and none reaches past `loop_core`.

# A `javac` a case can count or refuse. Counting is only possible by shadowing the compiler, because the digest cache
# is exactly what decides whether a compile happens: a case that cannot see the compiler run cannot tell a warm cache
# from a cache it never asked for.
core_probe_javac() { # <dir> [refuse] — a probe directory to put first on PATH; prints nothing, fails when no javac
  local dir="$1" mode="${2:-pass}" real
  real=$(command -v javac) || return 1
  mkdir -p "$dir" || return 1
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf 'printf "compile\\n" >> "%s/compiles"\n' "$dir"
    if [ "$mode" = refuse ]; then
      printf '%s\n' 'printf "javac: the probe refuses every compile\n" >&2' 'exit 1'
    else
      printf 'exec "%s" "$@"\n' "$real"
    fi
  } > "$dir/javac"
  chmod +x "$dir/javac"
}

case_core_theDigestIsTheCompileKey() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local probe out dir1 dir2 digest compiles
  probe="$LOOP_CASE_TMP/digest"
  mkdir -p "$probe/cache" || fail "cannot make a cache directory: $probe/cache"
  core_probe_javac "$probe" || fail "no javac to count: the core cannot be compiled on this host"
  out=$(
    export PATH="$probe:$PATH" LOOP_CORE_CACHE="$probe/cache"
    unset LOOP_CORE_CLASSES
    first=$(loop_core_classes) || exit 1
    second=$(loop_core_classes) || exit 1
    printf '%s\n%s\n' "$first" "$second"
  ) || fail "the core did not compile into a fresh cache: $out"
  { read -r dir1; read -r dir2; } <<< "$out"
  assert_eq "$dir1" "$dir2" "the second call reused the first call's directory"
  [ -d "$dir1" ] || fail "the cache directory the call named is not there: $dir1"
  digest=$(loop_core_digest) || fail "the core's sources have no digest"
  assert_eq "17-$digest" "$(basename -- "$dir1")" "the cache directory is the release and the sources' digest"
  compiles=$(grep -c . "$probe/compiles" 2>/dev/null || printf '0')
  assert_eq "1" "$compiles" "two calls with the same sources compiled once"
  return 0
}

# The digest is taken through the directory's link, not of the link: `find` does not descend into a starting point
# that is a symlink unless it is asked to (`-H`), so a core handed in as one answered an empty digest and read as "this
# core does not compile". The suite's own nested engines are built exactly that way (`nested_tree` links every engine
# file), which is where the defect was measured (issue #1037's gate, 2026-11-26).
case_core_theDigestReadsASymlinkedCore() {
  # files: tools/loop/core/ tools/loop/lib.sh
  local real link direct via
  real="$LOOP_CASE_TMP/core-real"; link="$LOOP_CASE_TMP/core-link"
  mkdir -p "$real" || fail "cannot make a copy of the core's sources: $real"
  cp "$LOOP_CORE_DIR"/*.java "$real/" || fail "cannot copy the core's sources into $real"
  ln -s "$real" "$link" || fail "cannot link $link to $real"
  direct=$(LOOP_CORE_DIR="$real" loop_core_digest) || fail "the real directory has no digest"
  via=$(LOOP_CORE_DIR="$link" loop_core_digest) \
    || fail "a core reached through a symlink answers no digest, so it reads as one that does not compile"
  assert_eq "$direct" "$via" "the link and the directory it names hold the same sources, so they are one digest"
  return 0
}

case_core_oneCompilePerDigest() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local probe out compiles first second third
  probe="$LOOP_CASE_TMP/once"
  mkdir -p "$probe/cache" || fail "cannot make a cache directory: $probe/cache"
  core_probe_javac "$probe" || fail "no javac to count: the core cannot be compiled on this host"
  out=$(
    export PATH="$probe:$PATH" LOOP_CORE_CACHE="$probe/cache"
    unset LOOP_CORE_CLASSES
    loop_core --cases > "$probe/a" || exit 1
    loop_core --cases > "$probe/b" || exit 1
    loop_core --cases > "$probe/c" || exit 1
  ) || fail "three calls of the core did not all answer: $out"
  first=$(grep -c . "$probe/a")
  [ "$first" -gt 0 ] || fail "the core's case list is empty"
  assert_eq "$(cat "$probe/a")" "$(cat "$probe/b")" "the second call answered what the first did"
  assert_eq "$(cat "$probe/a")" "$(cat "$probe/c")" "the third call answered what the first did"
  compiles=$(grep -c . "$probe/compiles" 2>/dev/null || printf '0')
  assert_eq "1" "$compiles" "three calls of the core compiled once, at the first that asked"
  return 0
}

case_core_aMissingCompilerIsOneRefusal() {
  # files: tools/loop/core/ tools/loop/lib.sh tools/loop/tests/loop-selftest.sh
  core_ensure
  local probe out status lines
  probe="$LOOP_CASE_TMP/nocompiler"
  core_probe_javac "$probe" refuse || fail "no javac to shadow: the refusal cannot be provoked here"
  out=$(
    export PATH="$probe:$PATH" LOOP_CORE_CACHE="$LOOP_CASE_TMP/nocache"
    unset LOOP_CORE_CLASSES
    bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list 2>&1 >/dev/null
  )
  status=$?
  assert_eq "1" "$status" "a host with no compiler exits 1 (exit $status): $out"
  lines=$(printf '%s\n' "$out" | grep -c .)
  assert_eq "1" "$lines" "the refusal is one line and not a run that half-started: $out"
  assert_contains "$out" "JDK 17" "and the line names the JDK it needs: $out"
  return 0
}

case_core_theClassifierAnswersEveryClassThatBlocks() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local pair class site out status err
  # Ten classes, one site each: the answer's first line is the class the site blocks the item with, and its second is
  # the one reason that site writes. The two lines are the whole of what `step_classify` reads (`evidence.sh`).
  for pair in outside-write:review-round uncommitted:commit-refused refused:pre-gate unverified:gate-claim \
              child-failed:child-exited unmergeable:close-merge unanswered:review-cut-twice \
              reviewer-wrote:review-round contradicted:falsified-claim child-blocked:item-blocked; do
    class=${pair%%:*}; site=${pair#*:}
    out=$(loop_core classify --class "$class" --site "$site" --verdict) || fail "$class/$site answered nothing: $out"
    assert_eq "$class" "$(printf '%s\n' "$out" | sed -n 1p)" "the first line is the class the site blocks with: $out"
    [ "$(printf '%s\n' "$out" | wc -l)" -le 2 ] || fail "$class/$site answers a class and one reason, not more: $out"
  done
  # The sentence is the arm's own wording, so a record that carries the facts writes them where the shell wrote them.
  out=$(loop_core classify --class outside-write --site review-round --verdict \
        --field outside_write_note=" M tools/loop/x.sh")
  assert_eq "the review round was discarded: the project's own tree changed while the reviewer ran —  M tools/loop/x.sh" \
    "$(printf '%s\n' "$out" | sed -n 2p)" "the reason names the difference the run recorded: $out"
  out=$(loop_core classify --class uncommitted --site commit-refused --verdict \
        --field commit_status=refused --field commit_words="3 files")
  assert_contains "$out" "3 files" "and the words the committing arm counted: $out"
  # A class the core does not carry, a site its function does not know and a name the record does not carry are
  # refusals: nothing reaches stdout, and the class is never written from a sentence built on nothing.
  out=$(loop_core classify --class nope --site review-round 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  assert_eq "2" "$status" "a class this core does not carry is refused (exit $status)"
  assert_eq "" "$out" "and no verdict is printed"
  assert_contains "$err" "names no class of this core" "and the refusal says which class it does not carry: $err"
  out=$(loop_core classify --class outside-write --site nope 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  assert_eq "2" "$status" "a site the class does not know is refused (exit $status)"
  assert_eq "" "$out" "and no verdict is printed"
  assert_contains "$err" "knows no site nope" "and the refusal names the site: $err"
  out=$(loop_core classify --class outside-write --site review-round --field nope=1 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  assert_eq "2" "$status" "a field the record does not carry is refused (exit $status)"
  assert_eq "" "$out" "and no verdict is printed"
  assert_contains "$err" "not a field the record carries" "and the refusal names the field: $err"
  return 0
}

case_core_theShellEntryHandsTheRecordOver() {
  # files: tools/loop/core/ tools/loop/lib.sh tools/loop/evidence.sh
  core_ensure
  local out core_answer
  # The entry the nineteen sites call: `step_classify` fills the record and reads the class function, which hands the
  # record to the core. What it blocks with is what the core answers, so the shell keeps no second copy of a sentence.
  out=$( ( here="$LOOP_ENGINE"; source "$LOOP_ENGINE/evidence.sh"
            step_input_read
            step_classify outside-write review-round outside_write_note=" M a.sh"
            printf '%s|%s\n' "$stop_reason" "$blocked_reason" ) ) || fail "the entry answered nothing: $out"
  core_answer=$(loop_core classify --class outside-write --site review-round --verdict \
    --field outside_write_note=" M a.sh") || fail "the core answered nothing: $core_answer"
  assert_eq "outside-write|$(printf '%s\n' "$core_answer" | sed -n 2p)" "$out" \
    "the shell blocks with the class and the reason the core answers: $out"
  return 0
}

case_core_theAnswerIsOneJsonDocument() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local state out documents
  state="$LOOP_CASE_TMP/state.json"
  printf '{"items":{}}' > "$state" || fail "cannot write a state fixture: $state"
  out=$(loop_core state counts --state "$state") || fail "state counts answered nothing: $out"
  documents=$(printf '%s\n' "$out" | jq -s 'length' 2>/dev/null) || fail "stdout is not JSON: $out"
  assert_eq "1" "$documents" "stdout is one JSON document and nothing else: $out"
  assert_eq "0" "$(printf '%s\n' "$out" | jq -r .closed)" "the document carries the counts: $out"
  for key in closed blocked skipped cut refused pending; do
    printf '%s\n' "$out" | jq -e --arg k "$key" 'has($k)' >/dev/null || fail "the document lacks the count '$key': $out"
  done
  return 0
}

case_core_aMalformedInputIsARefusal() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local state out status err
  state="$LOOP_CASE_TMP/not-json.json"
  printf 'this is not json at all\n' > "$state" || fail "cannot write the fixture: $state"
  out=$(loop_core state counts --state "$state" 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  [ "$status" -ne 0 ] || fail "a malformed input was accepted (exit $status)"
  assert_eq "" "$out" "nothing usable reached stdout"
  assert_contains "$err" "not-json.json" "the refusal names the file: $err"
  return 0
}

case_core_noPartialParseOnFailure() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local state out status err
  state="$LOOP_CASE_TMP/half.json"
  # it parses as far as a field and then fails: a reader handed the half it read would count a state nobody wrote
  printf '{"items":{"7":{"issue":7,"verdict":"closed"}},"cut":' > "$state" || fail "cannot write the fixture: $state"
  out=$(loop_core state counts --state "$state" 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  [ "$status" -ne 0 ] || fail "a half-parsed state was answered (exit $status): $out"
  assert_eq "" "$out" "no partial document reached stdout"
  assert_contains "$err" "half.json" "the refusal names the file: $err"
  return 0
}

case_core_theStateIsWrittenByTheCore() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local state out
  state="$LOOP_CASE_TMP/written.json"
  loop_core state write --state "$state" --issue 7 verdict=closed reason=ok >/dev/null || fail "the write was refused: $state"
  out=$(loop_core state counts --state "$state") || fail "the state it wrote cannot be read back: $out"
  assert_eq "1" "$(printf '%s\n' "$out" | jq -r .closed)" "the count the write made: $out"
  assert_eq "closed" "$(jq -r '.items["7"].verdict' "$state")" "the item the write recorded"
  return 0
}

case_core_theStateAReadCannotParseIsRefused() {
  # files: tools/loop/core/ tools/loop/lib.sh
  core_ensure
  local state out status err
  state="$LOOP_CASE_TMP/undeclared.json"
  printf '{"items":{},"bogus":1}' > "$state" || fail "cannot write the fixture: $state"
  out=$(loop_core state counts --state "$state" 2> "$LOOP_CASE_TMP/err"); status=$?
  err=$(cat "$LOOP_CASE_TMP/err")
  [ "$status" -ne 0 ] || fail "an undeclared field was accepted (exit $status): $out"
  assert_eq "" "$out" "nothing usable reached stdout"
  assert_contains "$err" "bogus" "the refusal names the field: $err"
  return 0
}

case_core_thePortabilityCheckReadsTheCore() {
  # files: tools/loop/ tools/loop/core/ tools/loop/lib.sh tools/loop/loop.conf tools/check-portability.sh tools/tooling.json tools/sensors/ tools/issues/
  core_ensure
  local root value out status
  root="$LOOP_CASE_TMP/portable-project"
  mkdir -p "$root/tools/loop/core" "$root/tools/sensors" "$root/tools/issues" || fail "cannot build the fixture root: $root"
  cp "$LOOP_PROJECT_ROOT"/tools/tooling.json "$root/tools/" || fail "cannot copy the registry into the fixture root"
  cp "$LOOP_PROJECT_ROOT"/tools/sensors/sensors.json "$root/tools/sensors/" || fail "cannot copy the sensors' profile"
  cp "$LOOP_PROJECT_ROOT"/tools/issues/citations.json "$root/tools/issues/" || fail "cannot copy the issue profile"
  cp "$LOOP_ENGINE/loop.conf" "$root/tools/loop/" || fail "cannot copy the loop's profile"
  cp "$LOOP_ENGINE/core"/*.java "$root/tools/loop/core/" || fail "cannot copy the core into the fixture root"
  value=$(jq -r '.repo' "$root/tools/tooling.json") || fail "the registry names no repository value to plant"
  [ -n "$value" ] && [ "$value" != null ] || fail "the registry names no repository value to plant"
  out=$(bash "$LOOP_PROJECT_ROOT/tools/check-portability.sh" --root "$root" 2>&1); status=$?
  assert_eq "0" "$status" "the core as it stands names no project value (exit $status): $out"
  printf 'final class Leak { final String named = "%s"; }\n' "$value" > "$root/tools/loop/core/Leak.java"
  out=$(bash "$LOOP_PROJECT_ROOT/tools/check-portability.sh" --root "$root" 2>&1); status=$?
  [ "$status" -ne 0 ] || fail "the check reads no core file: a project value in one passed (exit $status): $out"
  assert_contains "$out" "tools/loop/core/Leak.java" "the check names the core file that leaked: $out"
  return 0
}

case_core_theCoresCasesDeclareTheCore() {
  # files: tools/loop/core/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  core_ensure
  local out silent missing
  out=$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --case-files) || fail "--case-files answered nothing"
  missing=$(printf '%s\n' "$out" | awk -F'\t' '$1 ~ /^core#/ && $2 !~ /tools\/loop\/core\// { printf "%s ", $1 }')
  [ -z "$missing" ] || fail "core cases whose declaration omits tools/loop/core/: $missing"
  silent=$(printf '%s\n' "$out" | awk -F'\t' '$1 ~ /^core#/ && $2 == "<undeclared>" { printf "%s ", $1 }')
  [ -z "$silent" ] || fail "core cases that declare no files at all: $silent"
  assert_contains "$out" "core#theAnswerIsOneJsonDocument" "the core's cases are in the declared set: $out"
  return 0
}

case_core_theCoreListsItsOwnCases() {
  # files: tools/loop/core/ tools/loop/tests/loop-cases.sh
  core_ensure
  local listed bodies name
  listed=$(loop_core --cases) || fail "the core lists no cases: $listed"
  [ -n "$listed" ] || fail "the core's case list is empty"
  bodies=$(awk '/^case_core_[A-Za-z0-9_]*\(\) \{/ { fn = $1; sub(/\(\)$/, "", fn); sub(/^case_/, "", fn); sub(/_/, "#", fn); print fn }' \
    "$LOOP_ENGINE/tests/loop-cases.sh")
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    printf '%s\n' "$bodies" | grep -qx -- "$name" || fail "the core lists '$name' and no case body answers it"
  done <<< "$listed"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    printf '%s\n' "$listed" | grep -qx -- "$name" || fail "a case body exists for '$name' and the core's list omits it"
  done <<< "$bodies"
  return 0
}

case_core_theAgentCommandChainIsOneAnswer() {
  # files: tools/loop/core/ tools/loop/child.sh tools/loop/run.sh tools/loop/loop.conf
  core_ensure
  local conf out key expect status
  # The chain a child's command is read from is one answer (issue #1133): the candidates in the order they are read, the
  # key that fired, and the project's one command when none of them records a value. The class arm is the one no project
  # records — this project's profile carries no class-refined command at all — so the case records one itself rather than
  # reading the arm out of a full run.
  conf=$(scratch)/agent-command.conf
  {
    printf 'LOOP_AGENT_CMD_REVIEWER="reviewer"\n'
    printf 'LOOP_AGENT_CMD_REVIEWER_IMPROVEMENT="reviewer-improvement"\n'
  } > "$conf"

  # The role is hyphenated, so its own spelling and its head's are two different keys, and the order is what keeps a
  # role's own key above its head's class key.
  expect=$(printf '%s\n' \
    LOOP_AGENT_CMD_REVIEWER_PRE_GATE_IMPROVEMENT \
    LOOP_AGENT_CMD_REVIEWER_PRE_GATE \
    LOOP_AGENT_CMD_REVIEWER_IMPROVEMENT \
    LOOP_AGENT_CMD_REVIEWER)
  assert_eq "$expect" \
    "$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD --candidates)" \
    "the four candidates arrive in the order they are read: the role's class key, the role's, the head's class key, the head's"
  out=$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD) \
    || fail "the core refused the agent-command chain: $out"
  key=$(printf '%s' "$out" | jq -r .key)
  assert_eq "LOOP_AGENT_CMD_REVIEWER_IMPROVEMENT" "$key" \
    "the head's class key fires when no more specific candidate is recorded"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .fired)" "and the answer says a recorded key decided it"
  assert_eq "$key" \
    "$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD --key)" \
    "and the key-only answer is the key the document carries"

  # Specificity is the order and not a second rule: the role's own key beats its head's class key, and the class
  # refinement of the role's own key beats the role's own key.
  printf 'LOOP_AGENT_CMD_REVIEWER_PRE_GATE="pre-gate"\n' >> "$conf"
  assert_eq "LOOP_AGENT_CMD_REVIEWER_PRE_GATE" \
    "$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD --key)" \
    "a role's own key beats its head's class key"
  printf 'LOOP_AGENT_CMD_REVIEWER_PRE_GATE_IMPROVEMENT="pre-gate-improvement"\n' >> "$conf"
  assert_eq "LOOP_AGENT_CMD_REVIEWER_PRE_GATE_IMPROVEMENT" \
    "$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD --key)" \
    "and the class refinement of that key beats the key itself"

  # An item with no class adds no candidate of its own — the shell's `${cls:+_$cls}` added none — so the chain is two
  # keys and not four with two of them repeated.
  expect=$(printf '%s\n' LOOP_AGENT_CMD_REVIEWER_PRE_GATE LOOP_AGENT_CMD_REVIEWER)
  assert_eq "$expect" \
    "$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --prefix LOOP_AGENT_CMD --candidates)" \
    "an empty class reads the role's key and its head's, and nothing else"

  # A project that records none of the chain runs every child on its one command: the prefix is the answer, and the
  # answer says no recorded key decided it. A key recorded as whitespace is no record, which is the reader's own test.
  conf=$(scratch)/agent-command-nothing.conf
  printf 'LOOP_AGENT_CMD_REVIEWER="   "\n' > "$conf"
  out=$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --class improvement --prefix LOOP_AGENT_CMD)
  assert_eq "LOOP_AGENT_CMD" "$(printf '%s' "$out" | jq -r .key)" \
    "a project that records nothing falls back to its one command"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .fired)" "and says no recorded key fired"

  # One line per answer, and a call that names no role is a usage refusal rather than a chain of one candidate.
  out=$(loop_core agent-command --profile "$conf" --role reviewer-pre-gate --prefix LOOP_AGENT_CMD)
  assert_eq 1 "$(printf '%s\n' "$out" | grep -c .)" "the answer is one line"
  printf '%s' "$out" | jq -e 'has("candidates") and has("key") and has("fired")' >/dev/null \
    || fail "the answer is one JSON object carrying candidates, key and fired: $out"
  out=$(loop_core agent-command --profile "$conf" --class improvement --prefix LOOP_AGENT_CMD 2>&1); status=$?
  assert_eq "2" "$status" "a call without a role is a usage refusal: $out"
  return 0
}

case_core_oneSummaryCarriesBothSources() {
  # files: tools/loop/core/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  core_ensure
  local listed declared duplicates
  listed=$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list) || fail "--list answered nothing"
  printf '%s\n' "$listed" | grep -qx 'state#initAndShowRoundTrips' || fail "the shell's own cases are not in the pool: $listed"
  printf '%s\n' "$listed" | grep -qx 'core#theAnswerIsOneJsonDocument' || fail "the core's cases are not in the pool: $listed"
  duplicates=$(printf '%s\n' "$listed" | sort | uniq -d)
  [ -z "$duplicates" ] || fail "a case is in the pool twice, so a summary would count it twice: $duplicates"
  declared=$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --case-files) || fail "--case-files answered nothing"
  assert_eq "$(printf '%s\n' "$listed" | grep -c .)" "$(printf '%s\n' "$declared" | grep -c .)" \
    "the pool and the declared set are one set, read twice"
  return 0
}

case_core_aCoreCaseDeclaresItsFiles() {
  # files: tools/loop/core/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  core_ensure
  local out undeclared guard
  out=$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --case-files) || fail "--case-files answered nothing"
  undeclared=$(printf '%s\n' "$out" | awk -F'\t' '$1 ~ /^core#/ && $2 == "<undeclared>" { printf "%s ", $1 }')
  [ -z "$undeclared" ] || fail "core cases that declare no files: $undeclared"
  guard=$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list) || fail "--list answered nothing"
  printf '%s\n' "$guard" | grep -qx 'driver#everyCaseDeclaresTheFilesItCanReach' \
    || fail "the rule that refuses an undeclared case is not the suite's own: $guard"
  return 0
}

# The two largest groups are files of their own (issue #1129): `run#` and `report#` left the cases file for
# `cases/run.sh` and `cases/report.sh`, and the profile names all three. What the move must keep is what this case
# holds: each moved file answers for its own group and no row of another, the declarations the suite prints for those
# ids are the ones it printed before the move, and the row the suite opened with still lists first.

# How many of a file's *top-level* lines match a pattern, with the body of every heredoc skipped: a nested suite is
# written inside one, so an arm table or a declared set in a fixture belongs to the nested suite and not to this
# file's top level (the registration guard's own scan skips them the same way, issue #929).
top_level_count() { # <file> <awk `$0 ~` pattern> → the count, 0 for a file the tree does not have
  awk -v pat="$2" -v q="'" '
    { if (hd != "") { if ($0 == hd) hd = ""; next }
      if ((p = index($0, "<<")) > 0) {
        rest = substr($0, p + 2); sub(/^-/, "", rest)
        if (substr(rest, 1, 1) == q || substr(rest, 1, 1) == "\"") rest = substr(rest, 2)
        if (match(rest, /^[A-Za-z_][A-Za-z0-9_]*/)) { hd = substr(rest, 1, RLENGTH); next }
      }
      if ($0 ~ pat) n++
    } END { print n + 0 }' "$1"
}

# The suite's case index is its own file (issue #1108). The declared set and the arm table are the two regions a
# case-adding change must edit, and until this change they sat inside the 25 897-line cases file beside every case
# body — so the read a worker owed them was the read of the whole suite. This case holds the move: both regions in
# `tools/loop/tests/loop-case-index.sh` exactly once, neither at the cases file's top level, the index sourced once
# from the cases file, named as a core file, carrying its own row in the layout table, and its set and its arm table
# still answering for the rows the suite runs.

# The move of a case group out of this file is a stream, not a reading (issue #1131): the cases file is 25 344
# lines, more than twice the context the largest child may hold, so every item that asked a child to move part of
# it died before doing the work. `tools/loop/tests/split-cases.sh` is the shape that fits in a context: it scans the
# file with `awk`, writes `cases/<group>.sh`, rewrites the remainder, moves the group's rows out of the index's
# declared set, appends the new file to `LOOP_CASE_FILES`, and asserts that the id set survived. The tree here is a
# fixture of three small groups, so the case costs seconds and the real 25 344-line file is never read by anyone.

# A body is a line the cases file's own shell runs as a case (issue #1137): a `case_…() {` line inside a here-document,
# or inside a quoted assignment, is the text of a nested suite that fixture writes, and a scan that counted it as a
# body printed 613 ids over the 594 the suite declares — the duplicate id that the tool's own duplicate check then
# refused every move on, and the move that would have cut those lines out of the text that writes them. The fixture
# below is one real group `alpha` body, one body inside a here-document, and one body inside a quoted assignment.

case_core_theRoleBoundIsOneAnswer() {
  # files: tools/loop/core/ tools/loop/child.sh tools/loop/run.sh tools/loop/loop.conf
  core_ensure
  local role out value key fired conf expect
  # One call answers the three facts the shell used to derive twice (issue #1132): the key a role's bound is read from,
  # the value it answers, and whether the recorded key fired. The roles are the header's own (`run.sh:169`), so a role
  # the run prints a bound for is a role this verb answers for.
  for role in worker worker-gate worker-tail worker-rework reviewer reviewer-pre-gate; do
    out=$(loop_core bounds --profile "$LOOP_CONF" --role "$role" --prefix LOOP_CHILD_TURNS_MAX --fallback 0) \
      || fail "the core refused the turns bound of $role: $out"
    key=$(printf '%s' "$out" | jq -r .key)
    value=$(printf '%s' "$out" | jq -r .value)
    assert_eq "LOOP_CHILD_TURNS_MAX_$(printf '%s' "$role" | tr '[:lower:]-' '[:upper:]_')" "$key" \
      "the key $role's bound is read from is the prefix and the role"
    assert_eq "$(loop_core bounds --profile "$LOOP_CONF" --role "$role" --prefix LOOP_CHILD_TURNS_MAX --fallback 0 --value)" \
      "$value" "and the value-only answer is the same number"
  done

  # A role the profile records no key for answers the fallback and says the key did not fire: `worker-tail` is that role
  # in this project, and the run's own header prints its bound as 0 — a number a case can now see rather than infer.
  out=$(loop_core bounds --profile "$LOOP_CONF" --role no-such-role --prefix LOOP_CHILD_TURNS_MAX --fallback 9)
  assert_eq "9" "$(printf '%s' "$out" | jq -r .value)" "an absent key answers the fallback it was given"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .fired)" "and says the recorded key did not fire"

  # A recorded `0` is a value, not an absence: it fires, and it means "no bound" exactly as the reader's rule says.
  conf=$(scratch)/bounds.conf
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=0\n'
    printf 'LOOP_CHILD_TURNS_MAX_REVIEWER=\n'
    printf 'LOOP_CHILD_TURNS_MAX_WORKER_TAIL=not-a-number\n'
    printf 'LOOP_ITEM_CONTEXT_MAX=200000\n'
    printf 'LOOP_ITEM_CONTEXT_MAX_REVIEWER=90000\n'
  } > "$conf"
  out=$(loop_core bounds --profile "$conf" --role worker --prefix LOOP_CHILD_TURNS_MAX --fallback 7)
  assert_eq "0" "$(printf '%s' "$out" | jq -r .value)" "a recorded 0 answers 0 rather than the fallback"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .fired)" "and it fired, because it is a value the project recorded"

  out=$(loop_core bounds --profile "$conf" --role reviewer --prefix LOOP_CHILD_TURNS_MAX --fallback 7)
  assert_eq "7" "$(printf '%s' "$out" | jq -r .value)" "an empty record answers the fallback"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .fired)" "and did not fire"

  out=$(loop_core bounds --profile "$conf" --role worker-tail --prefix LOOP_CHILD_TURNS_MAX --fallback 7)
  assert_eq "7" "$(printf '%s' "$out" | jq -r .value)" "a record that is not a number answers the fallback"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .fired)" "and did not fire"

  # The context reader is the same call with the other prefix, and its fallback is the item's own bound — the one
  # difference between the two readers the shell carried, and the reason the fallback is an argument.
  out=$(loop_core bounds --profile "$conf" --role reviewer --prefix LOOP_ITEM_CONTEXT_MAX --fallback 150000)
  assert_eq "90000" "$(printf '%s' "$out" | jq -r .value)" "the context reader answers the role's own key"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .fired)" "and it fired"
  out=$(loop_core bounds --profile "$conf" --role worker-tail --prefix LOOP_ITEM_CONTEXT_MAX --fallback 150000)
  assert_eq "150000" "$(printf '%s' "$out" | jq -r .value)" "and an unrecorded role inherits the item's bound"

  # One line per answer and the whole document is one JSON object, so a caller that pays the JVM once can read all three
  # facts (design D2) — and a key with no value is a usage refusal, never a silent 0.
  out=$(loop_core bounds --profile "$conf" --role worker --prefix LOOP_CHILD_TURNS_MAX)
  assert_eq 1 "$(printf '%s\n' "$out" | grep -c .)" "the answer is one line"
  printf '%s' "$out" | jq -e 'has("key") and has("value") and has("fired")' >/dev/null \
    || fail "the answer is one JSON object carrying key, value and fired: $out"
  out=$(loop_core bounds --profile "$conf" --role worker 2>&1); status=$?
  assert_eq "2" "$status" "a call without a prefix is a usage refusal: $out"

  # A bound that carries no role is the key alone (issue #1134): `LOOP_CHILD_CHECKS_MAX` is one global, so it is answered
  # by this verb's plain-default arm rather than by a second reader beside it — and the empty role does not become a
  # trailing underscore, which is the shape a role-suffixed key would produce.
  printf 'LOOP_CHILD_CHECKS_MAX=40\n' >> "$conf"
  out=$(loop_core bounds --profile "$conf" --role "" --prefix LOOP_CHILD_CHECKS_MAX --fallback 0)
  assert_eq "LOOP_CHILD_CHECKS_MAX" "$(printf '%s' "$out" | jq -r .key)" "a bound with no role answers the key alone"
  assert_eq "40" "$(printf '%s' "$out" | jq -r .value)" "and the value the profile records for it"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .fired)" "and says the recorded key fired, so a run can print which bound it applied"
  return 0
}
case_core_theBudgetDecisionIsOneObject() {
  # files: tools/loop/core/ tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # The five conditions a run stops on and the one it continues on, answered once (issues #908, #1120). `--now` fixes
  # the clock so a deadline and a floor are the case's own figures, not the host's.
  core_ensure
  local d out
  d=$(scratch)

  # 1. The cap.
  printf '%s' '{"run":{"items":1,"deadlineEpoch":2000000000,"deadlineAt":"2026-12-03T07:00:00+01:00"},"items":[{"issue":1,"result":"done"}],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10) || fail "the core refused the budget: $out"
  assert_eq "stop" "$(printf '%s' "$out" | jq -r .decision)" "an item the cap forbids is a stop"
  assert_eq "item cap reached (1/1)" "$(printf '%s' "$out" | jq -r .reason)" "and the sentence names the count it read"

  # 2. The deadline, which names the instant it was measured against and resumes there.
  printf '%s' '{"run":{"items":3,"deadlineEpoch":1000,"deadlineAt":"2026-12-03T07:00:00+01:00"},"items":[],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 2000 --streak 2 --floor-minutes 10)
  assert_eq "deadline passed at 2026-12-03T07:00:00+01:00" "$(printf '%s' "$out" | jq -r .reason)" "a passed deadline is a stop"
  assert_eq "2026-12-03T07:00:00+01:00" "$(printf '%s' "$out" | jq -r .resumeAt)" \
    "and the answer says when the run may start again, so a caller prints one object rather than re-deriving it"

  # 3. An empty queue.
  printf '%s' '{"run":{"items":3,"deadlineEpoch":2000000000,"deadlineAt":"D"},"items":[],"queue":[]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10)
  assert_eq "queue empty" "$(printf '%s' "$out" | jq -r .reason)" "nothing left to start is a stop"

  # 4. The streak: two refusals stop a run whose streak is two.
  printf '%s' '{"run":{"items":9,"deadlineEpoch":2000000000,"deadlineAt":"D"},"items":[{"issue":1,"result":"blocked"},{"issue":2,"result":"blocked"}],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10)
  assert_eq "2 consecutive refusals ended blocked" "$(printf '%s' "$out" | jq -r .reason)" "two refusals in a row are a stop"

  # ...and a bound cut is not one of them: a phase the run's own bound ended is what the next run resumes (issues
  # #785, #786, #790), so the same two items continue when one of them is a cut and the other names a bound.
  printf '%s' '{"run":{"items":9,"deadlineEpoch":2000000000,"deadlineAt":"D"},"items":[{"issue":1,"result":"blocked","stopReason":"bound"},{"issue":2,"result":"cut","stopReason":"bound"}],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10)
  assert_eq "continue" "$(printf '%s' "$out" | jq -r .decision)" "a run the bounds cut is no streak"
  assert_eq "61" "$(printf '%s' "$out" | jq -r .item)" "and the item to start is the queue's head"

  # 5. The floor: the cheapest finished item is 20 minutes, so the floor is 30, and 19 minutes left is a stop.
  printf '%s' '{"run":{"items":9,"deadlineEpoch":2140,"deadlineAt":"D"},"items":[{"issue":1,"result":"done","metrics":{"wallSeconds":2700}},{"issue":2,"result":"done","metrics":{"wallSeconds":1200}}],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10)
  assert_eq "only 19 min left, below the 30 min floor for the next item (cheapest 20 min over 2 finished items, configured minimum 10)" \
    "$(printf '%s' "$out" | jq -r .reason)" "the floor follows the cheapest item the run has paid for, times the spread"

  # ...and with no measurement it is the configured minimum.
  printf '%s' '{"run":{"items":9,"deadlineEpoch":1240,"deadlineAt":"D"},"items":[],"queue":[{"issue":61}]}' > "$d/s.json"
  out=$(loop_core budget --state "$d/s.json" --now 1000 --streak 2 --floor-minutes 10)
  assert_eq "only 4 min left, below the 10 min floor for the next item (no finished item records a wall time, configured minimum 10)" \
    "$(printf '%s' "$out" | jq -r .reason)" "a run with no measurement is measured against the configured minimum"

  # The caller asks once: `next` prints the object's reason on a stop and the object's item on a continue, so the two
  # readers cannot disagree about which condition fired.
  local p
  p=$(new_project)
  init_state "$p" 1 90
  printf '[]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1) || true
  assert_contains "$out" "queue empty" "next prints the object's own sentence"
}
case_core_theSpendIsFoldedOnce() {
  # files: tools/loop/core/ tools/loop/state.sh tools/loop/lib.sh tools/loop/gate.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  # One fold of a child's stream answers every figure the report prints (issue #1121): the 249-line `jq` expression
  # that was the largest single block of the stringly protocol is `tools/loop/core/Spend.java`, and this case holds the
  # figures it must keep — turns, tokens, the context worst case, the phases, the roles and their models, the share
  # after the first gate, the reads a session repeated and the check a child ran by hand.
  core_ensure
  local d out
  d=$(scratch)
  cat > "$d/stream.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":1000,"output":100,"cacheRead":10000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-worker","durationMs":200,"content":[{"type":"toolCall","id":"r1","name":"ctx_read","arguments":{"path":"a.txt"}}]}}
{"type":"tool_execution_start","toolCallId":"r1","toolName":"ctx_read","args":{"path":"a.txt"}}
{"type":"tool_execution_end","toolCallId":"r1","toolName":"ctx_read","result":{"content":[{"text":"0123456789"}]},"durationMs":10}
{"type":"message_update","usage":{"input":2000,"output":200,"cacheRead":20000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-worker","durationMs":300,"content":[{"type":"toolCall","id":"g1","name":"bash","arguments":{"command":"bash tools/loop/gate.sh"}}]}}
{"type":"tool_execution_end","toolCallId":"g1","toolName":"bash","result":{"content":[]},"durationMs":5000}
{"type":"message_update","usage":{"input":3000,"output":300,"cacheRead":30000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-worker","durationMs":400,"content":[{"type":"toolCall","id":"c1","name":"bash","arguments":{"command":"bash tools/loop/tests/loop-selftest.sh --case demo#one"}}]}}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"bash","result":{"content":[]},"durationMs":700}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"message_update","usage":{"input":4000,"output":400,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-reviewer","durationMs":600,"content":[{"type":"toolCall","id":"r2","name":"read","arguments":{"path":"a.txt"}}]}}
{"type":"tool_execution_start","toolCallId":"r2","toolName":"read","args":{"path":"a.txt"}}
{"type":"tool_execution_end","toolCallId":"r2","toolName":"read","result":{"content":[{"text":"0123456789"}]},"durationMs":20}
JSONL
  out=$(loop_core spend --events "$d/stream.jsonl" --gate gate.sh --checks loop-selftest.sh) \
    || fail "the core refused the fold: $out"
  assert_eq "4" "$(printf '%s' "$out" | jq -r .turns)" "a turn is the usage its last message_update carried"
  assert_eq "10000" "$(printf '%s' "$out" | jq -r '.tokens.input')" "the input tokens are the turns' own"
  assert_eq "100000" "$(printf '%s' "$out" | jq -r '.tokens.cacheRead')" "and the cache they read"
  assert_eq "44000" "$(printf '%s' "$out" | jq -r .context)" \
    "the context worst case is the largest input plus cache the stream shows"
  assert_eq "1500" "$(printf '%s' "$out" | jq -r '.phases.modelMs')" "the model's clock is the turns' own durations"
  assert_eq "5700" "$(printf '%s' "$out" | jq -r '.phases.gateMs')" \
    "the gate's bucket is the call that ran the gate and the check a child ran by hand"
  assert_eq "30" "$(printf '%s' "$out" | jq -r '.phases.otherMs')" "and the reads are the rest"
  assert_eq "700" "$(printf '%s' "$out" | jq -r '.gateRepeat.ms')" \
    "a check a child ran by hand is priced beside the gate, not inside it (issue #857)"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.gateRepeat.calls')" "and counted as one call"
  assert_eq "2" "$(printf '%s' "$out" | jq -r .reads)" "both reads are counted, the ctx_read and the read alike"

  # The figures the phases feed: a role's spend, the model behind it, and the share the gate split the session at.
  assert_eq "66600" "$(printf '%s' "$out" | jq -r '.roles.worker')" "the worker region is its own total"
  assert_eq "44400" "$(printf '%s' "$out" | jq -r '.roles.reviewer')" "and the reviewer's is its own, read from its prompt"
  assert_eq "66600" "$(printf '%s' "$out" | jq -r '.roleModels.worker["demo-worker"]')" \
    "the model a role ran on is tallied under the tokens it produced"
  assert_eq "44400" "$(printf '%s' "$out" | jq -r '.roleModels.reviewer["demo-reviewer"]')" "and two roles do not share a tally"
  assert_eq "55500" "$(printf '%s' "$out" | jq -r '.afterGate.tokens')" \
    "the share after the first gate counts the turns from the gate on"
  assert_eq "66600" "$(printf '%s' "$out" | jq -r '.afterGate.total')" "against the session's own total"
  assert_eq "null" "$(printf '%s' "$out" | jq -r .streamRotation)" "a stream that did not rotate names no rotation"
}
case_core_aRotatedStreamIsALowerBound() {
  # files: tools/loop/core/ tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A rotated stream is a lower bound (issue #841): `tools/pi-child-events.sh` writes one `stream_rotation` record as
  # the first line of a stream it rotated, and every figure the fold answers is summed from what survived. The object
  # names the rotation so a report can say so rather than printing a quietly smaller maximum.
  core_ensure
  local d out
  d=$(scratch)
  cat > "$d/rotated.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_turn_ends":12,"dropped_bytes":40960,"turns_summarised":8,"turns_kept":40}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":500,"output":50,"cacheRead":5000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-worker","durationMs":100}}
JSONL
  out=$(loop_core spend --events "$d/rotated.jsonl" --gate gate.sh) || fail "the core refused the rotated stream: $out"
  assert_eq "12" "$(printf '%s' "$out" | jq -r '.streamRotation.droppedTurnEnds')" \
    "the rotation's dropped turn ends are cumulative, so the greatest record is the total"
  assert_eq "40960" "$(printf '%s' "$out" | jq -r '.streamRotation.droppedBytes')" "and its bytes are what that one rotation removed"
  assert_eq "8" "$(printf '%s' "$out" | jq -r '.streamRotation.turnsSummarised')" \
    "a rotation since #971 summarises the oldest turns, and the object names how many"
  assert_eq "40" "$(printf '%s' "$out" | jq -r '.streamRotation.turnsKept')" "beside how many it kept"
  assert_eq "5500" "$(printf '%s' "$out" | jq -r .context)" \
    "and the context is what survived, which is the lower bound the record says it is"

  # Two rotations: the dropped turn ends are the greatest record, the bytes are the sum of what each removed.
  cat > "$d/twice.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_turn_ends":12,"dropped_bytes":1000,"turns_summarised":4,"turns_kept":20}
{"type":"stream_rotation","dropped_turn_ends":30,"dropped_bytes":2000,"turns_summarised":9,"turns_kept":25}
{"type":"session","version":3,"id":"s1"}
{"type":"message_update","usage":{"input":10,"output":1,"cacheRead":100,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","model":"demo-worker","durationMs":10}}
JSONL
  out=$(loop_core spend --events "$d/twice.jsonl" --gate gate.sh) || fail "the core refused the twice-rotated stream: $out"
  assert_eq "30" "$(printf '%s' "$out" | jq -r '.streamRotation.droppedTurnEnds')" \
    "the count a rotation carries replaces the record it replaces, so the greatest is the total"
  assert_eq "3000" "$(printf '%s' "$out" | jq -r '.streamRotation.droppedBytes')" \
    "while the bytes of two rotations add up"
}
case_core_theReportShapeIsOneAnswer() {
  # files: tools/loop/core/ tools/loop/evidence.sh tools/loop/run.sh
  # The shape of a child's answer, answered once (issue #952). Five shell readers re-derived it — `report_verdict`,
  # `last_line`, `answer_complete`, `gate_answered`, `change_answered` — so a shape none of them expected printed nothing
  # rather than failing: #224 read a mid-word answer as a refusal, #827 read a 0-byte report as "reported success".
  core_ensure
  local d out
  d=$(scratch)

  # A 0-byte report is not an answer, whatever the child's exit status said (#827).
  : > "$d/empty.md"
  out=$(loop_core report --file "$d/empty.md" --role change) || fail "the core refused an empty report: $out"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .complete)" "a 0-byte report answers complete:false"
  assert_eq "0" "$(printf '%s' "$out" | jq -r .bytes)" "and says how many bytes it read"
  assert_eq "" "$(printf '%s' "$out" | jq -r .lastLine)" "with no last line to name"
  assert_eq "false" "$(printf '%s' "$out" | jq -r .changeAnswered)" "and no line the arms would read"

  # The same answer, whole: the newline the adapter prints after every answer, and the phase's own closing line.
  printf 'LOOP-DIFF-READY: yes\nLOOP-GATE: tests=3 failures=0\nLOOP-VERDICT: closed\n' > "$d/change.md"
  out=$(loop_core report --file "$d/change.md" --role change)
  assert_eq "true" "$(printf '%s' "$out" | jq -r .complete)" "an answer that arrived whole is complete"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .changeAnswered)" "and carries a line the arms read"
  assert_eq "tests=3 failures=0" "$(printf '%s' "$out" | jq -r .gate)" "the gate line is read as it stands"
  assert_eq "LOOP-VERDICT: closed" "$(printf '%s' "$out" | jq -r .lastLine)" "the child's own last words"

  # An answer cut on its way to the file (#224): no trailing newline, so the shape says so.
  printf 'VERDICT: PASS and the post-restore gre' > "$d/cut.md"
  out=$(loop_core report --file "$d/cut.md" --role reviewer)
  assert_eq "false" "$(printf '%s' "$out" | jq -r .complete)" "an answer with no closing newline is not complete"
  assert_eq "PASS" "$(printf '%s' "$out" | jq -r .verdict)" "though the word it states is still read"

  # A verdict inside the fence a child wrote around it is read where it stands (#793).
  printf '```\nVERDICT: PASS\n```\n' > "$d/fenced.md"
  out=$(loop_core report --file "$d/fenced.md" --role reviewer)
  assert_eq "PASS" "$(printf '%s' "$out" | jq -r .verdict)" "the fence is not a fact about the answer"
  assert_eq "true" "$(printf '%s' "$out" | jq -r .complete)" "and a fenced closing line still closes the answer"

  # A phase the verb does not know is a usage refusal, never a silent complete:false.
  loop_core report --file "$d/change.md" --role no-such-phase >/dev/null 2>&1
  assert_eq "2" "$?" "an unknown phase is a usage refusal"

  # …and the five shell readers are the suite's own regression net: every `run#` and `report#` case goes through them,
  # so a reader that stopped answering the core's shape would redden those before it reddened a case of its own.
}
