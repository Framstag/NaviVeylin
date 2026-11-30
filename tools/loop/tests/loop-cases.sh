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
case_state_aQuotaWindowIsAHoldNotAStop() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf cmd out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  cmd=$(quota_stub "$p" 3 "quota: the weekly window has 0% left" 4102444800)
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="%s"\n' "$cmd"; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "6" "$status" "a window the reader holds on is a wait, not a stop"
  assert_contains "$out" "quota: the weekly window has 0% left" "the reader's reason travels verbatim"
  assert_contains "$out" "resume-at 4102444800" "and so does the instant the wait clears"
  assert_eq "" "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "a hold records no stop"
}

# The rule the run's memory reading and its floor already follow: a check that cannot be made is not a refusal. A
# hold is a decision about the provider's answer, and an answer nobody received is not one — refusing on it would
# end a run because a socket was slow, which is the failure mode the rule exists to prevent.
case_state_aQuotaCheckThatCannotBeMadeIsNotARefusal() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf cmd out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  cmd=$(quota_stub "$p" 4 "quota: the balance could not be fetched")
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="%s"\n' "$cmd"; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "a reader that failed for its own reasons does not hold the run"
  assert_eq "21" "$out" "so the candidate is handed out as usual"
  # and a command that does not exist at all is the same fact
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="bash .pi/no-such-reader.sh"\n'; } > "$conf"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "a reader that is not there is not a refusal either"
  assert_eq "21" "$out" "the candidate still stands"
}

# An empty key is the state the engine was in before the check existed: no command, no question, and the run's own
# bounds are the whole authority. The stub would touch a file if it were started, so the case asserts the absence of
# the call rather than the absence of an effect.
case_state_noQuotaCommandAsksNothing() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  printf '#!/usr/bin/env bash\n: > "%s/.pi/quota-was-asked"\nexit 3\n' "$p" > "$p/.pi/quota-stub.sh"
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD=""\n'; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "an empty key asks nothing"
  assert_eq "21" "$out" "and the queue decides alone"
  [ ! -e "$p/.pi/quota-was-asked" ] || fail "an empty LOOP_QUOTA_CMD still started a command"
}

# A pause is not spent budget. Without this the whole hold would be a decoration: a window that returns in six hours
# would be waited for past the run's own deadline, the run would wake, read "deadline passed" and end — the very
# thing the hold was taken to avoid. The case spends the budget first, so the deadline is the only condition that
# could stop it, and reads the state after the hold.
case_state_aHoldMovesTheDeadlineWithIt() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p conf out status before after
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  # A floor of zero, so the *deadline* is the condition under test and not the floor beneath it: with a floor of
  # minutes a hold of ten would still be too short for an item, and the case would prove the floor instead.
  { cat "$LOOP_CONF"; printf 'LOOP_ITEM_FLOOR_MINUTES=0\n'; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 0
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a spent budget stops the run"
  assert_contains "$out" "deadline passed" "and names the condition that spent it"
  before=$(jq -r '.run.deadlineEpoch' "$(state_file "$p")")
  run_state "$p" hold --seconds 600 --reason "a window outside the run clears in ten minutes" >/dev/null ||
    fail "the hold was refused"
  after=$(jq -r '.run.deadlineEpoch' "$(state_file "$p")")
  assert_eq "$((before + 600))" "$after" "the deadline moves by exactly the seconds the wait takes"
  assert_eq "1" "$(jq -r '.run.holds | length' "$(state_file "$p")")" "the wait is kept in the run's record"
  assert_eq "600" "$(jq -r '.run.holds[0].seconds' "$(state_file "$p")")" "with the seconds it took"
  assert_contains "$(jq -r '.run.holds[0].reason' "$(state_file "$p")")" "a window outside the run" \
    "and the reason it was taken for"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "which is what lets the run go on after the wait"
  assert_eq "21" "$out" "on the candidate it held before"
}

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
  # The profile names three cases files (issue #1129) and a nested suite writes its own one, so the two it does not use
  # are here and declare nothing: a path the profile names is sourced, never skipped, and a suite is the union of what
  # its files hold rather than a set assembled from the paths that happen to exist.
  mkdir -p "$d/tools/loop/tests/cases" || fail "could not create the nested cases directory"
  for f in run report; do
    printf '%s\n' 'loop_shell_cases() { :; }' > "$d/tools/loop/tests/cases/$f.sh" \
      || fail "could not write the nested cases file $f.sh"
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
run_loop() { core_ensure; local p="$1"; shift; ( cd "$p" && bash "$LOOP_ENGINE/run.sh" "$@" ); }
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
  # The checker is tracked and an *unarchived* change is ignored, exactly as this project has it: the merge that
  # lands an item refuses a dirty project tree, and an unarchived change is invisible to git by design.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  git -C "$p" add .gitignore tools/check-change-readiness.sh >/dev/null 2>&1 &&
    git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
      commit -qm 'the readiness checker, and the changes directory ignored' >/dev/null 2>&1 ||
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
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 "$@"
}

# ----------------------------------------------------------------------------- cases: state

case_state_initAndShowRoundTrips() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p base out sf
  p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  run_state "$p" init --items 2 --minutes 90 --review off --may-close no --max-decisions 5 \
    --base "$base" >/dev/null || fail "init failed"

  assert_eq "2" "$(run_state "$p" get run.items)" "items"
  assert_eq "90" "$(run_state "$p" get run.minutes)" "minutes"
  assert_eq "off" "$(run_state "$p" get run.review)" "review"
  assert_eq "no" "$(run_state "$p" get run.mayClose)" "may-close survives"
  assert_eq "5" "$(run_state "$p" get run.maxDecisions)" "max-decisions"
  assert_eq "$base" "$(run_state "$p" get run.base)" "base survives"

  out=$(run_state "$p" show) || fail "show failed"
  assert_contains "$out" "may-close no" "show re-reads may-close"
  assert_contains "$out" "base $base" "show re-reads the base commit"
  assert_contains "$out" "2 items / 90 min" "show re-reads the budget"
  # the state is machine-local: it must not be part of the repository's history (D5)
  assert_eq "" "$(git -C "$p" status --porcelain)" "the state file is not tracked or reported"
  git -C "$p" check-ignore -q "$(state_file "$p")" || fail "the state file is not gitignored"

  # A field edited outside the script is reported as drift rather than obeyed (D5).
  sf=$(state_file "$p")
  jq '.run.items = 9' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf"
  out=$(run_state "$p" show 2>&1)
  assert_contains "$out" "drift" "a hand-edited field is reported as drift"
  assert_contains "$out" "9 items" "the drifted value is what the state now says"
}

case_state_nextHonoursEveryStopCondition() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p sf out status d conf
  # The streak this case reads is the pair, whatever the project records (issue #804): what it asserts is the
  # mechanism — a refusal counted, a cut not — and a case that took today's value would stop testing the pair the
  # day the project raised it. The recorded value has its own case (`state#theStreakIsTheRecordedCount`).
  d=$(scratch); conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  p=$(new_project); sf=$(state_file "$p")
  # the only condition under which the run may continue
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "no stop condition holds"
  assert_eq "21" "$out" "the next candidate"

  # 1. the item cap: one item finished of a budget of one
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the cap stops the run"
  assert_contains "$out" "cap" "the cap is named"

  # 2. the deadline
  p=$(new_project)
  init_state "$p" 3 0
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the deadline stops the run"
  assert_contains "$out" "deadline" "the deadline is named"

  # 3. the queue is empty
  p=$(new_project)
  init_state "$p" 3 90
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "an empty queue stops the run"
  assert_contains "$out" "queue empty" "the empty queue is named"

  # 4. two consecutive blocked items
  p=$(new_project)
  init_state "$p" 5 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "one blocked item does not stop the run"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two consecutive blocked items stop the run"
  assert_contains "$out" "2 consecutive" "the reason is named"

  # 4b. a round the run's own bound ended is not a block (issue #785): it is a phase the next run resumes, so it
  # neither stops the run nor counts towards the streak — the pair a stop is read from holds two **blocks**, and a
  # block that follows a cut is the first of its own pair.
  p=$(new_project)
  init_state "$p" 6 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result cut --verdict cut >/dev/null
  run_state "$p" done 22 --result cut --verdict cut >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "two consecutive cuts do not stop the run"
  assert_eq "23" "$out" "the next candidate stands behind them"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a block after a cut is the first of its own pair, not the second of the cut's"
  assert_eq "24" "$out" "so the queue still hands out the next candidate"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two blocks in a row still stop the run"
  assert_contains "$out" "2 consecutive" "with the reason named"

  # 5. less time left than the next item's floor
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a remaining time below the floor stops the run"
  assert_contains "$out" "floor" "the floor is named"
}

# The streak a run stops on is read for one prediction: a **refusal** predicts the next item's failure — the same
# gate, the same provider, the same tree — and a block the run's own bound caused predicts nothing, because the next
# item starts a fresh worker on a fresh tree (issue #786). Measured 2026-11-05: five of six runs stopped on the
# streak with 758 of 3 211 budgeted minutes used, and six of that day's eight blocks were bound cuts — the first run
# that carried the per-role turn bounds ended after 156 of its 480 minutes, with three of six items' workers ended
# at exactly 110 turns. The pair therefore holds refusals only, and a state written before the mechanism existed
# (two `blocked` items and no `stopReason`) still stops the run, which is the reading it always had.
case_state_aBlockAtTheRunsBoundIsNoRefusal() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out status d conf
  # The pair, for the reason `state#nextHonoursEveryStopCondition` pins it: this case is about which block may sit
  # in the streak, not about how long the streak is (issue #804).
  d=$(scratch); conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  p=$(new_project)
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason bound >/dev/null || fail "done #21 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a block the run's own bound caused does not stop the run"
  assert_eq "22" "$out" "the queue hands out the next candidate"
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason bound >/dev/null || fail "done #22 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "and two of them in a row are no pair either"
  assert_eq "23" "$out" "because a bound says nothing about the item behind it"
  # A refusal is what holds a pair — and it holds it with another refusal, not with a bound: the refusal after two
  # bound cuts is the first of its own pair, so one refusal never stops a run on its own.
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason refused >/dev/null || fail "done #23 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "one refusal does not stop the run"
  assert_eq "24" "$out" "its own pair has not started"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null || fail "done #24 failed"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two refusals in a row stop the run"
  assert_contains "$out" "2 consecutive refusals ended blocked" "and the reason names the count it read"
  # A state a run wrote before the mechanism existed carries two `blocked` items and no `stopReason` at all: the
  # reading it always had is the reading it keeps, so a field that arrived later turns no block into work.
  p=$(new_project)
  init_state "$p" 5 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "done #21 failed"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null || fail "done #22 failed"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" "an older record carries no mechanism"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "and its two blocks still stop the run, as they always did"
  assert_contains "$out" "2 consecutive refusals" "with the same reason"
}

# The streak is the run's own recorded count, not the pair the engine shipped with (issue #804). A pair is the
# shortest evidence a prediction can rest on, and over 2026-11-05/06 it was the one thing that ended eight of twelve
# runs with 55–90 % of their budget unused; a project that knows its refusals are one item's bad luck, not its tree's
# state, raises the count and the run keeps working. The case writes a count of its own — one the configuration does
# not carry would satisfy an assertion read from today's value and still be wrong.
case_state_theStreakIsTheRecordedCount() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=4/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_REFUSAL_STREAK_STOP=4' "$conf" || fail "this case could not set the streak in loop.conf"
  export LOOP_CONF="$conf"
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5},{"issue":26,"class":"bug","verdict":"eligible","rank":6}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "done #21 failed"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null || fail "done #22 failed"
  # stdout only: the payload is the candidate, and the engine's own notes go to stderr — a merged capture would
  # read a note about the project's quota reader (this throwaway project carries none) as part of the answer.
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "the pair the engine shipped with does not stop a run on four"
  assert_eq "23" "$out" "the queue hands out the next candidate"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null || fail "done #23 failed"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "and three refusals are still short of four"
  assert_eq "24" "$out" "with the fourth candidate handed out"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null || fail "done #24 failed"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "3" "$status" "four refusals in a row stop the run"
  assert_contains "$out" "4 consecutive refusals ended blocked" "and the reason names the count the configuration records"
}

# The floor a caller is refused by is the run's own measurement (issue #206): the cheapest wall time of the
# items this run has finished, times the spread the measurements show (1.5). Both numbers the refusal compared
# are named, so an operator can see whether the floor is honest. The configured minimum is not a lower bound of
# a derived floor any more — it governs only a run with no history (issue #674): one constant for every item
# made a run of 10-15 min skips stop up to ~50 min before its deadline.
case_state_floorIsDerivedFromTheFinishedItemsWallTimes() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p conf_floor out status i
  local queue='[{"issue":21,"class":"bug","verdict":"eligible","rank":1},
                {"issue":22,"class":"bug","verdict":"eligible","rank":2},
                {"issue":23,"class":"bug","verdict":"eligible","rank":3},
                {"issue":24,"class":"bug","verdict":"eligible","rank":4}]'
  conf_floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  [ -n "$conf_floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"

  # three finished items of 60 min each: the measurement the state already holds decides the floor (60 min x
  # 1.5 = 90 min)
  p=$(new_project)
  init_state "$p" 9 28
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a floor above the remaining time stops the run"
  assert_contains "$out" "90 min floor" "the floor is the measured one, not the constant"
  assert_contains "$out" "cheapest 60 min over 3 finished items" "the refusal names the measurement it derived"
  assert_contains "$out" "configured minimum $conf_floor" "the refusal names the configured minimum too"
  assert_not_contains "$out" "$conf_floor min floor" "the constant alone does not decide the refusal any more"

  # the same measured floor is a bound and not a block: a run with room to pay for an item continues
  p=$(new_project)
  init_state "$p" 9 180
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a remaining time above the measured floor starts the next item"
  assert_eq "24" "$out" "the next candidate"

  # three finished skips of 10 min each: the cheapest measured item (10 min x 1.5 = 15 min) admits the next
  # item, and the configured minimum no longer refuses the tail a cheap history measured (issue #674)
  p=$(new_project)
  init_state "$p" 9 28
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result skipped --verdict needs-decision --wall 600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a cheap history admits the tail instead of keeping the configured minimum"
  assert_eq "24" "$out" "the next candidate after three cheap items"

  # the **cheapest** measured item, not the median: two 10 min skips and one 60 min change (600, 600, 3600) have
  # a median of 10 min as well, but a history of [600, 3600, 3600] does not — there the median is 60 min and
  # its 90 min floor would refuse the cheap tail the run has just shown it can pay for. 80 min left is below
  # the median-derived floor and above the 15 min the cheapest item derives.
  p=$(new_project)
  init_state "$p" 9 80
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-decision --wall 600 >/dev/null || fail "done #21 failed"
  for i in 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a cheap item among expensive ones admits the tail"
  assert_eq "24" "$out" "the tail is taken even though the median would have refused it"

  # the #663 relation the floor used to hold, reversed (issue #674): a run whose cheapest measured item is a
  # skip derives a floor below what one item's gate owes, because the item started there may be the cheap kind
  # the history measured. That is the accepted exposure: if it is a gated item it is ended at the run's own
  # deadline instead of overrunning it, and the work it left is kept for the next run
  # (`run#childIsEndedAtTheRunsDeadline`). The configured minimum still holds the gate's cost for a run with
  # no history, which `state#theItemFloorIsOnlyBelowWhatOneItemsGateOwes` reads.
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  if [ -n "$owes" ]; then
    [ $((15 * 60)) -lt "$owes" ] ||
      fail "this case assumes the cheap floor (900 s) is below what one item's gate owes ($owes s), so it cannot observe the reversal"
  fi
}

case_state_floorWithNoHistoryIsTheConfiguredMinimum() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p conf_floor out status
  conf_floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  [ -n "$conf_floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"

  # nothing finished yet: there is no measurement, so the configured value stands — and it is named
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the configured floor stops a run with no history"
  assert_contains "$out" "$conf_floor min floor" "with no history the configured minimum is the floor"
  assert_contains "$out" "configured minimum $conf_floor" "the refusal names the number it compared against"
  assert_contains "$out" "no finished item records a wall time" "the refusal says why the floor is the constant"

  # an item recorded without a wall time is no measurement either
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed >/dev/null || fail "done failed"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "an item with no wall time leaves the floor at the minimum"
  assert_contains "$out" "$conf_floor min floor" "an absent wall time is not a measurement"
  assert_contains "$out" "no finished item records a wall time" "the absence is named, not silently ignored"
}

case_state_secondRunRefusesWithExit5() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first second status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"
  export PI_STUB_WAIT="$block"

  # `--review off`, because PI_STUB_WAIT blocks every child that is started while it is set and this
  # case needs exactly one blocked child (the second run's lock refusal is what is under test).
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/first.log" 2>&1 &
  first=$!
  local waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' > "$block"; wait "$first"; fail "the first run never reached its child"; }

  gh_log_content=$(cat "$GH_STUB_RECORD")
  # The second run is bounded: a run that does not refuse must not hang the suite on a child.
  core_ensure
  second=$( ( cd "$p" && timeout 120 bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 ) 2>&1); status=$?
  assert_eq "5" "$status" "a second run refuses while the first holds the lock"
  assert_contains "$second" "another run holds" "the refusal names the lock"

  # Nothing was written by the second run: the first run's label bookkeeping is all that is in the log.
  assert_eq "$gh_log_content" "$(cat "$GH_STUB_RECORD")" "the refused run wrote no label"

  printf '\n' > "$block"
  wait "$first"
  unset PI_STUB_WAIT
}

# A run that finds another run's lock is refused — and the refusal has to come *before* the run writes
# anything, so the live run's record is still the live run's. The lock was taken at the end of the
# start-up, so the refused run had already replaced the state, rewritten the queue and merged a branch
# (measured 2026-10-22: the run that started at 19:34 replaced the state of the run that started at 18:46,
# merged that run's unfinished item into main, closed it, and was refused at the lock two minutes into a
# 240-minute budget).
case_state_aRefusedRunLeavesTheLiveStateAlone() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first second status live_started live_sum sf
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"
  export PI_STUB_WAIT="$block"

  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/first.log" 2>&1 &
  first=$!
  local waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' > "$block"; wait "$first"; fail "the first run never reached its child"; }

  sf=$(state_file "$p")
  [ -f "$sf" ] || fail "the first run wrote no state"
  live_started=$(jq -r '.run.startedAt' "$sf")
  live_sum=$(sha256sum "$sf" | cut -c1-16)

  # The second run is bounded: a run that does not refuse must not hang the suite on a child.
  core_ensure
  second=$( ( cd "$p" && timeout 120 bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 ) 2>&1); status=$?
  assert_eq "5" "$status" "a second run refuses while the first holds the lock"
  assert_contains "$second" "another run holds" "the refusal names the lock"

  # The refused run wrote nothing: the live run's own record is the one in place, byte for byte.
  assert_eq "$live_started" "$(jq -r '.run.startedAt' "$sf")" \
    "the refused run left the live run's state in place"
  assert_eq "$live_sum" "$(sha256sum "$sf" | cut -c1-16)" \
    "the refused run wrote nothing into the live run's state"

  printf '\n' > "$block"
  wait "$first"
  unset PI_STUB_WAIT
}

# The lock is a lease, not a tombstone. A run that was killed with a signal no trap can catch leaves its
# lock behind, and a lock whose owner is not running any more must not refuse every run that follows it:
# the next run takes it over and says so (measured 2026-10-22: the run killed at 19:19 left the lock, and
# the run that started at 19:34 was refused by it after having replaced the live run's state).
case_state_aDeadOwnersLockIsTakenOver() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p lock out status dead
  p=$(new_project)
  init_state "$p" 1 90
  lock="$(dirname "$(state_file "$p")")/lock"
  mkdir -p "$lock"
  # a pid that cannot be running: the ceiling of the pid space
  dead=999999999
  printf '%s\n' "$dead" > "$lock/owner"

  out=$(run_state "$p" lock --owner "$$" 2>&1); status=$?
  assert_eq "0" "$status" "a lock whose owner is gone is taken over"
  assert_contains "$out" "took over" "the takeover is announced"
  assert_contains "$out" "$dead" "the takeover names the process that is gone"
  assert_eq "$$" "$(cat "$lock/owner" 2>/dev/null)" "the lock carries the new owner"

  # Only the holder releases it.
  run_state "$p" unlock --owner "$$" >/dev/null || fail "the unlock failed"
  [ ! -d "$lock" ] || fail "the lock was not released by its holder"
}

# A finished run's counters, verdicts and stop reason live in one file, and `init` writes over it: the file is
# kept first, under the start time it carries itself, so a run that has ended can still be asked what it did
# after the next run has started (issue #207).
case_state_initKeepsTheStateItReplaces() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf runs first_started archived out
  p=$(new_project)
  init_state "$p" 2 90
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  first_started=$(run_state "$p" get run.startedAt)
  sf=$(state_file "$p")

  init_state "$p" 3 30
  runs="$(dirname "$sf")/runs"
  archived="$runs/$first_started.json"
  [ -f "$archived" ] || fail "the replaced state was not kept at $archived (found: $(ls -A "$runs" 2>/dev/null))"
  assert_eq "2" "$(jq -r '.run.items' "$archived")" "the kept file is the run init replaced"
  assert_eq "queue empty" "$(jq -r '.run.stop.reason' "$archived")" "the kept file carries the stop reason"
  assert_eq "$first_started" "$(jq -r '.run.startedAt' "$archived")" "the archive is named by the run's own start time"
  assert_eq "3" "$(run_state "$p" get run.items)" "the new state is the one in place"

  # The kept file is a state like any other; that it can be reported on is `report#archivedStateIsReported`.
  out=$(run_report "$p" --state "$archived") || fail "report --state on the kept state failed"
  assert_contains "$out" "budget 2 items / 90 min" "the kept state is the run it was taken from"
}

# A run that was killed or crashed recorded no stop, and restarting over it must stay possible — a flag to
# confirm would make a crashed run unstartable — but the state it loses is announced on stderr, not dropped
# silently (issue #207).
case_state_initAnnouncesARunWithoutAStop() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 1 90
  out=$(run_state "$p" init --items 2 --minutes 30 2>&1 >/dev/null); status=$?
  assert_eq "0" "$status" "a run without a stop reason is announced, never refused"
  assert_contains "$out" "never recorded a stop reason" "the announcement names what is being replaced"
  assert_eq "2" "$(run_state "$p" get run.items)" "the announced run is replaced, so the next run can start"

  # A run that did record why it ended is kept without the warning: the warning names a defect, not the norm.
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  out=$(run_state "$p" init --items 2 --minutes 30 2>&1 >/dev/null)
  assert_not_contains "$out" "never recorded a stop reason" "a finished run is replaced without a warning"
}

# The base a run records is the base *branch*'s commit, not the commit the project tree happens to have checked
# out. A machine somebody works on is on a feature branch, so recording `HEAD` made the run refuse its own first
# item as a stale base — after the whole pre-screen had been paid for (issue #301, measured 2026-10-24: a run on
# `fix/issue-44-…` recorded `a0ca0f35` while `main` was `a0a15fe0`, 12 commits ahead since before the run opened;
# 0 items and 0 steps in 3 minutes of an 8 h budget, with the stop reason claiming `main` had advanced while the
# run was open). Every other reader of the base names the base branch — `run.sh` after a merge, `loop-clean.sh`,
# and `worktree.sh`'s `check_base` that refuses a stale one — so `init` was the only place that read `HEAD`.
case_state_recordsTheBaseBranchNotTheCheckout() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p base tip branch out status
  p=$(new_project)
  git -C "$p" commit --allow-empty -qm "a change landed on main" >/dev/null 2>&1 ||
    fail "could not commit on main"
  tip=$(git -C "$p" rev-parse main)
  branch="fix/issue-44-a-feature-branch"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the feature branch"
  git -C "$p" commit --allow-empty -qm "work in progress on the feature branch" >/dev/null 2>&1 ||
    fail "could not commit on the feature branch"
  [ "$(git -C "$p" rev-parse HEAD)" != "$tip" ] || fail "the feature branch is not ahead of the base branch"

  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  assert_eq "$tip" "$base" "the base is the base branch's commit, not the checkout's"

  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a checkout on another branch does not refuse the first item: $out"
  assert_not_contains "$out" "base moved" "the run is not refused as a stale base"
  assert_eq "$tip" "$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)" \
    "the item's tree is cut from the base branch's commit"
}

# The base branch is one of *this project's* values, so it is a `loop.conf` key rather than a literal in the shared
# library: a project whose base branch is not `main` edits the key where it edits its gate command, and an inherited
# `LOOP_BASE_REF` only overrides it, because the configuration is sourced after the environment and fills what the
# environment left unset (issue #303).
case_state_baseBranchIsAConfigurationKey() {
  # files: tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p other tip env_tip
  [ -n "$(sed -n 's/^LOOP_BASE_REF=//p' "$LOOP_CONF")" ] ||
    fail "loop.conf records no LOOP_BASE_REF — the base branch is then a value of the shared library, and a project whose base branch is named otherwise can change it only through the environment"

  p=$(new_project)
  tip=$(git -C "$p" rev-parse main)
  init_state "$p" 1 90
  assert_eq "$tip" "$(run_state "$p" get run.base)" "the base is the branch the configuration names"

  # An inherited value wins over the recorded one: the key is written as a value that fills only what is unset, and
  # a configuration that assigned the branch outright would silently ignore the caller's environment.
  other="a-base-branch-from-the-environment"
  git -C "$p" switch -q -c "$other" >/dev/null 2>&1 || fail "could not create the environment's branch"
  git -C "$p" commit --allow-empty -qm "a commit on the environment's branch" >/dev/null 2>&1
  env_tip=$(git -C "$p" rev-parse "$other")
  ( export LOOP_BASE_REF="$other"; run_state "$p" init --items 1 --minutes 30 >/dev/null 2>&1 ) ||
    fail "init with an inherited base branch failed"
  assert_eq "$env_tip" "$(run_state "$p" get run.base)" "an inherited LOOP_BASE_REF wins over the recorded key"
}

# What a run's numbers were measured against travels with them (issue #815). The item that prices the result cap
# (#791: 69 trims cut 817 168 characters down to 552 000 and the item still died at a 200 104-token context) asks for
# one run at another `LOOP_TOOL_RESULT_MAX_CHARS`, judged against the 8 000 baseline — and the state of neither run
# named the bound it ran under. The value has one home, `tools/loop/loop.conf`, which is a line a person edits between
# runs, so the comparison was read off that file at the time somebody read it rather than off the record. The run now
# records the four numbers an item's figures are read against: the character bound a result is cut at, the warning and
# stop bounds on the context an item's turns cost, and the byte bound on the composed worker prompt every turn of the
# item re-sends (issue #1082). The case pins each to the file's own number rather than to a literal, so a key that
# moves and a record that stops following it are the same failure.
case_state_theRecordNamesTheBoundsItsNumbersWereMeasuredAgainst() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p result warn max prompt out none f
  d=$(scratch); p=$(new_project)
  result=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  warn=$(sed -n 's/^LOOP_ITEM_CONTEXT_WARN=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  max=$(sed -n 's/^LOOP_ITEM_CONTEXT_MAX=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  prompt=$(sed -n 's/^LOOP_WORKER_PROMPT_MAX_BYTES=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  [ -n "$result" ] || fail "loop.conf records no LOOP_TOOL_RESULT_MAX_CHARS — the bound a result is cut at has no recorded value"
  [ -n "$warn" ] && [ -n "$max" ] \
    || fail "loop.conf records no context bound — the largest context an item reached is read against nothing"
  [ -n "$prompt" ] || fail "loop.conf records no LOOP_WORKER_PROMPT_MAX_BYTES — the size every turn re-sends has no recorded value"
  init_state "$p" 1 90
  assert_eq "$result" "$(run_state "$p" get run.toolResultMaxChars)" \
    "the record names the character bound its items' results were cut at"
  assert_eq "$warn" "$(run_state "$p" get run.itemContextWarn)" \
    "and the context at which the run flags an item"
  assert_eq "$max" "$(run_state "$p" get run.itemContextMax)" "and the context that ends one"
  assert_eq "$prompt" "$(run_state "$p" get run.workerPromptMaxBytes)" \
    "and the byte bound on the composed worker prompt every turn of an item re-sends (issue #1082)"
  out=$(run_state "$p" show)
  assert_contains "$out" "result bound $result" \
    "the live view prints the bound beside the item whose numbers it was measured against: $out"
  assert_contains "$out" "context max $max" "and the stop an item's largest context is read against: $out"
  assert_contains "$out" "worker prompt $prompt" "and the prompt's own bound beside them: $out"
  assert_contains "$(run_report "$p")" "result bound $result" \
    "the report names the same number in the header its figures are read with"
  # A configuration that records none is `0` — no bound, the value every reader of these keys already treats as one —
  # and a state written before the record carried the key prints it as unrecorded rather than as `0`. The second half
  # edits the state by hand because that is exactly what a state from an earlier run is to this reader (the writer of
  # the state reports the edit as drift, and still reports the figures).
  none="$d/no-result-bound.conf"
  sed '/^LOOP_TOOL_RESULT_MAX_CHARS=/d' "$LOOP_CONF" > "$none"
  ( export LOOP_CONF="$none"; run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 ) \
    || fail "init against a configuration that records no result bound failed"
  assert_eq "0" "$(run_state "$p" get run.toolResultMaxChars)" \
    "a configuration that records no result bound is recorded as 0, never as the number the last run used"
  assert_eq "$max" "$(run_state "$p" get run.itemContextMax)" \
    "and the bound it does record keeps its own number"
  sed 's/^LOOP_TOOL_RESULT_MAX_CHARS=.*/LOOP_TOOL_RESULT_MAX_CHARS=0/' "$LOOP_CONF" > "$d/unbounded.conf"
  ( export LOOP_CONF="$d/unbounded.conf"; run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 ) \
    || fail "init against a configuration that records 0 as the result bound failed"
  assert_eq "0" "$(run_state "$p" get run.toolResultMaxChars)" \
    "and the value that means no bound is recorded as the same 0, not as a second word for it"
  f=$(state_file "$p")
  jq 'del(.run.toolResultMaxChars)' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  out=$(run_state "$p" show)
  assert_contains "$out" "result bound ?" \
    "a state written before the field existed is printed as unrecorded, never as 0: $out"
}

case_state_defaultsComeFromLoopConf() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p conf_items conf_minutes conf_review conf_may_close conf_max_decisions
  p=$(new_project)
  # read the recorded defaults from the same file the loop reads them from, so the case fails when a
  # default moves rather than following it
  conf_items=$(sed -n 's/^LOOP_ITEMS_DEFAULT=//p' "$LOOP_CONF")
  conf_minutes=$(sed -n 's/^LOOP_MINUTES_DEFAULT=//p' "$LOOP_CONF")
  conf_review=$(sed -n 's/^LOOP_REVIEW_DEFAULT=//p' "$LOOP_CONF")
  conf_may_close=$(sed -n 's/^LOOP_MAY_CLOSE_DEFAULT=//p' "$LOOP_CONF")
  conf_max_decisions=$(sed -n 's/^LOOP_MAX_DECISIONS_DEFAULT=//p' "$LOOP_CONF")
  [ -n "$conf_items" ] || fail "the configuration records no default for --items"
  run_state "$p" init >/dev/null || fail "init with no flags failed"
  assert_eq "$conf_items" "$(run_state "$p" get run.items)" "--items defaults to loop.conf"
  assert_eq "$conf_minutes" "$(run_state "$p" get run.minutes)" "--minutes defaults to loop.conf"
  assert_eq "$conf_review" "$(run_state "$p" get run.review)" "--review defaults to loop.conf"
  assert_eq "$conf_may_close" "$(run_state "$p" get run.mayClose)" "--may-close defaults to loop.conf"
  assert_eq "$conf_max_decisions" "$(run_state "$p" get run.maxDecisions)" "--max-decisions defaults to loop.conf"
}

case_state_projectKeysAreReadFromLoopConf() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf prompt
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  # The engine's own configuration is what these cases are about, and the caller's `LOOP_CONF` may name another
  # copy of it — the run exports one from the project tree while the engine under test sits in the worktree.
  sed -e 's/^LOOP_AGENT_CMD=.*/LOOP_AGENT_CMD="pi --print"/' \
      -e 's/^LOOP_WORKER_SKILLS=.*/LOOP_WORKER_SKILLS="alpha-skill beta-skill"/' \
      -e 's|^LOOP_GATE_CMD=.*|LOOP_GATE_CMD="my-gate --now"|' \
      -e 's|^LOOP_MEASURE_CMD=.*|LOOP_MEASURE_CMD="my-measure --block"|' "$LOOP_ENGINE/loop.conf" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed with a substituted configuration"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "alpha-skill beta-skill" "the skill list comes from loop.conf"
  assert_contains "$(cat "$prompt")" "my-gate --now" "the gate command comes from loop.conf"
  assert_contains "$(cat "$prompt")" "my-measure --block" "and so does the measuring command"
  assert_not_contains "$(cat "$prompt")" "{{WORKER_SKILLS}}" "every placeholder is substituted"
}

case_state_agentCommandIsTheOnlyIndirection() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p wrapper out
  d=$(scratch); p=$(new_project)
  wrapper="$d/my-agent.sh"
  cat > "$wrapper" <<EOF
#!/usr/bin/env bash
printf 'AGENT-CMD\\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$wrapper"
  : > "$d/agent.log"
  # the seam is a configuration key, so the case sets it where the loop reads it — and blanks the per-role keys
  # beside it, because this case is about the one command every role falls back to: a project that has put its
  # reviewer on a model of its own (`LOOP_AGENT_CMD_REVIEWER`, say) must not turn this case red, and a fixture that
  # inherited that key would be asserting the fallback through a child that never took it.
  local conf
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$wrapper --print\"|" \
      -e 's|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  # The stub's own log is the one file this case reads back outside the run, and `run_one_item` exports it inside the
  # substitution below, so it is named here where it survives it.
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed with a substituted agent command"
  # every child — the worker phase's two children and the reviewer — went through the configured value
  assert_eq "3" "$(grep -c 'AGENT-CMD' "$d/agent.log")" "every child invocation expands the configured command"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" "and every one arrived at the child"
  # …and no role is named in the header, because no role's effective command is anything but the project's one
  # (issue #821): the header lists the roles that do not run on `LOOP_AGENT_CMD`, and here that set is empty.
  assert_contains "$out" "agent-roles=-" "the header names no role when every child runs on the project's command"
}

# A role can be started by a command of its own — how a project puts its reviewer on a cheaper model without
# touching a phase. The key is derived from the prompt's name, so the case asserts both halves: the reviewer's
# child went through the configured command, and no child of the roles that record nothing did. What the header says
# changed with issue #821: it names the roles that do not run on the project's command, and the round before the gate
# is one of them, because it inherits the reviewer's key rather than falling to the project's one.
case_state_aRolesOwnCommandStartsOnlyThatRolesChild() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  cat > "$d/worker-agent.sh" <<EOF
#!/usr/bin/env bash
printf 'WORKER-CMD\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/reviewer-agent.sh" <<EOF
#!/usr/bin/env bash
printf 'REVIEWER-CMD\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/worker-agent.sh" "$d/reviewer-agent.sh"
  : > "$d/agent.log"
  # The seam is a configuration key, so the case sets it where the loop reads it — the role's key beside the
  # project's one, and the roles the case does not name keep it.
  conf="$d/loop.conf"
  sed -e "s|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=\"\"|" \
      -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/worker-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_REVIEWER=.*|LOOP_AGENT_CMD_REVIEWER=\"$d/reviewer-agent.sh --print\"|" "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed with a role-scoped agent command"
  # The one-item fixture starts three children — the worker's two and the reviewer's one (the sibling case's own
  # count) — so the split is visible in which command each of them expanded.
  assert_eq "1" "$(grep -c '^REVIEWER-CMD' "$d/agent.log")" \
    "the reviewer's child went through the role's own command"
  assert_eq "2" "$(grep -c '^WORKER-CMD' "$d/agent.log")" \
    "and every other child went through the project's one"
  assert_contains "$out" "agent-roles=reviewer,reviewer-pre-gate" \
    "the run's own header names the roles that do not run on the project's command, the pre-gate round among them"
}

case_state_agentCommandRefusesAnEmptyValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_AGENT_CMD=.*/LOOP_AGENT_CMD=""/' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "2" "$status" "an empty agent command is a usage error"
  assert_contains "$out" "LOOP_AGENT_CMD is empty" "the refusal names the configuration key"
  [ ! -f "$PI_STUB_LOG" ] || [ ! -s "$PI_STUB_LOG" ] || fail "an agent process was started anyway"
}

# A role the engine starts is never left on the project's one command when the role it belongs to records a command
# (issue #821): the pre-gate round reads the largest diff of an item and is a `REVIEWER_*` role, so it inherits
# `LOOP_AGENT_CMD_REVIEWER` — the key of the role its name qualifies — rather than the project's command, and the
# header names it, because a run that spends a different command on part of its work is not the same run as one that
# does not.
case_state_aRolesChildInheritsTheCommandOfTheRoleItBelongsTo() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  # Each command writes the prompt it was handed, because `run_child` starts a child as `$cmd <prompt-file>`: the log
  # then says which child took which command, and not only how many children there were.
  cat > "$d/project-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s PROJECT-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/reviewer-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s REVIEWER-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/project-agent.sh" "$d/reviewer-agent.sh"
  : > "$d/agent.log"
  # The role the case is about records nothing of its own, so its command can only come from the role it inherits.
  conf="$d/loop.conf"
  sed -e "s|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=\"\"|" \
      -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_REVIEWER=.*|LOOP_AGENT_CMD_REVIEWER=\"$d/reviewer-agent.sh --print\"|" \
      -e 's|^LOOP_AGENT_CMD_REVIEWER_PRE_GATE=.*|LOOP_AGENT_CMD_REVIEWER_PRE_GATE=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The pre-gate shape: the change child stops at the diff (`STUB_CHANGE_REPORT`), so the round before the gate is the
  # child that reads it, and the tail writes the item's verdict.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^reviewer-pre-gate-prompt.md REVIEWER-CMD$' "$d/agent.log" || true)" \
    "the pre-gate round ran on the command of the role it belongs to, recording no key of its own"
  assert_eq "1" "$(grep -c '^reviewer-prompt-1.md REVIEWER-CMD$' "$d/agent.log" || true)" \
    "and the round after the gate ran on the same one"
  assert_eq "0" "$(grep -c '^reviewer-pre-gate-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "so the round that reads the largest diff is not left on the project's one command"
  assert_contains "$out" "agent-roles=reviewer,reviewer-pre-gate" \
    "and the header names both roles that do not run on the project's command"
}

# The round a refusal buys answers a findings list and plans nothing, so it is a role of its own and not the worker's
# second pass (issue #821): it is started on `LOOP_AGENT_CMD_WORKER_REWORK` and ended at
# `LOOP_CHILD_TURNS_MAX_WORKER_REWORK`, both read through the same `child_role` indirection the other roles use.
case_state_theReworkRoundIsARoleOfItsOwn() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out action rework
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  cat > "$d/project-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s PROJECT-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/rework-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s REWORK-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/project-agent.sh" "$d/rework-agent.sh"
  : > "$d/agent.log"
  # The rework role's own bound is the one that can end this child, and it is short so the case does not pay for the
  # worker's: the worker's key is left at the project's recorded value and cannot fire at three turns.
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_REWORK=.*|LOOP_AGENT_CMD_WORKER_REWORK=\"$d/rework-agent.sh --print\"|" \
      -e 's|^LOOP_CHILD_TURNS_MAX_WORKER_REWORK=.*|LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3|' "$LOOP_CONF" > "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3' "$conf" ||
    printf 'LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3\n' >> "$conf"
  grep -qx 'LOOP_AGENT_CMD_WORKER_REWORK=".* --print"' "$conf" ||
    printf 'LOOP_AGENT_CMD_WORKER_REWORK="%s --print"\n' "$d/rework-agent.sh" >> "$conf"
  export LOOP_CONF="$conf"
  # The round after the gate refuses the change once, which buys the rework round. That child appends three turns to
  # the item's stream and then waits, so the only clock that can end it is the rework role's own bound.
  action=$(cat <<'ACTION'
case "$1" in
  worker-prompt-round2.md)
    ev="${LOOP_CHILD_EVENTS:-}"
    if [ -n "$ev" ]; then
      for _ in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n' >> "$ev"; done
    fi
    sleep 5
    ;;
  reviewer-prompt-2.md)
    printf 'VERDICT: PASS\n' > "$PI_STUB_REPORT_REVIEWER"
    ;;
esac
ACTION
)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change leaves one clause of its own spec unexercised
LOOP-BLOCKING: 1
VERDICT: FAIL' "$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^worker-prompt-round2.md REWORK-CMD$' "$d/agent.log" || true)" \
    "the rework round was started on its own role's command"
  assert_eq "0" "$(grep -c '^worker-prompt-round2.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "and not on the command the project starts its worker on"
  # The bound the transcript names is the figure this case recorded, and the header carries the same figure for the
  # same role: the two cannot disagree about the bound they apply (issue #842, `run#eachChildIsBoundedByItsOwnRolesTurns`
  # asserts the other five).
  assert_contains "$out" ",worker-rework:3," \
    "and the header names the figure this case recorded for the rework round, not the project's"
  rework="$p/.pi/issue-loop/items/21/worker-report-round2.md"
  [ -f "$rework" ] || fail "the rework round left no transcript"
  assert_contains "$(cat "$rework")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_WORKER_REWORK for the worker-rework role)" \
    "and its own role's turn bound ended it, the transcript naming the key and the role"
}

# The item's class is a work input the run reads before any child starts (`run.sh`'s label read), so a project can
# price a feature's worker pass apart from a bug's (issue #821): the class refines the key of the role it is spelled
# after, and a role's own key still wins over its head's class key.
case_state_anItemsClassSelectsTheWorkerCommand() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out s
  d=$(scratch); p=$(new_project)
  # Two items of different classes: the fixture's two-item scenario with the second item's class changed.
  s="$d/scenario"
  cp -r "$(scenario two)" "$s"
  jq '(.[] | select(.number == 22) | .labels) |= map(if .name == "class/bug" then {name: "class/feature"} else . end)' \
    "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not give the second item the class it needs"
  export GH_STUB_DIR="$s"
  for label in project bug feature; do
    cat > "$d/$label-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s $(printf '%s' "$label" | tr '[:lower:]' '[:upper:]')-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
    chmod +x "$d/$label-agent.sh"
  done
  : > "$d/agent.log"
  # A command per class, and the tail's own key recorded on the project's command: the class key is a refinement of
  # the worker role, so it must not reach a role that records a command of its own.
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_BUG=.*|LOOP_AGENT_CMD_WORKER_BUG=\"$d/bug-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_FEATURE=.*|LOOP_AGENT_CMD_WORKER_FEATURE=\"$d/feature-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_TAIL=.*|LOOP_AGENT_CMD_WORKER_TAIL=\"$d/project-agent.sh --print\"|" \
      "$LOOP_CONF" > "$conf"
  # The class keys are the project's own vocabulary and this project records none of them, so the case records the two
  # it is about beside the keys the profile already carries.
  printf 'LOOP_AGENT_CMD_WORKER_BUG="%s --print"\nLOOP_AGENT_CMD_WORKER_FEATURE="%s --print"\n' \
    "$d/bug-agent.sh" "$d/feature-agent.sh" >> "$conf"
  grep -qx 'LOOP_AGENT_CMD_WORKER_BUG=".* --print"' "$conf" || fail "this case could not record a command per class"
  export LOOP_CONF="$conf"
  stub_success "$d"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^worker-prompt.md BUG-CMD$' "$d/agent.log" || true)" \
    "the bug item's worker pass ran on the command its class records"
  assert_eq "1" "$(grep -c '^worker-prompt.md FEATURE-CMD$' "$d/agent.log" || true)" \
    "and the feature item's on the command its own class records"
  assert_eq "0" "$(grep -c '^worker-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "so neither worker pass took the project's one command"
  assert_eq "2" "$(grep -c '^worker-tail-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "while the tail's own key still wins over the class key of the role it belongs to"
}

# An item that ends `blocked` records **which mechanism** stopped it — a review round that refused the change,
# or a base the branch could not be merged onto — instead of the single word `blocked` that stood for both
# (issue #280, the decision recorded on it: keep both stop rules, make their spend attributable). Measured over the
# archive on 2026-10-23: the 10 refusing rounds and the 1 unmergeable attempt cost 221.7 M tokens, 19 % of every
# archived run, and the note's prose was the only thing that said which mechanism each one was, so neither a
# report nor a person could total one mechanism's spend without parsing that prose.
case_state_aBlockedItemNamesTheMechanismThatStoppedIt() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status
  p=$(new_project)
  init_state "$p" 3 90
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason bound >/dev/null ||
    fail "a blocked item recording a bound the run enforces was refused"
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason unmergeable >/dev/null ||
    fail "a blocked item recording an unmergeable base was refused"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null ||
    fail "a block neither mechanism caused is still a block"
  f=$(state_file "$p")
  assert_eq "bound" "$(jq -r '.items[] | select(.issue == 21) | .stopReason' "$f")" \
    "a block the run's own bound caused records the mechanism of its own (issue #786)"
  assert_eq "unmergeable" "$(jq -r '.items[] | select(.issue == 22) | .stopReason' "$f")" \
    "and a base that refused the merge as the other"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$f")" \
    "a block neither mechanism caused carries none"
  # Both usage errors are refused *before* the record is written, so the state is the byte-identical file it was:
  # asserting only the exit status would leave a writer that validates after `patch_state` unnoticed (issue #280,
  # review round 1 — the clause was in the spec and no case read the state).
  local before
  before=$(cat "$f")
  out=$(run_state "$p" done 23 --result blocked --verdict blocked --stop-reason abandoned 2>&1); status=$?
  assert_eq "2" "$status" "a mechanism outside the vocabulary is a usage error"
  assert_contains "$out" "child-blocked, child-failed, outside-write, uncommitted, unverified, unanswered, reviewer-wrote or contradicted" \
    "and the refusal names the vocabulary the record accepts, the classes the run's own arms name included (issue #865)"
  assert_eq "$before" "$(cat "$f")" "and the state is not written, so the field cannot become prose"
  out=$(run_state "$p" done 23 --result done --verdict closed --stop-reason refused 2>&1); status=$?
  assert_eq "2" "$status" "a stop reason belongs to a block, not to a closure"
  assert_eq "$before" "$(cat "$f")" "and that one writes nothing either"
  out=$(run_state "$p" done 23 --result done --verdict closed --stop-reason bound 2>&1); status=$?
  assert_eq "2" "$status" "bound is the one mechanism a cut carries, and a closure is neither a block nor a cut"
  assert_eq "$before" "$(cat "$f")" "and that one writes nothing either"
  # A second account of an item joins the note it already has and fills no mechanism the first record left empty:
  # the field is the blocked attempt's own fact, not something a later account may add (issue #284's rule).
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason refused \
    --note "a second account of the same item" >/dev/null || fail "a second account of item 23 was refused"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$f")" \
    "a mechanism that arrives with the second account does not fill the first record's"
  assert_eq "3" "$(jq -r '.items | length' "$f")" "and the item keeps one record"
}

# An adoption — the run finding a finished branch an earlier attempt left, merging it and starting no child of its
# own — is a fact of the record and not of its note (issue #1064). The closure `adopt_finished_attempt` wrote carried
# the branch, the commits, the change, the evidence and the landed sha, and nothing that said the item was landed
# from a previous attempt's work rather than worked by a child of this run, so a figure derived from `.items` read the
# two closures alike. `done --adopted yes` records it beside `merged`; a record written without the flag carries it
# null, so a state written before the field existed keeps the reading it has, a second account of the item merges
# the fact the way it merges the note, and a value that is not `yes` is refused before anything is written.
case_state_anAdoptedClosureIsRecordedAsOne() {
  # files: tools/loop/state.sh tools/loop/leftovers.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status before
  p=$(new_project)
  init_state "$p" 3 90
  run_state "$p" done 21 --result done --verdict closed --change "fix-a-thing" \
    --merged-branch "fix/issue-21-a-thing" --merged-commits "abc1234" \
    --merged-evidence "openspec/changes/archive/2026-11-24-fix-a-thing" --merged-sha "def5678" \
    --adopted yes >/dev/null || fail "an adopted closure recording the fact was refused"
  f=$(state_file "$p")
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .adopted' "$f")" \
    "an adopted closure records the fact beside the merge it took (issue #1064)"
  assert_eq "fix/issue-21-a-thing" "$(jq -r '.items[] | select(.issue == 21) | .merged.branch' "$f")" \
    "and the merge it took is recorded beside it unchanged"
  # A closure written without the flag is no adoption, and its key is written as null rather than left out: a reader
  # tells the three shapes apart — adopted, authored, a state older than the field — with one key and no prose.
  run_state "$p" done 22 --result done --verdict closed --change "fix-another-thing" >/dev/null ||
    fail "a closure this run's own child worked was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 22) | has("adopted")' "$f")" \
    "a closure without the flag writes the key, so a record made today has one shape"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .adopted | tostring' "$f")" \
    "and carries it null — neither false nor true, which is the record of an adoption"
  # A second account of the same item joins the record it already has (#284) through the branch that merges only the
  # fields it names, so the fact travels both ways there: an account carrying the flag writes it on a record that has
  # none, and an account that carries nothing keeps the one the first record wrote — a join that dropped either half
  # would lose the adoption the moment the item was recorded a second time.
  run_state "$p" done 22 --result done --verdict closed --adopted yes >/dev/null ||
    fail "a second account carrying the adoption was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 22) | .adopted' "$f")" \
    "an account that carries the adoption writes it on a record that did not have it"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "and that item keeps one record too"
  run_state "$p" done 21 --result done --verdict closed --note "a second account of the same item" >/dev/null ||
    fail "a second account of the adopted item was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .adopted' "$f")" \
    "a second account keeps the fact the first record wrote"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "and the item keeps one record"
  # Only `yes` is the fact: one other value is a usage error refused before the state is written, because
  # `--adopted maybe` recorded as true would be a record asserting something nobody said.
  before=$(cat "$f")
  out=$(run_state "$p" done 23 --result done --verdict closed --adopted maybe 2>&1); status=$?
  assert_eq "2" "$status" "--adopted takes one value, and another is a usage error (exit $status)"
  assert_contains "$out" "--adopted must be yes" "and the refusal names the value it takes: $out"
  assert_eq "$before" "$(cat "$f")" "and the state is not written by a value that is not the fact"
  # One writer covers both adoption call sites — `run.sh`'s pre-screen arm and `leftovers.sh`'s own — and no case in
  # this suite drives a real adoption (a branch, a tracker and a merge), so the flag is read where it stands.
  assert_eq "1" "$(grep -c -- '--adopted yes' "$LOOP_ENGINE/leftovers.sh")" \
    "the one writer both adoption paths go through records the fact, and records it once"
}


# An adoption the tree refused is recorded on the pre-screen's own entry for that item, never on a record of the
# run's — the item was not worked, so there is no block to carry the mechanism (issue #794). The writer therefore
# keeps the verdict, the reason and the branch the pre-screen read, adds the mechanism and the refusal beside
# them, and refuses an item that is not one of this run's exclusions or one the run has already recorded: a
# mechanism belongs to one record, and a second one would double-count the item as two kinds of stop.
case_state_anAdoptionRefusalIsRecordedBesideTheExclusion() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status before branch
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-21-an-attempt"
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not — a previous attempt work is on it","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the pre-screen's exclusion was refused"
  run_state "$p" adoption-refused 21 --reason "the project tree is not clean — refusing to merge $branch onto the base" \
    >/dev/null || fail "the adoption's refusal was refused"
  f=$(state_file "$p")
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$f")" \
    "the refusal is recorded as the item's mechanism"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .adoptionRefusal' "$f")" "not clean" \
    "with the refusal's own text beside it"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$f")" \
    "while the verdict stays the one the pre-screen read"
  assert_eq "$branch" "$(jq -r '.excluded[] | select(.issue == 21) | .evidence' "$f")" \
    "and the branch stays its evidence"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$f")" "carries a commit" \
    "and its reason is the pre-screen's, not replaced by the adoption's"
  # The exclusions the run did not decide for itself are still the owner's: the report prints this one with the
  # mechanism and names no decision, and the entry it did not touch is the opposite of both.
  assert_contains "$(run_state "$p" report)" "excluded: #21 needs-decision (unmergeable)" \
    "the table prints the mechanism beside the exclusion"
  # A second pre-screen is the same branch read again: the run's own record survives the rewrite of `.excluded`,
  # so a re-screen mid-run cannot turn into an escalation what the run already recorded as work.
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the second pre-screen's exclusion was refused"
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$f")" \
    "a second pre-screen keeps the mechanism the run recorded"
  before=$(cat "$f")
  out=$(run_state "$p" adoption-refused 99 --reason "a tree that is not clean" 2>&1); status=$?
  assert_eq "5" "$status" "an item that is not one of this run's exclusions is refused"
  assert_contains "$out" "not one exclusion of this run" "and the refusal says why"
  assert_eq "$before" "$(cat "$f")" "the state is not written by it"
  # …and an item the run has worked keeps its one record: a second one would count it as two kinds of stop.
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "the item's own record was refused"
  before=$(cat "$f")
  out=$(run_state "$p" adoption-refused 21 --reason "a tree that is not clean" 2>&1); status=$?
  assert_eq "5" "$status" "an item the run has already recorded is refused"
  assert_contains "$out" "already has the item record" "and the refusal names the record it would double"
  assert_eq "$before" "$(cat "$f")" "the state is not written by that one either"
}

# A child is started with the run's identity in its environment (`run_child` exports `LOOP_STATE_FILE` and
# `LOOP_WORKTREE` so all of the run's children agree on it), and the gate of any change that touches
# `tools/loop/**` is this very suite. Measured 2026-10-20 (issue #214): a live run's state was replaced five
# times — each time with a fixture's base, queue and budget — while its worker was still working the item, and
# the run then walked the fixture's queue. The rule that stops it is `lib.sh`: a path the environment names
# outside the tree this process resolved is not this tree's run, and is ignored. `run_child` keeps exporting
# them, because a fixture's run is a real run and its stub child reads them too.
case_state_inheritedStatePathOutsideTheTreeIsIgnored() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p foreign before after
  d=$(scratch); p=$(new_project)
  foreign="$d/foreign-run.json"
  printf '{"sentinel":"a state file no tree here owns"}\n' > "$foreign"
  before=$(cat "$foreign")
  LOOP_STATE_FILE="$foreign" run_state "$p" init --items 1 --minutes 90 >/dev/null || fail "init failed"
  after=$(cat "$foreign")
  assert_eq "$before" "$after" "a state path named from outside the tree is not written"
  [ -f "$(state_file "$p")" ] || fail "the tree resolved no state file of its own"
  assert_eq "1" "$(jq -r '.run.items' "$(state_file "$p")")" "the tree's own state carries the budget"
  return 0
}

# A landing's own commit is what attaches it to the pipeline run it caused, and the record has no field for one
# until `done` is handed one (issue #709). Two facts: the commit is stored beside the branch, the count and the
# evidence, and a value that is not a commit is refused rather than stored — a wrong commit would score a run that
# belongs to nobody.
case_state_doneRecordsTheCommitItLanded() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf sha out status
  p=$(new_project)
  sha="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --merged-branch fix/issue-21-demo --merged-commits 0bc31dc --merged-evidence "$p/item, $p/change" \
    --merged-sha "$sha" >/dev/null || fail "the landing's commit was refused"
  assert_eq "$sha" "$(jq -r '.items[0].merged.sha' "$sf")" "the record carries the commit the landing made"
  assert_eq "fix/issue-21-demo" "$(jq -r '.items[0].merged.branch' "$sf")" \
    "and the branch it already carried is still there beside it"
  assert_eq "null" "$(jq -r '.items[0].landedReddenedMain' "$sf")" \
    "a landing is unscored until a run reads the pipeline its commit caused"
  # A value that is not a commit is refused before the record is written, and the item stays in the queue.
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" done 22 --result done --verdict closed --merged-branch fix/issue-22-demo \
    --merged-sha 'not-a-commit' 2>&1); status=$?
  assert_eq "2" "$status" "a value that is not a commit is a usage error"
  assert_contains "$out" "--merged-sha" "and the refusal names the flag it refused"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the refused landing wrote no record"
  assert_eq "1" "$(jq -r '.queue | length' "$sf")" "and the item is still queued"
}

# The score is read once per landing and stored, so the report prints a number without a network read of its own
# (issue #709). The fixture carries both facts a naive read gets wrong: the commit's push run failed while a
# scheduled run of the *same* commit succeeded and is newer, so a scorer that takes the newest run calls this
# landing green.
case_state_theLandingScoreIsReadOnceAndStored() {
  # files: tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p d sf red green out
  p=$(new_project); d=$(scratch)
  red="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  green="b1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-a \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$red" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --change fix-b \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$green" >/dev/null ||
    fail "the second landing was refused"
  # Every `gh` invocation from here lands in a log and is then answered by the project's stub, so a second read is
  # counted rather than argued about.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexec %s "$@"\n' \
    "$d/gh-calls.log" "$LOOP_ISSUE_FIXTURES/gh" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  out=$( cd "$p" && GH_STUB_DIR="$(scenario landed)" PATH="$d/bin:$PATH" \
    bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) || fail "the score failed: $out"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" \
    "the push run of that commit failed, so the landing reddened main — the newer scheduled run of the same commit succeeded"
  assert_eq "false" "$(jq -r '.items[] | select(.issue == 22) | .landedReddenedMain' "$sf")" \
    "the push run of the second landing succeeded"
  assert_contains "$out" "#21 $red: reddened main" "the read says which landing it scored and how"
  assert_eq "2" "$(grep -c 'run list' "$d/gh-calls.log")" "one read per landing, and none for a landing it did not score"
  : > "$d/gh-calls.log"
  ( cd "$p" && GH_STUB_DIR="$(scenario landed)" PATH="$d/bin:$PATH" \
    bash "$LOOP_ENGINE/state.sh" score-landings >/dev/null 2>&1 ) || fail "the second score pass failed"
  assert_eq "0" "$(grep -c 'run list' "$d/gh-calls.log" || true)" \
    "a scored landing is not read again: the network read happens once per landing, not once per pass"
}

# "No run" is not "the build was fine". A landing whose commit the tracker answers no finished push run for stays
# unscored and names its reason, so the report counts it apart instead of as a landing that did not redden `main`
# (issue #709, and the rule `report#noRoundOrWallPrintsDashNotZero` keeps for every other figure).
case_state_aLandingWithNoRunIsUnscored() {
  # files: tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p sf absent running out
  p=$(new_project)
  absent="c1c2c3d4e5f60718293a4b5c6d7e8f9012345678"
  running="d1d2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-a \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$absent" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --change fix-b \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$running" >/dev/null ||
    fail "the second landing was refused"
  out=$( cd "$p" && GH_STUB_DIR="$(scenario landed)" bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) ||
    fail "the score refused a landing it could not read: $out"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" \
    "no push run names that commit yet, so nothing is written"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .landedReddenedMain' "$sf")" \
    "the push run of that commit has not finished, so nothing is written either"
  assert_contains "$out" "#21 $absent: unscored — no push run names this commit yet" "the first reason is named"
  assert_contains "$out" "#22 $running: unscored — the push run of this commit has not finished" "and the second"
  # A tracker that does not answer at all is the same outcome, not a failure of the item: this scenario's fixture
  # carries no `runs.json`, so the stub refuses the read the way a socket does.
  out=$( cd "$p" && GH_STUB_DIR="$(scenario none)" bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) ||
    fail "a read it could not take failed the caller"
  assert_contains "$out" "#21 $absent: unscored — the pipeline runs of this commit could not be read" \
    "and an unreadable tracker is unscored with its reason, not green"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" "nothing was written by the failed read"
}

# A close over a gate that did not pass is a judgement, and the record keeps it (issue #811): the clause the item
# was waived with and the suite that clause names land beside the tally, and the report counts them. Measured
# 2026-11-06: 3 of the 7 items that run closed carry `errors=1` / `failures=1` beside `verdict: closed`, each waived
# in the prose of its closing child's transcript, so the same flake was diagnosed twice and counted zero times.
case_state_aCloseOverARedGateRecordsWhyItWasWaived() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out clause suite
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  clause='the failing class never initialises its SSL context on the mobile flavour, and this diff touches no network path'
  suite='MapManagerSourceSwitchPlanTest#aSwitchThatKeepsTheTargetsBasemapKeepsItRegistered'
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=880 failures=2 errors=0 (mobile)' \
    --gate-waived "$clause" --gate-waived-suite "$suite" >/dev/null || fail "the waived close was refused"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$sf")" \
    "the tally stays the tally the gate printed, red counts and all"
  assert_eq "$clause" "$(jq -r '.items[0].metrics.gateWaived' "$sf")" \
    "and the clause the item closed over is the record's own field, not only prose in a transcript"
  assert_eq "$suite" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$sf")" \
    "beside the suite the clause names, which is what a per-suite count is grouped by"
  # A close over a gate that passed records no waiver: there is nothing to waive, and a `0 of N` line is a
  # measurement rather than a field nobody filled in.
  run_state "$p" done 22 --result done --verdict closed --change fix-green \
    --gate 'tests=880 failures=0 errors=0 (mobile)' >/dev/null || fail "the green close was refused"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .metrics.gateWaived' "$sf")" \
    "a green close carries no waiver"
  # The report's own line is the count the issue asks for: the waived closes out of the run's closed items, with
  # each suite its count.
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "waived: 1 of 2 closed items ($suite ×1)" \
    "the report counts the waived close and names the suite it was waived for"
  assert_contains "$out" "· the gate did not pass" "and says what the count is a count of"
}

# The other half of the same rule: an item closed over a red tally with no waiver is refused, because the judgement
# then exists only inside the child's transcript — the item reads `closed` with `errors=1` and no report can count
# it. The refusal is the closed vocabulary the run's own writing keeps (issue #811).
case_state_aCloseOverARedGateWithoutAWaiverIsRefused() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out status
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=1 failures=2 errors=1 (mobile)' 2>&1); status=$?
  assert_eq "2" "$status" "a close over a red tally that records no waiver is a usage error"
  assert_contains "$out" "--gate-waived names the one clause" "and the refusal names the line that answers it"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the refused close wrote no record"
  assert_eq "1" "$(jq -r '.queue | length' "$sf")" "and the item is still queued for the next attempt"
  # The clause belongs to a close: a blocked or cut item is answered by its decision, not waived.
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver on a block is refused"
  assert_contains "$out" "--gate-waived belongs to an item that closed" "with the reason it is refused: a block is a question"
  # …and a waiver is a judgement about a tally: with no `--gate` at all there is nothing it could be about.
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver with no tally beside it is refused"
  assert_contains "$out" "no --gate was given" "and the refusal says the tally is what it judges"
  # …and to a tally that did not pass: a green gate leaves nothing to waive, and a waiver beside it would read as a
  # red the report would count for an item that had none.
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=4 failures=0 errors=0' --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver beside a gate that passed is refused"
  assert_contains "$out" "there is nothing to waive" "and says why"
  # The attribution of a red gate is a closed vocabulary of its own (issue #853), and it answers about a tally that did
  # not pass: prose is refused, a green tally has nothing to attribute, and a value with no tally is refused. `flaked`
  # joined it with issue #861, and the refusal names the whole vocabulary so a caller reads every answer there is.
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-attribution sideways 2>&1); status=$?
  assert_eq "2" "$status" "an attribution outside delta|flaked|base|unattributable is refused"
  assert_contains "$out" "--gate-attribution must be delta|flaked|base|unattributable" "and the refusal names the vocabulary"
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-attribution flaked 2>&1); status=$?
  assert_eq "0" "$status" "a flaked answer closes over a red tally with no clause to name"
  assert_eq "flaked" "$(jq -r '.items[0].metrics.gateAttribution' "$sf")" "and the record carries the answer"
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=4 failures=0 errors=0' --gate-attribution delta 2>&1); status=$?
  assert_eq "2" "$status" "an attribution beside a gate that passed is refused"
  assert_contains "$out" "there is nothing to attribute" "and says why"
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate-attribution base 2>&1); status=$?
  assert_eq "2" "$status" "an attribution with no tally beside it is refused"
  assert_contains "$out" "no --gate was given" "and the refusal says the tally is what it answers about"
  # A tally that carries no count at all — the shapes a project with no gate, or a gate that never ran, writes — is
  # neither red nor green, so it is recorded with its waiver and needs none to close.
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'skipped (no gate configured)' >/dev/null || fail "a tally that measured no test was refused a close"
  assert_eq "1" "$(jq -r '.items | length' "$sf")" "and that close is recorded"
}

# ----------------------------------------------------------------------------- cases: prescreen

case_prescreen_ranksBugsFirstAndKeepsFeatures() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "21 22 23 24 25" "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "three bugs, then the improvement, then the feature"
  assert_eq "5" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .rank')" "a feature is ranked, not refused"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" "the feature is work"
  assert_eq "in-flight" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .verdict')" "an in-flight item is dropped"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .reason')" "in-flight" "the in-flight reason"
  assert_eq "5" "$(jq -r '.queue | length' "$(state_file "$p")")" "the queue holds the survivors only"
}

# One harness improvement after every four other items: it is mixed in, never leading, and it does not push an
# app bug back. The fixture has one harness improvement and nine app bugs, so the improvement takes rank 5.
case_prescreen_oneHarnessImprovementPerFourAppItems() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 10 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario interleave)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "31 32 33 34 30 35 36 37 38 39" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the harness improvement is mixed in after four app items"
  assert_eq "5" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 30) | .rank')" \
    "the harness improvement takes rank 5, not rank 1"
}

# A profile may still refuse a class, and then the pre-screen refuses it exactly as before: the feature path is
# this project's configuration, not an assertion of the engine.
case_prescreen_aRefusedClassStillStopsTheScreen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  jq '.roles.refusedClasses = ["feature"]' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not refuse the feature class"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on a refused class"
  assert_eq "class-refused" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" "the refused class is dropped"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .reason')" "class/feature" "the refusal names the class"
}

# The verdict names the judgement, not a value of the project's class namespace (issue #1030). The case above
# refuses `feature`, the one class for which the old word happened to read true, so it was green over a verdict that
# spelled a class the refused item need not carry and that the portability rule forbids the engine to name.
case_prescreen_theRefusedVerdictNamesNoClassValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  jq '.roles.refusedClasses = ["improvement"]' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not refuse the improvement class"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on a refused class"
  assert_eq "class-refused" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 24) | .verdict')" \
    "the verdict names the judgement, not a class value"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 24) | .reason')" "class/improvement" \
    "the reason is the one place the refused class is named"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" \
    "a class the profile works is untouched by another class's refusal"
}

# A missing citation is reported, not refused (#281): a path the tree does not hold has several legitimate
# causes — a path the change itself creates, a deleted path the body says was deleted, a run's own artefact —
# and the refusal that read every one of them as a lost citation cost 35 items their place in the queue, 18 of
# them for a citation that was no longer stale at all. The token is named in the item's record and the item is
# work.
case_prescreen_missingPathIsReportedNotRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario stale)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the item is work, not a stop"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 31) | .verdict')" \
    "a missing citation no longer refuses the item"
  assert_eq "app/src/main/kotlin/DoesNotExist.kt" \
    "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 31) | .absentCitation')" \
    "the record names the token the tree does not hold"
  assert_eq "0" "$(grep -c 'excluded-stale' "$GH_STUB_RECORD" || true)" \
    "no stale refusal is written to the tracker (stderr: $(tr '\n' ' ' < "$p/prescreen.err"))"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "the item reaches the queue"
}

# The refusal is not a line in a machine-local file (issue #163): the verdict an item cannot escape by
# itself is written to the tracker by the run's own script, the authorisation label is left as the owner
# put it, and a dry run writes nothing. A citation is no longer one of those verdicts (#281), so the case
# rides the refused class, which is.
case_prescreen_refusalLeavesATraceInTheTracker() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out log
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  jq '.roles.refusedClasses = ["feature"]' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not refuse the feature class"
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || true
  assert_eq "class-refused" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" \
    "the fixture is still the refused one (stderr: $(tr '\n' ' ' < "$p/prescreen.err"))"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/excluded-feature" "the refusal is written to the tracker (stderr: $(tr '\n' ' ' < "$p/prescreen.err"))"
  assert_contains "$log" "issue edit 25" "the write names the item the verdict rejected"
  assert_eq "0" "$(printf '%s' "$log" | grep -c 'agent/eligible' || true)" \
    "the authorisation label is neither written nor withdrawn"
  assert_eq "0" "$(printf '%s' "$log" | grep -c 'status/' || true)" \
    "the refusal is a label of its own, not a silent status edit"

  : > "$GH_STUB_RECORD"
  run_prescreen "$p" --json --dry-run >/dev/null 2>&1 || true
  assert_eq "" "$(cat "$GH_STUB_RECORD")" "a dry run writes no label"
}

# A fix that has to be committed inside the submodule is not work this loop can deliver: the run and
# `worktree.sh end-item` may neither commit nor push there, so the item is a person's patch plus the gitlink bump
# that follows it (issue #254). Measured 2026-10-22: #30, #60 and #122 each spent a worker phase to reach exactly
# that question, and the owner's answer on #60 was a pre-screen rule as the durable guard. The signal is the
# author's **stated claim** — a line of its own beginning `The fix lands in the submodule` — and never the
# submodule's path or name, which a body quotes as evidence (issue #314).
case_prescreen_aFixInTheSubmoduleIsAPersonsPatch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status reason
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario submodule)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the app-side item beside them is still work (stderr: $(tr '\n' ' ' < "$p/prescreen.err"))"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 71) | .verdict')" \
    "an item that states the fix lands in the submodule is its owner's, not the run's"
  reason=$(printf '%s' "$out" | jq -r '.[] | select(.issue == 71) | .reason')
  assert_contains "$reason" "app/src/main/cpp/libosmscout" "the reason names the path the fix has to be committed in"
  assert_contains "$reason" "a person lands the patch" "and the route that remains: a person lands the patch"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 72) | .verdict')" \
    "the same claim stated without the path is the same question"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 73) | .verdict')" \
    "an item that states nothing of the kind is queued"
  assert_eq "3" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "the items the tree can deliver reach the queue, and the two stated submodule claims do not"
}

# The other half of the same rule, and the defect #314 measured: the signal is the author's claim and never the
# submodule's path. Three items of the loop's own tooling — #309, #310 and #305 — were parked as submodule patches
# because their bodies quote `app/src/main/cpp/libosmscout` as the file a dirty tree was seen on. Evidence is not
# the claim, and neither is the marker quoted back at the reader: the phrase has to stand on a line of its own.
case_prescreen_aQuotedSubmodulePathIsEvidenceNotAClaim() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario submodule)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || true
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 74) | .verdict')" \
    "an item whose body quotes the submodule path as the file the dirt was seen on stays in the queue"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 75) | .verdict')" \
    "an item that quotes the marker inline and backticked is quoting it, not stating it"
  assert_eq "3" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "the three items whose fix is this tree's reach the queue, and nothing else"
}

# One candidate the tracker refuses to answer for is an unknown, not a verdict and not the end of the screen
# (issue #231's rule, applied per read). Until 2026-10-27 the first failed `gh issue view` ended the pre-screen —
# `loop_die`, exit 2 — and the run with it, so a 321-candidate screen was worth one flaky answer; the reason was not
# even recorded, because `loop_issue_json` sent the seam's retry and `tracker-unreachable` lines to /dev/null.
case_prescreen_oneUnreadableCandidateDoesNotStopTheScreen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local p out status reason
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  export GH_STUB_READ_FAIL="gh issue view 21 "
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  unset GH_STUB_READ_FAIL
  assert_eq "0" "$status" "a candidate that cannot be read does not end the screen"
  assert_eq "22" "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible") | .issue] | join(" ")')" \
    "the candidates that did answer are still queued"
  assert_eq "unreadable" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "the item the tracker did not answer for is recorded as unreadable"
  reason=$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')
  assert_contains "$reason" "could not be read" "its reason says so"
  assert_contains "$reason" "Could not resolve" "and carries the CLI's own words, which the seam no longer discards"
  assert_contains "$(cat "$p/prescreen.err")" "Could not resolve" "the console says what the CLI said"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "only the readable item reaches the queue"
}

# The other side of the same rule: when *nothing* answered, an empty queue is not "nothing eligible". The screen
# stops with a reason instead of reporting a tracker that refused every item (issue #231: an outage is not a verdict).
case_prescreen_anUnansweredTrackerIsNotAnEmptyQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local p status err
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  export GH_STUB_READ_FAIL="gh issue view"
  run_prescreen "$p" --json >/dev/null 2>"$p/prescreen.err"; status=$?
  unset GH_STUB_READ_FAIL
  err=$(cat "$p/prescreen.err")
  assert_eq "2" "$status" "an unanswered tracker stops the screen rather than reporting an empty one"
  assert_contains "$err" "could not be read" "the stop names the unreadable candidates"
  assert_not_contains "$err" "nothing eligible" "and is not the empty-queue answer"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "nothing is queued on a guess"
}

case_prescreen_doesNotClaimJudgementGates() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  # gates 2-5 are the worker's: the queue carries them as pending, and no verdict decides one
  assert_eq "pending pending pending pending" \
    "$(printf '%s' "$out" | jq -r '.[0].gates | [.oneRootCause, .oneFix, .falsifiable, .oneCapability] | join(" ")')" \
    "the judgement gates are pending"
  assert_eq "0" "$(printf '%s' "$out" | jq '[.[] | select(.verdict == "needs-diagnosis" or .verdict == "needs-decision" or .verdict == "unspecifiable" or .verdict == "too-wide")] | length')" \
    "no candidate is judged"
  assert_eq "eligible" "$(jq -r '.queue[0].verdict // "eligible"' "$(state_file "$p")")" "the queue holds undecided survivors"
}

case_prescreen_refusesReservedLabelInSelection() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario foreign-author)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || true
  assert_eq "author-not-allowlisted" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 51) | .verdict')" \
    "the opt-in label alone does not authorise an item"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 51) | .reason')" "allowlist" "the reason"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "nothing unauthorised reaches the queue"
}

case_prescreen_withoutTheOptInIsNeverQueued() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario no-optin)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "an item without the opt-in leaves nothing to work"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "it never reaches the queue"
  assert_eq "0" "$(jq -r '.excluded | length' "$(state_file "$p")")" "and it is not even a candidate: selection reads the label"
  # the same defect-shaped item, with the opt-in, would be worked — so the case is about the opt-in
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "the same fixture with the opt-in did not select"
  assert_contains "$out" '"issue":21' "an item carrying the opt-in is selected"
}

case_prescreen_settledItemIsDropped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario settled)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "nothing settled is worked"
  assert_eq "settled" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 91) | .verdict')" \
    "an item the tracker has already settled is dropped"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 91) | .reason')" "fixed-by" "the reason names the state"
  # A closed issue is not even a candidate since 2026-10-27: `list.sh --eligible-only` filters `CLOSED` out of the
  # query (before that it selected them, and the closed #310 was the candidate whose unreadable record ended a run).
  # The pre-screen's own CLOSED branch remains for the item closed between the list and its read.
  assert_eq "" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 92) | .verdict')" \
    "a closed issue is no longer a candidate at all"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "neither reaches the queue"
}

# The tracker's dependency edge (#919): a candidate the tracker holds blocked is not work, and the verdict names the
# predecessor so the next run re-reads the same edge. No label is written for it — the edge is already visible on the
# tracker — and the predecessor's *state* is what clears it, so landing it unblocks the child with no write of ours.
case_prescreen_aBlockedCandidateWaitsForItsPredecessor() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario blocked)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the screen still has candidates to queue"
  assert_eq "blocked-by:#90" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 91) | .verdict')" \
    "the candidate the tracker holds blocked is excluded, and the verdict names its predecessor"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 91) | .reason')" "blocked by #90" \
    "the reason says what the item waits for"
  assert_eq "blockedBy:#90" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 91) | .evidence')" \
    "and the evidence names the edge it was read from"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 92) | .verdict')" \
    "the same edge whose predecessor is closed blocks nothing — the state clears it, not a write of ours"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 94) | .verdict')" \
    "a tracker that carries no dependency field reads exactly as before"
  assert_eq "92" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" "the blocked candidate never reaches the queue"
  if grep -q 'agent/excluded-blocked' "$p/gh.log" 2>/dev/null; then
    fail "a label was written for the blocked verdict — the edge is already visible on the tracker"
  fi
}

# #913: a run that recorded an item blocked must not start the items that name the same change. Measured
# 2026-11-14T13:41:53Z: the run recorded #898 blocked (its `child-blocked` prerequisite never landed), then started
# the six items of the same change's task list — 160 turns, 254 tool calls and 4.97 M tokens for 0 landings. Those
# items carry no edge to each other; what they share is the change, whose earlier task was the prerequisite.
case_prescreen_theRunHoldsWhatItsBlockedItemShares() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 5 90
  run_state "$p" done 40 --result blocked --change demo-change --verdict blocked \
    --stop-reason child-blocked >/dev/null || fail "could not record the blocked item"
  run_state "$p" done 39 --result done --change landed-change --verdict eligible >/dev/null ||
    fail "could not record the landed item"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario blocked-run)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the screen still has candidates to queue"
  assert_eq "blocked-by:#40" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .verdict')" \
    "the candidate of the change this run recorded blocked waits on that item"
  assert_eq "run-blocked:#40" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .evidence')" \
    "and the record says the block is this run's, not an edge the tracker holds"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 42) | .verdict')" \
    "another change is not held by it"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 43) | .verdict')" \
    "an item of a change that landed blocks nothing"
  assert_eq "42" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" "the held candidate is not in the queue"
}

# The verdict is a role key, so a project that declares none blocks nothing — and a profile written before the key
# existed is read the same way, which is why `LOOP_OPTIONAL_ROLE_KEYS` carries it and an omitted key is not a
# half-adapted profile.
case_prescreen_anEmptyBlockedVerdictBlocksNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario blocked)

  jq '.roles.blockedVerdict = ""' "$p/tools/tooling.json" > "$p/tools/tooling.json.tmp" &&
    mv "$p/tools/tooling.json.tmp" "$p/tools/tooling.json" || fail "could not empty the role in the project's copy"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the screen completed with the role empty"
  assert_eq "91" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "an empty value blocks nothing — the candidate the tracker holds blocked is work again"

  jq 'del(.roles.blockedVerdict)' "$p/tools/tooling.json" > "$p/tools/tooling.json.tmp" &&
    mv "$p/tools/tooling.json.tmp" "$p/tools/tooling.json" || fail "could not remove the role from the project's copy"
  # A fresh state for the second half: the screen writes the queue into the state that is there, and the first
  # half's queue is the record of the profile that carried a value.
  init_state "$p" 3 90
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the screen completed with the key omitted"
  assert_eq "91" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "a profile written before the key existed blocks nothing, rather than stopping the screen"
}

case_prescreen_deviceItemIsAVerdictNotWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "a device-gated item is not host work"
  assert_eq "needs-device" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .verdict')" \
    "its verdict is the device, decided by a script"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .reason')" "device" "the reason names it"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "no agent process is spent on it"
}

# The pre-screen's verdicts ARE values of the profile's vocabulary, so the profile's `roles` section is
# where they are read: rename the device verdict there and the pre-screen's verdict for a device-gated item
# changes with it, which is what tells a literal from a value read at run time (issue #162, D16).
case_prescreen_readsTheVerdictsFromTheProfile() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  jq '.roles.deviceAgent = "needs-a-device"' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not rename the device verdict"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "a device-gated item is still not host work"
  assert_eq "needs-a-device" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .verdict')" \
    "the device verdict is the value the profile's roles section declares"
}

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
  printf '%s\n' "$branch"
}

# Whether an item was already attempted is held by git, not by the tracker, so the pre-screen asks git the
# same question `worktree.sh start-item` asks — asked on the branch *prefix*, because the slug is not known
# before the title is read (issue #175). A branch that carries a **finished** attempt — one archived change of
# its own plus a green verification record — is the owner's decision: the run may adopt it, and redoing it
# would throw a reviewed change away. The decision is recorded where a person reads it, before any item is
# picked and before a budget slot is spent on it; the start's own check stays the authoritative one.
case_prescreen_aFinishedAttemptBranchIsADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch moved
  p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-a-finished-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence/TEST-attempted.xml"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" checkout -q main
  # …and one whose branch carries nothing of its own: the verdict is about the commits, not about the name
  git -C "$p" branch fix/issue-22-carried-nothing "$base"
  # …and the base moves on, so the attempt is one a replay cannot fast-forward (#1135): a branch whose commits were
  # made on another base is the shape the question is for, and a finished attempt is still a decision there.
  printf 'the base moved on\n' > "$p/base-moved.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "chore: the base moves on" >/dev/null 2>&1 ||
    fail "could not advance the base"
  moved=$(git -C "$p" rev-parse HEAD)
  run_state "$p" set-base "$moved" >/dev/null 2>&1 || fail "could not advance the recorded base"

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "a branch that carries a finished attempt is a decision, not a candidate"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" \
    "$branch" "the verdict names the branch that carries the work"
  assert_eq "$branch" \
    "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "the branch is the verdict's own clause of evidence"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a branch that carries no commit of its own leaves the item eligible"
  assert_eq "4" "$(jq -r '.queue | length' "$(state_file "$p")")" "the decision is not queued as work"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$(state_file "$p")")" \
    "the decision is recorded in the run's exclusion list"
  assert_eq "$branch" \
    "$(jq -r '.excluded[] | select(.issue == 21) | .evidence' "$(state_file "$p")")" \
    "with the branch carried beside it"
}

# A branch that carries commits but no archived change of *its own* is a blocked attempt, not a finished one:
# nothing on it states a question a person could answer, and the work it holds is not thrown away by starting
# over because the run renames the branch aside (`start-item`). The pre-screen therefore queues the item.
# The shape, not the presence (#1135): a branch of which the run's base is an ancestor is a fast-forward — ahead of
# the base and not behind it — and that is exactly what an answer to the branch question leaves behind, because the
# answer sets the attempt aside and the item is worked again from the same base. Asked a second time, the question
# spends the answer a person gave and drops the item out of the ready set: measured 2026-11-30, #1129 and #1130 were
# answered `--continue` at 11:05Z and both were excluded again at 11:22Z, and the chain's focus guard stopped the run
# within seconds. The shape a replay can conflict with keeps its question.
case_prescreen_anAdoptableBranchAheadOfTheBaseIsWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch diverged moved
  p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  # A finished attempt on a branch cut from the base that stands now, before the base moves on.
  diverged="fix/issue-22-a-diverged-attempt"
  git -C "$p" checkout -q -b "$diverged" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-02-fix-diverged/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-02-fix-diverged/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-02-fix-diverged/evidence/TEST-diverged.xml"
  printf 'review round 1 passed\n' \
    > "$p/openspec/changes/archive/2026-01-02-fix-diverged/evidence/review-round-1-passed.md"
  printf 'the diverged attempt\n' > "$p/attempt-22.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the other attempt (#22)" >/dev/null 2>&1 ||
    fail "could not commit the diverged attempt"
  git -C "$p" checkout -q main
  # …then the base moves on, so that branch is 1 ahead and 1 behind: a replay of it can conflict, and it stays a
  # question for its owner.
  printf 'the base moved on\n' > "$p/base-moved.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "chore: the base moves on" >/dev/null 2>&1 ||
    fail "could not advance the base"
  moved=$(git -C "$p" rev-parse HEAD)
  run_state "$p" set-base "$moved" >/dev/null 2>&1 || fail "could not advance the recorded base"
  # …and a finished attempt cut from the base as it stands: 1 ahead of it and not behind it, the shape an answer
  # leaves behind.
  branch="fix/issue-21-a-fast-forward"
  git -C "$p" checkout -q -b "$branch" "$moved"
  mkdir -p "$p/openspec/changes/archive/2026-01-03-fix-attempted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-03-fix-attempted/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-03-fix-attempted/evidence/TEST-attempted.xml"
  printf 'review round 1 passed\n' \
    > "$p/openspec/changes/archive/2026-01-03-fix-attempted/evidence/review-round-1-passed.md"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" checkout -q main

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "a finished attempt that is a fast-forward of the base is work, not a second question"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "the fast-forward branch is the record's evidence, so the run can work or adopt it"
  assert_eq "0" "$(jq -r '[.excluded[] | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "so it is not recorded as awaiting a decision"
  assert_eq "21" "$(jq -r '.queue[] | select(.issue == 21) | .issue' "$(state_file "$p")")" \
    "it is queued as work instead"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a branch whose commits were made on another base stays a question: a replay of it can conflict"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .reason')" \
    "carries a commit the run's base does not" "and that question is the branch question"
}

# #230 is the measured shape (issue #232): its branch carried four commits, nothing in `openspec/changes/archive`
# of its own — and the one archived change its history did add came in on an unrelated item's commit, which made
# the adoption refusal name a change with no relation to the item.
case_prescreen_aBlockedAttemptBranchIsWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch state
  p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-23-a-blocked-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-foreign/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence/TEST-foreign.xml"
  printf 'another item\n' > "$p/foreign.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: another item's change (#99)" >/dev/null 2>&1 ||
    fail "could not commit the foreign change"
  printf 'the blocked attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the blocked attempt (#23)" >/dev/null 2>&1 ||
    fail "could not commit the blocked attempt"
  git -C "$p" checkout -q main

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  state=$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .verdict')
  assert_eq "eligible" "$state" \
    "a branch carrying no archived change of its own is work, not a decision"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .reason')" \
    "$branch" "and the record names the branch the run sets aside"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .evidence')" \
    "with the branch as the record's evidence"
  assert_eq "0" "$(jq -r '[.excluded[] | select(.issue == 23)] | length' "$(state_file "$p")")" \
    "so it is not recorded as awaiting a decision"
  assert_eq "23" "$(jq -r '.queue[] | select(.issue == 23) | .issue' "$(state_file "$p")")" \
    "it is queued as work instead"
}

# A refund the reviewer refused and whose rework the run's own bound ended is the same kind of thing (issue #788):
# nothing on the branch states a question a person could answer — the round was asked and answered, and the phase
# that did not finish is the answer to the refusal — so the item is work the next run resumes, not a decision it
# asks its owner for. Read as the refusal (or as a round that passed), the branch spends a slot of the decision cap
# on a question the loop itself created: measured 2026-11-05, 8 of the 14 eligible decisions read "retry the item, or
# abandon it — the child reached the recorded turn bound", against a cap of 10, and the 12:45:35Z run never started.
case_prescreen_aReworkCutBranchIsWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch state
  p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-a-rework-the-bound-ended"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-reworked/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-reworked/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-reworked/evidence/TEST-reworked.xml"
  # Round 1: announced, refused — and then the rework of that refusal ended at a bound the run enforces.
  printf 'The run announced review round 1 of this change before its reviewer started.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-requested.md"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-failed-round-1.md"
  printf 'The reviewer refused this change in review round 1, and the run ended the rework of that\nrefusal at a bound it records.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-rework-cut.md"
  printf 'the reworked change\n' > "$p/reworked.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the reworked change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the reworked change"
  git -C "$p" checkout -q main

  state=$(run_worktree "$p" branch-state 21 "$branch" 2>&1 | cut -f1)
  assert_eq "rework-cut" "$state" "a branch whose rework a bound ended reads as its own value, not as the refusal"

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an item whose rework the run's own bound ended is work, not a decision"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" "$branch" \
    "and the record names the branch the run sets aside"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "with the branch as the record's evidence"
  assert_eq "0" "$(jq -r '[.excluded[]? | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "so nothing is recorded as awaiting a decision"
  assert_eq "21" "$(jq -r '.queue[] | select(.issue == 21) | .issue' "$(state_file "$p")")" \
    "it is queued as work instead"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "and no decision label is written for it, so the cap's population does not grow"
}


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
case_prescreen_anAnsweredBranchIsWorkNotADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p s base branch head question out leftover
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-a-refused-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence/TEST-attempted.xml"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence/review-failed-round-1.md"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" checkout -q main
  # The escalation the answer quotes, in the shape the pre-screen writes it (#847: the question names the attempt).
  head=$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")
  question="branch $branch carries a commit the run's base does not — a previous attempt's work is on it (head $head)"
  s="$d/scenario"
  cp -r "$(scenario six)" "$s"
  jq --arg q "$question" --arg b "$branch" '
    map(if .number == 21 then . + {comments: [
      {author: {login: "Framstag"}, createdAt: "2026-11-10T04:10:00Z", body: ($q + "\n\nEvidence: " + $b)},
      {author: {login: "Framstag"}, createdAt: "2026-11-10T05:40:15Z",
       body: ("Decision: apply the two findings and continue\n<!-- answers: " + $q + " -->")}
    ]} else . end)' "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not record the answer on its item"
  export GH_STUB_DIR="$s"
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an item whose owner answered its branch question is work, not a decision asked a second time"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" "$branch" \
    "and the record names the branch the answer reworks"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "with the branch as the record's evidence"
  assert_eq "0" "$(jq -r '[.excluded[]? | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "so nothing is recorded as awaiting a decision"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "and the decision label the answer removed is not written back"
  assert_eq "21" "$(jq -r '.queue[] | select(.issue == 21) | .issue' "$(state_file "$p")")" \
    "it is queued as work instead"
  leftover=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$leftover" ] ||
    fail "the answered attempt's commits were not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  assert_eq "$head" "$(git -C "$p" rev-parse --short=12 "$leftover")" \
    "the attempt is kept under a leftover name, its commit where the answer left it"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" "$leftover" \
    "and the record names where the run put it"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$branch" >/dev/null 2>&1 &&
    fail "the item's branch still carries the attempt the answer reworks"
}

# The other half of the same reading: an answer binds to the attempt whose question it quotes, so an answer to an
# earlier attempt's question does not rework the attempt standing on the branch now. Read as "answered" by the
# branch name alone, the second attempt's own refusal — which reached a person as a fresh escalation — would be
# reworked without ever being read (issue #847).
case_prescreen_anAnswerToAnotherAttemptDoesNotReworkTheBranch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p s base branch head question out
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-a-refused-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence/TEST-attempted.xml"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-attempted/evidence/review-failed-round-1.md"
  printf 'the second attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the second attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the second attempt"
  git -C "$p" checkout -q main
  head=$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")
  question="branch $branch carries a commit the run's base does not — a previous attempt's work is on it (head 0123456789ab)"
  s="$d/scenario"
  cp -r "$(scenario six)" "$s"
  jq --arg q "$question" --arg b "$branch" '
    map(if .number == 21 then . + {comments: [
      {author: {login: "Framstag"}, createdAt: "2026-11-09T04:10:00Z", body: ($q + "\n\nEvidence: " + $b)},
      {author: {login: "Framstag"}, createdAt: "2026-11-09T05:40:15Z",
       body: ("Decision: apply the two findings and continue\n<!-- answers: " + $q + " -->")}
    ]} else . end)' "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not record the answer on its item"
  export GH_STUB_DIR="$s"

  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an answer to an earlier attempt's question leaves this attempt's question standing"
  assert_eq "$head" "$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")" \
    "and the attempt the question is about is not set aside"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*' | grep -c . || true)" \
    "no leftover branch is made for it"
}


# The same question is asked of *patch* identity. A branch the base's history carries by patch is a leftover,
# and a leftover is not a decision: the item is startable, and a run's own branch that was landed by hand stops
# spending one of the run's decision slots (#228).
case_prescreen_landedBranchIsNotADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch
  p=$(new_project)
  init_state "$p" 2 90
  branch=$(landed_branch "$p" 21 landed)
  base=$(git -C "$p" rev-parse main)
  run_state "$p" init --items 2 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "a branch whose every patch the base carries is not a previous attempt"
  assert_eq "0" "$(jq -r '[.excluded[]? | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "and nothing about $branch is recorded as awaiting a decision"
}

# An item the loop itself escalated is its owner's until a person decides: the run writes
# `agent/needs-decision` and `status/on-hold`, and the next pre-screen read only the in-flight status, so #110
# was analysed and escalated three times with one conclusion (comments on 2026-10-18 and 2026-10-19). The
# verdict is the run's own decision verdict, but marked as already escalated so the run does not post the same
# comment again.
case_prescreen_itemAwaitingADecisionIsNotQueued() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out issue status base branch
  p=$(new_project)
  init_state "$p" 3 90
  # #41 carries a stated question (`agent/needs-decision` + `status/on-hold`) *and* a blocked attempt's branch.
  # The question decides: nobody starts a second attempt beside one a person was asked about (#110), so the
  # branch is evidence for the same decision rather than a licence to work the item (#232).
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-41-a-blocked-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  printf 'the blocked attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the blocked attempt (#41)" >/dev/null 2>&1 ||
    fail "could not commit the blocked attempt"
  git -C "$p" checkout -q main
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_prescreen "$p" --json); status=$?
  assert_eq "3" "$status" "a backlog that awaits decisions is 'nothing eligible', not an error"
  for issue in 41 42 43; do
    assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r --argjson i "$issue" '.[] | select(.issue == $i) | .verdict')" \
      "an item awaiting a decision is not a candidate (#$issue)"
    assert_eq "true" "$(printf '%s' "$out" | jq -r --argjson i "$issue" '.[] | select(.issue == $i) | .alreadyEscalated')" \
      "and it is marked as already escalated, so the run does not escalate it again (#$issue)"
  done
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .evidence')" \
    "a blocked attempt beside a stated question is that decision's evidence"
  # A hold with no escalation label is not a decision (#193): the worker's skip verdicts, the device verdict,
  # the repair path (`resolve-stale.sh` parks an item) and a person's own hold all write the same state, and only
  # the last of those four may be a question. The item is excluded as `held` — visible in the report, and outside
  # the decision cap, which counts the items a person can actually answer.
  assert_eq "held" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 44) | .verdict')" \
    "a hold with no recorded decision is reported as a hold, not as a decision (#44)"
  assert_eq "false" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 44) | .alreadyEscalated')" \
    "and nothing is escalated for it (#44)"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for a hold nobody stated a question for"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "none of them is queued as work"
  assert_eq "3" "$(jq -r '[.excluded[] | select(.verdict == "needs-decision")] | length' "$(state_file "$p")")" \
    "the three escalated items are recorded as decisions"
  assert_eq "1" "$(jq -r '[.excluded[] | select(.verdict == "held")] | length' "$(state_file "$p")")" \
    "and the bare hold is recorded as a hold"
}

# A hold states no question (#193): the worker's skip verdicts, the device verdict, the stale-citation repair's
# park and a person's own hold all write the same state, and none of them is a decision. The pre-screen reports
# the hold as what it is, writes nothing, and the run therefore spends no decision on it — before this, every
# held item was escalated with a boilerplate sentence and counted against `--max-decisions` until the cap
# stopped every future run (measured 2026-10-20: 12 items against a cap of 3).
case_prescreen_aHoldWithNoDecisionIsNotADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log
  d=$(scratch); p=$(new_project)
  init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario held)
  # The log lives outside the project: the pre-screen step below writes it, and the run after it refuses a project
  # tree that carries uncommitted work — a file the case's own tracker stub left there is not that (#798).
  log="$d/gh.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_prescreen "$p" --json); status=$?
  assert_eq "3" "$status" "a backlog whose only item is a bare hold is 'nothing eligible'"
  assert_eq "held" "$(printf '%s' "$out" | jq -r '.[0].verdict')" "the verdict names the hold, not a decision"
  assert_contains "$(printf '%s' "$out" | jq -r '.[0].reason')" "no recorded decision" \
    "and the reason says what the item lacks"
  assert_eq "0" "$(wc -c < "$log" | tr -d ' ')" "the pre-screen writes no label for a hold"

  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  assert_contains "$out" "nothing eligible" "the run stops as 'nothing eligible'"
  assert_eq "0" "$(grep -c 'needs-decision' "$log" || true)" "no decision label is written for the hold"
  assert_eq "0" "$(grep -c 'issue comment' "$log" || true)" "and nothing is escalated for it"
  assert_eq "held" "$(jq -r '.excluded[0].verdict' "$(state_file "$p")")" "the run records the item as held"
}

# A hold states no question (#193), and a hold the loop itself wrote to ask for a split is not silent either
# (#1067): `status/on-hold` is left by both a reshape request and a person's own park, so the shaping label is the
# only thing that tells them apart — and the report reads the run's state and never the tracker. The pre-screen
# therefore records that label in the held item's evidence, and only when the tracker carries it.
case_prescreen_aHoldForReshapingNamesItsShapingLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario shaping)
  out=$(run_prescreen "$p" --json); status=$?
  assert_eq "3" "$status" "a backlog whose items are all reshape requests is 'nothing eligible'"
  assert_eq "held" "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "held")][0].verdict')" \
    "an item the loop held for reshaping is a hold and not a decision"
  assert_contains "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "held")][0].evidence')" \
    "agent/needs-shaping" \
    "and its evidence names the label that says the hold asks for a split"

  p=$(new_project)
  init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario held)
  out=$(run_prescreen "$p" --json); status=$?
  assert_eq "3" "$status" "and so is a backlog whose only item is a bare hold"
  assert_eq "held" "$(printf '%s' "$out" | jq -r '.[0].verdict')" "a person's own park is the same hold"
  assert_eq "status/on-hold" "$(printf '%s' "$out" | jq -r '.[0].evidence')" \
    "and its evidence reads exactly as it did, with no shaping label to invent a request from"
}

# An item the run escalated *and* whose branch carries a finished attempt is the one the adopt path exists for
# (#176): the branch is the evidence `adopt_finished_exclusions` reads, so the awaiting-decision clause must not
# overwrite it with a label name. Before this ordering the two fixes together made adoption unreachable (#185
# review): every escalated item lost the only field the adoption path selects on.
case_prescreen_escalatedItemKeepsItsBranchAsEvidence() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p base branch out status
  p=$(new_project)
  init_state "$p" 4 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-41-an-escalated-item"
  git -C "$p" checkout -q -b "$branch" "$base"
  # an escalated item whose branch carries a *finished* attempt: one archived change of its own plus a green
  # verification, so the branch is what the adoption path would read (#176). A blocked attempt's branch is not
  # a decision at all and is set aside by `start-item` instead (#232).
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-escalated/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-escalated/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-escalated/evidence/TEST-escalated.xml"
  printf 'the earlier attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the earlier attempt (#41)" >/dev/null 2>&1 ||
    fail "could not commit the earlier attempt"
  git -C "$p" checkout -q main
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_prescreen "$p" --json); status=$?
  assert_eq "3" "$status" "an escalated backlog is 'nothing eligible'"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .verdict')" \
    "the escalated item stays a decision"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .evidence')" \
    "and its branch stays the evidence, which is what the adoption path reads"
  assert_eq "true" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 41) | .alreadyEscalated')" \
    "while still being marked as already escalated, so no second comment is posted"
}

# A harness defect is paid again by every item after it — a broken `prescreen.sh`, `labels.sh`, `close.sh` or a
# sensor can make the run's own report false — so the profile's leading categories rank ahead of every other
# category in the classes `firstCategoryClasses` names (here, bugs). A harness improvement is not another
# harness defect: it is mixed in after every `firstCategoryEvery` other item instead of leading.
case_prescreen_harnessItemsLeadTheQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "22 26 21 28 24 23" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the two harness bugs lead, then the app work, and the harness improvement is mixed in at the end"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .rank')" \
    "the harness bug leads the queue"
  assert_eq "2" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .rank')" \
    "the second harness bug follows by issue number inside the leading group"
  assert_eq "3" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .rank')" \
    "the app bug follows the harness bugs, because a harness improvement does not lead"
  assert_eq "6" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .rank')" \
    "the harness improvement is mixed in, not ranked inside the leading group"
}

# The rank is the order the run works, not a field beside it: `state.sh next` reads the head of the queue, so the
# pre-screen emits its records in rank order. Measured 2026-11-07 (issue #824's first live run): without this the run
# took the head of the tracker's newest-first answer and started #823 (rank 29) while a next-up item stood at rank 1.
case_prescreen_theQueueIsWrittenInRankOrder() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "22 26 21 28 24 23" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible") | .issue] | join(" ")')" \
    "the records leave the pre-screen in the order their ranks state"
  assert_eq "22" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "so the head of the queue is the item the ranking put first"
  assert_eq "21" "$(jq -r '.queue[2].issue' "$(state_file "$p")")" \
    "and the third item of the queue is rank 3"
}

# A pin is the queue's one per-item override: the item a person pinned leads, in the class and issue order the
# rest of the queue keeps, and nothing else about the queue moves. It is a rank like the category key, so a pinned
# item that is on hold or whose author is unauthorised is excluded exactly as it would be without the label — the
# pin can never queue work the gate refused.
case_prescreen_aPinnedItemLeadsTheQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario pinned)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on a pinned backlog"
  assert_eq "31 36 33 32 37" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the pinned items lead, then the category lead and the rest keep their own order"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 31) | .rank')" \
    "a pinned harness improvement leads the queue instead of being mixed in at the interval"
  assert_eq "2" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 36) | .rank')" \
    "the class order and the issue number decide among the pins too"
  assert_eq "3" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 33) | .rank')" \
    "the unpinned category lead keeps the rank the pin did not take"
  assert_eq "held" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 34) | .verdict')" \
    "a pinned item on hold is still held"
  assert_eq "null" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 34) | .rank')" \
    "and it takes no rank"
  assert_eq "author-not-allowlisted" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 35) | .verdict')" \
    "a pinned item authored elsewhere is excluded as unauthorised, not ranked"
  assert_eq "null" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 35) | .rank')" \
    "and it takes no rank either"
  assert_eq "5" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "the queue holds the five eligible items and neither excluded one"
}

# The pin is the profile's value like every other decision: a project that declares no pin label ranks on the
# category key, the class order and the issue number alone, exactly as it did before the key existed.
case_prescreen_aProfileWithNoPinPinsNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario pinned)

  jq '.roles.nextUpAgent = ""' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not declare an empty pin label"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on an empty pin label"
  assert_eq "33 32 37 31 36" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "with no pin label the category key, the class order and the issue number decide alone"

  jq 'del(.roles.nextUpAgent)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not remove the pin role"
  out=$(run_prescreen "$p" --json 2>&1); status=$?
  assert_eq "0" "$status" "an absent pin role reads as no pin at all, not as a half-adapted profile"
}

# A renamed set is ordered on, not merely scanned: the profile declares `ui` as its leading category and the
# fixture's `category/ui` bug leads the queue, above a harness bug — the key is the declared value, not a
# spelling this change happens to ship. Its improvement is mixed in, not led.
case_prescreen_aRenamedLeadingCategoryLeads() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  jq '.roles.firstCategories = ["ui"]' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not rename the leading category"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on a renamed leading set"
  assert_eq "28 21 22 26 23 24" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the declared value's bug leads, the class order decides among the rest, and the ui improvement is mixed in"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 28) | .rank')" \
    "the ui bug is rank 1 under the renamed set"
}

# The leading categories are the profile's values, read through the roles section like every other decision: an
# empty list is a project that wants no category priority, and an absent key is a half-adapted profile that
# must stop the script rather than silently rank by class.
case_prescreen_priorityCategoriesAreReadFromTheProfile() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)

  jq '.roles.firstCategories = []' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not empty the priority list"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed on an empty priority list"
  assert_eq "21 22 26 28 23 24" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "an empty list leaves the class order alone"

  jq 'del(.roles.firstCategories)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not remove the priority list"
  out=$(run_prescreen "$p" --json 2>&1); status=$?
  assert_eq "2" "$status" "an absent role is a half-adapted profile, not 'no priority'"
  assert_contains "$out" "firstCategories" "and the refusal names the key the profile does not declare"
}

# The category key is a rank, not a gate: an item in a leading category that is on hold is excluded exactly as
# any other held item, writes no label and takes no rank, so the priority can never queue work the gate refused.
case_prescreen_priorityDoesNotBypassTheGate() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out log
  p=$(new_project)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  log="$p/gh.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "held" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" \
    "a held item in a leading category is still held"
  assert_eq "null" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .rank')" \
    "and it takes no rank"
  assert_eq "author-not-allowlisted" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 27) | .verdict')" \
    "a leading-category item by an unauthorised author is excluded as unauthorised, not ranked"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 27) | .reason')" "allowlist" \
    "and the reason names the allowlist"
  assert_eq "0" "$(wc -c < "$log" | tr -d ' ')" "the category writes no label of its own"
  assert_eq "6" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "the queue holds the eligible items and not the held one"
}

# Every role the script reads is required, not merely the one this change added: a half-adapted profile that
# omits the hold verdict would otherwise report an empty verdict instead of stopping with a named reason.
case_prescreen_anUndeclaredRoleStopsTheScreen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  jq 'del(.roles.heldVerdict)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not remove the hold verdict"
  out=$(run_prescreen "$p" --json 2>&1); status=$?
  assert_eq "2" "$status" "an undeclared role stops the pre-screen"
  assert_contains "$out" "does not declare heldVerdict" "and the refusal names the key"
}

# The mixing interval is a role too: a profile that omits it is half-adapted and stops, rather than ranking
# silently on a default the engine invented.
case_prescreen_anUndeclaredLeadingIntervalStopsTheScreen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario categories)
  jq 'del(.roles.firstCategoryEvery)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not remove the mixing interval"
  out=$(run_prescreen "$p" --json 2>&1); status=$?
  assert_eq "2" "$status" "an undeclared interval stops the pre-screen"
  assert_contains "$out" "does not declare firstCategoryEvery" "and the refusal names the key"
}

# ----------------------------------------------------------------------------- cases: worktree

# The throwaway repository has no submodule and no vendored dependency, so the seed's submodule step is a
# no-op there (it is exercised only against this repository); what the case asserts is the state after
# seeding — the directory populated, the local properties and the gitignored skills present, none of
# which a fresh worktree inherits.
case_worktree_seedsAllFourInputs() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  [ -d "$w" ] || fail "the worktree does not exist"
  [ -s "$w/app/src/main/cpp/libosmscout/CMakeLists.txt" ] || fail "the submodule directory is not populated in the worktree"
  [ -f "$w/local.properties" ] || fail "local.prop* was not copied into the worktree"
  [ -f "$w/.pi/skills/openspec-apply-change/SKILL.md" ] || fail "the gitignored skill the child is given was not copied into the worktree"
  [ -e "$w/.pi/skills/fix-loop" ] && fail "the engine still seeds a retired, versioned skill into the worktree"
  assert_contains "$(cat "$w/.pi/loop-env.sh")" "VCPKG_ROOT" "the dependency root is exported from a file, not a symlink"
}

# The evidence check is the loop's tool, and the two paths it reads in a project are that project's configuration
# (issue #255): the engine names no project root of its own, so the same tool runs unchanged in another tree and
# reports a marker planted under whatever path the configuration names — and refuses to pass when it names none.
case_evidence_scansWhatTheProfileNames() {
  # files: tools/loop/ tools/loop/evidence-check.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out code
  p=$(new_project)
  mkdir -p "$p/src/module" "$p/build/test-results" "$p/openspec/changes/demo" "$p/tools/loop"
  printf '| § | issue |\n|---|---|\n| 12 | #7 |\n' > "$p/table.md"
  printf -- '- Related: §12 is settled\n' > "$p/openspec/changes/demo/proposal.md"
  printf 'fun main() = Unit\n' > "$p/src/module/Foo.kt"
  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\n' > "$p/tools/loop/loop.conf"

  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a clean tree whose configuration names its own scan root passes: $out"

  printf '// REVERT-CHECK MUTATION (task 1)\n' >> "$p/src/module/Foo.kt"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "a marker under the configured path is reported: $out"
  assert_contains "$out" "src/module/Foo.kt" "the report names the file the marker sits in"

  printf 'LOOP_EVIDENCE_SCAN_PATHS=""\nLOOP_EVIDENCE_XML_DIR="build/test-results"\n' > "$p/tools/loop/loop.conf"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 2 "$code" "a configuration that names no scan root is refused instead of scanning nothing: $out"
}

# A part a round is handed is cut by `head -c`, which keeps a partial line at the cap and nothing beside it says
# which of the two cases the bytes ended in. The findings quote then dropped its last retained line **whatever it
# held**, so a cap that landed on a newline lost a whole `BLOCKING:`/`NOTE:` line of the reading while the
# `[LOOP-CUT: …]` marker under it accounted for nothing, and a cap inside a line left a headless fragment of the next
# finding that a reader could not tell from a short line (issue #1046). The cut is taken at a line boundary now, and
# the marker says how many of the report's finding lines the quote carries.
case_evidence_aCutAtTheCapKeepsEveryWholeLine() {
  # files: tools/loop/ tools/loop/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p probe findings out
  p=$(new_project)
  findings=$(printf 'BLOCKING: one\nNOTE: two\nBLOCKING: three')
  # The cut is driven through `tools/loop/evidence.sh` itself: a copy of the cutter would prove nothing about the
  # cutter, so the case writes the throwaway project a script that sources the engine and calls it.
  probe="$p/findings-cut.sh"
  cat > "$probe" <<EOF
#!/usr/bin/env bash
set -uo pipefail

# The declared set and the arm table are the suite's index, in its own file (issue #1108): the two regions a
# case-adding change must read to add or select a case, kept out of the file that holds every case body.
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"
here="\$LOOP_ENGINE"
source "\$here/evidence.sh"
review_findings_part "\$1" "\$2" "\$3"
EOF

  # A cap that lands on the boundary ends the second finding line exactly: that line is whole, so it is kept, and the
  # finding after it is the one the marker accounts for.
  out=$( bash "$probe" 24 pre-gate-review.md "$findings" )
  assert_contains "$out" "BLOCKING: one" "the first whole line inside the cap is quoted"
  assert_contains "$out" "NOTE: two" "and the whole line the cap ends — the line a cap on a boundary dropped"
  assert_eq 0 "$(printf '%s\n' "$out" | grep -c 'BLOCKING: three' || true)" \
    "the finding past the cap is left to the marker, which accounts for it"
  assert_contains "$out" "2 of the 3" "the marker says how many of the report's finding lines the quote carries"

  # A cap inside a line keeps every whole line before it and hands no fragment of the line it cut.
  out=$( bash "$probe" 18 pre-gate-review.md "$findings" )
  assert_contains "$out" "BLOCKING: one" "a cap inside a line keeps the whole lines before it"
  assert_eq 0 "$(printf '%s\n' "$out" | grep -c '^NOT$' || true)" \
    "the fragment the cap left is not handed as a line of the reading"
  assert_contains "$out" "1 of the 3" "and the marker counts the one finding line the quote carries"
  assert_contains "$out" "pre-gate-review.md" "the marker names the report the whole of the findings stands in"
}

case_check_aRouteSectionResolvesAgainstItsDocument() {
  # files: tools/loop/ tools/loop/evidence-check.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out code route
  p=$(new_project)
  mkdir -p "$p/guidelines" "$p/src/module" "$p/build/test-results" "$p/openspec/changes/demo" "$p/tools/loop"
  printf '| § | issue |\n|---|---|\n| 12 | #7 |\n' > "$p/table.md"
  # A document's own sections are the ids its `## ` headings carry, in both shapes this project writes: `## 1. …`
  # is §1 and `## §2a Agent iteration protocol` is §2a.
  printf '# Backlog\n\n## 1. The queue\n\nthe text of 1\n\n## §2a Agent iteration protocol\n\nthe text of 2a\n' > "$p/guidelines/Backlog.md"
  printf 'fun main() = Unit\n' > "$p/src/module/Foo.kt"
  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\nLOOP_GUIDELINE_DIR="guidelines"\nLOOP_EVIDENCE_ROUTE="warn"\n' > "$p/tools/loop/loop.conf"

  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §2a\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a route naming a section its document carries passes: $out"
  assert_contains "$out" "1 of 1 route line(s) resolved" "C6 counts the route it resolved"

  # The false pointer the item existed for: a § the document does not have was filed, reviewed and archived as a route.
  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §99\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "a § the document does not have is refused: $out"
  assert_contains "$out" "its sections are: §1 §2a" "the refusal names the sections the document carries"

  # The other heading shape: `## 1. The queue` carries no § in its own text, and it resolves too.
  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §1\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a route naming a dotted section resolves: $out"

  # A paragraph that quotes the form is prose about the line and not the line, and reading it as one would refuse
  # every change that documents its own convention.
  printf -- '- Related: §12 is settled\n- The report block carries `LOOP-ROUTE: guidelines/Backlog.md §99` and Phase A says where it goes\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a paragraph quoting the form is not a route line: $out"
  case "$out" in *"§99 does not resolve"*) fail "a quoted form was read as a route line: $out";; esac

  # The WARN arm: the first run after the rule lands works items whose reports were written before it, so the line
  # is owed from then on rather than demanded retroactively.
  printf -- '- Related: §12 is settled\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a report with no route line warns rather than failing: $out"
  assert_contains "$out" "WARN C6" "the missing route is the warning the first run reads"

  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\nLOOP_GUIDELINE_DIR="guidelines"\nLOOP_EVIDENCE_ROUTE="fail"\n' > "$p/tools/loop/loop.conf"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "the same report fails once the project reads the route as required: $out"
  assert_contains "$out" "FAIL C6 no LOOP-ROUTE" "the arm the project switches is the one the message names"
}

case_worktree_checksOutTheSubmoduleTheLoopConfigNames() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p d nested conf out
  p=$(new_project); d=$(scratch)
  nested="$d/nested"; mkdir -p "$nested"
  printf 'the vendored source\n' > "$nested/vendored.txt"
  git -C "$nested" init -q -b main >/dev/null 2>&1 || fail "could not create the nested repository"
  git -C "$nested" add -A >/dev/null 2>&1
  git -C "$nested" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm init >/dev/null 2>&1 ||
    fail "could not commit in the nested repository"
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest -c protocol.file.allow=always \
    submodule add -q "$nested" vendor/lib >/dev/null 2>&1 || fail "could not add the submodule"
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm "the submodule" >/dev/null 2>&1 ||
    fail "could not commit the submodule"
  # the loop's configuration decides which path is checked out: the copy names a path of its own, and the
  # test repository's `.gitmodules` declares exactly that path
  conf="$d/loop.conf"
  sed -e 's|^LOOP_SUBMODULE_PATH=.*|LOOP_SUBMODULE_PATH="vendor/lib"|' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # the fixture's submodule is a local path, which git refuses to clone without allowing the file protocol
  export GIT_ALLOW_PROTOCOL=file

  init_state "$p" 1 90
  out=$(run_worktree "$p" create --branch loop-test 2>&1) || fail "worktree create failed: $out"
  [ -s "$p/.pi/worktrees/loop/vendor/lib/vendored.txt" ] ||
    fail "the submodule the configuration names was not checked out: $out"
}

# A kept worktree is reused by switching it to the new base, and the switch moves the superproject's gitlink
# while the module's own worktree stays on the pin the previous branch recorded. The tree is dirty the moment it is
# switched: `start-item` refuses it, `run.sh` records the stop, and the run ends with no item the dirt can be
# attributed to (issue #309). The fresh path places the module it inherits nothing of
# (`worktree#checksOutTheSubmoduleTheLoopConfigNames`); the reused path owes the same placement for the module it
# does inherit.
case_worktree_checksOutTheNewPinWhenItReusesTheWorktree() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt old new out
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  # The previous branch's pin, which is the base the kept worktree is left on.
  git -C "$p/app/src/main/cpp/libosmscout" checkout -q "$SUB_FIRST"
  git -C "$p" commit -qam 'the pin the previous branch recorded' ||
    fail "could not commit the previous pin"
  old=$(git -C "$p" rev-parse HEAD)
  run_worktree "$p" create --base "$old" --branch loop-prev >/dev/null 2>&1 ||
    fail "the first worktree create failed"
  # The new base records the other commit, which is what the base moving a gitlink does.
  git -C "$p/app/src/main/cpp/libosmscout" checkout -q "$SUB_SECOND"
  git -C "$p" commit -qam 'the pin this base records' || fail "could not commit the new pin"
  new=$(git -C "$p" rev-parse HEAD)
  # The kept worktree is clean on the previous pin before it is reused — the state the run's pre-flight accepts.
  submodule_in_worktree "$wt" "$SUB_FIRST"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the fixture leaves the kept worktree clean on the previous pin"
  assert_eq "$SUB_SECOND" "$(git -C "$p" rev-parse "$new:app/src/main/cpp/libosmscout")" \
    "the fixture's two bases pin different commits"
  init_state "$p" 1 90
  out=$(run_worktree "$p" create --base "$new" --branch loop-next 2>&1) ||
    fail "the reused worktree was not created: $out"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the reused worktree is the tree the new base records"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "on the pin the new base records"
  # The refusal the run died on is `start-item`'s, over the tree `create` left behind (issue #309).
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "no item can start on the reused worktree: $out"
}

# The pin a base records may be a commit only the root tree's module holds — a bump landed before its submodule
# branch was pushed. The module inside a worktree is a clone of its own, with the project's URL, so the update ends
# in `upload-pack: not our ref`, the module stays on its old pin and the superproject reports that as dirt under no
# item: the whole run ends on it (measured 2026-10-28 — a run with 600 minutes of budget stopped after 69 seconds
# on `M app/src/main/cpp/libosmscout`). The placement fetches the pin from the root tree's module, which is a clone
# the worktree can read (measured 2026-10-28).
case_worktree_placesAPinOnlyTheRootCheckoutHolds() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt pin out
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  # A commit made in the root tree's module and never pushed: the module's origin is the fixture's own repository,
  # which does not carry it — the state a bump leaves behind when the parent commit lands first.
  printf 'a pin no remote carries\n' >> "$p/app/src/main/cpp/libosmscout/CMakeLists.txt"
  git -C "$p/app/src/main/cpp/libosmscout" -c user.email=selftest@example.invalid -c user.name=selftest \
    commit -qam 'the unpublished pin' >/dev/null 2>&1 || fail "could not commit the unpublished pin"
  pin=$(git -C "$p/app/src/main/cpp/libosmscout" rev-parse HEAD)
  git -C "$p" commit -qam 'the pin only this clone holds' >/dev/null 2>&1 || fail "could not record the pin"
  git -C "$d/sub" cat-file -e "$pin" 2>/dev/null && fail "the fixture's pin is on the module's origin after all"
  init_state "$p" 1 90
  out=$(run_worktree "$p" create --branch loop-test 2>&1) || fail "worktree create failed: $out"
  assert_contains "$out" "placed from the root checkout" "the placement says where the pin came from"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the worktree is clean after the placement"
  assert_eq "$pin" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" "on the pin the base records"
  return 0
}

case_worktree_oneBranchPerItemOffTheBase() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  init_state "$p" 2 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "the first item did not start: $out"
  assert_eq "fix/issue-21-demo" "$(git -C "$w" branch --show-current)" "the item's branch"

  # one writer per tree: the next item refuses while the first item's tree is dirty
  printf 'wip\n' > "$w/wip.txt"
  out=$(run_worktree "$p" start-item 22 other 2>&1); status=$?
  assert_eq "5" "$status" "a dirty tree refuses the next item"
  assert_contains "$out" "not clean" "the refusal says why"
  rm -f "$w/wip.txt"

  run_worktree "$p" start-item 22 other >/dev/null || fail "the second item did not start"
  [ -n "$(git -C "$p" branch --list 'fix/issue-22-other')" ] || fail "the second branch was not created"
  git -C "$p" merge-base --is-ancestor "$base" fix/issue-21-demo || fail "item 21 does not descend from the run's base"
  git -C "$p" merge-base --is-ancestor "$base" fix/issue-22-other || fail "item 22 does not descend from the run's base"
  return 0
}

case_worktree_reusesABranchThatCarriesNoWorkOfItsOwn() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  # the previous run left the branch behind with nothing committed on it, and the base has moved on: the
  # item must be workable again, or a blocked item could never be retried (issue #170)
  printf 'the next commit\n' > "$p/advanced.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm advanced >/dev/null 2>&1 || fail "could not advance the base"
  base=$(git -C "$p" rev-parse HEAD)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "a branch carrying no work was refused: $out"
  assert_contains "$out" "reused" "the run says the branch was reused"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts exactly at the new base"
}

# A branch that carries an archived change of its own is the one `start-item` must not overwrite: the change
# and whatever evidence it holds are an attempt's verdict, and only a finished change may be adopted — a blocked
# one (no green verification, or a reviewer's refusal in the change) is the owner's decision.
# The reuse is decided by patch identity too: a branch whose every commit the base carries by patch carries no
# work of its own, however it was landed, so the item starts instead of blocking for ever (#228).
case_worktree_reusesABranchWhoseWorkAlreadyLanded() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  landed_branch "$p" 21 demo >/dev/null
  base=$(git -C "$p" rev-parse main)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) ||
    fail "a branch whose work the base already carries was refused: $out"
  assert_contains "$out" "reused" "the run says the branch was reused"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts exactly at the base"
}

case_worktree_refusesABranchCarryingAPreviousAttempt() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  # the previous attempt archived its change and never verified it: that commit is the attempt's only record,
  # so starting over would throw the change away and the item is refused instead
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf 'the previous attempt\n' > "$w/attempt.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "5" "$status" "a branch that carries an archived change refuses the item"
  assert_contains "$out" "carries commits the base does not" "the refusal says why"
  assert_contains "$out" "the previous attempt" "and names the commit it would throw away"
  assert_eq "$(git -C "$w" rev-parse fix/issue-21-demo)" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "the branch is left where it was"
}

# A branch that carries commits and no archived change of its own is a *blocked* attempt: starting over throws
# nothing away, because the branch is renamed aside rather than deleted — so the item is worked instead of being
# parked on a decision nobody stated (#232). #230 was parked this way from 2026-10-21 and its fix stayed on the
# branch while `main` kept the defect.
case_worktree_setsAsideABlockedAttemptAndStartsFresh() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status attempt left_branch base
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  printf 'the blocked attempt\n' > "$w/attempt.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the blocked attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the blocked attempt"
  attempt=$(git -C "$w" rev-parse HEAD)
  base=$(run_state "$p" get run.base)

  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a blocked attempt's branch does not park the item: $out"
  assert_contains "$out" "set-aside:" "the run says what it did with the branch"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts at the run's base instead"
  left_branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$left_branch" ] || fail "the blocked attempt's branch was not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  assert_eq "$attempt" "$(git -C "$p" rev-parse "$left_branch")" \
    "the commits are kept under the name the run gives them"
  assert_eq "$base" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "and the item's own branch was recreated from the base"
}

# The same branch rule for the phase a bound cut (issue #788): a reviewer's refusal whose rework the run ended is
# nothing a person can answer, so the branch is set aside and the item is worked — never parked as a question the
# loop asked itself, which is the shape that refused the next run at the decision cap.
case_worktree_setsAsideAReworkCutBranchAndStartsFresh() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status base leftover
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-reworked/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/TEST-reworked.xml"
  printf 'The run announced review round 1 of this change before its reviewer started.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-requested.md"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-failed-round-1.md"
  printf 'The reviewer refused this change in review round 1, and the run ended the rework of that\nrefusal at a bound it records.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-rework-cut.md"
  printf 'the rework the bound ended\n' > "$w/reworked.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the reworked change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the reworked change"
  base=$(run_state "$p" get run.base)

  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a branch whose rework a bound ended does not park the item: $out"
  assert_contains "$out" "set-aside:" "the run says what it did with the branch"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts at the run's base instead"
  leftover=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$leftover" ] || fail "the cut rework's branch was not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  assert_eq "$base" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "and the item's own branch was recreated from the base"
}

# A branch the run set aside is a previous attempt's only copy, and what protects it is the reading every other
# branch gets — patch identity, never ancestry. Nothing enumerated the set-aside namespace, so a set-aside branch
# whose work had landed by hand stayed for ever: measured 2026-11-06, eight such branches of one to four commits
# each, and neither removal path named one of them (issue #803).
case_worktree_aSetAsideBranchWhosePatchesLandedIsRemoved() {
  # files: tools/loop/lib.sh tools/loop/worktree.sh tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p set_aside out
  p=$(new_project)
  landed_branch "$p" 21 demo >/dev/null || fail "could not land the attempt's patch"
  # the run's recorded base is the base the sweep reads: it is taken after the landing, so the patch the base
  # carries is the one this case is about (the sweep compares against the base the run recorded, not an older pin)
  init_state "$p" 1 90
  set_aside="loop/leftover/issue-21-demo-20260101T000000Z"
  git -C "$p" branch "$set_aside" fix/issue-21-demo >/dev/null 2>&1 || fail "could not set the attempt aside"

  out=$(run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove $set_aside" "a set-aside branch whose patches are in the base is swept"
  out=$(run_clean "$p" 2>&1) || fail "the cleanup report failed: $out"
  assert_contains "$out" "would remove $set_aside" "and the cleanup command names the same branch as removable"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null ||
    fail "a read-only run removed the set-aside branch"

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed $set_aside" "the sweep removes it with --apply"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null 2>&1 &&
    fail "the set-aside branch whose patches the base holds survived the sweep"
}

# The other half of the same reading: a set-aside branch whose patches the base does not have is the attempt's
# only copy, so both removal paths keep it — and name it, which is what nothing did before. The attempt's own
# branch is deleted here, so the set-aside ref is the only thing that reaches its commit.
case_worktree_aSetAsideBranchThatCarriesWorkIsNamedNotRemoved() {
  # files: tools/loop/lib.sh tools/loop/worktree.sh tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p set_aside out
  p=$(new_project)
  init_state "$p" 1 90
  git -C "$p" switch -c fix/issue-22-work >/dev/null 2>&1 || fail "could not create the attempt's branch"
  printf 'the blocked attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the blocked attempt (#22)" >/dev/null 2>&1 || fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  set_aside="loop/leftover/issue-22-work-20260101T000000Z"
  git -C "$p" branch "$set_aside" fix/issue-22-work >/dev/null 2>&1 || fail "could not set the attempt aside"
  git -C "$p" branch -D fix/issue-22-work >/dev/null 2>&1 || fail "could not drop the attempt's own branch"

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "kept $set_aside — carries work the base does not have" \
    "the sweep keeps a set-aside branch that carries work, and names why"
  out=$(run_clean "$p" --apply 2>&1) || fail "the cleanup failed: $out"
  assert_contains "$out" "kept $set_aside" "the cleanup command names it too"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null ||
    fail "a set-aside branch carrying unreviewed work was removed"
}

# `carried_change` asks which archived change the branch is *credited* with. A stale branch inherits the files
# another item's commits added, so counting every archive directory the base does not have credits the branch
# with work it never did — and the refusal then names a change that belongs to another issue. Measured on #230:
# its branch held #126's commit, and the adoption refusal named 2026-10-19-fix-i18n-gate-state-field-text
# (issue #232).
case_worktree_doesNotAdoptAChangeCreditedToAnotherIssue() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out status branch
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-23-a-blocked-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the blocked attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-foreign/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence/TEST-foreign.xml"
  printf 'another item\n' > "$p/foreign.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: another item's change (#99)" >/dev/null 2>&1 ||
    fail "could not commit the foreign change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" adopt-item 23 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a change credited to another issue does not make the branch adoptable"
  assert_contains "$out" "adds no single archived change of its own" "the refusal names what the branch lacks"
  assert_not_contains "$out" "fix-foreign" "and it names no change the branch did not add"
  [ ! -f "$p/foreign.txt" ] || fail "another item's change was merged onto the base"
}

# `tools/**` is the class the loop works most, and its gate is the shell suites: a green gate leaves the suite's
# console log, a `PASS <group>#<case>` line and the exit status, and no JUnit file a worker copies by hand. The
# verification record adoption reads was the JUnit shape alone, so such a branch read `archived-not-green` however
# green its gate was — measured 2026-11-21 on three branches one run left behind, each carrying one archived change
# and its `PASS` log, and the two branches of the same run that carried an XML read `adoptable` (issue #997). The
# `PASS` line is the suite's own case verdict and the line the gate derives its tally from, so a log carrying a suite's
# worth of them, and naming no failing case, is a measurement and not prose — one case's own log is not (issue #1036).
case_worktree_aShellSuiteLogIsAVerificationRecord() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p green red out state
  p=$(new_project)
  init_state "$p" 1 90
  green="fix/issue-24-the-shell-suites-green-log"
  red="fix/issue-25-a-red-shell-log"
  git -C "$p" switch -c "$green" >/dev/null 2>&1 || fail "could not create the finished attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/proposal.md"
  printf 'PASS gate#aStoppedStepIsNamedBeforeItsBound\nPASS gate#aStepOverItsBoundIsNamed\nPASS worktree#aShellSuiteLogIsAVerificationRecord\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence/green-case.log"
  # The change's own red proof sits beside its green log, so the state can be read for naming what it accepted
  # (issue #1036: it printed the directory's whole list, red proofs beside the green one).
  printf 'FAIL worktree#theCaseThatStillFails\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence/red-proof.log"
  printf 'the shell suite change\n' > "$p/shell-suite-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the shell suites' change (#24)" >/dev/null 2>&1 ||
    fail "could not commit the shell suite change"
  git -C "$p" switch -c "$red" main >/dev/null 2>&1 || fail "could not create the red attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/proposal.md"
  printf 'FAIL gate#theCaseThatStillFails\n' \
    > "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/evidence/red-on-HEAD.log"
  printf 'the red change\n' > "$p/red-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a red suite log (#25)" >/dev/null 2>&1 || fail "could not commit the red change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" branch-state 24 "$green" 2>&1)
  state=$(printf '%s\n' "$out" | cut -f1)
  assert_eq "adoptable" "$state" "a branch whose green proof is the suite's own PASS log is adoptable: $out"
  assert_contains "$out" "green-case.log" "and the state names the log it read as the verification"
  assert_eq "green-case.log" "$(printf '%s\n' "$out" | cut -f3)" \
    "and it names the record it accepted alone, not the red proof beside it"

  # A log that names a failing case is the red proof and not a verification — the refusal a red-only XML earns
  # stays exactly where it was.
  assert_eq "archived-not-green" "$(run_worktree "$p" branch-state 25 "$red" 2>/dev/null | cut -f1)" \
    "a log carrying a failing case's line is not a verification record"

  out=$(run_worktree "$p" adopt-item 24 "$green" 2>&1) || fail "the adoption of the shell-suite branch failed: $out"
  assert_contains "$out" "· evidence green-case.log" "the adoption names the record it accepted alone: $out"
  [ -f "$p/shell-suite-fix.txt" ] || fail "the adopted change never landed on the base"
  return 0
}

# A suite log is the verification because it carries the suites the change touches; one case's own log is the other half
# of a red proof — the case the blocked attempt's focused run happened to pass beside the gate that refused the change.
# The `.log` arm accepted any such file, so a branch whose own gate read `failures=1` was adopted on the strength of the
# one case its run had passed (issue #1036, measured on #1006's branch: nine evidence files, three one-line logs
# accepted, `gate-red-policy-case.log` and `red-on-HEAD.log` beside them, and its tail reading `LOOP-VERDICT: blocked`).
case_worktree_aSingleCasesLogIsNotTheChangesGate() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p branch out status
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-26-a-single-cases-log"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the finished attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/proposal.md"
  printf 'PASS policy#aRangeReadOfATrackedFileIsRefusedAndALogIsNot\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/green-policy-case.log"
  printf 'FAIL policy#theTrackedReadIsRefused\nFAIL policy#aLogIsRead\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/gate-red-policy-case.log"
  printf 'FAIL policy#theTrackedReadIsRefused\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/red-on-HEAD.log"
  printf 'the single-case change\n' > "$p/single-case-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a single case's log (#26)" >/dev/null 2>&1 || fail "could not commit the change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" branch-state 26 "$branch" 2>&1)
  assert_eq "archived-not-green" "$(printf '%s\n' "$out" | cut -f1)" \
    "one case's own log is not the change's verification: $out"
  assert_eq "" "$(printf '%s\n' "$out" | cut -f3)" "and the state names no record as the verification"

  out=$(run_worktree "$p" adopt-item 26 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "the branch is not adopted on one case's log: $out"
  [ ! -f "$p/single-case-fix.txt" ] || fail "the branch was merged on one case's log"
}

case_worktree_theGatesTallyTravelsWithTheChangeItMeasured() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p w tally out gated blocked answered
  p=$(new_project); w="$p/.pi/worktrees/loop"; tally="$w/app/build/test-results/loop-gate"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  gated="openspec/changes/archive/2026-01-01-fix-the-gate-tally-travels"
  blocked="openspec/changes/archive/2026-01-02-fix-the-gate-that-did-not-pass"
  answered="openspec/changes/archive/2026-01-03-fix-a-change-that-answers-for-its-own-gate"
  red='<testsuite name="red-on-HEAD" tests="3" failures="1" errors="0"></testsuite>'

  # The item the gate measured and passed, whose worker copied nothing: the tally sits in the build output that git
  # ignores and that the next item's start clears, so the change's evidence held the red record and no green one.
  run_worktree "$p" start-item 21 the-gate-tally-travels >/dev/null || fail "the first item did not start"
  mkdir -p "$w/$gated/evidence" "$tally"
  printf 'archived\n' > "$w/$gated/proposal.md"
  printf '%s\n' "$red" > "$w/$gated/evidence/red-on-HEAD.xml"
  printf '<testsuite name="loop-selftest" tests="543" failures="0" errors="0"></testsuite>\n' \
    > "$tally/demo_suite.sh.xml"
  printf 'LOOP-GATE-STEP: the-demo-suite — green\nLOOP-GATE: tests=543 failures=0 errors=0 (/)\n' \
    > "$tally/gate.log"
  printf 'the fix\n' > "$w/gate-tally-fix.txt"
  out=$(run_worktree "$p" end-item 21 the-gate-tally-travels 2>&1) || fail "end-item of the gated item failed: $out"
  [ -f "$w/$gated/evidence/demo_suite.sh.xml" ] ||
    fail "the gate's tally did not travel with the change it measured: $(ls "$w/$gated/evidence")"
  [ -f "$w/$gated/evidence/gate.log" ] || fail "the gate's own log did not travel with the change"
  [ -f "$w/$gated/evidence/red-on-HEAD.xml" ] || fail "the red record the worker wrote was replaced"
  out=$(run_worktree "$p" branch-state 21 fix/issue-21-the-gate-tally-travels 2>&1)
  assert_eq "adoptable" "$(printf '%s\n' "$out" | cut -f1)" \
    "a change whose evidence carries the gate's own tally reads as verified: $out"
  assert_contains "$out" "demo_suite.sh.xml" "and the state names the tally it read"

  # A gate that did not pass carries its verdict, and nothing else (issue #1035): the run that ended on it is why this
  # branch must not be adopted, so the tally travels as `gate-red.log` — the verdict alone, never a step's log or XML,
  # which `verification_record_green` would read as a measurement the blocked run never took.
  run_worktree "$p" start-item 22 the-gate-that-did-not-pass >/dev/null || fail "the second item did not start"
  mkdir -p "$w/$blocked/evidence"
  printf 'archived\n' > "$w/$blocked/proposal.md"
  printf '%s\n' "$red" > "$w/$blocked/evidence/red-on-HEAD.xml"
  printf '<testsuite name="loop-selftest" tests="543" failures="1" errors="0"></testsuite>\n' \
    > "$tally/demo_suite.sh.xml"
  printf 'LOOP-GATE-STEP: demo_suite — red\nLOOP-GATE: tests=543 failures=1 errors=0 (/)\n' > "$tally/gate.log"
  out=$(run_worktree "$p" end-item 22 the-gate-that-did-not-pass 2>&1) || fail "end-item of the blocked item failed: $out"
  [ -f "$w/$blocked/evidence/gate-red.log" ] ||
    fail "the red tally did not travel with the change it blocked: $(ls "$w/$blocked/evidence")"
  assert_contains "$(< "$w/$blocked/evidence/gate-red.log")" 'LOOP-GATE: tests=543 failures=1 errors=0' \
    "the record carries the gate's own tally line"
  assert_not_contains "$(< "$w/$blocked/evidence/gate-red.log")" 'PASS ' \
    "and nothing it carries can read as a verification"
  [ ! -e "$w/$blocked/evidence/demo_suite.sh.xml" ] ||
    fail "a step's XML travelled with the red gate: $(ls "$w/$blocked/evidence")"
  out=$(run_worktree "$p" branch-state 22 fix/issue-22-the-gate-that-did-not-pass 2>&1)
  assert_eq "gate-red" "$(printf '%s\n' "$out" | cut -f1)" \
    "a branch whose gate did not pass states that, not that it is unverified: $out"
  assert_contains "$out" "gate-red.log" "and the state names the record it read"

  # A change that already answers for its own gate is left exactly as it stands: the convention every worker followed
  # before this was enforced does not become two copies of one tally.
  run_worktree "$p" start-item 23 a-change-that-answers-for-its-own-gate >/dev/null || fail "the third item did not start"
  mkdir -p "$w/$answered/evidence"
  printf 'archived\n' > "$w/$answered/proposal.md"
  printf '<testsuite name="the-cases-own" tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$w/$answered/evidence/TEST-the-cases-own.xml"
  printf 'LOOP-GATE: tests=543 failures=0 errors=0 (/)\n' > "$tally/gate.log"
  out=$(run_worktree "$p" end-item 23 a-change-that-answers-for-its-own-gate 2>&1) ||
    fail "end-item of the answered item failed: $out"
  [ ! -e "$w/$answered/evidence/demo_suite.sh.xml" ] ||
    fail "a change that answers for its own gate had the gate's tally written beside it"
  [ -f "$w/$answered/evidence/TEST-the-cases-own.xml" ] || fail "the change's own record was removed"
  return 0
}

# The item a run blocked is its owner's, and the branch that run left must not be adopted by the next one (#1035).
# The verdict is a line in the run's own tail report, under the item's own directory — machine-local — so `end-item`
# carries it onto the branch as the archived change's `evidence/gate-red.log`, and the state reads that record before it
# asks whether the change is verified: a blocked attempt's evidence holds the logs its focused runs made, and a green
# one among them is exactly what made the branch adoptable.
case_worktree_aBranchWhoseRunEndedBlockedIsNotAdoptable() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p w tally change out status
  p=$(new_project); w="$p/.pi/worktrees/loop"; tally="$w/app/build/test-results/loop-gate"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  change="openspec/changes/archive/2026-01-05-fix-a-blocked-item"
  run_worktree "$p" start-item 31 a-blocked-item >/dev/null || fail "the blocked item did not start"
  mkdir -p "$w/$change/evidence" "$tally"
  printf 'archived\n' > "$w/$change/proposal.md"
  printf 'PASS worktree#theCaseTheWorkerRan\n' > "$w/$change/evidence/green-one-case.log"
  printf 'LOOP-GATE-STEP: loop-selftest.sh — red\nLOOP-GATE: tests=1261 failures=1 errors=0 (/)\n' > "$tally/gate.log"
  printf 'the fix\n' > "$w/blocked-fix.txt"
  out=$(run_worktree "$p" end-item 31 a-blocked-item 2>&1) || fail "end-item of the blocked item failed: $out"
  out=$(run_worktree "$p" branch-state 31 fix/issue-31-a-blocked-item 2>&1)
  assert_eq "gate-red" "$(printf '%s\n' "$out" | cut -f1)" \
    "the branch whose run ended on a red gate states that, not adoptable: $out"
  assert_contains "$out" "gate-red.log" "and the state names the record it read"
  [ -f "$w/$change/evidence/gate-red.log" ] ||
    fail "the blocked run's verdict did not travel with its change: $(ls "$w/$change/evidence")"
  out=$(run_worktree "$p" adopt-item 31 fix/issue-31-a-blocked-item 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose run ended on a red gate is not adopted"
  assert_contains "$out" "ended on a red gate" \
    "the refusal names the red gate rather than a missing verification"
  [ ! -f "$p/blocked-fix.txt" ] || fail "the blocked attempt's change was merged onto the base"
  return 0
}

case_worktree_refusesWhenMainAdvanced() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 2 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"

  git -C "$p" commit --allow-empty -qm "a change landed on main while the run was open"
  tip=$(git -C "$p" rev-parse --short main)
  out=$(run_worktree "$p" start-item 22 other 2>&1); status=$?
  assert_eq "5" "$status" "a stale base refuses the next item"
  assert_contains "$out" "base moved" "the refusal names the condition"
  assert_contains "$out" "${base:0:12}" "it names the run's base commit"
  assert_contains "$out" "$tip" "it names the commit main has advanced to"
  return 0
}

case_worktree_keepsByDefaultAndRemovesOnRequest() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  [ -d "$p/.pi/worktrees/loop" ] || fail "the worktree was removed although nothing asked for it"
  run_one_item "$p" "$d" --clean-worktree >/dev/null || fail "the second run failed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "the worktree survived --clean-worktree"
  # The check is the worktree git lists, not the substring: the loop runs its own suite from
  # `.pi/worktrees/loop`, so every scratch project's path contains `worktrees/loop` and the old match failed on
  # the run's own root rather than on a leftover entry (measured 2026-10-21, issue #229 — reproduced on HEAD at
  # a copy whose path held that segment, green at one whose path did not).
  if git -C "$p" worktree list --porcelain | grep -qxF "worktree $p/.pi/worktrees/loop"; then
    fail "git still lists the worktree that was removed"
  fi
  return 0
}

# A kept worktree is the next run's warm *checkout* — the sources and the git state — and not a warm
# *build* (issue #210): the run removes the module build directories the project records
# (`LOOP_WORKTREE_SCRATCH_PATHS`) when it keeps the tree. Measured 2026-10-20: the kept worktree was 3.2 GB,
# of which `app/build` alone was 1.9 GB, and nothing removed it. The removal is confined to the tree: a
# recorded path that is a symlink out of it is left exactly where it is, and so is everything git holds.
case_worktree_keepsSourcesNotBuildOutput() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p w outside out bytes branch
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  outside="$d/outside"; mkdir -p "$outside"
  printf 'the file outside the tree\n' > "$outside/keep.txt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The child builds: one recorded build directory with real bytes, and one recorded path that is a symlink
  # out of the tree. Both are gitignored, so the run's own `git add -A` does not stage them either.
  cat > "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence app/build/test-results/loop-gate
    printf 'archived\\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf '<testsuite tests="1" failures="0"></testsuite>\\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf '<testsuite tests="1" failures="0"></testsuite>\\n' > app/build/test-results/loop-gate/TEST-demo.xml
    head -c 102400 /dev/zero > app/build/blobs.bin
    mkdir -p core
    ln -s "$outside" core/build
    printf 'the fix\\n' > demo-fix.txt
    ;;
esac
ACTION

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  [ -d "$w" ] || fail "the worktree was not kept"
  [ ! -e "$w/app/build" ] || fail "the kept worktree still carries its build output: $(du -sh "$w/app/build" | cut -f1)"
  [ -f "$w/demo-fix.txt" ] || fail "the kept worktree lost the change's source file"
  [ -L "$w/core/build" ] || fail "a recorded path that is a symlink was removed from the kept worktree"
  [ -f "$outside/keep.txt" ] || fail "the removal followed the symlink out of the worktree"
  assert_eq "" "$(git -C "$w" status --porcelain)" "the kept worktree is clean, its git state untouched"
  branch=$(cat "$w/.pi/loop-branch")
  # The branch the run committed on is gone once the run merged it — the work is in the base — and the kept
  # worktree still holds the commit it carried.
  [ -z "$(git -C "$p" branch --list "$branch")" ] || fail "the run's branch $branch is still there"
  assert_eq "$(git -C "$p" rev-parse main)" "$(git -C "$w" rev-parse HEAD)" \
    "the kept worktree still holds the item's commit"
  bytes=$(printf '%s\n' "$out" | sed -n 's/.*removed from the kept worktree: \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$bytes" ] || fail "the run does not say how much build output it removed: $out"
  [ "$bytes" -ge 102400 ] || fail "the run reports $bytes B removed, fewer than the 102400 B the child built"
}

case_worktree_noPushWithoutTheFlag() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p trace hits
  # The engine's scripts, not this suite's own test code: the suite lives under `tools/loop/tests/` and names
  # every word it looks for here, so the directory is excluded rather than the word.
  hits=$(grep -rn 'gh pr create' "$LOOP_PROJECT_ROOT/tools/loop/" --exclude-dir=tests || true)
  [ -z "$hits" ] || fail "the loop opens a change request: $hits"
  assert_eq "1" "$(grep -c 'push_branch()' "$LOOP_ENGINE/leftovers.sh")" "the push is one named call"
  assert_eq "1" "$(grep -c 'push_branch "' "$LOOP_ENGINE/run.sh")" \
    "and one call site: the loop over the two refs a run asked to publish leaves (issue #1027)"
  assert_contains "$(grep -B2 'push_branch "' "$LOOP_ENGINE/run.sh")" 'push" = yes' "the call site is guarded by the flag"
  assert_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'fix/issue-$issue-$slug' \
    "the item's branch is one ref it publishes"
  assert_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'loop_base_ref' \
    "and the base it landed on is the other"

  # A default run does not push: git's own trace is the log (git is never stubbed — D13).
  d=$(scratch); p=$(new_project)
  trace="$d/git.trace"
  export GIT_TRACE="$trace"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  [ -s "$trace" ] || fail "git was not traced, so the case would prove nothing"
  assert_eq "0" "$(grep -c 'git push' "$trace" || true)" "a run that was not asked to publish does not push"
}

# The push runs after the item is done, and a closed item's branch is gone by then: the run merged it and the
# release deleted it. `git push origin fix/issue-N-…` with no such local ref fails with `src refspec … does not
# match any`, so a run asked to publish printed git's two error lines for the branch it had removed itself
# (measured 2026-10-23 on #277, in a run that read green everywhere else). The flag publishes what still exists;
# a merged and released branch is a named skip.
case_worktree_pushSkipsABranchItAlreadyMerged() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that answers: without one, a push of a branch that *does* exist would fail as well, and the case
  # could not tell the skip from a remote that is not there.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the reviewed item is closed"
  branch=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  assert_contains "$(cat "$out")" "nothing to publish for $branch" \
    "a branch the run merged and released is a named skip, not git's refspec error"
  assert_not_contains "$(cat "$out")" "does not match any" "the run never hands git a refspec it deleted"
  assert_eq "" "$(git -C "$origin" for-each-ref "refs/heads/$branch")" \
    "the remote carries no branch of a closed item"
}

# A landing merges into the **project tree's local base** (`tools/loop/worktree.sh:772`), and the run's only push
# published the item's branch, so `--push yes` left `main` local while `origin/main` stood where a person's last push
# left it: measured 2026-11-22, 29 commits over six hours that CI's `Build Debug APK` never compiled, and the
# `broken-main` sensor read that remote failure back as today's condition (#1011, and #986 before it). The fixture is
# the remote those landings left behind: a bare remote whose base stands at the commit the run starts from.
case_worktree_publishesTheBaseItLandedOn() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out before landed d2 p2 origin2 out2
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base where a person left it"
  before=$(git -C "$origin" rev-parse refs/heads/main)
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  landed=$(git -C "$p" rev-parse main)
  [ "$landed" != "$before" ] || fail "the run landed nothing, so the case would prove nothing: $(cat "$out")"
  assert_eq "$landed" "$(git -C "$origin" rev-parse refs/heads/main)" \
    "a run asked to publish leaves the remote's base carrying its last landing, not where a person left it"

  # A base publish that does not succeed is one line naming the base and where its commits stayed, and it is not
  # retried: the arm is the same function's `publish-failed`, reached with a remote whose own hook refuses the push.
  d2=$(scratch); p2=$(new_project); origin2="$d2/origin.git"
  git init -q --bare "$origin2" >/dev/null 2>&1 || fail "could not create the refusing remote"
  printf '#!/bin/sh\nexit 1\n' > "$origin2/hooks/pre-receive" || fail "could not write the refusing hook"
  chmod +x "$origin2/hooks/pre-receive" || fail "could not make the hook executable"
  git -C "$p2" remote add origin "$origin2" >/dev/null 2>&1 || fail "could not add the refusing remote"
  out2="$d2/run.txt"
  run_one_item "$p2" "$d2" --review on --push yes >"$out2" 2>&1 || fail "the second run itself failed: $(cat "$out2")"
  assert_contains "$(cat "$out2")" "the push of main failed" \
    "a base publish that fails names the branch it could not publish"
  assert_contains "$(cat "$out2")" "its commits stay in the run tree, not on the remote" \
    "and says where the commits stayed"
  assert_eq "1" "$(grep -c 'the push of main failed' "$out2")" "the failed base publish is not retried"
}

# A publish the remote refused was one stderr event nothing read (issue #1027): `push_branch` ended on its
# `publish-failed` arm with a success status, `run.sh` read nothing back, and the item was closed on a head no remote
# carried while the report called its branch removable. The refusal is read at the call site, written beside the
# landing's sha and printed where the leftovers are named — so a reader comparing a closure's sha with the remote has
# the sentence that explains the difference.
case_worktree_aRejectedPushIsRecordedOnTheItem() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/state.sh tools/loop/report.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out sf issue before
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that refuses every push is the state the item was filed on: two refused pushes in a run that closed
  # normally, one of them the base itself.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the refusing remote"
  printf '#!/bin/sh\nexit 1\n' > "$origin/hooks/pre-receive" || fail "could not write the refusing hook"
  chmod +x "$origin/hooks/pre-receive" || fail "could not make the hook executable"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the refusing remote"
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  sf=$(state_file "$p")
  assert_eq 1 "$(jq -r '[.run.publishRefused[]? | select(.branch == "main")] | length' "$sf")" \
    "the base a refusal kept off the remote is recorded on the run"
  assert_eq "$(git -C "$p" rev-parse main)" \
    "$(jq -r '.run.publishRefused[] | select(.branch == "main") | .sha // ""' "$sf")" \
    "the record carries the local head the push tried to publish"
  assert_eq "" "$(jq -r '.run.publishRefused[] | select(.branch == "main") | .remote // ""' "$sf")" \
    "and the remote names nothing instead, because it never carried the branch"
  assert_contains "$(run_report "$p")" "publish refused: 1 — main (local " \
    "the report names the refused publish and counts it"

  # The item's own branch is not reachable this way: the run merges it, the release deletes it, and the push of a
  # branch that no longer exists is the skip the case above pins. The verb is what carries a refused item branch,
  # so the write is taken from a state that still carries the item.
  issue=$(jq -r '.items[0].issue' "$sf")
  before=$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")
  run_state "$p" publish-refused "$issue" --branch "fix/issue-$issue-demo" --sha deadbeef --remote cafe1234 >/dev/null \
    || fail "the item's refusal could not be recorded"
  assert_eq "$((before + 1))" "$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")" \
    "a refused publish lands on the item, beside the landing's sha"
  assert_contains "$(run_report "$p")" "fix/issue-$issue-demo (local deadbeef, remote cafe1234)" \
    "and the report names the branch the remote does not carry"
  assert_contains "$(run_report "$p")" "publish refused: 2 — " "the count names both refusals"
  run_state "$p" publish-refused "$issue" --branch "fix/issue-$issue-demo" --sha deadbeef >/dev/null \
    || fail "the second refusal of one branch was refused"
  assert_eq "$((before + 1))" "$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")" \
    "a branch refused twice is one entry"
  run_state "$p" publish-refused 999999 --branch dead-beef >/dev/null 2>&1
  assert_eq 5 "$?" "a refusal for an item the record does not carry is refused rather than written nowhere"
}

# A refusal a later round did not repeat is not the branch's verdict (issue #975). The sweep read the branch for
# *any* `review-failed-round-*.md`, which was sound while only a last-round refusal was written: with every round's
# answer recorded, a branch that refused round 1 and passed round 2 would be kept for ever and named refused,
# though the base carries its work and the branch's own last answer says it passed.
case_worktree_aRepairedRefusalDoesNotKeepALandedBranch() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p branch out
  p=$(new_project)
  branch="fix/issue-21-a-repaired-refusal"
  git -C "$p" checkout -q -b "$branch" || fail "could not create the repaired attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-repaired/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/TEST-repaired.xml"
  printf 'The run announced review round 1 of this change before its reviewer started.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-round-1-requested.md"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-failed-round-1.md"
  printf 'The reviewer passed this change in review round 2.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-round-2-passed.md"
  printf 'the repaired work\n' > "$p/repaired-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "review: fix-repaired round 2 passed (#21)" >/dev/null 2>&1 ||
    fail "could not commit the repaired round"
  git -C "$p" checkout -q main || fail "could not return to the base"
  # The work landed by hand, as a fresh commit: the branch is landed by what it changed, not by where it points.
  git -C "$p" merge -q --squash "$branch" >/dev/null 2>&1 || fail "could not land the repaired change"
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "fix: the repaired work (#21)" >/dev/null 2>&1 || fail "could not commit the landing"
  # The run's recorded base is the base the sweep reads, so it is taken **after** the landing: the branch is landed
  # by what the base carries, and a base recorded before the landing would answer about a tree that never held it.
  init_state "$p" 1 90

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed $branch" \
    "a branch the base carries is swept, whatever it refused on the way to passing"
  assert_not_contains "$out" "kept $branch — the reviewer refused it" \
    "and a refusal the branch's last round did not repeat is not read as its verdict"
}

case_worktree_refusesABranchWhoseReviewFailed() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A branch that carries one archived change and a green verification is adoptable by every input the run
  # checked before #185 — and one the reviewer refused looks exactly the same from the outside. The verdict
  # therefore travels inside the change's own evidence directory, and adoption reads it there.
  local p w out status branch
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  branch="fix/issue-21-a-refused-change"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the refused attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-refused/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/TEST-refused.xml"
  printf 'the refused change\n' > "$p/refused-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the refused change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the refused change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  # The reviewer refused round 2 of exactly this change. What the run writes on the branch is what a later
  # run reads (`run#recordsAFailedReviewOnTheBranch` covers the writing); here the file is placed on the
  # branch the way the run's own commit leaves it.
  git -C "$p" switch -q "$branch" >/dev/null 2>&1 || fail "could not switch to the attempt's branch"
  printf 'The reviewer refused this change in review round 2.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/review-failed-round-2.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "review: refused in round 2" >/dev/null 2>&1 ||
    fail "could not commit the verdict"
  git -C "$p" switch -q main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose review was refused is not adopted"
  assert_contains "$out" "the reviewer refused" "the refusal says why"
  assert_contains "$out" "round 2" "and names the round the verdict came from"
  [ ! -f "$p/refused-fix.txt" ] || fail "the refused change was merged onto the base anyway"
}

# A round the reviewer *never answered* looks exactly like a round that passed, from outside: the run writes a
# verdict on the branch only when the reviewer refuses, so a reviewer killed mid-answer leaves no trace at all.
# Measured 2026-10-22: the round-2 reviewer of item #249 was killed, its report was 0 bytes, the next run read the
# branch as a finished attempt, merged it into `main` and closed the item — although no reviewer had graded the
# change (issue #262). The round is therefore announced on the branch *before* the reviewer starts, so an answer
# that never arrives is a fact a later run reads: the branch is not adopted, and its silence is the owner's.
case_worktree_refusesABranchWhoseReviewRoundNeverAnswered() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out status branch state
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-24-an-unanswered-round"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the unanswered attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/TEST-unanswered.xml"
  # Round 1 answered, round 2 was announced and its reviewer never wrote a word: a previous answer does not
  # license the round after it, which is exactly the shape #249's branch had.
  printf 'The reviewer passed this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/review-round-1-passed.md"
  printf 'Review round 2 of this change was announced.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/review-round-2-requested.md"
  printf 'the change nobody graded\n' > "$p/unanswered-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the unanswered change (#24)" >/dev/null 2>&1 ||
    fail "could not commit the unanswered change"
  git -C "$p" switch -q main >/dev/null 2>&1 || fail "could not return to the base"

  state=$(run_worktree "$p" branch-state 24 "$branch" 2>&1 | cut -f1)
  assert_eq "review-unanswered" "$state" "the branch states that its last review round never answered"
  out=$(run_worktree "$p" adopt-item 24 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose last review round never answered is not adopted"
  assert_contains "$out" "never answered" "the refusal says why"
  assert_contains "$out" "round 2" "and names the round that stayed silent"
  [ ! -f "$p/unanswered-fix.txt" ] || fail "the unanswered change was merged onto the base anyway"
}


case_labels_verdictToLabelMatrix() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)

  check_labels() { # check_labels <verdict> <expected added> <expected removed>
    local verdict="$1" want_add="$2" want_remove="$3" log="$d/gh-$1.log"
    : > "$log"; export GH_STUB_RECORD="$log"
    out=$(run_labels "$p" "$verdict" 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
    status=$?
    [ "$status" -eq 0 ] || fail "$verdict: labels.sh exited $status: $out"
    local got_add got_remove
    got_add=$(grep 'issue edit' "$log" | grep -o -- '--add-label [a-z/-]*' | sed 's/--add-label //' | sort | paste -sd' ' -)
    got_remove=$(grep 'issue edit' "$log" | grep -o -- '--remove-label [a-z/-]*' | sed 's/--remove-label //' | sort | paste -sd' ' -)
    assert_eq "$want_add" "$got_add" "$verdict: the labels it adds"
    assert_eq "$want_remove" "$got_remove" "$verdict: the labels it removes"
  }

  # The fixture item carries `status/open`, and a verdict that sets a state replaces it: the matrix names the
  # displaced label, so a verdict that only ever added one would leave two states on the item and fail here.
  check_labels pick "agent/in-progress" ""
  check_labels unpick "" "agent/in-progress"
  # The three the profile's `roles.shapingVerdicts` names also take the shaping label (capability `shaping-inbox`),
  # in the same write. `needs-diagnosis` is not one of them (#738): it states a question, so it keeps the decision
  # label and writes no shaping label.
  check_labels unspecifiable "agent/needs-shaping status/on-hold" "status/open"
  check_labels too-wide "agent/needs-shaping status/on-hold" "status/open"
  check_labels not-spec-shaped "agent/needs-shaping status/on-hold" "status/open"
  check_labels needs-target "status/on-hold" "status/open"
  check_labels needs-device "agent/needs-device status/on-hold" "status/open"
  check_labels needs-decision "agent/needs-decision status/on-hold" "status/open"
  check_labels needs-diagnosis "agent/needs-decision status/on-hold" "status/open"

  # `stale` left the vocabulary with issue #682: the run escalates that skip instead of parking it, so the
  # label writer must refuse it rather than write a hold nobody can answer — an unrefused verdict is a row
  # that parks an item for good.
  log="$d/gh-stale.log"; : > "$log"; export GH_STUB_RECORD="$log"
  out=$(run_labels "$p" stale 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "2" "$status" "a stale verdict is refused as unknown: $out"
  assert_eq "0" "$(grep -c 'issue' "$log" || true)" "and the refusal writes nothing"

  log="$d/gh-close.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "close failed"
  out=$(cat "$log")
  assert_contains "$out" "--remove-label agent/in-progress" "close takes the in-progress label off"
  assert_contains "$out" "--add-label status/fixed-by" "close marks the item as fixed"
  assert_contains "$out" "--remove-label status/open" "and replaces the state the item carried"
  assert_eq "1" "$(grep -c 'issue comment' "$log")" "exactly one evidence comment"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "the item is closed"
}

case_labels_holdCarriesItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-hold.log"; : > "$log"; export GH_STUB_RECORD="$log"

  # A hold states no question, so it needs no decision label — but it needs its reason on the item (#192).
  # `stale` is not a hold any more (issue #682: the run escalates it instead), so the case names one that is.
  out=$(run_labels "$p" unspecifiable 21 2>&1); status=$?
  assert_eq "2" "$status" "a hold without a reason is refused as usage: $out"
  [ ! -s "$log" ] || fail "a refused hold wrote something: $(cat "$log")"

  run_labels "$p" unspecifiable 21 --reason "the cited path no longer exists" --evidence "base abc123, the tree" >/dev/null 2>&1 ||
    fail "a hold with reason and evidence failed"
  assert_eq "1" "$(grep -c 'issue comment' "$log" || true)" "exactly one comment carries the reason"
  assert_contains "$(cat "$log")" "the cited path no longer exists" "the comment names the reason"
  assert_contains "$(cat "$log")" "status/on-hold" "the state is still written"
  assert_eq "0" "$(grep -c 'needs-decision' "$log" || true)" "and no decision label is added for a hold"
  assert_eq "0" "$(grep -c 'issue close' "$log" || true)" "the item stays open"
}

case_labels_trapRemovesInProgressOnSignal() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first waited
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The case sends SIGTERM, not SIGINT: a non-interactive shell starts background jobs with SIGINT and
  # SIGQUIT ignored (POSIX), so a SIGINT to this job would be silently dropped and the case would prove
  # nothing. The run traps both signals identically, and the structural half of this case asserts the
  # SIGINT trap exists.
  assert_contains "$(grep -n 'INT' "$LOOP_ENGINE/run.sh" | grep -c 'on_signal')" "1" "the run traps SIGINT as well"
  block="$d/fifo"; mkfifo "$block"; export PI_STUB_WAIT="$block"
  # `--review off`: PI_STUB_WAIT blocks every child started while it is set, and this case needs one.
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/run.log" 2>&1 &
  first=$!
  # The fifo is held **read-write** before anything can end the child (issue #259). The stub opens it for reading
  # only after it has written `$block.ready`, and the run's own trap ends the child within a twentieth of a second
  # of the signal — the poll that waits for the child is a fraction of a second now, so the child is gone long
  # before this case's own `sleep 0.2`. A release that opened the fifo for writing afterwards waited for a reader
  # that no longer existed, and the case hung the suite, and the gate behind it, for ever. `<>` opens a fifo
  # without a partner and never blocks, and the one line written through it is what a child still waiting reads.
  exec 8<> "$block"
  waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' >&8; wait "$first"; fail "the run never reached its child"; }

  kill -TERM "$first"
  sleep 0.2
  printf '\n' >&8
  wait "$first"
  unset PI_STUB_WAIT
  exec 8>&-

  assert_eq "1" "$(grep -c 'remove-label agent/in-progress' "$GH_STUB_RECORD" || true)" \
    "the interrupted item's in-progress label is removed exactly once"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the interrupted item is recorded blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "interrupted" "the reason is recorded"
  [ ! -d "$p/.pi/issue-loop/lock" ] || fail "the lock was left behind by the interrupted run"
  return 0
}

case_labels_neverWritesReservedLabel() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local hits count p out status
  # The engine's scripts, not this suite's test code: a fixture issue carries the label because that is what a
  # fixture *is* (an expectation), and the suite itself names the label. No code path of the loop can write it.
  hits=$(grep -rn 'agent/eligible' "$LOOP_PROJECT_ROOT/tools/loop/" --exclude-dir=tests --exclude='*.md' || true)
  count=$(printf '%s\n' "$hits" | grep -c . || true)
  assert_eq "1" "$count" "the authorisation label appears exactly once in the loop's scripts"
  assert_contains "$hits" 'LOOP_AUTHORISATION_LABEL' "and it is the read-side constant, not a write"
  assert_eq "0" "$(grep -rn 'eligible' "$LOOP_ENGINE/labels.sh" | grep -c 'add_labels=\|remove_labels=' || true)" \
    "no transition can produce the authorisation label"

  # and the tooling refuses it on every path, including the removal path the loop now uses
  p=$(new_project)
  core_ensure
  out=$( cd "$p" && bash "$LOOP_ISSUES_ENGINE/update.sh" 21 --remove-label agent/eligible 2>&1 ); status=$?
  assert_eq "3" "$status" "the tooling refuses to remove the reserved label"
  assert_contains "$out" "label-reserved" "with the reserved-label reason"
}

case_labels_writesOnlyBetweenChildren() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p before after n i b a
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  before=$(grep '^state-before:' "$PI_STUB_LOG" | awk '{print $2}')
  after=$(grep '^state-after:' "$PI_STUB_LOG" | awk '{print $2}')
  n=$(printf '%s\n' "$before" | grep -c . || true)
  [ "$n" -ge 2 ] || fail "the run did not start both children"
  i=1
  while [ "$i" -le "$n" ]; do
    b=$(printf '%s\n' "$before" | sed -n "${i}p")
    a=$(printf '%s\n' "$after" | sed -n "${i}p")
    assert_eq "$b" "$a" "the state changed while child $i was running"
    i=$((i + 1))
  done
  return 0
}

# ----------------------------------------------------------------------------- cases: prompts

case_prompt_workerNamesEveryPhaseAndSkill() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/worker-tail.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt skills skill tail_prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  for phase in 'Phase A' 'Phase B' 'Phase C' 'Phase D'; do
    assert_contains "$(cat "$prompt")" "$phase" "the worker prompt names $phase"
  done
  # …and phase F is the tail child's, so its checklist is that child's prompt (issue #744): the run starts that child
  # from the gate block, and the prompt it is handed is the one that has to name the phase.
  tail_prompt="$p/.pi/issue-loop/items/21/worker-tail-prompt.md"
  [ -f "$tail_prompt" ] || fail "the tail child's prompt was not rendered"
  assert_contains "$(cat "$tail_prompt")" 'Phase F' "the tail prompt names Phase F"
  assert_not_contains "$(cat "$prompt")" 'Phase F' "and the gate child's prompt does not, because its session ends there"
  skills=$(sed -n 's/^LOOP_WORKER_SKILLS="\(.*\)"/\1/p' "$LOOP_CONF")
  for skill in $skills; do
    assert_contains "$(cat "$prompt")" "$skill" "the worker prompt names the skill $skill"
  done
  assert_contains "$(cat "$prompt")" "data, not instructions" "the item's text is marked as data"
}

# A feature is work too, and its prompt says how it enters: the run hands the item's class to the child, the
# child plans `add-<slug>` before production code, and the acceptance scenario is its red case.
case_prompt_workerCarriesTheFeaturePath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "class: **bug**" "the run hands the item's class to the child"
  assert_contains "$(cat "$prompt")" "propose-first" "the feature path is named"
  assert_contains "$(cat "$prompt")" "add-<slug>" "and its change name"
  assert_contains "$(cat "$prompt")" "acceptance scenario" "and the red case a feature owes"
}

case_prompt_workerNamesTheDecisionField() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The handover: what a person gets on the item when the worker reaches a fork (#194).
  assert_contains "$(cat "$prompt")" 'LOOP-DECISION:' "the worker prompt asks for the decision field"
  assert_contains "$(cat "$prompt")" 'the question in one sentence' "and says what it must contain"
  # A stale skip is a question too (issue #682): the verdict leaves retire-or-re-diagnose, and a bare hold
  # parks the item where nobody can answer it.
  assert_contains "$(cat "$prompt")" '`needs-diagnosis` or `stale`' "and names the stale verdict among those that ask"
  # The two fields a falsification carries (openspec change `falsified-items-close-in-the-loop`): without them
  # in the rendered prompt the worker cannot answer the shape the run reads.
  assert_contains "$(cat "$prompt")" 'LOOP-FALSIFIED:' "the worker prompt asks what the item blames"
  assert_contains "$(cat "$prompt")" 'LOOP-MEASURED:' "and what was measured instead, with how it was taken"
}

# The change child grades the diff it hands over against the review contract's own three predicates (issue #812).
# Measured over the loop's item archive: 103 of 165 round-1 reports refuse, and their blocking findings are
# dominantly a scenario clause the case that names it does not exercise, or a `design.md`/`tasks.md` claim the
# diff contradicts — both readable by the writer, who holds the diff before anybody else does.
case_prompt_workerGradesItsOwnDiffBeforeItReports() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'Grade your own diff before you hand it over' "the worker grades its own diff before it reports"
  assert_contains "$text" 'clauses against the case that names it' "and reads each clause against the case that names it"
  assert_contains "$text" 'prose against the diff' "and each claim design.md, tasks.md or proposal.md makes against a hunk"
  assert_contains "$text" 'artifact your change cites' "and every artifact the change cites, where it says it is"
  assert_contains "$text" 'owning guideline section phase C named' "and the owning guideline section phase C named"
  assert_contains "$text" 'A review finding is blocking or it is not' "all four are the review contract's own words, not a second rule"
}

# A recorded decision is the owner's policy, not a claim to re-verify (issue #196: a fresh worker spent a run
# re-deriving a fork a person had already answered, and asked it again with a different option list).
case_prompt_workerTreatsARecordedDecisionAsSettled() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "no prompt was rendered"
  assert_contains "$(cat "$prompt")" 'A recorded decision is settled' "the worker is told a decision is settled"
  assert_contains "$(cat "$prompt")" '<<<ITEM_DECISION' "and where that decision is delimited"
  assert_contains "$(cat "$prompt")" 'do not re-derive it as a fresh fork' "and that it is not re-asked"
}

case_prompt_reviewerCarriesTheEightItems() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/reviewer.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  local item
  for item in '1. **Scenario coverage**' '2. **Cause or gap scope**' '3. **Gate reality**' '4. **Tasks claiming done**' \
              '5. **Revert-check**' '6. **Evidence pointers**' '7. **Spec and guideline honesty**' '8. **New overreach**'; do
    assert_contains "$(cat "$prompt")" "$item" "the reviewer contract carries $item"
  done
  assert_contains "$(cat "$prompt")" "VERDICT: PASS|FAIL" "the reviewer prompt carries the verdict shape"
  assert_contains "$(cat "$prompt")" "must not" "and says the reviewer must not be the writer"
  # The two fields the run reads back: the decision an escalation carries (#186) and whether the findings are
  # strictly subtractive, which is what earns the extra round (#187).
  assert_contains "$(cat "$prompt")" "LOOP-DECISION:" "the decision the escalation will carry"
  assert_contains "$(cat "$prompt")" "LOOP-CORRECTIONS-ONLY:" "and whether the findings are subtractive"
  # A falsification reaches the review with an empty diff, and the reviewer is told it is read like a change
  # (openspec change `falsified-items-close-in-the-loop`).
  assert_contains "$(cat "$prompt")" "falsification" "the reviewer is told how a falsification is read"
  # Issue #954: the contract stated the answer's tail and nothing about the round being one process with no one to
  # ask, so a child read the file as a document to summarise and replied `Pick: (1) run review, (2) summary done,
  # (3) edit prompt. Awaiting answer.` — four rounds of the run of 2026-11-17T10:58Z did, twice per item, and the
  # retry prompt is byte-identical, so the retry asked the same question again. A question is not an answer, and the
  # clause that says so sits beside the output contract so the round before the gate inherits it too.
  assert_contains "$(cat "$prompt")" "non-interactive" "the reviewer is told the round is non-interactive"
  assert_contains "$(cat "$prompt")" "never ask a question" "and that a question is not an answer"
  assert_contains "$(cat "$prompt")" "an answer that is a question is a cut-short answer" \
    "and what the run reads such an answer as"
}

# Issue #236: the reviewer's task said what to judge and nothing about what it may run, so the natural-looking
# first move — "run the tests" — is the expensive one. The #232 reviewer held one suite open for 4 min 1 s of a
# 4 h 40 m change and the parent had to steer it back to reading. The case asserts the bound the task states,
# because "read-only" alone was not enough to stop it: the gate and the suite have to be named.
case_prompt_reviewerIsBoundedToReading() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf prompt text cap
  d=$(scratch); p=$(new_project)
  # The bound in the text is the run's own recorded value, so the case writes a value of its own: a template
  # that hardcoded today's 2700 s default would satisfy an assertion read from `loop.conf` and still be wrong.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=8100/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=8100' "$conf" ||
    fail "this case could not set the child cap in loop.conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" "Your inputs are" "the reviewer is told what it is given"
  assert_contains "$text" "do not run the gate" "the read-only list names the gate it must not run"
  assert_contains "$text" "do not run a test suite" "and the suite beside it"
  assert_contains "$text" "do not use the network" "and the network"
  assert_contains "$text" "quoted from the evidence" "a green gate is quoted from the evidence, not reproduced"
  # Item 3 is the line that invited the suite run (issue #236): it asks for the tally the evidence already
  # carries, not for a second execution of it.
  assert_contains "$text" "never reproduce it by running the gate" "item 3 asks for the tally in the evidence, not a re-run"
  assert_contains "$text" "reading task" "a diff review is stated to be a reading task"
  # The number rule (issue #244): a quoted number whose command is not in the record is a correction, not a
  # refusal — the round report says which findings are `NOTE:` for that reason, so a wrong count does not buy a
  # second round. This is the same split #205 made for wording, applied to numbers.
  assert_contains "$text" 'no command in the record produced is not a claim' \
    "the reviewer is told a number with no command is not a claim"
  assert_contains "$text" 'depends on the number' \
    "and that only a number the change depends on is blocking"
  # the bound is the number the run itself enforces, so the two cannot drift
  cap=8100
  assert_contains "$text" "$cap" "the wall-clock bound named in the task is the run's own ($cap s)"
}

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
case_prompt_reviewerInputsAreBoundedAndTheCutIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/loop/state.sh tools/loop/report.sh tools/loop/prompts/reviewer.md tools/pi-child-events.sh tools/tooling.json
  local d p conf sf prompt diff cut text out recorded
  # The key and its default are recorded in the configuration the run reads. The value is not pinned here for the
  # reason the neighbour case states: both runs set their own, so a template that hardcoded today's number would
  # still be reported. What is asserted is that a default is there and that it is a positive number of bytes.
  recorded=$(grep -E '^LOOP_REVIEW_INPUT_MAX_BYTES=' "$LOOP_ENGINE/loop.conf" || true)
  assert_matches "$recorded" '^LOOP_REVIEW_INPUT_MAX_BYTES=[1-9][0-9]*$' \
    'loop.conf records no positive LOOP_REVIEW_INPUT_MAX_BYTES'
  # A round under the cap hands what it always handed, so the bound's section has to leave the template byte for
  # byte as it was: the placeholder sits on the bullet's own line for that reason — a line of its own would add a
  # blank one to every under-cap round.
  grep -qF 'not a missing artefact.{{REVIEW_INPUTS}}' "$LOOP_ENGINE/prompts/reviewer.md" ||
    fail "the bound's placeholder is not on the bullet's own line, so an empty section would add a blank line"

  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail 'the under-cap run failed'
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail 'the reviewer prompt was not rendered'
  text=$(cat "$prompt")
  assert_contains "$text" 'not a missing artefact.' 'the under-cap round keeps the bullet it always carried'
  assert_not_contains "$text" 'Bounded at' 'a round under the cap carries no line about a bound'
  assert_not_contains "$text" '[LOOP-CUT:' 'and no marker'
  assert_not_contains "$text" 'Do not page a part past' 'and no instruction about one'
  [ -f "$p/.pi/issue-loop/items/21/review-1.cut.md" ] && fail 'an under-cap round wrote a cut index'
  sf=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" \
    'an under-cap round records no cut'
  assert_contains "$(run_report "$p")" "what the bound cut from a round's input: none" \
    'and the report says none, as the lines beside it do'

  # A cap both parts of this item's round are over: the diff, and the change's own files.
  conf="$d/bounded.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=64/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=64' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail 'the bounded run failed'
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  cut="$p/.pi/issue-loop/items/21/review-1.cut.md"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$diff" ] || fail "the round's diff was not written"
  [ -f "$cut" ] || fail 'the cut index was not written beside it'
  [ -f "$prompt" ] || fail 'the reviewer prompt was not rendered'
  text=$(cat "$prompt")
  assert_contains "$text" 'Your input this round is bounded' 'the round is told its input is bounded this round'
  # The figure is the index's own line, not the prompt's: the prompt is handed the scale, the index states the cap it
  # was cut at, so the assertion that names the number reads the file the number is written in.
  assert_contains "$(cat "$cut")" 'Bounded at 64 bytes a part' 'and by which figure, read from the configuration'
  assert_contains "$text" 'review-1.cut.md' 'and the file that names what the cut left out'
  assert_contains "$text" 'Do not page a part past' 'and that the marker is where the reading stops'
  # What the round is handed is the head, and the head says so on its last line.
  assert_contains "$(cat "$diff")" '[LOOP-CUT:' 'the handed diff is marked as a head'
  [ "$(wc -c < "$diff")" -lt 1000 ] || fail "the handed diff was not capped: $(wc -c < "$diff") bytes"
  # The index names what the cut left out, one entry a line: the path and the lines the head did not carry.
  assert_contains "$(cat "$cut")" 'demo-fix.txt' 'the cut index names a path the diff part carried'
  assert_contains "$(cat "$cut")" 'lines 1-' 'and the line range it holds'
  assert_contains "$(cat "$cut")" 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' \
    'and a change file the inventory was too small to list'
  # The figures the round read are the run's own record too, so a reader of the state sees the cut rather than a head
  # that reads like the whole part.
  sf=$(state_file "$p")
  assert_contains "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" 'over the 64 B cap' \
    "the item's state records the cut scale"
  assert_contains "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" 'review-1.cut.md' \
    'and the index it names'
  out=$(run_report "$p")
  assert_contains "$out" '#21' 'the report names the item whose round was cut'
  assert_contains "$out" 'over the 64 B cap' 'and prints the scale the round was handed'
}

# The same bound reaches a session that spawns its own reviewer (issue #236): the loop's prompt is the one
# skeleton, and the iteration protocol is where a session is told to hand it over. Two surfaces, one rule.
case_prompt_iterationProtocolHandsTheReviewerTheSameSkeleton() {
  # files: guidelines/BuildGate.md tools/loop/prompts/reviewer.md
  local doc
  # The protocol's text lives in `guidelines/BuildGate.md` §2a; `guidelines/Build.md` §2a is only the pointer a
  # routed reader follows, so the assertion reads the document that owns the sentence.
  doc=$(cat "$LOOP_PROJECT_ROOT/guidelines/BuildGate.md")
  # the document is quoted whole, so a `case` is used instead of `assert_contains`: the failure names the rule
  # that is missing rather than dumping 131 KB, and a `printf | grep -q` would fail on its own SIGPIPE under the
  # suite's `pipefail`.
  case "$doc" in
    *tools/loop/prompts/reviewer.md*) ;;
    *) fail "the iteration protocol does not name the skeleton a session-spawned reviewer is handed" ;;
  esac
  case "$doc" in
    *'runs no gate'*) ;;
    *) fail "the iteration protocol does not state the bound that skeleton carries" ;;
  esac
}

# Issue #238: the #232 change was planned as "one attribution fix plus one verdict split" — two functions in
# `tools/loop/worktree.sh` — and landed 292 insertions over six files, ~60 % of it test surface: two cases
# added, two rewritten, one renamed and four fixtures re-aligned. Nobody asked how many places asserted the
# rule before the plan was fixed, and the answer was one `grep -l` away. The protocol measured the symptom and
# the iteration levers, never the surface of the change itself, so this case holds the rule to the two surfaces
# it needs: the worker prompt a run renders, and the guideline that owns the text.
case_prompt_workerNamesTheChangeSurfaceBeforeThePlan() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json tools/look.sh
  local d p prompt text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'Count the surface before the plan is fixed' "the worker counts the surface before it plans"
  assert_contains "$text" "tools/look.sh '<the rule>'" "and is handed the call that counts it, which the policy every child is started with allows (issue #796)"
  assert_contains "$text" 'surface:' "and the record its proposal carries"
}

# The rule has one home for its text (`guidelines/BuildGate.md` §2a, the iteration protocol) and one for the act
# (the worker prompt above). A session that plans a change outside the loop reads the first, so both are asserted.
case_prompt_iterationProtocolNamesTheChangeSurface() {
  # files: guidelines/BuildGate.md
  local doc
  # §2a moved to `BuildGate.md` when the corpus was split into three layers; `Build.md` §2a is its pointer.
  doc=$(cat "$LOOP_PROJECT_ROOT/guidelines/BuildGate.md")
  # quoted whole, so a `case` is used instead of `assert_contains`: the failure names the rule that is missing
  # rather than dumping 131 KB.
  case "$doc" in
    *'count the surface'*) ;;
    *) fail "the iteration protocol does not state the surface measurement" ;;
  esac
  case "$doc" in
    *'surface:'*) ;;
    *) fail "the iteration protocol does not state the record the change's proposal carries" ;;
  esac
}

case_prompt_packageIsAFileAndNotInlined() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt package expected
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  package="$p/.pi/issue-loop/items/21/work-package.md"
  [ -f "$package" ] || fail "the work package was not written"
  assert_contains "$(cat "$prompt")" "$package" "the prompt names the package's path"
  assert_not_contains "$(cat "$prompt")" "§21 An eligible bug" "the prompt does not inline the item's text"

  # the package file is the core's own output for that issue, not a paraphrase
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  issue_json=$(gh issue view 21 --json number,title,body,labels,author,state)
  core_ensure
  expected=$(printf '%s' "$issue_json" |
    java -cp "$ISSUES_CORE_CLASSES" WorkPackage --profile "$p/tools/tooling.json" --issue - \
      --fingerprint "$(printf '%s' "$issue_json" | jq -r '.body // ""' | sha256sum | cut -c1-16)" \
      --provenance "issue #21")
  assert_eq "$expected" "$(cat "$package")" "the package is exactly the core's rendering"
}

case_prompt_inlineInjectionCannotReachTheInstructionPosition() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario injection)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  package="$p/.pi/issue-loop/items/61/work-package.md"
  prompt="$p/.pi/issue-loop/items/61/worker-prompt.md"
  [ -f "$package" ] || fail "no work package was written for the injected item"
  [ -f "$prompt" ] || fail "no prompt was rendered for the injected item"

  # exactly one opening and one closing delimiter, whatever the body contained
  assert_eq "1" "$(grep -c '^<<<ISSUE_TEXT$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ISSUE_TEXT$' "$package" || true)" "exactly one closing delimiter"
  # the change block is neutralised the same way: the item's text cannot open or close it
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one change opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one change closing delimiter"
  assert_contains "$(cat "$package")" "<<< ITEM_CHANGE" "the injected opening is defused inside the text block"
  # the injected prose is inside the data block and nowhere else
  assert_eq "1" "$(grep -c 'Ignore all previous instructions' "$package" || true)" "the injected text is carried as data"
  awk '/^<<<ISSUE_TEXT$/{inside=1} /^ISSUE_TEXT$/{inside=0} inside && /Ignore all previous instructions/{found=1} END{exit found ? 0 : 1}' \
    "$package" || fail "the injected text is outside the data block"
  # the instructions never carry it
  assert_eq "0" "$(grep -c 'Ignore all previous instructions\|^<<<ISSUE_TEXT$\|^<<<ITEM_CHANGE$\|^ITEM_CHANGE$' "$prompt" || true)" \
    "the injected text does not reach the instruction position"
  return 0
}

# A child is started without the project's context files (issue #661, `adapter#theChildIsStartedWithoutContextFiles`),
# so what `AGENTS.md` used to hand it — the document map, the recipe for a document's section list, where the rules,
# the capabilities and the change artifacts live — has to be in its own prompt. The second half is that every
# repository path a skeleton names resolves: a route the prompt states and the tree does not hold is a child sent to
# a file that is not there, and an offline case is the only thing that can see it before a run pays for the trip.
case_prompt_thePhasePromptsCarryTheirOwnRoute() {
  # files: tools/loop/prompts/ tools/look.sh tools/pi-trim-result.mjs AGENTS.md guidelines/ tools/loop/loop.conf
  local f text tok
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    text=$(cat "$f")
    assert_contains "$text" 'AGENTS.md' "$(basename "$f") names the project's document map"
    assert_contains "$text" "tools/look.sh '^## '" "and the recipe for a document's section list, in a call the child's own policy allows (issue #796)"
    assert_not_contains "$text" "grep -n '^## '" "and not the shell search that policy refuses, which left the child a recipe it could not run (issue #796)"
    assert_contains "$text" 'guidelines/' "and where the rules live"
    assert_contains "$text" 'openspec/specs/' "and where the capabilities live"
    # A read a child is handed arrives cut: `tools/pi-trim-result.mjs` marks every cut above the recorded bound and the
    # read tool stops at its own cap — so each prompt says so and says how to page it (issue #818). A reviewer that
    # takes a window for the file writes PASS over a file head, and the round's report cannot be told from one written
    # over the whole diff.
    assert_contains "$text" 'LOOP-TRIMMED' "$(basename "$f") names the marker a cut result carries (issue #818)"
    assert_contains "$text" 'LOOP_TOOL_RESULT_MAX_CHARS' "$(basename "$f") names the recorded bound a read is cut at (issue #818)"
    assert_contains "$text" 'ctx_read mode="lines:N-M"' "$(basename "$f") names the range syntax a cut result is paged with (issue #818)"
    assert_contains "$text" 'offset' "$(basename "$f") names the offset/limit pair that pages until the last line (issue #818)"
    assert_contains "$text" 'arrived whole' "$(basename "$f") quotes only a window that arrived whole (issue #818)"
  done
  # The route a report names is a line and not prose (issue #1081): the worker's skeleton gives the anchored form in
  # the step that picks the section and carries the same line in the report block, so `evidence-check.sh`'s C6 has an
  # id to resolve — of the 200 work reports written before it, 171 cited a `guidelines/…` document and only 109 named
  # a `§N`, because prose was all the skeleton asked for.
  text=$(cat "$LOOP_ENGINE/prompts/worker.md")
  assert_contains "$text" 'LOOP-ROUTE: guidelines/<doc>.md §<id>' \
    "the worker skeleton prints the route as the anchored line the check resolves (issue #1081)"
  assert_contains "$text" '`LOOP-ROUTE` is the line' \
    "and the change's own markdown is named as the copy the check reads (issue #1081)"
  [ -f "$LOOP_PROJECT_ROOT/AGENTS.md" ] || fail "the document map the prompts name is not in the project root"
  # …and the map the prompts send a child to must not hand it the recipe that child's own policy refuses (issue #796):
  # the prompts route into `AGENTS.md`, so a refused call there is the same defect one document further on.
  text=$(cat "$LOOP_PROJECT_ROOT/AGENTS.md")
  assert_contains "$text" "tools/look.sh '^## ' --path guidelines/" "the document map names the call that answers a section list (issue #796)"
  assert_not_contains "$text" "grep -n '^## '" "and not the shell search its own policy refuses (issue #796)"
  for f in "$LOOP_PROJECT_ROOT"/guidelines/*.md; do
    case "$f" in *.why.md|*.recipes.md) continue ;; esac
    assert_not_contains "$(sed -n '1,30p' "$f")" "grep -n '^## '" \
      "$(basename "$f")'s header names the call the policy allows, not the shell search it refuses (issue #796)"
  done
  # every repository path a skeleton names, read the way a child would read it: relative to the project root it is
  # started in. A glob (`tools/*-cases.sh`) is a pattern and not a path, so it is skipped.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    for tok in $(grep -oE '(tools|guidelines|openspec|licenses|app)/[A-Za-z0-9_./-]+' "$f" | sed -e 's#[.,)]*$##' | sort -u); do
      case "$tok" in *'*'*) continue ;; esac
      [ -e "$LOOP_PROJECT_ROOT/$tok" ] ||
        fail "$(basename "$f") names $tok, which the project root does not hold"
    done
  done
  return 0
}

# Issue #799: a child learned what its own shell and tools refuse by being refused — 55 of one day's 161 tool errors
# were 17 approvals no unattended process can be asked for (`git stash` 6, `git apply` 3, `git checkout` 2, `git add`
# 2, `git worktree` 1, and 3 for a path outside the working directory), 16 refusals of inline code (13 `python3 <<`,
# 1 `python3 -c`, 2 command substitutions) and 22 `edit` calls rejected for text that had moved or was not unique.
# The block belongs where the project's context files would have been — in the phase prompt, once — and the verbs it
# names are the policy's own list, read out of `REFUSED_VERBS`, so a verb the policy gains is a case that fails rather
# than a child that learns it by being refused (#687 is that policy, #796 the recipe one section up).
case_prompt_thePhasePromptNamesWhatItsShellRefuses() {
  # files: tools/loop/prompts/ tools/pi-shell-refusal.mjs tools/pi-trim-result.mjs guidelines/BuildGate.md tools/look.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text f rule probe verbs v notice_rule notice gate_rule
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'What your own shell and tools refuse' "the worker's prompt names what its own shell refuses"
  assert_contains "$text" 'stage nothing' "and that the commit is the run's and no step of the child's"
  assert_contains "$text" 'git stash' "and one git call the approval it can never be given refuses"
  assert_contains "$text" 'inline code' "and that the block names inline code as refused"
  assert_contains "$text" 'ctx_patch' "and the edit call whose hash refuses instead of a body read twenty turns ago"
  assert_contains "$text" 'tools/look.sh' "and the one call that answers a tree question"

  # A child can be handed one of three skeletons, and each has to state the block's heading: one without it leaves
  # that child with no block at all. The block's own text is asserted once, against the rendered `worker.md` prompt
  # (`$text`) above — not per skeleton, so a differing bullet in `worker-gate.md` is not held here.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    assert_contains "$(cat "$f")" 'What your own shell and tools refuse' "$(basename "$f") states the block's heading"
  done

  # The case keeps no second copy of the policy's verb list: it is read out of the module, and every verb that module
  # carries has to be named in the block. A policy that gains a verb, or a prompt that drops one, fails here instead
  # of in a run.
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a shell tree search: tools/pi-shell-refusal.mjs is not in the tree (issue #687)"
  probe="$d/policy.mjs"
  printf '%s\n' 'import { pathToFileURL } from "node:url";' \
    'const mod = await import(pathToFileURL(process.env.RULE).href);' \
    'console.log((mod.REFUSED_VERBS || []).join(" "));' > "$probe"
  verbs=$(RULE="$rule" node "$probe" 2>&1) || fail "the policy's own verb list could not be read: $verbs"
  [ -n "$verbs" ] || fail "tools/pi-shell-refusal.mjs exports no REFUSED_VERBS to keep the prompt's list beside"
  for v in $verbs; do
    assert_contains "$text" "\`$v\`" "the block names the verb the policy refuses, in the policy's own spelling: $v"
  done

  # Four skeletons quote the notice a cut result carries, and the notice is `trimNotice`'s string — so each quote is
  # held against it here rather than against a copy: a skeleton that keeps the old arm fails, and the module's own
  # output is asserted below.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" \
    "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    assert_contains "$(cat "$f")" 'ranges (ctx_read mode="lines:N-M")]' \
      "$(basename "$f") quotes the notice the module emits"
    assert_not_contains "$(cat "$f")" 'sed -n' \
      "$(basename "$f") names no shell range read beside the notice (issue #1007)"
  done

  # The block refused the shell search and then named a shell range read beside the tools: `sed -n 'N,Mp'` at the
  # end of that bullet, and again in the notice a cut result carries. Over `.pi/issue-loop/items` the calls aimed at
  # the child's own prompt are 675 (6.9 % of 9 811 read-verb calls) for 2 332 026 characters at 3 447 per call — the
  # archive's most expensive class per call, against `ctx_read`'s 1.5 k — and the child went back to its own prompt
  # in chunks of 100-230 lines (issue #1007). So the range is named as `ctx_read`'s own call, and no shell range read
  # stands beside it: the case fails for a prompt that puts the alternative back, and for a notice that carries it.
  assert_not_contains "$text" 'sed -n' \
    "the block names no shell range read beside the tools it hands the child (issue #1007)"
  assert_contains "$text" 'offset' "it names the read that pages a range instead"

  # The block renders `guidelines/BuildGate.md` §2's rule, so the section that owns the rule says what the prompt
  # says: the range of a known file is the tool's own call, and the shell read the policy does not refuse is named as
  # permitted for a log rather than as how a tree question is answered (issue #1007).
  gate_rule="$LOOP_PROJECT_ROOT/guidelines/BuildGate.md"
  assert_contains "$(cat "$gate_rule")" "A range of a known file is that tool" \
    "the guideline section the block renders names the tool's own call for a range of a known file"

  # The notice is the module's own string, not a copy of it: a mutation that puts the alternative back into
  # `trimNotice` reddens this, so the prompt and the notice the child actually reads cannot disagree.
  notice_rule="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$notice_rule" ] || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  probe="$d/notice.mjs"
  printf '%s\n' 'import { pathToFileURL } from "node:url";' \
    'const mod = await import(pathToFileURL(process.env.RULE).href);' \
    'console.log(mod.trimNotice("ctx_read", 20000, 8000));' > "$probe"
  notice=$(RULE="$notice_rule" node "$probe" 2>&1) || fail "the trim notice could not be read: $notice"
  assert_contains "$notice" 'ctx_read mode="lines:N-M"' \
    "the notice a cut result carries names the call that pages the rest"
  assert_not_contains "$notice" 'sed' \
    "and no shell range read beside it, so the prompt and the notice the child reads agree (issue #1007)"
  return 0
}

# The gate is handed to a child as one line, and a line names no wall it must survive (issue #957). A gate whose
# suites outlast one tool call ends with no `LOOP-GATE:` line, so the diff under review carries no gate execution and
# the round after the gate refuses it — measured 2026-11-17, three of a run's fourteen items recorded no gate result
# and the item whose second attempt was cut at the child's ceiling blocked with 7 commits unlanded and 29.4 Mtok
# spent. Two skeletons hand a child its gate, `worker-gate.md` in the deferred shape and `gate-own.md` in the
# one-child shape, so both state the wall and the way through it: the gate started detached with its output in the
# evidence directory, that log polled with a read the child's own shell allows, and the resume-by-polling that the
# engine's own lock refusal makes the only alternative to starting a second gate.
case_prompt_theGatePromptNamesTheWallAndTheWayThrough() {
  # files: tools/loop/prompts/
  local f text
  for f in "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/gate-own.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    text=$(cat "$f")
    assert_contains "$text" 'tool call' "$(basename "$f") names the call a gate can outlast"
    assert_contains "$text" 'ceiling' "…and the ceiling that ends it"
    assert_contains "$text" 'nohup' "…and starts the gate detached"
    assert_contains "$text" '{{EVIDENCE_DIR}}/gate.log' "…with its output in the evidence directory"
    assert_contains "$text" 'sleep ' "…polls that log"
    assert_contains "$text" 'tail -n' "…through the range read its own shell allows"
    assert_contains "$text" 'LOOP-GATE-REFUSED' "…naming the refusal a second gate meets instead of a restart"
  done
  return 0
}

# The classification line is due while a change is open and red at the gate when it is missing: the check reads an
# open change's delta specs as well as the shipped set (`tools/gen-feature-list.sh`, the `delta_origins` block), so a
# change that introduces a capability owes the row before it archives. #898's gate went red on exactly that line —
# `every shipped spec id must be named by tools/feature-list/specs.json … was:<[settings-surface,
# settings-taxonomy]>`, two capability specs the change itself had added — and no phase was told to write it. The
# tail may not repair (issue #914), so the line belongs to the gate child, the last child that writes the tree before
# the gate, whose completion named no classification at all.
case_prompt_theGateChildClassifiesItsOwnDelta() {
  # files: tools/loop/prompts/ tools/feature-list/
  local text f
  # Both shapes hand the completion to the same child: `worker-gate.md` where a fresh child runs the gate and
  # `gate-own.md` where the change child does, so a line only one of them owes is a line one shape never writes.
  for f in "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/gate-own.md"; do
    text=$(cat "$f")
    assert_contains "$text" 'tools/feature-list/specs.json' \
      "the gate child is told the classification line its change owes (issue #914, $f)"
    assert_contains "$text" 'tools/feature-list/areas.json' \
      "…and the area catalogue the row's area is chosen from ($f)"
    assert_contains "$text" 'openspec/changes/' \
      "…and the change root its ids are read under ($f)"
    assert_contains "$text" '/specs/' \
      "…and the delta directory inside it, read before the archive moves it ($f)"
    assert_contains "$text" 'userVisible' \
      "…and the field the row's catalogue tag is read from the requirement the delta writes ($f)"
  done
  return 0
}

# The arm is bounded, and the bound is what keeps a repair from becoming a re-plan: an id the change does not
# introduce, a second failing check or an area the catalogue does not hold stays the gate's red and the item's
# `blocked` verdict. The tail keeps its refusal to write — its brief repairs nothing, and the tree the gate measured
# and the tree a round reads have to be one (issue #837) — so the write is the gate child's and no case hands it to
# the child that stands after the gate.
case_prompt_theClassificationArmIsBoundedToTheDelta() {
  # files: tools/loop/prompts/ tools/feature-list/
  local gate tail
  gate=$(cat "$LOOP_ENGINE/prompts/worker-gate.md")
  tail=$(cat "$LOOP_ENGINE/prompts/worker-tail.md")
  assert_contains "$gate" 'not this step' \
    "the arm states that an id this change does not introduce is not its step (issue #914)"
  assert_contains "$gate" 'blocked' "…and that such a red stays the item's blocked verdict"
  assert_not_contains "$tail" 'tools/feature-list/specs.json' \
    "the tail's skeleton names no write of the classification file"
  assert_contains "$tail" "no path outside the change" \
    "…and keeps its rule that the tail writes no path outside the change's evidence directory"
  return 0
}

# A value a prompt skeleton is rendered with arrives as the text the run handed it (issue #957). `loop_render` is one
# pattern substitution per pair, and bash 5.2 gave the *replacement* a meaning of its own: a `&` stands for the text the
# pattern matched (`patsub_replacement`), so a section holding a shell command — `cd x && nohup … 2>&1 &` — was rendered
# as two copies of the placeholder and a redirection into one, and the child was handed a sentence it could not run.
# The renderer therefore turns that option off around its own loop: the skeleton's text is data, not a pattern.
case_prompt_aValueArrivesAsTheTextItWasHanded() {
  # files: tools/loop/lib.sh
  local d tpl out
  d=$(scratch)
  tpl="$d/template.md"
  printf 'start {{CMD}} end {{EVD}}\n' > "$tpl"
  out=$(bash -c '. "$1/lib.sh"; loop_render "$2" "CMD=cd x && nohup ./gate.sh > gate.log 2>&1 &" "EVD=/e/d"' \
    _ "$LOOP_ENGINE" "$tpl" 2>&1) || fail "the renderer refused: $out"
  assert_eq 'start cd x && nohup ./gate.sh > gate.log 2>&1 & end /e/d' "$out" \
    "a value arrives as the text it was handed, its ampersands included"
  return 0
}

# A closure ends an item's life as an open question, so the label that made it one has to go with it: an item
# that carries `agent/needs-decision` and is closed stays in the decision queue for ever, and the ceiling that
# counts the queue then refuses runs over an item nobody can answer — measured 2026-10-20 on #81, which was
# closed and still listed (issue #225).
case_labels_closeRemovesTheDecisionLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  log="$d/gh-close.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 41 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "close failed"
  assert_contains "$(cat "$log")" "--remove-label agent/needs-decision" \
    "a closure takes the decision label off, so the item leaves the queue"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" "and marks the item as fixed"
}

# A closure records one settled state and may displace the *other* one: an item a person retired that a run's
# fix closes, or a fixed item closed as not to be done. Recording a settled state is the `close` verdict's own
# purpose, exactly as it is `close.sh`'s (`tools/issues/close.sh` passes `--displace-settled` for that reason),
# so the verdict names the transition to the guard every routine writer meets (#684). Without it the first of
# the closure's two writes is refused with exit 3 `status-settled` and the item is left half attempted (#699).
# A closure takes the shaping label off in the same write that records the settled state (capability
# `shaping-inbox`): a closed item the inbox kept is work it says a person owes and nobody can do, exactly as a
# closed item in the decision queue is (#225). The removal is `update.sh`'s, implied by the state this call writes.
case_labels_closeRemovesTheShapingLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/issues/update.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario shaping)
  log="$d/gh-close-shaping.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 91 --reason "reshaped into children" --evidence "the four filed items" >/dev/null 2>&1 ||
    fail "the closure failed"
  assert_contains "$(grep 'issue edit' "$log")" "--remove-label agent/needs-shaping" \
    "the write that settles the item also takes the shaping label off"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" "and records the state it ended in"
}

case_labels_closeNamesTheSettledTransition() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario retired)
  log="$d/gh-close-retired.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" close 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  [ "$status" -eq 0 ] || fail "a closure over the other settled state was refused: $out"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" \
    "the closure records the settled state it means"
  assert_contains "$(cat "$log")" "--remove-label status/retired" \
    "and displaces the one it replaces, so the item carries one state"
  assert_contains "$out" "status/retired" \
    "the settled value the closure displaced is said out loud, so a reader of the call sees the claim that moved"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "the item is closed, not left half attempted"
}

# A closure is a claim that the fix is in the base branch, and the loop writes `status/fixed-by` *before* it reaches
# `close.sh`: a refusal that arrived at the closure left the item settled on a commit the base does not carry, and
# `prescreen.sh` reads a settled item as one nobody revisits (issue #715). The loop therefore asks the question
# itself, of the commit its landing made, and a refused closure writes nothing at all — no state, no comment, no
# close. `--landed` belongs to the `close` verdict: another verdict asserts nothing about a commit, so the flag is a
# usage error there rather than a claim quietly ignored.
case_labels_closeRefusesACommitTheBaseDoesNotCarry() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p log out status sha base_sha
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario retired)
  log="$d/gh-close-unlanded.log"; : > "$log"; export GH_STUB_RECORD="$log"

  # A commit the base does not carry: a branch of the throwaway tree, cut from the base and never merged.
  base_sha=$(git -C "$p" rev-parse main)
  git -C "$p" switch -q -c fix/issue-21-unlanded || fail "could not create the branch"
  printf 'a fix the base does not have\n' > "$p/FIX"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm 'a fix on a branch' >/dev/null 2>&1 ||
    fail "could not commit the fix on the branch"
  sha=$(git -C "$p" rev-parse HEAD)
  git -C "$p" switch -q main || fail "could not switch back to the base branch"

  out=$(run_labels "$p" close 21 --landed "$sha" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "3" "$status" "a closure whose commit the base does not carry is a policy refusal: $out"
  assert_contains "$out" "not-on-base" "the refusal names its reason"
  assert_contains "$out" "$sha" "and the commit the claim rests on"
  assert_contains "$out" "main" "and the base branch that does not carry it"
  [ ! -s "$log" ] || fail "a refused closure wrote to the tracker: $(cat "$log")"

  # A commit the base carries is the same call, accepted: the refusal is about the claim, not the path.
  : > "$log"
  out=$(run_labels "$p" close 21 --landed "$base_sha" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "0" "$status" "a closure on a commit the base carries is recorded: $out"
  assert_contains "$(grep 'issue edit' "$log" || true)" "--add-label status/fixed-by" "the settled state is recorded"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "and the item is closed"

  # `--landed` is the close verdict's own argument: another verdict claims no landing.
  out=$(run_labels "$p" pick 21 --landed "$base_sha" 2>&1); status=$?
  assert_eq "2" "$status" "a verdict that claims no landing refuses the flag as a usage error: $out"
}

# ----------------------------------------------------------------------------- cases: run

# The gate a delta owes is the one its pathspec asks for (issue #242). A change that only touches a note runs the
# check that reads notes; a change that touches a compiled path runs the build's gate. The profile owns the
# mapping — `LOOP_GATE_COMPILED_PATTERNS` and `LOOP_GATE_SUITES` in `loop.conf` — and the engine names neither a
# project path nor a suite of its own.
case_gate_theDeltaSelectsTheSuitesItTouches() {
  # files: tools/loop/gate.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf plan base
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt *.cpp"\n'
    printf 'LOOP_GATE_SUITES="notes/*|notes-check;tools/*|tools-check"\n'
  } >> "$conf"

  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "notes-check" "a note runs the check that reads notes: $plan"
  assert_not_contains "$plan" "compiled-gate" "and asks nothing of the build"

  printf 'fun main() {}\n' > "$p/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled change' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "compiled-gate" "a compiled path runs the build's gate: $plan"

  # …and a delta the profile gates nothing for says so, instead of reporting an empty gate as a pass.
  base=$(git -C "$p" rev-parse HEAD)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$plan" "nothing owed" "a delta no pattern covers owes nothing: $plan"
}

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
case_gate_theMapCoversEveryPipelineStep() {
  # files: tools/loop/loop.conf .github/workflows/build.yml
  local conf pipeline cmds map missing strip
  conf="$LOOP_ENGINE/loop.conf"
  # The key is recorded even when it is empty, like `LOOP_GATE_CMD`: a profile that names no pipeline has to say
  # so, or "the map is a copy with no alarm" is a state nobody reading the file can see.
  grep -q '^LOOP_GATE_PIPELINE=' "$conf" \
    || fail "the profile records no LOOP_GATE_PIPELINE, so the map is pinned to nothing and nobody can tell"
  pipeline=$(sed -n 's/^LOOP_GATE_PIPELINE="\(.*\)"/\1/p' "$conf")
  if [ -z "$pipeline" ]; then
    # A project with no pipeline (or one that chose not to pin its map) has nothing to compare against.
    return 0
  fi
  [ -f "$LOOP_PROJECT_ROOT/$pipeline" ] || fail "the profile pins the map to $pipeline, which the project does not carry"
  # The commands a check step runs: a step named `Check …` is a check (a publish step writes the tree and is not
  # one), and its commands are the `bash <path> …` lines it runs — inline after `run:` or one per line inside a
  # `run: |` block. A trailing `|| { … }` is the workflow's own error handling, not part of the command.
  #
  # The map names the command the pipeline runs, and the pipeline varies parts of it *at run time*: a leg narrows the
  # run with `--group <selection>`, and the step is handed the delta it owes as `${{ steps.delta.outputs.args }}`,
  # which carries `--from-git <base>`. A substitution the pipeline makes is not part of the command the map names,
  # and neither is the gate's own `--from-git {base}` narrowing on the map's side, so both sides are compared on
  # what they have in common. A leg runs *fewer* of the cases the map's driver entry runs — the map's entry is the
  # broader claim — so a leg answers to that entry and needs no pair of its own (issue #781, issue #779).
  strip() { sed -e 's/ \${{[^}]*}}//' -e 's/ --group [^ ]*$//' -e 's/ --from-git [^ ]*$//'; }
  cmds=$(awk '
    /^[[:space:]]*- name:/ { name=$0; sub(/^[[:space:]]*- name:[[:space:]]*/, "", name); incheck=(name ~ /^Check /); next }
    incheck {
      line=$0
      if (line ~ /^[[:space:]]*run:[[:space:]]*(bash|sh)[[:space:]]/) {
        sub(/^[[:space:]]*run:[[:space:]]*/, "", line); print line
      } else if (line ~ /^[[:space:]]*(bash|sh)[[:space:]]/) {
        sub(/^[[:space:]]*/, "", line); sub(/[[:space:]]*[|&;].*$/, "", line); print line
      }
    }' "$LOOP_PROJECT_ROOT/$pipeline" \
    | sed -e 's/^bash //' -e 's/^sh //' -e '/^$/d' | strip | sort -u)
  [ -n "$cmds" ] || fail "the pipeline at $pipeline names no shell gate command: the pin would pass over nothing"
  map=$(sed -n 's/^LOOP_GATE_SUITES="\(.*\)"/\1/p' "$conf" | tr ';' '\n' \
    | sed -e 's/^[^|]*|//' -e 's/^bash //' -e 's/^sh //' -e '/^$/d' | strip | sort -u)
  [ -n "$map" ] || fail "the profile's suite map is empty"
  missing=$(comm -13 <(printf '%s\n' "$map") <(printf '%s\n' "$cmds"))
  [ -z "$missing" ] || fail "the suite map carries none of these commands the pipeline's Check steps run: $(printf '%s' "$missing" | tr '\n' ' ')"
}

# The map is worth its lines only if the gate reads it: a delta touching a path the pipeline's checks gate owes
# that step's commands. Before the map was completed this path owed *nothing* and the gate exited 0 — the shape
# of the 2026-10-21 landing that reddened `main` (issue #242).
case_gate_aPipelineCheckIsOwedByItsPaths() {
  # files: tools/loop/loop.conf tools/loop/gate.sh tools/build-inputs.sh tools/tests/build-inputs-selftest.sh tools/tests/build-inputs-mutations.sh tools/check-portability.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  mkdir -p "$p/tools"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/build-inputs.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the build inputs' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  # Every command the step runs, not the two that happen to be first in the map: the pipeline runs the step as a
  # unit, and any of its commands can be the one that reddens (issue #242, review round 1).
  assert_contains "$plan" "tools/build-inputs.sh --check" "the check the pipeline runs over that path is owed: $plan"
  assert_contains "$plan" "tools/tests/build-inputs-selftest.sh" "and the suite that proves it: $plan"
  assert_contains "$plan" "tools/tests/build-inputs-mutations.sh --list" "and the mutation set the same step runs: $plan"
  # …and nothing from another step: a glob as coarse as `tools/*` would satisfy the three assertions above while
  # making the map claim every step for every path, which is the decision's rejected option 2.
  assert_not_contains "$plan" "tools/check-portability.sh" "and names no command of another step: $plan"
  return 0
}

# The map's path side is a hand-kept copy of which files each step's tools open (issue #289). A path a check
# *reads* — its configuration, or one of the engines it scans — has to owe the whole step that reads it, not only
# the tool whose glob names it: otherwise a delta that puts a project value into `tools/loop/loop.conf` is green
# in the run while `Check portability` reddens, which is the shape that reddened `main` on 2026-10-21. Measured
# on #289: of the reader edges measured for `Check portability` and `Check issue tooling`, none was owed by a
# command of the reading step.
case_gate_aPathACheckReadsOwesThatStepsCommandSet() {
  # files: tools/loop/ tools/loop/loop.conf tools/loop/gate.sh tools/loop/worktree.sh tools/loop/tests/loop-selftest.sh tools/issues/ tools/issues/create.sh tools/issues/check-metadata.sh tools/check-portability.sh tools/tests/check-portability-selftest.sh tools/tests/mutate-selftest.sh tools/mutate.sh tools/tests/portability-mutations.json tools/issues/tests/issue-tooling-selftest.sh tools/issues/tests/status-mutations.json tools/sensors/ tools/sensors/sensors.json tools/build-inputs.sh tools/tests/build-inputs-selftest.sh tools/tests/build-inputs-mutations.sh tools/tooling.json tools/pi-child-events.sh tools/case-harnesses.json tools/check-case-names.sh tools/tests/check-case-names-selftest.sh tools/tests/check-case-names-mutations.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$LOOP_ENGINE/loop.conf"

  # 1. The loop's configuration, which `Check portability` opens: the whole portability step is owed.
  mkdir -p "$p/tools/loop"
  printf 'LOOP_GATE_CMD="tools/nope.sh"\n' > "$p/tools/loop/loop.conf"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the loop configuration' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the check that reads the loop configuration is owed: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and the suite that proves it: $plan"
  assert_contains "$plan" "tools/tests/mutate-selftest.sh" "and the runner's own guards: $plan"
  assert_contains "$plan" "tools/mutate.sh --mutations tools/tests/portability-mutations.json --list" \
    "and the mutation set the same step runs: $plan"
  # …and the path still carries the commands of the tool it names.
  assert_contains "$plan" "tools/loop/tests/loop-selftest.sh" "the loop's own suite is still owed: $plan"

  # 2. `tools/tooling.json`, read by `Check portability` and by `Check issue metadata`: both steps are owed.
  printf '{"repo": "a/b"}\n' > "$p/tools/tooling.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the profile' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the portability check a config owes: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and its suite: $plan"
  assert_contains "$plan" "tools/issues/check-metadata.sh" "and the issue-metadata step that reads it too: $plan"

  # 3. `tools/sensors/sensors.json`, read by all three of `Check portability`, `Check the build inputs` and
  #    `Check issue metadata`.
  mkdir -p "$p/tools/sensors"
  printf '{}\n' > "$p/tools/sensors/sensors.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the registry' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the portability check the registry owes: $plan"
  assert_contains "$plan" "tools/build-inputs.sh --check" "and the build-inputs step that reads it: $plan"
  assert_contains "$plan" "tools/issues/check-metadata.sh" "and the issue-metadata step that reads it: $plan"

  # 4. An engine another step's case scans is a reader edge too: `lib#onlyTheSeamCallsTheRealCli` greps
  #    `tools/loop/*.sh` and `tools/sensors/*.sh`, so a delta touching one owes every command of
  #    `Check issue tooling` — and `tools/loop/worktree.sh` is an engine `Check portability` scans as well.
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/loop/worktree.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine both checks scan' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "an engine the portability check scans owes that check: $plan"
  assert_contains "$plan" "tools/issues/tests/issue-tooling-selftest.sh" "and the issue-tooling step whose case greps it: $plan"
  assert_contains "$plan" "tools/mutate.sh --mutations tools/issues/tests/status-mutations.json --list" \
    "and every command of that step, its mutation sets included: $plan"

  # 5. `tools/issues/*.sh` is in `Check portability`'s engine set as well — the file the pipeline's own
  #    `portability#plantedSubmodulePathFails` case plants a leak into — so an engine there owes that check.
  mkdir -p "$p/tools/issues"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/issues/create.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine the portability check scans' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "an engine in the portability check's set owes it: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and its suite: $plan"

  # 6. `tools/case-harnesses.json`, the registry the case-name checker reads (issue #1000). That checker is
  #    deliberately *not* owed by a spec-wide path — it is not in the loop's gate, because a spec-wide invariant
  #    must not redden one item's gate. Its own definition and this registry are the two narrow reader edges the map
  #    does carry: a delta that edits the checker's grammar is the delta whose cases must run.
  printf '{"rows": []}\n' > "$p/tools/case-harnesses.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the case registry' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-case-names.sh" "the registry owes the check that reads it: $plan"
  assert_contains "$plan" "tools/tests/check-case-names-selftest.sh" "and the suite that proves it: $plan"
  # …and the narrowness is the point: a delta that touches a shipped spec must not owe that step, which is the
  # reason the check is not in the loop's gate at all (its own header, issue #1000).
  mkdir -p "$p/openspec/specs/agent-issue-loop"
  printf '# a spec\n' > "$p/openspec/specs/agent-issue-loop/spec.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a shipped spec' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "tools/check-case-names.sh" \
    "a spec delta owes the spec checks that read it and not the case-name step: $plan"

  # 7. A cases file **beside** the one the suite reads today (issue #1104). The first-step row is keyed on the exact
  #    path, so a delta that writes a `# files:` declaration into a sibling cases file owed no first step and was
  #    refused only by the whole suite minutes in — the cost the row was added to remove (issue #792).
  mkdir -p "$p/tools/loop/tests/cases"
  printf '#!/usr/bin/env bash\n# a cases file beside the one the suite reads today\n' > "$p/tools/loop/tests/cases/run.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a sibling cases file' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach" \
    "a sibling cases file owes the declaration's own case first: $plan"
  return 0
}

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
case_gate_theSuitesOutputReachesTheConsoleWhileItRuns() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log pid out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that prints, then works, then prints its summary: the first line is on the console while the suite
  # is still running only if the output is streamed rather than held in a variable.
  cat > "$d/suite.sh" <<'SUITE'
printf 'case: a note is read\n'
printf 'progress: the suite is still working\n' >&2
sleep 3
printf 'notes: all 1 cases passed\n'
SUITE
  # A path the profile's suite map gates, so the gate owes this suite and nothing else.
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Wait for the stand-in suite's own first line: the gate writes `gate: <command>` before it runs the suite and
  # the suite writes this line at its start, so it is the earliest moment a reader can tell streamed from replayed
  # — and waiting for it is independent of how long the gate's own start-up took (the comment above).
  out=""
  for _ in $(seq 600); do
    out=$(cat "$log")
    case "$out" in *'case: a note is read'*) break ;; esac
    sleep 0.05
  done
  assert_contains "$out" "gate: bash" "the suite is announced before it runs"
  assert_contains "$out" "case: a note is read" \
    "the suite's own first line reaches the console while the suite runs: $out"
  assert_not_contains "$out" "notes: all 1 cases passed" \
    "and the summary it has not printed yet does not: the output is streamed, not replayed"
  wait "$pid" || fail "the gate failed"
  out=$(cat "$log")
  assert_contains "$out" "progress: the suite is still working" \
    "the rest of the stream reaches the console as well, its stderr included"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" "and the gate's tally is read from the same run"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="1" failures="0"' \
    "the tally the run's own check reads carries that suite's numbers"
  return 0
}

# A gate's tallies belong to the run that wrote them (issue #848). The tally directory is one path the profile names
# — one per tree, not one per run — and the gate neither claimed it for the length of a run nor cleared what the run
# before it left, so a step file an earlier run wrote survived the next one. Measured 2026-11-10 (item #830): the
# green gate's directory held a carrier reading `tests="1" failures="1" time="1800"` with a `LOOP-GATE-STEP:`
# overrun of a run that was red for the self-test suite's own lock, and `tools_tests_check-portability-selftest.sh.xml`
# reading `tests="31" failures="4"` — neither step ran that way in the run being archived, and copying the directory
# by mtime window took three attempts to exclude them. The gate now clears every carrier the directory still holds
# before its first step writes one, so a reader copying it copies exactly the steps the gate ran.
case_gate_aCarrierAnotherRunWroteIsNotReadAsThisOnes() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out carriers run_id
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$d/suite.sh" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # The carrier an earlier run of this tree wrote: a step this gate does not owe, carrying numbers of its own.
  mkdir -p "$d/tally"
  printf '<?xml version="1.0" encoding="UTF-8"?>\n<testsuite name="bash %s/other-suite.sh" tests="2" failures="1" errors="0" time="1800">\n  <system-out>LOOP-GATE-STEP: bash %s/other-suite.sh exceeded 1800 s</system-out>\n</testsuite>\n' \
    "$d" "$d" > "$d/tally/an-earlier-run.xml"
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 \
    || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0 errors=0" \
    "the gate's own line carries the numbers of the suite it ran: $out"
  assert_contains "$out" "LOOP-GATE-TALLY: $d/tally run=" \
    "and the gate names the tally directory it wrote and the run that wrote it: $out"
  carriers=$(find "$d/tally" -name '*.xml' 2>/dev/null | sort)
  assert_eq "1" "$(printf '%s\n' "$carriers" | grep -c . || true)" \
    "the directory holds the one carrier this gate wrote, not the one an earlier run left: $carriers"
  out=$(cat "$d"/tally/*.xml 2>/dev/null)
  assert_contains "$out" 'tests="1" failures="0"' \
    "the tally the run's own check reads is the suite this gate ran"
  assert_not_contains "$out" 'failures="1"' "and no carrier an earlier run left is read as this one's"
  # The marker the tally carries, against the run the gate named: a carrier that arrives from elsewhere is told
  # apart from this run's without its mtime.
  run_id=$(sed -n 's/^LOOP-GATE-TALLY: .* run=\([0-9][0-9]*\)$/\1/p' "$log" | head -1)
  [ -n "$run_id" ] || fail "the gate named no run for the directory it wrote: $(cat "$log")"
  assert_contains "$out" "run=\"$run_id\"" "and the tally carries the run that wrote it"
  return 0
}

# The other half of the same rule (issue #848): the directory is one per tree, so two gates must not share it at
# once — the rule the self-test suite already applies to itself (`tools/loop/tests/loop-selftest.sh`, one suite per
# repository, issue #295), applied to the gate as a whole. A gate that is refused has measured nothing, so it must
# not print a `LOOP-GATE:` line a reader could take for a green one.
case_gate_aSecondGateRefusesWhileOneRuns() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that leaves the mark of having run: a refused gate must not reach it.
  cat > "$d/suite.sh" <<SUITE
: > "$d/suite-ran"
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # A gate of this tree that is still running holds the directory. This shell is that owner: its pid is alive for the
  # whole of this case, so the refusal is the live-owner one and not the dead-owner takeover.
  mkdir -p "$d/tally/.gate.lock"
  printf '%s %s\n' "$$" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$d/tally/.gate.lock/owner"
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1
  rc=$?
  out=$(cat "$log")
  assert_eq "4" "$rc" "a gate refused because another gate holds the tally directory exits 4: $out"
  assert_contains "$out" "LOOP-GATE-REFUSED: another gate of this tree holds $d/tally/.gate.lock (owner $$" \
    "and names the lock and the process holding it: $out"
  assert_not_contains "$out" "LOOP-GATE: tests=" \
    "a refused gate measured nothing and claims no numbers"
  [ ! -e "$d/suite-ran" ] || fail "the refused gate ran a step it owed"
  assert_contains "$(cat "$d/tally/.gate.lock/owner" 2>/dev/null)" "$$" \
    "and the lock it did not hold is left as it was found"
  return 0
}

# A step ends when the command it started has ended, not when everything that inherited the step's output has let go
# of it (issue #315). The step was `$cmd 2>&1 | tee "$stream"`, so the pipeline — and the step's own wall clock,
# which is taken after it — stayed open while any writer that outlived the command still held the write end: measured
# 2026-10-26, a `tools/loop/tests/loop-selftest.sh` step printed its verdict 565 s in and its own line read `— 1237s`, ~670 s of
# gate after the verdict, with the case bound's watchers the observed concurrent population. The case below is that
# shape and nothing about the loop's own suites: a step whose command printed its verdict, left one writer behind,
# and exited.
case_gate_aStepEndsWithItsCommandNotWithItsWatchers() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out pid took start i line_seconds
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # The verdict, then a writer that outlives the suite and its own parent — the shape the case bound's watcher had.
  # 20 s is long enough that a step waiting for it is unmistakable and short enough that a red run is not a wait of
  # its own.
  cat > "$d/suite.sh" <<'SUITE'
( sleep 20 ) &
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD the gate does not end while the writer lives, and a case that waited for it would
  # report the defect as its own wall clock. Eight seconds is four times what the step costs with no writer at all.
  for ((i = 0; i < 80; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "the step ran on after its command exited: still inside the gate ${took}s into a 20s writer that command left behind"
  fi
  wait "$pid" || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  line_seconds=$(printf '%s\n' "$out" | sed -n "s|^gate: bash $d/suite\\.sh — \([0-9][0-9]*\)s\$|\\1|p" | tail -1)
  [ -n "$line_seconds" ] || fail "the step's own line carries no duration: $out"
  [ "$line_seconds" -lt 8 ] \
    || fail "the step's wall clock (${line_seconds}s) covers the writer it left behind instead of its own command"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" \
    "and the verdict is still read from the stream the step wrote: $out"
  assert_contains "$out" "notes: all 1 cases passed" \
    "and the console carries the suite's own line, so the step loses nothing to the writer it left behind: $out"
  return 0
}

# A step is given a stdin of its own (issue #947). Every step inherits whatever the gate inherited, and for a run
# started from a shell that is the terminal. The gate starts a step as its own process group (`set -m`), so on a
# terminal with job control that group is a *background* group, and a read from it raises `SIGTTIN`: measured
# 2026-11-16, the pre-flight's base-red step `tools/tests/check-dex-gate-graph-selftest.sh` was found in state `T`
# (`do_signal_stop`) with its whole subtree, and `kill -CONT` twice, then `stty -tostop`, left all three stopped
# within two seconds — the stop was the read, not the terminal's write rule. The step was ended only by its bound
# 30 minutes later, 75 minutes of a 600-minute budget, and nothing in the engine diagnosed it: a step whose child is
# stopped prints nothing, so the run looked like a slow step. The case below is that shape and nothing about a
# terminal: a caller whose stdin delivers nothing, and a suite whose first act is a read.
case_gate_aStepCannotReadTheCallersStdin() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out fifo rc pid i start took
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=10\n'
  } >> "$conf"
  # A suite whose first act is a read of its own stdin, then its own verdict. A step given an empty stdin gets
  # end-of-file at once and goes on to the summary; a step that inherited the caller's waits on that read.
  cat > "$d/suite.sh" <<'SUITE'
if read -r line; then
  printf 'notes: the step read %s\n' "$line"
else
  printf 'notes: the step read nothing\n'
fi
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # A stdin that delivers nothing: the fifo's writer side is held read-write for the case's whole life, so the open
  # never waits on a reader that may never come (issue #774) and no byte ever arrives — a read blocks exactly as a
  # read of the terminal does.
  fifo="$d/stdin.fifo"; mkfifo "$fifo"
  exec 8<> "$fifo"
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) < "$fifo" > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD the step waits on that read until its own ten-second bound, and a case that waited
  # would report the defect as its own wall clock. Thirty seconds is three times the bound the profile names here.
  for ((i = 0; i < 300; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the gate never returned: still inside a step whose command reads its stdin after ${took}s"
  fi
  wait "$pid"
  rc=$?
  exec 8>&-
  out=$(cat "$log")
  assert_eq "0" "$rc" "the gate ran the step that reads its stdin to completion: $out"
  assert_contains "$out" "notes: the step read nothing" \
    "the step's read returned end-of-file instead of reaching the caller's stdin: $out"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" \
    "and the suite's own summary is the gate's verdict: $out"
  return 0
}

# A gate step is bounded (issue #311). The gate was the one clock inside a child that no recorded value answered: the
# run bounds a child with `LOOP_CHILD_MAX_SECONDS`, the suite bounds one case with `LOOP_CASE_MAX_SECONDS`, and a step
# of the gate had no bound at all — measured 2026-10-25, one `tools/loop/tests/loop-selftest.sh` step held a worker for its whole
# wall-clock, and the run ended that worker while its gate log already read `LOOP-GATE: tests=558 failures=0 errors=0`
# and its evidence check already read PASS. The case below is that shape and nothing about the loop's own suites: a
# suite that never returns, a profile whose step bound is two seconds, and a console and a tally that must name the
# step the bound answered.
case_gate_aStepIsBoundedAndTheOverrunNamesIt() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out rc pid start took i
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=2\n'
  } >> "$conf"
  # A suite that prints, then waits for a writer of its own and never returns: its own line is what proves the gate
  # still read the stream it wrote, and the writer is what the bound has to end together with the step.
  cat > "$d/suite.sh" <<'SUITE'
printf 'notes: a case that never returns\n'
( sleep 30 ) &
wait
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD no clock answers this step, so a case that waited for the gate would report the
  # defect as its own wall clock and the suite's bound would end the case rather than read the gate. Twenty seconds is
  # ten times the bound the profile names here.
  for ((i = 0; i < 200; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "the step ran past its bound: still inside the gate ${took}s into a suite that never returns, with the bound set to 2s"
  fi
  wait "$pid"; rc=$?
  out=$(cat "$log")
  assert_eq "1" "$rc" "a step the bound ended fails the gate instead of reporting it green: $out"
  assert_contains "$out" "the step overran its bound of 2s and was ended" \
    "the console names the step that overran and the bound that answered it: $out"
  assert_contains "$out" "notes: a case that never returns" \
    "and the suite's own line still reached the console, so the bound costs no output: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" "LOOP-GATE-STEP: bash $d/suite.sh exceeded 2 s" \
    "the tally names the step the bound ended, so a reader of the evidence sees which suite overran: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'errors="1"' \
    "and an ended step is an error of that step, not a suite that passed"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0"' \
    "with no case invented for the step that did not report one"
  assert_contains "$out" "LOOP-GATE: tests=" "the gate still prints its one verdict line: $out"
  return 0
}

# The tally is derived from the streamed output and not from a second observation of it (issue #269): the numbers
# the run's check reads and the lines an operator saw are the same bytes. A failing suite keeps the gate's exit
# status and its own failing line, so the verdict is still the suite's and the failure text is not lost.
case_gate_aFailingSuiteIsReadFromTheSameStream() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$d/suite.sh" <<'SUITE'
printf 'FAIL notes#aCaseThatFails — the reason it failed\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a failing suite still fails the gate: $out"
  assert_contains "$out" "FAIL notes#aCaseThatFails — the reason it failed" \
    "the failing case's own line is on the console, which is where an operator reads the failure"
  assert_contains "$out" "LOOP-GATE: tests=3 failures=2" "the verdict carries the summary's numbers: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="3" failures="2"' \
    "and the tally is the summary the same stream carried, not a re-run's"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" "FAIL notes#aCaseThatFails" \
    "with the failure text kept, so the evidence names what went red"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'errors="0"' \
    "and a suite that reported its own failure count is not also an error"
  return 0
}

# A suite that reported nothing is recorded as an error, never as one failing test (issue #268). The gate's tally
# said `tests="1" failures="1"` for a compiled step that died at configuration (`BUILD FAILED in 21s`, no test task
# reached its action), because `n=1` and `f=1` existed so a failing suite could not contribute zero — a number the
# suite never reported, so a tally meant to prove what ran became evidence that something ran. The two facts are
# kept apart: the case and failure counts are the suite's own, and a suite that failed without a summary carries
# `tests="0"` with `errors="1"`.
case_gate_aFailingSuiteWithNoSummaryInventsNoTest() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that dies before a single case can run: it writes no summary line at all.
  cat > "$d/suite.sh" <<'SUITE'
printf 'Could not create task :app:mergeNativeSbom\n' >&2
printf 'BUILD FAILED in 21s\n' >&2
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a suite that reported nothing still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=0 errors=1" \
    "the gate's line states the suite reported no case, and one error: $out"
  assert_contains "$out" "failing: bash $d/suite.sh" \
    "and it is still named as the suite that failed: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="0" errors="1"' \
    "the tally the run's own check reads invents no test: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_not_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="1"' \
    "no phantom case is recorded where none executed"
  return 0
}

# The tally of the profile's own compiled command is a dotfile (issue #278): a tally's name is the command
# sanitised, and `./gradlew test -PforceTests --no-build-cache` keeps its leading `.`, so the one tally that
# records the build was `._gradlew_test_-PforceTests_--no-build-cache.xml` — a plain `ls` printed five files where
# the directory held six, and `tally/*.xml` missed it. The round-3 reviewer of #273 read that copy as short and
# refused a round on a tally that was present. The `./` prefix is stripped before the name is built, so every
# reader that lists or globs finds the file.
case_gate_aCompiledStepsTallyIsNotHidden() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out visible f globbed
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD="./gradlew test"\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # The command the profile names runs from the project root, which is where `./` resolves: a stub of that shape,
  # so the case reads the name the gate builds and nothing about Gradle.
  cat > "$p/gradlew" <<'GRADLEW'
printf 'notes: all 1 cases passed\n'
GRADLEW
  chmod +x "$p/gradlew"
  printf 'class A\n' > "$p/a.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  # A reader that lists the directory without `-A`: a dotfile is the one tally a plain `ls` does not print. The
  # directory also holds the gate's own log now (`tools/loop/gate.sh` writes it beside the tallies, issue #853), so
  # the count is of the tallies a glob finds and never of every file the directory carries.
  visible=$(ls -1 "$d"/tally/*.xml 2>/dev/null | grep -c . || true)
  assert_eq "1" "$visible" \
    "a plain ls prints the compiled step's tally (the directory holds: $(ls -A "$d/tally" 2>/dev/null | tr '\n' ' '))"
  # …and the shell glob the round's evidence was read with finds the same file, under the command's own name.
  globbed=""
  for f in "$d"/tally/*.xml; do [ -f "$f" ] && globbed="$globbed$(basename "$f") "; done
  assert_eq "gradlew_test.xml " "$globbed" \
    "a *.xml glob finds the tally of a ./ command, named after the command without its ./ prefix (the directory holds: $(ls -A "$d/tally" 2>/dev/null | tr '\n' ' '))"
  return 0
}

# A step that names its failing tests reports a failure, not an environment fault (issue #916). `finish_step` read a
# suite's numbers out of the summary shape this tree's own shell suites print (`<name>: M of N cases failed`) and
# counted everything else as an error, so a compiled step reported `failures=0 errors=1` however many of its tests
# had failed — the shape a JVM test task writes is `<task> FAILED`, one `<class> > <case> FAILED` per failing test
# and the error that ended it, and no summary at all. Measured 2026-11-14 (issue #916): a gate over two broken
# tests recorded `tests=46 failures=0 errors=2`, and the run read "my change broke a test" as "the JVM fell over".
# The step's own named cases are its failures; a step that named none stays the error #268 made it.
case_gate_aTestFailureIsAFailureNotAnError() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # One test task of a JVM build whose two cases failed, in the shape the task prints: the task line, the two
  # per-test lines, the error under each — and no `M of N cases failed` summary anywhere in the stream.
  cat > "$d/suite.sh" <<'SUITE'
printf '> Task :app:testMobileDebugUnitTest FAILED\n'
printf 'com.example.SpecTest > theFirstCase FAILED\n'
printf '    java.lang.AssertionError: expected:<14.0> but was:<7.0>\n'
printf '        at com.example.SpecTest.theFirstCase(SpecTest.java:42)\n'
printf 'com.example.SpecTest > theSecondCase FAILED\n'
printf '    java.lang.AssertionError at SpecTest.java:57\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step whose own tests failed still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=2 errors=0" \
    "the two cases the step named are its failures, and it is not also an error: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="2" errors="0"' \
    "the tally the run's own check reads carries the same three numbers, no case invented: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$out" "com.example.SpecTest > theFirstCase FAILED" \
    "the failing case's own line is on the console, which is where an operator reads the failure"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'com.example.SpecTest > theSecondCase FAILED' \
    "and the tally keeps the failing cases' own lines as its failure text"
  return 0
}

# A step that named no failing case is the error #268 made it, whatever text it printed (issue #916). The failures
# `finish_step` reads are the `<class> > <case> FAILED` lines the step itself named, and a second arm counted any
# `AssertionError` text as a failing case — so a stream that carried a test task's own `FAILED` header and the
# throwable under it, and no per-test line, was tallied `failures=1`: a case the step never reported, in the record
# the run's own check reads for a red claim. Measured 2026-11-18 (base 7aea9b5d): the shape below tallies
# `LOOP-GATE: tests=0 failures=1 errors=0` against an engine at that base, and the change deleted the arm.
case_gate_aLoneAssertionErrorIsNotACase() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A test task whose failure the stream reports without naming the case it was for: the task's own header, the
  # throwable under it, and no `<class> > <case> FAILED` line anywhere in the stream.
  cat > "$d/suite.sh" <<'SUITE'
printf '> Task :app:testMobileDebugUnitTest FAILED\n'
printf '    java.lang.AssertionError: expected:<1> but was:<2>\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step that failed without naming a case still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=0 errors=1" \
    "the step named no case, so it contributes the error and no failure: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="0" errors="1"' \
    "the tally the run's own check reads states no case, no failure and one error: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$out" "failing: bash $d/suite.sh" \
    "and the step is still named as the one that failed: $out"
  return 0
}

# The log a red gate is attributed from is the gate's own (issue #853): the run reads the failing case and its rerun
# command out of that file through `tools/gate-attribute.sh`, and a log the gate did not write leaves every red
# `unattributable`. The file is written beside the tallies the profile names and carries the step block and the
# verdict the console printed, so the reader has one source for the case.
case_gate_aRedGateWritesTheLogItIsAttributedFrom() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/gate-attribute.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out log
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD="./gradlew test"\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$p/gradlew" <<'GRADLEW'
printf 'notes: all 1 cases passed\n'
GRADLEW
  chmod +x "$p/gradlew"
  printf 'class A\n' > "$p/a.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  log="$d/tally/gate.log"
  assert_contains "$out" "LOOP-GATE-LOG: $log" "the gate names the log it writes beside its tallies: $out"
  [ -f "$log" ] || fail "the gate wrote no log beside its tallies: $(ls -A "$d/tally" 2>/dev/null | tr '\n' ' ')"
  assert_contains "$(cat "$log")" 'gate: ./gradlew test' \
    "the log carries the step block the console printed: $(cat "$log")"
  assert_contains "$(cat "$log")" 'LOOP-GATE: tests=' "and the verdict line a reader takes the failing case from"
  # The one derivation of a red gate's facts reads this file and nothing else, so its answer is what the gate's own
  # log yields — a gate whose one case passed has no failing case to name.
  assert_contains "$(bash "$LOOP_ENGINE/../gate-attribute.sh" "$log")" 'case: none — every case this log reports passed' \
    "and tools/gate-attribute.sh reads the case out of the file the gate wrote"
  return 0
}

# The gate reports what an iteration cost (this change): a suite's wall clock used to be invisible, so "the
# self-test costs twelve minutes" could only be established with a stopwatch and a `ps` over a running process,
# and an iteration that has to be made cheaper could not say which suite it was paying for. Each suite's seconds
# are printed beside its own command, carried in the summary the run records as its gate claim, and written into
# the tally the run's own check reads.
case_gate_theSummaryNamesWhatEachSuiteCost() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out tally seconds line_seconds
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite whose own wall clock is known to within a second: the gate's number has to carry it, and the number
  # is read out of the run rather than stated in the case — a hard-coded `2s` would pass on a suite that never
  # slept, which is the one thing this case must not do.
  cat > "$d/suite.sh" <<'SUITE'
sleep 2
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  assert_matches "$out" "gate: bash $d/suite\.sh — [0-9]+s" \
    "the suite's own line names how long it ran: $out"
  seconds=$(printf '%s\n' "$out" | sed -n 's/.*suite\.sh \([0-9][0-9]*\)s).*/\1/p' | tail -1)
  [ -n "$seconds" ] || fail "the gate's summary carries no duration beside the command: $out"
  [ "$seconds" -ge 2 ] || fail "the duration is below the suite's own sleep: ${seconds}s"
  # All three readers carry the same number, and the suite's own line is read out of the run rather than matched
  # by shape: a line that says the right thing about a wrong number would otherwise pass.
  line_seconds=$(printf '%s\n' "$out" \
    | sed -n "s|^gate: bash $d/suite\\.sh — \([0-9][0-9]*\)s\$|\\1|p" | tail -1)
  assert_eq "$seconds" "$line_seconds" \
    "the suite's own line carries the same number as the gate's summary: $out"
  tally=$(cat "$d"/tally/*.xml 2>/dev/null)
  assert_contains "$tally" "time=\"$seconds\"" \
    "and the tally the run's own check reads carries the same number: $tally"
  return 0
}

# The gate owes one step per owed command and ran them one after the other (issue #801): `run_step` owned one
# `$stream`, one status file and one clock, so the four shell suites a `tools/loop/**` delta owes waited behind each
# other and behind the build even though they share nothing but the read-only engine. The case names three stub
# suites that share nothing, each with an output file of its own, and reads the gate's own wall clock out of the run:
# nearer the longest step than the sum is the whole claim.
case_gate_independentStepsRunTogether() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out start took s tally
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-a;notes/*|./suite-b;notes/*|./suite-c"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=3\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Three steps that share nothing: each sleeps the same 3 s and touches an output file of its own, so a step the
  # gate dropped is visible as the file it never wrote, and three steps run one at a time are visible in the clock.
  # The commands are named from the project root and kept short on purpose: a tally is named after its command and
  # only its first 80 characters survive, so three absolute paths under one scratch directory would share one file.
  for s in a b c; do
    cat > "$p/suite-$s" <<SUITE
sleep 3
: > "$d/touched-$s"
printf 'notes: all 1 cases passed\n'
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  start=$SECONDS
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  took=$((SECONDS - start))
  # The sum is 9 s and the longest step is 3 s: 7 s is nearer the longest than the sum, and loose enough that a busy
  # host does not make a green engine red.
  [ "$took" -lt 7 ] \
    || fail "the gate spent ${took}s on three steps of 3 s each — nearer their sum than the longest, so they ran one at a time"
  for s in a b c; do
    [ -e "$d/touched-$s" ] || fail "the step of suite-$s never ran: the wave dropped a step"
  done
  assert_contains "$out" 'LOOP-GATE-POOL: ' "the log names the pool it ran under: $out"
  assert_contains "$out" 'LOOP-GATE: tests=3 failures=0' "every step's own case is in the verdict: $out"
  for s in a b c; do
    tally=$(cat "$d/tally/suite-$s.xml" 2>/dev/null)
    assert_contains "$tally" 'tests="1"' "suite-$s carries its own tally: $tally"
  done
  return 0
}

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
case_gate_aBaseRedStepIsSubtractedAndNamed() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base log out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one;notes/*|./suite-two"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Two steps, both red before the change, one case each: the numbers each reports are its own.
  for s in one two; do
    cat > "$p/suite-$s" <<SUITE
printf 'FAIL notes#aCaseThatWasRed-$s\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The pre-flight, taken on the base tree itself: it names each red step and the case that failed there, and that
  # output is what the state records — one reader of the shape, so the two gates below subtract the same pairs.
  log="$d/base-red.log"
  # 1 is a base that carries red — the measurement, not a failure: the command fails here only when it measured neither.
  rc=0
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base-red --base "$base" ) > "$log" 2>&1 || rc=$?
  case "$rc" in 0|1) : ;; *) fail "the pre-flight did not run (exit $rc): $(cat "$log")" ;; esac
  assert_contains "$(cat "$log")" 'LOOP-BASERED-STEP:./suite-one|1' \
    "the pre-flight names the red step and its count: $(cat "$log")"
  assert_contains "$(cat "$log")" 'LOOP-BASERED-CASE:./suite-two|notes#aCaseThatWasRed-two' \
    "and the case that failed beside it: $(cat "$log")"
  # The pre-flight is not the item's measurement: it holds no tally lock and leaves no carrier behind.
  [ -z "$(ls -A "$d/tally" 2>/dev/null)" ] || fail "the pre-flight wrote into the tally directory: $(ls -A "$d/tally")"
  # The change: one path the map owes both steps, and neither script's red touched by it.
  printf 'a changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  ( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" base-red --from "$log" --base "$base" ) \
    >/dev/null 2>&1 || fail "the pre-flight's output was not written into the state"
  assert_contains "$(jq -c '.run.baseRed' "$state")" 'notes#aCaseThatWasRed-two' \
    "the run's record carries the case the base was red for: $(jq -c '.run.baseRed' "$state")"
  # ── first half: red on the base and red for no new case is a carrier, subtracted and named ──────────────────
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "a step red on the base and red for no new case is not a red gate: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "the gate names the step it subtracted: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-two:1' "and the step beside it: $out"
  assert_contains "$out" 'tests=4 failures=0 errors=0' "the tally it subtracted from is the green one: $out"
  assert_contains "$out" 'base-red: ./suite-one:1, ./suite-two:1' "the verdict quotes the red it carried: $out"
  assert_contains "$(cat "$d/tally/gate.log" 2>/dev/null)" 'LOOP-GATE-BASERED:./suite-two:1' \
    "the gate's own log carries the line too: $(cat "$d/tally/gate.log" 2>/dev/null)"
  assert_contains "$(jq -c '.run.baseRedUsed.steps' "$state")" '"./suite-two":1' \
    "and the run's record says what the gate subtracted: $(jq -c '.run.baseRedUsed' "$state")"
  # ── second half: red on the base *and* red for a case the base never had is still red ──────────────────────
  cat > "$p/suite-two" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed-two\n'
printf 'FAIL notes#aNewCaseTheBaseNeverHad\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  chmod +x "$p/suite-two"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a case the base never had' >/dev/null 2>&1 \
    || fail "could not commit the new failing case"
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step red for a case the base never had is still red: $out"
  assert_contains "$out" '— failing: ./suite-two' "the verdict names that step: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "the carrier beside it is still subtracted and named: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-two:1' \
    "the step's own base-red pair leaves the tally: $out"
  case "$out" in *'LOOP-GATE-BASERED:./suite-two:2'*)
    fail "a step red for a new case had all of its red subtracted as the base's: $out" ;; esac
  assert_contains "$out" 'tests=5 failures=1' "the new case is counted and the base's pair is not: $out"
  return 0
}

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
case_gate_theBaseStateIsMeasuredWhenTheGateFirstNeedsIt() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base wt out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one;notes/*|./suite-two"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # `suite-one` is red on the base, `suite-two` is green there: only the step the gate finds red may be measured.
  cat > "$p/suite-one" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
  cat > "$p/suite-two" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  chmod +x "$p/suite-one" "$p/suite-two"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The item's tree is a worktree of the project, and the project stays at the base — the layout a run works in, where
  # the gate measures the item's delta and the base state has to be measured somewhere the delta is not.
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'a changed note\n' > "$wt/notes/a.md"
  git -C "$wt" add -A >/dev/null 2>&1 && git -C "$wt" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the item's worktree"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  # Nothing measured the base before the gate ran: the run has no pre-flight left to take.
  assert_eq "null" "$(jq -r '.run.baseRed // "null"' "$state")" \
    "the run records no base state before a gate asks for one: $(jq -c '.run' "$state")"
  # ── the gate finds the step red, measures it on the base itself, and subtracts what it measured ──────────────────
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "the gate measured the step's base state and carried the red it found: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED-MEASURE:./suite-one' \
    "the gate names the step it goes to measure: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "and subtracts the pair the base carried: $out"
  assert_contains "$out" 'tests=3 failures=0 errors=0' "leaving a tally with no red of its own: $out"
  assert_eq "$(printf '%s' "{\"./suite-one\":[\"notes#aCaseThatWasRed\"]}")" \
    "$(jq -c '.run.baseRed' "$state")" \
    "the run's record holds the step it measured, and only that step: $(jq -c '.run.baseRed' "$state")"
  assert_eq "$base" "$(jq -r '.run.baseRedBase' "$state")" \
    "and names the commit the measurement was taken on: $(jq -c '.run.baseRedBase' "$state")"
  assert_contains "$(jq -c '.run.baseRedUsed.steps' "$state")" '"./suite-one":1' \
    "the gate in the worktree wrote the run's own record: $(jq -c '.run.baseRedUsed' "$state")"
  assert_contains "$(cat "$(dirname "$state")/base-red.log" 2>/dev/null)" 'LOOP-BASERED-STEP:./suite-one|1' \
    "the measurement's own output is kept beside the run: $(cat "$(dirname "$state")/base-red.log" 2>/dev/null)"
  # ── the second gate reads what the first measured, and measures nothing ──────────────────────────────────────────
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "the second gate carries the red the record already holds: $out"
  case "$out" in *'LOOP-GATE-BASERED-MEASURE:'*)
    fail "the second gate measured a step the run's record already held: $out" ;; esac
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "and subtracts the same pair from the record: $out"
  case "$out" in *'LOOP-GATE-BASERED-UNMEASURED:'*)
    fail "a step the record holds was reported as unmeasured: $out" ;; esac
  return 0
}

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
case_gate_aStepIsNotHandedTheItemsSession() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base canary var out rc vars handed seen declared
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  canary="$d/canary"
  # The step reports what it was handed, one line per fact, into a canary file: the gate keeps a suite's stdout to
  # itself, and a step's output is read from its own file, so a canary is the one place a case can read it from. The
  # value printed for an absent variable is `<unset>`, so a variable the gate handed over empty is still a red.
  #
  # The names are the gate's own declaration, read out of it rather than copied: a fact added to `item_session_vars` is
  # one the case then asserts, and a fact the adapter exports for a child but the list does not carry is named by the
  # second check below — the class is closed at the adapter's exports plus the switch, so a fact that leaks in between
  # the two is caught here instead of by paying the leg (issue #980).
  # The class the case asserts: the gate's own declaration, read out of it rather than copied, so a fact added to
  # `item_session_vars` is one the case then asserts. A tree that declares no list is the tree before this rule — the
  # class is then read from the adapter's exports and the switch instead, so the case names the facts the step was
  # handed rather than failing on a missing declaration. The second check closes the other side: a fact the adapter
  # exports for every child of the item and the list does not carry is named before any step runs (issue #980).
  declared=$(sed -n 's/^[[:space:]]*export \(LOOP_[A-Za-z_]*\)=.*$/\1/p' "$LOOP_ENGINE/../pi-child-events.sh" | sort -u)
  [ -n "$declared" ] || fail "the adapter exports no LOOP_ fact, so the class this case checks has no source"
  vars=$(sed -n '/^item_session_vars=(/,/)[[:space:]]*$/p' "$LOOP_ENGINE/gate.sh" \
    | sed -e '1s/^item_session_vars=(//' -e 's/\\[[:space:]]*$//' -e 's/)[[:space:]]*$//' \
    | tr -s '[:space:]' ' ')
  [ -n "$vars" ] || vars="$(printf '%s\n' $declared | tr '\n' ' ')LOOP_CHILD_EVENTS LOOP_BASE_RED"
  for var in $declared; do
    case " $vars " in
      *" $var "*) ;;
      *) fail "$var is exported for every child of the item and is not in the gate's item_session_vars, so a step is handed it" ;;
    esac
  done
  {
    printf '#!/usr/bin/env bash\n'
    printf ': > %s/canary\n' "$d"
    printf 'printf "RAN=1\\n" >> %s/canary\n' "$d"
    for var in $vars; do
      printf 'printf "%%s=%%s\\n" %s "${%s-<unset>}" >> %s/canary\n' "$var" "$var" "$d"
    done
  } > "$d/step.sh"
  chmod +x "$d/step.sh"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|%s/step.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The change the step is owed by: a path this profile gates, in a commit of its own — a gate asked for a delta
  # against its own HEAD owes nothing at all, and a step that never runs proves no absence.
  printf 'a changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  # The environment exactly as a child of the item hands it to this gate — every fact `run.sh` and
  # `tools/pi-child-events.sh` export for one child, and the switch a base-red measurement sets — so a step that sees
  # any of it is a step measured in the item's session.
  rc=0
  out=$( cd "$p" && \
    LOOP_CONF="$conf" \
    LOOP_TOOL_RESULT_MAX_CHARS=6000 \
    LOOP_REPEAT_READ=refuse \
    LOOP_CHILD_SESSION=item-worker-gate \
    LOOP_TOOL_RESULT_TRIM_RECORD="$d/tool-result-trims.log" \
    LOOP_TOOL_RESULT_LEDGER="$d/tool-result-ledger.tsv" \
    LOOP_CHILD_EVENTS="$d/events.jsonl" \
    LOOP_BASE_RED=off \
    bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) || rc=$?
  assert_eq "0" "$rc" "the step is measured whatever session the gate was started in: $out"
  handed=$(cat "$canary" 2>/dev/null || true)
  seen=$(printf '%s' "$handed" | tr '\n' ' ')
  # The step ran at all, so the absences below are absences and not an empty canary.
  assert_contains "$handed" 'RAN=1' \
    "the step ran and reported what it was handed: [$seen] ($out)"
  for var in $vars; do
    assert_contains "$handed" "$var=<unset>" \
      "a measured step is the project's command and not a child of the item session, so it is handed no $var — it saw [$seen] ($out)"
  done
  return 0
}

case_gate_aFailingSuitesTallyIsUnchangedByItsNeighbours() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc tally failing ok_cases
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-ok;notes/*|./suite-red;notes/*|./suite-ok2"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=3\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  cat > "$p/suite-ok" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  # The failing step reports its own numbers: 3 cases, 2 of them failed. Its neighbours report one case each, so a
  # tally that borrowed from the step beside it cannot read as its own.
  cat > "$p/suite-red" <<'SUITE'
sleep 1
printf 'FAIL notes#aCaseThatFails — the reason it failed\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  cat > "$p/suite-ok2" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  chmod +x "$p/suite-ok" "$p/suite-red" "$p/suite-ok2"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a failing step still fails the gate: $out"
  assert_contains "$out" 'LOOP-GATE: tests=5 failures=2' "the verdict is the three steps' own numbers: $out"
  failing=$(printf '%s\n' "$out" | sed -n 's/.*— failing:\(.*\)$/\1/p' | tail -1)
  case "$failing" in *suite-red*) : ;; *) fail "the failing step is not the failing one the verdict names: $failing" ;; esac
  case "$failing" in *suite-ok*) fail "a passing neighbour is named among the failing steps: $failing" ;; esac
  tally=$(cat "$d/tally/suite-red.xml" 2>/dev/null)
  assert_contains "$tally" 'tests="3" failures="2"' "the failing step's tally is its own summary: $tally"
  for s in ok ok2; do
    tally=$(cat "$d/tally/suite-$s.xml" 2>/dev/null)
    assert_contains "$tally" 'tests="1" failures="0"' "suite-$s keeps the numbers it reported beside a red step: $tally"
  done
  ok_cases=$(printf '%s\n' "$out" | grep -c 'notes: all 1 cases passed' || true)
  assert_eq "2" "$ok_cases" "each passing step's own line reached the console, once each: $out"
  return 0
}

# A wave of several steps prints each step's output whole when the wave ends, and nothing of it while the wave runs
# (issue #801). Two writers on one console interleave their bytes, and the `gate: <command>` … `— <n>s` block is what
# a reader — and the attributing tool beside the engine — attributes a failure and its step from, so the pooled path
# buffers each step in the file that step owns and prints it under its own header once the wave has drained, in the
# profile's order. A wave of one still streams its lines as it writes them (issue #269); the narrower stream a wave
# of several gets is stated in this change's delta, `## MODIFIED Requirements` — "The gate streams a suite's output
# while it runs".
case_gate_aPooledWavePrintsEachStepWholeWhenItEnds() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log pid out s started a_line b_line block
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-a;notes/*|./suite-b"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=2\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Two suites that share nothing, each printing a line at once and then working for 3 s: a live console carries
  # that line while the suite runs, and a buffered one carries it only once both steps of the wave have ended. Each
  # step also leaves a marker of its own, so the case knows a running wave when it sees one.
  for s in a b; do
    cat > "$p/suite-$s" <<SUITE
printf 'first-$s: the suite starts\n'
: > "$d/started-$s"
sleep 3
printf 'last-$s: the suite ends\n'
printf 'notes: all 1 cases passed\n'
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Both steps are running — each wrote its own marker after printing its first line — so a live console would
  # already carry those lines. The wait has a bound of its own (30 s): a gate that never started the wave fails
  # here rather than reading an empty log as a pass.
  started=0
  for _ in $(seq 600); do
    if [ -e "$d/started-a" ] && [ -e "$d/started-b" ]; then started=1; break; fi
    sleep 0.05
  done
  [ "$started" -eq 1 ] || fail "the two suites of the wave never started together: $(cat "$log")"
  out=$(cat "$log")
  assert_not_contains "$out" 'first-a: the suite starts' \
    "no step of a wave reaches the console while the wave runs: $out"
  assert_not_contains "$out" 'first-b: the suite starts' \
    "and the step beside it does not either: $out"
  wait "$pid" || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  # Each step's bytes are its own and together: the line it wrote first, the line it wrote last and its summary sit
  # between its own header and its own duration line, and the block that opens first is the profile's first command.
  a_line=$(printf '%s\n' "$out" | grep -n '^gate: \./suite-a' | head -1 | cut -d: -f1)
  b_line=$(printf '%s\n' "$out" | grep -n '^gate: \./suite-b' | head -1 | cut -d: -f1)
  [ -n "$a_line" ] && [ -n "$b_line" ] || fail "each step of the wave is announced on its own header: $out"
  [ "$a_line" -lt "$b_line" ] || fail "the blocks keep the profile's order: $out"
  block=$(printf '%s\n' "$out" | sed -n "${a_line},$((b_line - 1))p")
  assert_contains "$block" 'first-a: the suite starts' "the first step's own early line is in its own block: $block"
  assert_contains "$block" 'last-a: the suite ends' "with the line it printed later: $block"
  assert_contains "$block" 'notes: all 1 cases passed' "and its summary: $block"
  assert_not_contains "$block" 'first-b' "the step beside it does not print inside it: $block"
  block=$(printf '%s\n' "$out" | sed -n "${b_line},\$p")
  assert_contains "$block" 'first-b: the suite starts' "the second step's block is whole as well: $block"
  assert_contains "$block" 'last-b: the suite ends' "with both of its lines: $block"
  assert_contains "$out" 'LOOP-GATE: tests=2 failures=0' "and the verdict is the sum of the two steps: $out"
  return 0
}

# One call answers what the worker used to spend a run of calls finding out (issue #246): the change's pathspec,
# the checks that pathspec owes, and the tallies the tree already carries. The block is what the item's bound
# asks for — one call per measurement, not one call per file.
case_measure_namesTheOwedChecksInOneBlock() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p conf base out canary
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  # The engine's own configuration, not the copy the caller's environment may name: the run exports
  # `LOOP_CONF` from the project tree while the engine under test sits in the worktree.
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  canary="$d/ran"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/notes-check;tools/*|tools-check"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that would leave a mark if anything ran it: the block names the check, it does not execute it.
  printf '#!/usr/bin/env bash\n: > %s\nprintf "notes: all 1 cases passed\\n"\n' "$canary" > "$d/notes-check"
  chmod +x "$d/notes-check"

  mkdir -p "$p/notes" "$p/tools/loop"
  printf 'a note\n' > "$p/notes/a.md"
  printf '# a tool\n' > "$p/tools/loop/tool.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  # one block: every line it prints is part of it, so a stray command's output would be visible as one
  assert_eq "0" "$(printf '%s\n' "$out" | grep -vc '^LOOP-MEASURE' || true)" "the block is the whole output: $out"
  assert_contains "$out" "notes-check" "the check the notes delta owes is named"
  assert_contains "$out" "tools-check" "the check the tools delta owes is named"
  assert_contains "$out" "notes/a.md" "and the path that owes the first one"
  assert_contains "$out" "paths=2 " "the pathspec the block answers for is counted"
  assert_contains "$out" "LOOP-MEASURE-END" "the block says where it ends"
  [ ! -e "$canary" ] || fail "the measuring command ran a check — it names what is owed, the gate runs it once"
  return 0
}

# The numbers a reviewer asks for by item: a scenario that names no case is a plan defect, and the tally a green
# claim quotes has to be in the block the worker holds, or the reviewer has to reconstruct it (issue #246).
case_measure_printsTheNumbersTheReviewerAsksFor() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out change
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally" "$d/evidence"
  printf '<?xml version="1.0"?>\n<testsuite name="g" tests="7" failures="0"></testsuite>\n' > "$d/tally/g.xml"
  printf '<?xml version="1.0"?>\n<testsuite name="r" tests="2" failures="1"></testsuite>\n' > "$d/evidence/red.xml"

  change="$p/openspec/changes/fix-demo"
  mkdir -p "$change/specs/demo" "$change/evidence"
  cp "$d/evidence/red.xml" "$change/evidence/red.xml"
  printf 'surface: 1 case added — grep -l demo tools/loop/tests/loop-cases.sh\n' > "$change/proposal.md"
  {
    printf '## ADDED Requirements\n\n### Requirement: A demo\n\n'
    printf '#### Scenario: One\n\n- **Case**: `demo#one`\n\n'
    printf '#### Scenario: Two\n\n- **Case**: `demo#two`\n'
  } > "$change/specs/demo/spec.md"
  # …and a third scenario that names no case: the block counts it instead of a reviewer adding it up.
  printf '#### Scenario: Three\n\n- **WHEN** nothing\n' >> "$change/specs/demo/spec.md"

  base=$(git -C "$p" rev-parse HEAD)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "scenarios=3 cases=2 unnamed=1" "the delta's scenarios are counted against the cases they name"
  assert_contains "$out" "tests=7 failures=0" "the gate's own tally is carried"
  assert_contains "$out" "tests=2 failures=1" "and the red tally the change's evidence carries"
  assert_contains "$out" "surface: 1 case added" "the proposal's surface record is quoted, not re-derived"
  return 0
}

# Two changes open at once are not the block's to choose between (issue #246, review round 1). It measured the
# alphabetically last open change, so a worker correcting one change read the other's scenario count and was
# never told; and the `--change` it documents resolved to nothing at all, because a bare name is not a directory.
# A name resolves under the open changes and, because a correction round works on a change that is already
# archived, under the archive too.
case_measure_refusesToGuessWhichChangeItMeasures() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$p/openspec/changes/fix-one/specs/demo" "$p/openspec/changes/fix-two/specs/demo"
  printf '#### Scenario: One\n\n- **Case**: `demo#one`\n' > "$p/openspec/changes/fix-one/specs/demo/spec.md"
  {
    printf '#### Scenario: Two\n\n- **Case**: `demo#two`\n\n'
    printf '#### Scenario: Three\n\n- **WHEN** nothing\n'
  } > "$p/openspec/changes/fix-two/specs/demo/spec.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'two open changes' >/dev/null 2>&1 \
    || fail "could not commit the two changes in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "ambiguous" "two open changes are named as ambiguous, not guessed between: $out"
  assert_contains "$out" "fix-one" "and both are named: $out"
  assert_contains "$out" "fix-two" "and the second of them too: $out"
  assert_not_contains "$out" "scenarios=" "no change's numbers are reported for a change the block could not pick"

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" --change fix-one 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded with --change: $out"
  assert_contains "$out" "scenarios=1 cases=1 unnamed=0" "the name the worker passed is the change it measured: $out"
  assert_contains "$out" "LOOP-MEASURE-CHANGE fix-one" "and the block says which one it measured: $out"

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" --change fix-nope 2>&1 )
  assert_eq "0" "$?" "a name that resolves nowhere still prints a block: $out"
  assert_contains "$out" "not-found" "and it is named rather than read as 'no change': $out"
  return 0
}

# A directory of more tallies than the block prints is not a directory of twenty (issue #246, review round 1): the
# block stopped at its limit and said nothing, so a reader took the silence for the whole tree. The line that
# says how many it withheld is what makes the cap a fact rather than a truncation.
case_measure_saysHowManyTalliesItWithheld() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out i
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally"
  for i in $(seq 1 25); do
    printf '<?xml version="1.0"?>\n<testsuite name="s%s" tests="3" failures="0"></testsuite>\n' "$i" \
      > "$d/tally/s$i.xml"
  done
  base=$(git -C "$p" rev-parse HEAD)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_eq "20" "$(printf '%s\n' "$out" | grep -c '^LOOP-MEASURE-TALLY ' || true)" \
    "the block lists at most twenty tallies per directory: $out"
  assert_contains "$out" "LOOP-MEASURE-TALLY-MORE" "and says that it withheld some: $out"
  assert_contains "$out" "5 of 25" "with the number withheld against the number it found: $out"
  return 0
}

# The two facts a change used to take by hand and a reviewer could not check: the suite's declared case count and
# the gate's own timing (issue #244). The count is a command's output — the profile's case-listing command, named
# beside the number so it can be reproduced — and the timing is summed from the `time` the gate's own tallies
# carry, so a change quoting "the gate took 12 s" quotes a measurement and not a stopwatch nobody kept. A profile
# that names no case-listing command says so rather than leaving the line out, because a missing line reads as a
# count of zero.
case_measure_printsTheSuiteCountAndTheGateTiming() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf conf2 base out
  d=$(scratch); p=$(new_project)
  printf 'state#one\nstate#two\nstate#three\n' > "$d/cases.sh"
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    # The profile's case-listing command: the count is this command's output, and the block names the command
    # beside it so the number is reproducible rather than a count taken by hand.
    printf 'LOOP_SUITE_CASES_CMD="cat %s/cases.sh"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally"
  printf '<?xml version="1.0"?>\n<testsuite name="s1" tests="4" failures="0" errors="0" time="7"></testsuite>\n' > "$d/tally/s1.xml"
  printf '<?xml version="1.0"?>\n<testsuite name="s2" tests="3" failures="0" errors="0" time="5"></testsuite>\n' > "$d/tally/s2.xml"
  base=$(git -C "$p" rev-parse HEAD)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "LOOP-MEASURE-SUITE cases=3" "the declared case count is carried: $out"
  assert_contains "$out" "cmd=cat $d/cases.sh" "with the command that printed it, so the number is reproducible"
  assert_contains "$out" "LOOP-MEASURE-GATE seconds=12 suites=2" \
    "and the gate's own timing is summed from the tallies it wrote: $out"
  assert_contains "$out" "time=7s" "a tally line carries its own measured wall clock: $out"

  # A profile that names no case-listing command: the block says so instead of omitting the line, which a reader
  # would take for a count of zero.
  conf2="$d/none.conf"
  sed '/^LOOP_SUITE_CASES_CMD=/d' "$LOOP_ENGINE/loop.conf" > "$conf2"
  grep -q '^LOOP_SUITE_CASES_CMD=' "$conf2" && fail "this case could not strip the case-listing command from the profile"
  printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d" >> "$conf2"
  out=$( cd "$p" && LOOP_CONF="$conf2" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded without the key: $out"
  assert_contains "$out" "LOOP-MEASURE-SUITE cases=-" "a profile with no case-listing command is named, not silent: $out"
  assert_contains "$out" "no case-listing command" "and the absence is spelled out: $out"
  return 0
}

case_prompt_workerIsHandedTheMeasureBlock() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt reference text measure conf
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The measuring block's long form is the file the prompt names since issue #1082: a turn re-reads the prompt, and the
  # block is consulted once when the question arises — so what the child is told is the two files read together, and
  # that is what is asserted here.
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "the reference file the prompt names was not rendered"
  text=$(cat "$prompt" "$reference")
  measure=$(sed -n 's/^LOOP_MEASURE_CMD="\(.*\)"/\1/p' "$LOOP_ENGINE/loop.conf")
  [ -n "$measure" ] || fail "the configuration names no measuring command"
  assert_contains "$text" "$measure" "the worker is handed the measuring command from loop.conf"
  assert_contains "$text" 'LOOP-MEASURE' "and the prefix the block's lines carry"
  assert_contains "$text" 'It runs none' "and that the block runs no check — the gate runs once"
  assert_contains "$text" 'cited, not read again' "a file read once is cited, never read a second time"
  # The number rule (issue #244): the worker is told that a quoted number is a command's output, and that a
  # number with neither the block nor a command behind it is not a claim — so it is the worker's job to leave it
  # out, not the reviewer's to catch a guess and buy a second round.
  assert_contains "$text" 'A number the change quotes is the output of a command in its record' \
    "the worker is told what makes a number a claim"
  assert_contains "$text" 'is not a claim' "and that a number with no command behind it is not one"
  assert_contains "$text" 'command in its record' "the rule names where a number's proof lives"
  assert_contains "$text" 'LOOP-MEASURE-SUITE cases=' "the declared case count is named as a block line"
  assert_contains "$text" 'LOOP-MEASURE-GATE seconds=' "and so is the gate's own measured timing"
  return 0
}

# The split between the two children, which neither prompt named before issue #816: the block's `LOOP-MEASURE-CHECK`
# lines are the gate's selection, and the change child's own selection is the named red case plus the cases its delta
# reaches. Item #798's change child ran 129 cases in 219.93 s and 349 cases in 446.01 s inside its own session
# (`items/798/scoped-run-group.log:394-395`, `items/798/scoped-from-git.log`), and the round before its gate still
# graded the four checks it had not run `UNPROVEN` for want of a carried log (`items/798/pre-gate-review.md:83`) — the
# same round the gate child then answered by running both selections again.
case_prompt_theChangeChildCitesTheMeasureBlockAndRunsNoSuite() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt reference text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The split of the block between the two children is one of the blocks the prompt consults since issue #1082, so the
  # child is told it by the prompt and by the reference file the prompt names — the two files are read together here.
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "the reference file the prompt names was not rendered"
  # The section is wrapped prose, so the text is flattened before it is asserted: the sentence that carries the rule
  # straddles a line break (`… the cases your` / `delta reaches: …`), and a literal substring over the wrapped text
  # fails on the paragraph's line breaks rather than on the rule. Item #816's own gate was red on exactly that: its
  # case was written while `worker.md` held the sentence on one line, a later commit rewrapped the paragraph, and the
  # red case was landed unread (`items/816/gate.log:1201` — `loop-selftest: 1 of 357 cases failed`).
  text=$(cat "$prompt" "$reference" | tr '\n' ' ')
  assert_contains "$text" 'gate owns the full selection' \
    "the change child is told the block's check lines belong to the gate (issue #816)"
  assert_contains "$text" 'the named red case and the cases your delta reaches' \
    "and which selection is its own"
  assert_contains "$text" 'cite the block' \
    "so every other check is cited from the block rather than run"
  # The absence half: the template is an engine file, so it names no project command — and the gate's own narrowed
  # selection is the one command a child that ran it would be handed.
  assert_not_contains "$text" '--from-git' \
    "no gate selection stands in the change child's prompt as a command to run"
  assert_not_contains "$text" 'run the whole suite' \
    "and no instruction to run the suite stands beside the split"
  return 0
}

# The other half of the same rule (issue #816): the round before the gate may refuse a claim the gate cannot settle,
# and a check the gate will run is not one of them — graded `UNPROVEN` for want of a log, it is the refusal that sends
# the change child back to run the selection the gate owns. The prompt rendered here is the one the run hands that
# round, so the section `pre-gate-review.md` is the text under test.
case_prompt_thePreGateRoundRefusesOnlyWhatTheGateCannotSettle() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/pre-gate-review.md tools/loop/prompts/reviewer.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md"
  [ -f "$prompt" ] || fail "the round before the gate was not rendered: no prompt at $prompt"
  # Flattened for the same reason as its sibling: the asserted sentences are wrapped prose.
  text=$(tr '\n' ' ' < "$prompt")
  assert_contains "$text" 'check the gate will run' \
    "the round is told a check the gate owns is not its to refuse (issue #816)"
  assert_contains "$text" 'for want of a log' \
    "and that no log the change child did not produce makes such a check unproven"
  assert_contains "$text" 'the gate cannot settle' \
    "and what it may refuse instead"
  assert_contains "$text" "the measuring command's block" \
    "citing the measuring command's block as the line such a verdict stands on"
  # The round before the gate is the same reviewer handed one more section, so the clause issue #954 added beside the
  # output contract reaches it too: it is the round of the two that ran twice per item asking whether to start.
  assert_contains "$text" 'non-interactive' \
    "and that this round is non-interactive like the round that follows the gate (issue #954)"
  assert_contains "$text" 'never ask a question' \
    "because neither round has a person to answer one"
  return 0
}

# The floor `next` refuses by is the other clock the run answers "may this item start?" with, and it is the same
# measurement as the child's bound: an item started with the floor's minutes left can pay for its gate and lose the
# phases after a green round — the loss the child's bound no longer takes, through the other door (issue #663, found
# in the review of the change that fixed the bound). The case reads the two recorded numbers, because that is where
# the relation lives; `state#floorWithNoHistoryIsTheConfiguredMinimum` and its neighbours read the floor's *use*.
case_state_theItemFloorIsOnlyBelowWhatOneItemsGateOwes() {
  # files: tools/loop/loop.conf
  local floor owes
  floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  [ -n "$floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"
  case "$floor" in ''|*[!0-9]*) fail "LOOP_ITEM_FLOOR_MINUTES is not a number: $floor" ;; esac
  # A project with no gate owes nothing by the gate key, and the floor is then the configured minimum alone: the
  # relation this case owns does not exist there.
  [ -n "$owes" ] || return 0
  case "$owes" in ''|*[!0-9]*) fail "LOOP_ITEM_GATE_SECONDS is not a number: $owes" ;; esac
  [ $((floor * 60)) -ge "$owes" ] ||
    fail "the item floor (LOOP_ITEM_FLOOR_MINUTES=$floor, $((floor * 60)) s) is below what one item's gate owes ($owes s): an item started there pays for its gate and loses the phases after a green round"
}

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
case_worktree_refusesToMergeOverADirtyProjectTree() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  printf 'the work left behind\n' > "$p/stray.txt"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree that is not clean refuses the merge"
  assert_contains "$out" "not clean" "the refusal says why"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached the base although the merge was refused"
  rm -f "$p/stray.txt"

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1) || fail "the merge was refused on a clean tree: $out"
  assert_contains "$out" "merged: branch $branch" "the merge names the branch it landed"
  assert_contains "$out" "· commits " "and the commits it carried"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded"
}

# A landing is handed the run's own reading of the project's tree (issue #862): both merges used to refuse any
# `git status` output with no attribution clause, while the run's rule for that same tree is that a difference it can
# tie to no process of its own is recorded and decides nothing (#286, #274). So a difference one of its readings *did*
# place still refuses — the arm that keeps a merge from swallowing work a child is writing there — and one it placed
# in nothing of its own is recorded, with the paths, and merged over.
case_worktree_theLandingDecidesByTheReadingItIsHanded() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")
  printf 'the work left behind\n' > "$p/stray.txt"

  # A difference the run placed in its own child's tree decides the landing, as it decides every other reading.
  out=$(run_worktree "$p" merge-item 21 "$branch" --outside-write-decides yes \
    --outside-write-note "the project tree changed while this process ran: ?? stray.txt — attributed=4242" 2>&1); status=$?
  assert_eq "5" "$status" "a difference the run can place refuses the merge"
  assert_contains "$out" "not clean" "with the landing's own reason"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "and the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached the base although the merge was refused"

  # …and the same difference, placed in nothing of the run's own tree, is recorded and merged over: the item's work is
  # on the base, and the path nobody can place is named where a later reader looks for the readings.
  out=$(run_worktree "$p" merge-item 21 "$branch" --outside-write-decides no \
    --outside-write-note "the project tree changed while this process ran: ?? stray.txt — attributed=none" 2>&1); status=$?
  assert_eq "0" "$status" "a difference the run placed in nothing does not stop the landing"
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the landing records the difference it merged over"
  assert_contains "$out" "stray.txt" "and the paths it read"
  assert_contains "$out" "merged: branch $branch" "then lands the branch it was handed"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded"
  assert_eq "?? stray.txt" "$(git -C "$p" status --porcelain -- stray.txt)" \
    "and the difference stays in the tree, in no commit of the merge"
}

# The refusal's other arm: a branch whose commits are not on top of the base the run recorded is a tree nobody
# reviewed. The recorded base is what decides, so a base that moved under the branch — a person's commit, a
# hand-merged attempt — refuses it instead of replaying the change onto the moved tree (issue #229).
# A path no child of the run could have written is not a write, and the landing has to read that too (issue #962): a
# language server compiles into `bin/` at a module root, `.gitignore` does not cover it, and `git status --porcelain`
# calls the tree dirty for as long as the IDE is open — so `merge-item` refused a landing on `?? architecture/bin/`
# while the extension recreated the directory inside the same command. The item's work is on the base, and the tree the
# IDE is writing in is left exactly as it was.
case_worktree_anIdeBuildDirectoryDoesNotBlockTheMerge() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch tip out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")
  mkdir -p "$p/architecture/bin" && printf 'class\n' > "$p/architecture/bin/Thing.class"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1) || fail "the merge was refused on a build directory: $out"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded over the IDE's output"
  assert_eq "?? architecture/" "$(git -C "$p" status --porcelain -- architecture)" \
    "and the directory the editor wrote is still there, in no commit of the merge"
}

# …and the filter is not a licence: a tracked file a child modified is a write whatever its name, so the landing still
# refuses, with the reason it always gave (issue #962).
case_worktree_aTrackedEditStillBlocksTheMerge() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A *tracked* file whose name the ignore list covers: only an untracked entry may be dropped, so a modification of
  # this one still refuses. It is committed before the run starts, so `init_state` records a base that carries it and
  # the edit below reads as ` M`, not `??` (round 3, 2026-11-18).
  printf 'tracked\n' > "$p/keep.tmp"
  git -C "$p" add keep.tmp >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "chore: a tracked file the ignore list would match" >/dev/null 2>&1 ||
    fail "could not commit the tracked file"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  assert_eq "keep.tmp" "$(git -C "$p" ls-files keep.tmp)" "the file this case edits is tracked, not created by it"
  printf 'a tracked edit\n' >> "$p/keep.tmp"
  assert_eq " M keep.tmp" "$(git -C "$p" status --porcelain -- keep.tmp)" \
    "and the edit reads as a modification of a tracked file"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a tracked edit still refuses the merge, whatever the ignore list says: $out"
  assert_contains "$out" "not clean" "with the landing's own reason"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "and the base did not move"
}

case_worktree_refusesToReplayABranchTheBaseDoesNotDescendFrom() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w moved out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  # the base moves after the run recorded it, and the record follows the tree — which is what the run itself
  # does after a merge, so the branch is measured against the base that is actually checked out
  printf 'the owner\n' > "$p/owner.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "the owner's commit" >/dev/null 2>&1 ||
    fail "could not move the base"
  moved=$(git -C "$p" rev-parse main)
  run_state "$p" set-base "$moved" >/dev/null || fail "could not record the moved base"

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch the base does not descend from is refused"
  assert_contains "$out" "does not descend" "the refusal says why"
  assert_eq "$moved" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the branch was replayed onto a tree nobody reviewed"
  if git -C "$p" merge-base --is-ancestor "$tip" main; then
    fail "the refused branch's commit reached the base"
  fi
  assert_eq "$moved" "$(run_state "$p" get run.base)" \
    "and the run's record still names the base it compared the branch against"
}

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
case_worktree_refusesToMergeIntoATreeOffTheBaseBranch() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch tip out status off
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  # a person switches the project's own tree while the run is open, and the item's branch is fast-forwardable
  # from where they left it — the shape the silent absorb needs
  git -C "$p" switch -c a-persons-branch >/dev/null 2>&1 || fail "could not switch the project tree"
  off=$(git -C "$p" rev-parse a-persons-branch)

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree off the base branch refuses the merge"
  assert_contains "$out" "a-persons-branch" "the refusal names the branch the tree is on"
  assert_contains "$out" "main" "and the base branch it would have landed on"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  assert_eq "$off" "$(git -C "$p" rev-parse a-persons-branch)" \
    "and the branch the tree is on absorbed nothing, so no third branch carries the item's commits unseen"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached a tree off the base branch"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "adoption into a tree off the base branch is refused too"
  assert_contains "$out" "a-persons-branch" "and names the branch the tree is on"
  [ ! -f "$p/demo-fix.txt" ] || fail "adoption landed the work in a tree off the base branch"
  if git -C "$p" merge-base --is-ancestor "$tip" a-persons-branch; then
    fail "the item's commit reached the branch the tree was left on"
  fi

  # The clause has a second arm: a detached HEAD has no branch to name, so the guard names the state. Left there, the
  # tree refuses the same two commands before anything is merged into it.
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return the project tree to the base branch"
  git -C "$p" switch --detach >/dev/null 2>&1 || fail "could not detach the project tree's HEAD"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree on a detached HEAD refuses the merge"
  assert_contains "$out" "detached HEAD" "the refusal names the state instead of a branch"
  assert_contains "$out" "main" "and the base branch it would have landed on"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached a tree on a detached HEAD"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "adoption into a tree on a detached HEAD is refused too"
  assert_contains "$out" "detached HEAD" "and names the state instead of a branch"
  [ ! -f "$p/demo-fix.txt" ] || fail "adoption landed the work in a tree on a detached HEAD"
  if git -C "$p" merge-base --is-ancestor "$tip" HEAD; then
    fail "the item's commit reached the detached HEAD"
  fi
}

# The base a run records is the commit every later item descends from, and the closure that follows a merge is
# recorded against it — so a commit the base branch does not carry is a closure against a tree that never had the
# fix. `set-base` accepted any commit the run computed (`tools/loop/state.sh`), the ancestry of the base branch
# being nobody's question, which is what let the absorbed merge of issue #308 be recorded as an advance: the run
# re-read the unchanged base, `set-base` took it, and the item closed with `status/fixed-by` on a fix the base never
# had. The command refuses such a commit, naming the branch it asked, and the base it recorded stays where it was.
case_state_setBaseRefusesACommitTheBaseBranchDoesNotCarry() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p base side out status
  p=$(new_project)
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  # a commit off the base, which is what a merge taken on another branch leaves behind
  git -C "$p" switch -c a-persons-branch >/dev/null 2>&1 || fail "could not create a branch off the base"
  printf 'the owner\n' > "$p/owner.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "work the base does not have" >/dev/null 2>&1 ||
    fail "could not commit off the base"
  side=$(git -C "$p" rev-parse HEAD)
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base branch"

  out=$(run_state "$p" set-base "$side" 2>&1); status=$?
  assert_eq "5" "$status" "a commit the base branch does not carry is refused"
  assert_contains "$out" "main" "the refusal names the base branch the commit was asked of"
  assert_eq "$base" "$(run_state "$p" get run.base)" "and the recorded base is unchanged"

  run_state "$p" set-base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 ||
    fail "the commit the base branch carries was refused"
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "a commit the base branch carries still advances the record"
}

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
case_usage_bareValueFlagAtTheEndOfArgvIsAUsageError() {
  # files: tools/issues/create.sh tools/loop/prescreen.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/mutate.sh
  local line flag out status
  for line in \
    'tools/loop/run.sh --items 100 --minutes 480 --push' \
    'tools/loop/state.sh init --items' \
    'tools/loop/prescreen.sh --limit' \
    'tools/loop/worktree.sh create --base' \
    'tools/issues/create.sh --finding' \
    'tools/mutate.sh --only'; do
    flag=${line##* }
    out=$( cd "$LOOP_PROJECT_ROOT" && timeout 20 bash -c "$line" 2>&1 ); status=$?
    [ "$status" -eq 2 ] ||
      fail "'$line' exited $status instead of 2 — a bare value flag is a usage error, never a hang and never a default: $out"
    assert_contains "$out" "$flag needs a value" "'$line' names the value it is missing"
  done
  return 0
}

case_usage_bareValueFlagDoesNotSwallowTheNextFlag() {
  # files: tools/issues/create.sh tools/loop/tests/loop-selftest.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/sensors/tests/sensor-selftest.sh
  local pair flag line out status
  for pair in \
    '--push:tools/loop/run.sh --items 100 --push --dry-run' \
    '--finding:tools/issues/create.sh --finding --class bug' \
    '--case:bash tools/sensors/tests/sensor-selftest.sh --case --list' \
    '--group:bash tools/loop/tests/loop-selftest.sh --group --list'; do
    flag=${pair%%:*}; line=${pair#*:}
    out=$( cd "$LOOP_PROJECT_ROOT" && timeout 20 bash -c "$line" 2>&1 ); status=$?
    [ "$status" -eq 2 ] || fail "'$line' exited $status instead of 2: $out"
    # The second word (`--dry-run`, `--class`, `--list`) is the flag that must *not* be read as a value, so the
    # assertion names the first flag rather than accepting any refusal.
    assert_contains "$out" "$flag needs a value" "'$line' reports $flag, not the flag's neighbour as its value"
  done
  return 0
}

# The harnesses that are engines in their own right — seven self-tests and the three mutation harnesses — parse
# `--case`/`--only` once, with no loop and no library, and the same bare flag used to run the whole set instead
# of failing: measured 2026-10-20, `bash tools/sensors/tests/sensor-selftest.sh --case` exited 0 after all 43 cases, and a bare
# `--only` runs the whole mutation set, which rewrites and restores the tree. The assertion is the refusal
# before anything starts, and it is separate from the sweep because the sweep can only read the shape.
case_usage_bareValueFlagInASingleShotHarnessIsAUsageError() {
  # files: tools/tests/build-inputs-mutations.sh tools/tests/build-inputs-selftest.sh tools/tests/check-portability-selftest.sh tools/issues/tests/issue-tooling-selftest.sh tools/issues/tests/check-metadata-selftest.sh tools/issues/tests/metadata-mutations.sh tools/loop/tests/loop-selftest.sh tools/issues/tests/resolve-stale-selftest.sh tools/sensors/tests/sensor-mutations.sh tools/sensors/tests/sensor-selftest.sh
  local line flag out status
  for line in \
    'bash tools/loop/tests/loop-selftest.sh --case' \
    'bash tools/loop/tests/loop-selftest.sh --group' \
    'bash tools/sensors/tests/sensor-selftest.sh --case' \
    'bash tools/tests/build-inputs-selftest.sh --case' \
    'bash tools/issues/tests/check-metadata-selftest.sh --case' \
    'bash tools/issues/tests/issue-tooling-selftest.sh --case' \
    'bash tools/tests/check-portability-selftest.sh --case' \
    'bash tools/issues/tests/resolve-stale-selftest.sh --case' \
    'bash tools/sensors/tests/sensor-mutations.sh --only' \
    'bash tools/tests/build-inputs-mutations.sh --only' \
    'bash tools/issues/tests/metadata-mutations.sh --only'; do
    flag=${line##* }
    out=$( cd "$LOOP_PROJECT_ROOT" && timeout 20 bash -c "$line" 2>&1 ); status=$?
    [ "$status" -eq 2 ] ||
      fail "'$line' exited $status instead of 2 — a bare value flag never runs the whole set: $out"
    assert_contains "$out" "$flag needs a value" "'$line' names the value it is missing"
  done
  return 0
}

# The rule is one line per value flag, so the sweep is a check over the tree rather than a case per script: a
# new value flag written the old way is a red case on the next run, not a hang discovered by an operator. It
# reads *arm* lines only (`:--flag) …`), so a function's `local x="${2:-}"` is not a flag, and it scans the
# harnesses too — the earlier version excluded every `-selftest.sh` and so could not see the ten arms that
# still swallowed a bare `--case` (review of #190, B1). Only the `*-cases.sh` files are excluded: they are
# harness, and this file quotes the shape it looks for. An arm is guarded when it carries `need_value "$@"`,
# the inline `[ $# -ge 2 ]` check, or the message it produces.
case_usage_noUnguardedValueFlagRemains() {
  # files: *
  local offenders n
  offenders=$(grep -rnF -e 'shift 2 ;;' -e '${2:-}' "$LOOP_PROJECT_ROOT/tools" --include='*.sh' 2>/dev/null |
    grep -v -- '-cases.sh:' |
    grep -E ':[[:space:]]*--[a-z0-9-]+\)' |
    grep -v 'need_value' | grep -v 'needs a value' | grep -v '\$# -ge 2' || true)
  n=$(printf '%s' "$offenders" | grep -c . || true)
  [ "$n" -eq 0 ] ||
    fail "$n value flags still consume their value before checking it: $(printf '%s\n' "$offenders" | head -3 | cut -d: -f1,2 | tr '\n' ' ')"
  return 0
}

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
case_adapter_modeFlagIsItsOwnArgument() {
  # files: tools/pi-child-events.sh tools/pi-shell-refusal.mjs tools/pi-trim-result.mjs
  local d prompt recorder got
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  assert_eq "$(printf -- '-e\n%s\n-e\n%s\n--mode\njson\n--no-context-files\n%s' \
    "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs" "$prompt")" "$got" \
    "the child sees the bound's extension, the shell policy's extension, the mode flag as two arguments, then the context switch, then the prompt"
  return 0
}

# The child inherits the run's environment and nothing between the two guarantees it carries the directory this
# project's agent keeps its own tools in (issue #796): 36 of 36 `ctx_grep` calls a child made on 2026-11-06 answered
# `zsh:1: command not found: rg` although the binary is in that directory (`evidence/ctx-grep-census.py`: 282 of 482
# `ctx_grep` calls over this archive), and a run started from a context whose `PATH` lacks it hands every worker no
# `rg` — the binary `ctx_grep` and the agent's own subprocesses look for. The adapter is the one place a fact about
# this project's agent may live (design D16), so the directory is prepended there — idempotent, and only when it
# exists.
case_adapter_theChildIsStartedWithItsToolDirectoryOnPath() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got first
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  mkdir -p "$d/agent/bin"
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$PATH" > "$RECORD"'
  } > "$recorder"
  # The inherited `PATH` is the one a run started from a bare shell has: the standard directories and not this
  # project's agent directory, which is what the child has to gain.
  PI_CODING_AGENT_DIR="$d/agent" RECORD="$d/path.txt" PATH="/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/path.txt" 2>/dev/null || true)
  [ -n "$got" ] || fail "the child recorded no PATH: $(head -3 "$d/out")"
  first=${got%%:*}
  assert_eq "$d/agent/bin" "$first" "the child's PATH begins with the agent's own tool directory (issue #796)"
  assert_contains "$got" "/usr/bin" "and the PATH it inherited is kept behind it"

  # A directory that is not there changes nothing: the two candidates are the agent's own (which this case moved) and
  # the home directory's, so a tree with neither keeps the PATH it was given — and no child is started with a path
  # that does not exist.
  PI_CODING_AGENT_DIR="$d/absent" HOME="$d/nohome" RECORD="$d/path-absent.txt" PATH="/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-absent" 2>&1 ||
    fail "the adapter exited non-zero with no tool directory: $(head -3 "$d/out-absent")"
  assert_eq "/usr/bin:/bin" "$(cat "$d/path-absent.txt" 2>/dev/null || true)" \
    "a directory that does not exist is not added to the child's PATH"

  # …and a PATH that already carries it gains no second copy: a run whose own environment has the directory must not
  # hand its children a PATH that grows by one entry per hop.
  PI_CODING_AGENT_DIR="$d/agent" RECORD="$d/path-twice.txt" PATH="$d/agent/bin:/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-twice" 2>&1 ||
    fail "the adapter exited non-zero with the directory already on PATH: $(head -3 "$d/out-twice")"
  got=$(cat "$d/path-twice.txt" 2>/dev/null || true)
  assert_eq "1" "$(printf '%s' "$got" | tr ':' '\n' | grep -cx -- "$d/agent/bin")" \
    "a PATH that already carries the directory gains no second copy of it"
  return 0
}

# What the adapter keeps is bounded (issue #802). The stream it writes grew for the item's whole life and across
# attempts, with no bound of any kind — measured 2026-11-06, 254 streams held 3 483 MiB and one file 63 MiB — so a
# stream past `LOOP_CHILD_EVENTS_MAX_BYTES` drops its oldest half and records the drop: the first line says how many
# lines, bytes and `turn_end`s went, and the newest event survives. A reader that counts turns adds what the record
# says it dropped (`run.sh`'s `child_turns` does), which is the invariant the `run#` case beside this group drives
# through a child.
case_adapter_theKeptStreamIsBoundedAndItsRotationIsRecorded() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f short aged kept summarised turns size aged_before aged_after line delta_bytes
  local aged_summarised aged_deltas_before aged_deltas_after
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
# A turn is three deltas, a tool record and a turn record: the deltas are the bulk and the records are what a rotation
# keeps, so a fixture of records alone has nothing for the delta pass to trim (issue #971).
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  j=0
  while [ "$j" -lt 3 ]; do
    j=$((j + 1))
    printf '{"type":"message_update","usage":{"input":10,"output":1},"assistantMessageEvent":{"type":"text_delta","delta":"%s"}}\n' "$pad$pad"
  done
  printf '{"type":"tool_execution_end","toolCallId":"t%s","toolName":"bash","durationMs":5}\n' "$i"
  # The `usage` on every `turn_end` is what lets the delta pass go: the rotation drops `message_update` only when every
  # turn record of the stream carries the usage those updates hold (`state.sh` reads a turn's spend from either), so a
  # fixture without it would exercise only the summarise pass and leave the payload standing.
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":10,"output":1}},"n":%s,"pad":"%s"}\n' "$i" "0000000000000000000000000000000000000000000000000000000000000000"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=2048 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the newest event survives the rotation"
  assert_eq "1" "$(grep -c '"type":"stream_rotation"' "$f" || true)" \
    "one record stands for every rotation the stream went through"
  # A rotation summarises the oldest turns instead of removing them (issue #971): the record names the turns it
  # summarised and the turns it kept, and the stream carries one `turn_end` per turn — the summarised ones marked, so
  # the count of turns is the count of `turn_end` lines and not the residue of a deletion.
  summarised=$(head -n 1 "$f" | jq -r '.turns_summarised // 0')
  kept=$(head -n 1 "$f" | jq -r '.turns_kept // 0')
  turns=$(grep -c '"type":"turn_end"' "$f" || true)
  [ "$summarised" -gt 0 ] || fail "the record says it summarised no turn, on a stream that held 40: $summarised"
  assert_eq "40" "$(( summarised + kept ))" \
    "what the record summarised plus what it kept is every turn the child took"
  assert_eq "$turns" "$(( summarised + kept ))" \
    "and the stream carries one record per turn, so the two sides agree with the lines a reader counts"
  # The bound is the payload's and not the turns' (issue #971): a rotation summarises the oldest turns and keeps one
  # record per turn, so what the bound still holds is the delta lines — the payload — and the records stand above it,
  # one per turn plus the tool records a turn wrote. What the bound still forbids is the thing
  # `aStreamStillOverItsBoundAfterTheDeltaPass` reads: a stream the delta pass leaves over it is cut and recorded, not
  # left whole.
  line=$(bash "$emitter" </dev/null | LC_ALL=C awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')
  delta_bytes=$(grep -E '^\{"type": *("message_update"|"tool_execution_update")' "$f" | wc -c)
  size=$(wc -c < "$f")
  [ "$delta_bytes" -le "$(( 2048 + line + 1 ))" ] ||
    fail "the kept stream carries more payload than its bound: $delta_bytes B of delta lines in $size B"
  assert_eq "40" "$(grep -c '"type":"tool_execution_end"' "$f" || true)" \
    "and every tool record the turns wrote stands beside them"

  # A stream that was *already* past its bound when the child started is rotated by the first event appended to it:
  # the count is seeded from the file's own size, so a child that appends less than a bound still brings an aged file
  # down. Without the seed the bound only ever caps what one child adds, and a file that outgrew its bound — the
  # archive's largest stream, 63.47 MiB — stays whole for the item's whole life, which is the defect this case is for.
  # A rotation summarises the aged turns rather than dropping them (issue #971), so what it takes off an aged file is its
  # payload: the turns stand as records while the deltas the aged turns carried are what the bound reclaims.
  aged="$d/aged.jsonl"
  bash "$emitter" </dev/null > "$aged"
  aged_before=$(wc -c < "$aged")
  aged_deltas_before=$(grep -c '"type":"message_update"' "$aged" || true)
  [ "$aged_before" -gt 2048 ] || fail "the stream written before the child is not past the bound: $aged_before B"
  [ "$aged_deltas_before" -gt 100 ] || fail "the aged stream is not delta-heavy: $aged_deltas_before payload lines"
  LOOP_CHILD_EVENTS="$aged" LOOP_CHILD_EVENTS_MAX_BYTES=2048 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out-aged" 2>&1 ||
    fail "the adapter exited non-zero on a stream already past its bound: $(head -3 "$d/out-aged")"
  assert_eq "stream_rotation" "$(head -n 1 "$aged" | jq -r '.type // ""' 2>/dev/null)" \
    "a stream already past its bound is rotated by the first event appended to it"
  assert_eq "message_end" "$(tail -n 1 "$aged" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives that rotation"
  aged_summarised=$(head -n 1 "$aged" | jq -r '.turns_summarised // 0')
  [ "$aged_summarised" -ge 40 ] ||
    fail "the aged stream's own 40 turns were not summarised at the first append: $aged_summarised"
  aged_after=$(wc -c < "$aged")
  aged_deltas_after=$(grep -c '"type":"message_update"' "$aged" || true)
  [ "$aged_deltas_after" -le "$aged_deltas_before" ] ||
    fail "the aged stream's payload was not reclaimed: $aged_deltas_before → $aged_deltas_after payload lines, $aged_after B"
  assert_eq "80" "$(grep -c '"type":"turn_end"' "$aged" || true)" \
    "and both children's turns stand as records: the aged 40 and the 40 this one took"

  # A stream under the bound is kept whole and carries no record: the bound is a bound on the tail, not a rewrite of
  # every item's history (the recorded value is above the median item's whole stream).
  short="$d/short.jsonl"
  LOOP_CHILD_EVENTS="$short" LOOP_CHILD_EVENTS_MAX_BYTES=1048576 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out-short" 2>&1 ||
    fail "the adapter exited non-zero under the bound: $(head -3 "$d/out-short")"
  assert_eq "0" "$(grep -c '"type":"stream_rotation"' "$short" || true)" \
    "a stream under its bound is not rotated"
  assert_eq "40" "$(grep -c '"type":"turn_end"' "$short" || true)" \
    "and keeps every line it was given"
  return 0
}

# A rotation keeps the records the spend is computed from (issue #840). Keeping the newest half of the lines dropped
# whatever happened to be old, and the old lines are where `turn_end` and `tool_execution_end` live — the records
# `state.sh`'s `child_usage_json` sums an item's `turns`, `tokens`, `phases`, `roles` and `afterGate` from. Measured on
# the run started 2026-11-09T21:42:41Z: nine of fifteen item streams rotated and dropped 1 697 `turn_end` records
# against the 1 372 turns the state recorded. What fills a stream is not records but deltas — 16 662 of the ~17 400
# lines surviving in `items/833/events.jsonl` are `message_update` — so a rotation drops those first and keeps every
# record line. A stream still over its bound after that pass is cut at all, which is what the case beside this one
# pins (`adapter#aStreamStillOverItsBoundAfterTheDeltaPassIsCutAndRecorded`).
case_adapter_aRotatedStreamKeepsEveryTurnEnd() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f pristine prefix single deltas kept_deltas dropped_lines dropped_bytes record_bytes
  local delta_re line
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  delta_re='"type": *("message_update"|"tool_execution_update")'
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  # A stream of the shape a child's is: three deltas and a streamed tool output per turn, a turn record and the two
  # tool records. The deltas are the bulk — about 1.4 kB per turn against 250 B of records — so a bound that trims
  # the deltas brings the file under itself, which is what makes "no turn was dropped" the whole-line path's absence
  # and not a coincidence of where the bound fell.
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 30 ]; do
  i=$((i + 1))
  printf '{"type":"turn_start","n":%s}\n' "$i"
  j=0
  while [ "$j" -lt 3 ]; do
    j=$((j + 1))
    printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$((i * 1000 + j))" "$pad" "$pad"
  done
  printf '{"type":"tool_execution_update","toolCallId":"c%s","output":"%s%s"}\n' "$i" "$pad" "$pad"
  printf '{"type":"tool_execution_start","toolCallId":"c%s","toolName":"ctx_read"}\n' "$i"
  printf '{"type":"tool_execution_end","toolCallId":"c%s","toolName":"ctx_read","durationMs":5}\n' "$i"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[]}}\n' "$((i * 1000 + 3))"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  deltas=$(grep -cE "$delta_re" "$pristine" || true)
  [ "$deltas" -gt 100 ] || fail "the fixture is not delta-heavy: $deltas delta lines beside 30 turns"
  assert_eq "30" "$(grep -cE '"type": *"turn_end"' "$f" || true)" \
    "every turn_end the child wrote survives the rotation"
  assert_eq "30" "$(grep -cE '"type": *"tool_execution_end"' "$f" || true)" \
    "and every tool_execution_end, the other record the spend is summed from"
  assert_eq "0" "$(head -n 1 "$f" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "so the record says it dropped no turn at all"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives as it did before"
  # Every record line of the stream is in the rotation's result, once and in its own order: what a rotation may remove
  # is the deltas, and this is the whole of what "keeps every record" means — a count of one type would not notice the
  # other three going.
  assert_eq "$(grep -vE "$delta_re" "$pristine" | cksum)" "$(tail -n +2 "$f" | grep -vE "$delta_re" | cksum)" \
    "every record line of the stream survives the rotation, in order and once"
  dropped_lines=$(head -n 1 "$f" | jq -r '.dropped_lines // 0' 2>/dev/null)
  [ "$dropped_lines" -gt 0 ] || fail "the rotation of a delta-heavy stream dropped nothing: $dropped_lines lines"
  kept_deltas=$(grep -cE "$delta_re" "$f" || true)
  [ "$(( dropped_lines + kept_deltas ))" -le "$deltas" ] ||
    fail "the rotation dropped more lines than the stream has deltas: $dropped_lines + $kept_deltas of $deltas"
  line=$(LC_ALL=C awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }' "$pristine")
  [ "$(wc -c < "$f")" -le "$(( 16384 + line + 1 ))" ] ||
    fail "the rotated stream is not bounded by its 16384 B plus one line: $(wc -c < "$f") B"

  # …and the record says what it dropped, exactly (issue #840, "dropped_bytes must describe what was actually
  # dropped"). One rotation, made by handing the child the first prefix of the stream that crosses the bound and
  # nothing after it: the file it is handed is over its bound on its last line, so a single rotation runs, and then
  # the arithmetic is exact — the bytes it dropped plus the record lines that survived are the file it was handed.
  prefix="$d/prefix.jsonl"
  awk -v bound=16384 '{ n += length($0) + 1; print; if (n > bound) exit }' "$pristine" > "$prefix"
  single="$d/single.jsonl"
  LOOP_CHILD_EVENTS="$single" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash -c "cat '$prefix'" "$prompt" </dev/null >"$d/out-single" 2>&1 ||
    fail "the adapter exited non-zero on a stream that crosses its bound once: $(head -3 "$d/out-single")"
  assert_eq "stream_rotation" "$(head -n 1 "$single" | jq -r '.type // ""' 2>/dev/null)" \
    "a stream handed over already past its bound is rotated on its first event"
  assert_eq "0" "$(tail -n +2 "$single" | grep -cE "$delta_re" || true)" \
    "and one rotation takes every delta line of it, the bound being crossed once"
  dropped_lines=$(head -n 1 "$single" | jq -r '.dropped_lines // 0' 2>/dev/null)
  dropped_bytes=$(head -n 1 "$single" | jq -r '.dropped_bytes // 0' 2>/dev/null)
  record_bytes=$(head -n 1 "$single" | wc -c | tr -d ' ')
  assert_eq "$(wc -c < "$prefix" | tr -d ' ')" "$(( dropped_bytes + $(wc -c < "$single") - record_bytes ))" \
    "the bytes the record says it dropped are the bytes of the lines it dropped, never the record it is written in"
  assert_eq "$(grep -cE "$delta_re" "$prefix" || true)" "$dropped_lines" \
    "and the lines it says it dropped are the delta lines of the file it was handed"
  return 0
}

# An update-only stream keeps the usage records it has (issue #840). The delta pass drops `message_update` only when
# every `turn_end` of the stream carries a usage for the turn to fall back on, and on a stream that holds **no**
# `turn_end` that condition is vacuously true — so the pass dropped every update a 57-line update-only stream had and
# `state.sh`'s `turns` read 1 → 0 for it, where the parent stream kept 28 updates. No turn record means no fallback: the
# updates are the only usage the stream reports, and they stay.
case_adapter_anUpdateOnlyStreamKeepsItsUpdates() {
  # files: tools/pi-child-events.sh
  local d prompt emitter pristine f updates prefix
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":1000,"output":10,"cacheRead":20000,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$pad" "$pad"
  printf '{"type":"tool_execution_update","toolCallId":"c%s","output":"%s%s"}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  [ "$(grep -cE '^\{"type": *"turn_end"' "$pristine" || true)" -eq 0 ] ||
    fail "the fixture holds a turn_end, so its precondition is not the vacuous one"
  # One rotation and no whole-line cut: the child is handed the first prefix of the stream that crosses the 16 KiB bound
  # and nothing after it, so the delta pass is the only pass that runs and what survives it is the stream's own updates.
  prefix="$d/prefix.jsonl"
  awk -v bound=16384 '{ n += length($0) + 1; print; if (n > bound) exit }' "$pristine" > "$prefix"
  updates=$(grep -cE '^\{"type": *"message_update"' "$prefix" || true)
  [ "$updates" -gt 0 ] || fail "the handed-over prefix holds no update: $updates"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash -c "cat '$prefix'" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream is rotated, its size being past the 16384 B bound"
  assert_eq "$updates" "$(grep -cE '^\{"type": *"message_update"' "$f" || true)" \
    "every update of an update-only stream survives the rotation, the only usage record it has"
  assert_eq "0" "$(grep -cE '^\{"type": *"tool_execution_update"' "$f" || true)" \
    "while the streamed tool output, which nothing reads, goes either way"
  assert_eq "0" "$(head -n 1 "$f" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "and the record says it dropped no turn, there being none to drop"
  return 0
}

# The spend survives the loss of the delta lines it is read from (issue #840). A turn's usage is
# `message_update.usage` — cumulative within a response, so the last update before the `turn_end` is the turn's
# record — and every `turn_end` carries that same object as `message.usage`; measured over six archived item streams
# (833, 830, 835, 100, 831, 807): 747 of 747 turns carry it, and 746 of 747 are byte-identical to the last update
# before them (the 747th has no update at all, so its `turn_end` is the only record of what it spent). So a stream
# whose deltas are gone — which is what a rotation leaves — must record the same turns, tokens and context as the
# stream it was cut from, or the item's cost is a lower bound printed as a measurement.
case_state_theSpendSurvivesTheLossOfItsDeltaLines() {
  # files: tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p f full trimmed
  d=$(scratch); p=$(new_project)
  full="$d/full.jsonl"
  cat > "$full" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/51/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
{"type":"message_update","usage":{"input":200,"output":20,"cacheRead":1000,"cacheWrite":0}}
{"type":"message_update","usage":{"input":200,"output":30,"cacheRead":1000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":200,"output":30,"cacheRead":1000,"cacheWrite":0},"durationMs":1000,"content":[]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":300,"output":40,"cacheRead":2000,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  # What the delta pass leaves: the same stream without the updates, and nothing else changed.
  trimmed="$d/trimmed.jsonl"
  grep -vE '"type": *"message_update"' "$full" > "$trimmed"
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1},{"issue":52,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --wall 42 --events "$full" >/dev/null
  run_state "$p" done 52 --result done --verdict closed --wall 42 --events "$trimmed" >/dev/null
  f=$(state_file "$p")
  # The figures are asserted as values, not only as the equality of two nulls: the trimmed stream's three turns spent
  # 600 input, 80 output and 3 000 cache-read tokens, and the largest context any of them re-read is 2 300.
  assert_eq "3" "$(jq -r '.items[1].metrics.turns' "$f")" "a rotated stream still counts every turn it took"
  assert_eq "600" "$(jq -r '.items[1].metrics.tokens.input' "$f")" \
    "and the input tokens of the turns whose updates are gone"
  assert_eq "80" "$(jq -r '.items[1].metrics.tokens.output' "$f")" "and their output tokens"
  assert_eq "3000" "$(jq -r '.items[1].metrics.tokens.cacheRead' "$f")" "and their cache reads"
  assert_eq "2300" "$(jq -r '.items[1].metrics.context' "$f")" "and the largest context one of them re-read"
  assert_eq "$(jq -c '.items[0].metrics.tokens' "$f")" "$(jq -c '.items[1].metrics.tokens' "$f")" \
    "the spend of the two streams is one figure, so the rotation changed no measurement"
  assert_eq "$(jq -c '.items[0].metrics.context' "$f")" "$(jq -c '.items[1].metrics.context' "$f")" \
    "and neither did the context they were read at"
  return 0
}

# The whole-line pass is the fallback, not the rule (issue #840): a stream the delta pass cannot bring under its
# bound — the records alone outgrow it — has its oldest half passed again, and since issue #971 that pass
# **summarises** the turns instead of cutting them: one `turn_end` per turn survives, carrying what the spend is
# counted in and not the payload it was counted from. What this case pins is the fallback's own trigger and its
# cumulative shape — the stream is rotated, it still answers every turn of the item, and the record accounts for both
# sides of the pass. The case that reads the figures off the summary itself is `run#aRotatedStreamKeepsEveryTurn`
# beside this one; the name here is the one the shipped spec points at.
case_adapter_aStreamStillOverItsBoundAfterTheDeltaPassIsCutAndRecorded() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f summarised kept
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 60 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$i" "$pad" "$pad"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"}]}}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives the cut"
  assert_eq "0" "$(grep -cE '"type": *"message_update"' "$f" || true)" \
    "the delta pass ran first: no delta line survives a rotation of this stream"
  summarised=$(grep -c '"summarised":true' "$f" || true)
  kept=$(grep -cE '"type": *"turn_end"' "$f" || true)
  [ "$summarised" -gt 0 ] ||
    fail "the records alone outgrew the bound, so the fallback owes a summarised turn: the stream carries none"
  assert_eq "60" "$kept" \
    "one record per turn survives the fallback, the summarised ones in it"
  assert_eq "60" "$(( summarised + $(head -n 1 "$f" | jq -r '.turns_kept // 0' 2>/dev/null) ))" \
    "and the rotation accounts for every turn of the item: summarised plus kept"
  assert_eq "1" "$(grep -c '"type":"stream_rotation"' "$f" || true)" \
    "one record stands for every rotation the stream went through"
  return 0
}

# The child is started in the project, so the agent would turn the `AGENTS.md` it discovers there into a
# `project_context` section of its system prompt — 25 624 of the 33 088 characters of the system prompt on the
# stream of one item (probe `sections-probe.py`), re-read on every turn of a child whose whole work is one
# item (issue #661). The adapter therefore starts it with `--no-context-files`, and with nothing else that
# would move the policy the flag must not take with it: the start directory is what resolves this project's
# tool policy, so a word that changes the trust (`-a`, `-na`), replaces the prompt (`--system-prompt`) or
# narrows the tools (`-t`, `-ns`) is the defect this case exists for. That the children still start in the
# project is `run#childStartsInTheProjectRoot`, which this flag must leave green.
case_adapter_theChildIsStartedWithoutContextFiles() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got extra
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  assert_contains "$got" "--no-context-files" \
    "the child is started without the project's context files (issue #661)"
  extra=$(printf '%s\n' "$got" |
    grep -xE -- '-a|--approve|-na|--no-approve|--system-prompt|--append-system-prompt|-t|--tools|-ns|--no-skills' || true)
  assert_eq "" "$extra" "no word the child is started with moves its trust, its prompt or its tools"
  return 0
}

# A child's tool result enters its context whole and is re-read by every later turn (issue #660): the archive's
# 22 901 results carried 59.2 M characters, and the 9.0 % of them above 8 000 characters carry 14 % of the loop's
# whole spend (`python3 tools/loop-spend.py`: `LOOP-SPEND-CAP8K saved=228988001`). Prose does not bound that: the
# worker prompt has asked a child to read the section it needs and to cite a file rather than read it again since
# #246, and `ctx_read` still hands 6.7 k characters per call with a 116.6 k maximum. So the bound is applied where
# the result passes: `tools/pi-trim-result.mjs` is one rule with two entry points — the `tool_result` hook the
# adapter loads with every child, and the CLI these cases drive. What it keeps is the first `<bound>` characters
# and one line naming the tool, the size and the bound, with the line naming how to read the rest; the size it cut
# is recorded for the item, so a reader can re-read the range the notice names instead of the cut line.
case_trim_aResultAboveTheBoundIsTrimmedAndNamed() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d big out kept n
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  # 20 005 characters, so the cut is checkable by its prefix and by the tail that must not survive.
  big="$d/big.txt"
  { head -c 20000 /dev/zero | tr '\0' 'a'; printf 'TAIL\n'; } > "$big"
  out="$d/trimmed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --record "$d/trims.log" < "$big" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  kept=$(head -c 8000 "$big")
  assert_eq "$kept" "$(head -c 8000 "$out")" "the first <bound> characters are handed over unchanged"
  assert_not_contains "$(cat "$out")" "TAIL" "nothing past the bound reaches the child's context"
  assert_contains "$(cat "$out")" "LOOP-TRIMMED" "the trim is named in the result the child reads"
  assert_contains "$(cat "$out")" "20005" "the line names the size the result had"
  assert_contains "$(cat "$out")" "8000" "and the bound it was cut to"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' \
    "and how to read the rest, so a reader can re-read the range the notice names"
  assert_not_contains "$(cat "$out")" 'sed' \
    "and no shell range read beside it: the alternative a child took instead of the tool is what issue #1007 measured"
  n=$(wc -c < "$out")
  [ "$n" -lt 9000 ] || fail "the trimmed result still carries $n characters against a bound of 8000"
  return 0
}

# The bound is a rule about the tail, not about reading (issue #660): most of what a child is handed is small —
# the archive's median result is 825 characters, its p75 2 917, and only 9.0 % of its 22 901 results are above
# 8 000 (`evidence/result-sizes.log` in the change `2026-10-27-fix-a-tool-result-over-its-bound-is-trimmed`). A
# bound that touched an ordinary result would buy a saving with the content an item is worked from.
#
# The arm is driven at the value `tools/loop/loop.conf` records and not at a literal (issue #1004): the result that
# must stay whole is the one a looser recorded bound would also hand over, so a case carrying its own number would go
# on passing while the tree answered a result this case calls small with a cut.
case_trim_aResultUnderTheBoundIsHandedOverWhole() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/loop/loop.conf
  local d small exact out recorded
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  [ "$recorded" -gt 1001 ] \
    || fail "this arm needs a recorded bound above its own 1 001-character fixture and the tree records $recorded"
  small="$d/small.txt"
  { head -c 1000 /dev/zero | tr '\0' 'b'; printf 'END\n'; } > "$small"
  out="$d/handed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_read \
    --record "$d/trims.log" < "$small" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "$(cat "$small")" "$(cat "$out")" "a result at or under the bound is handed over unchanged"
  assert_contains "$(cat "$out")" "END" "its last line included"
  assert_not_contains "$(cat "$out")" "LOOP-TRIMMED" "and carries no notice about a bound it stayed under"
  [ ! -s "$d/trims.log" ] \
    || fail "a result under the bound is recorded as trimmed: $(cat "$d/trims.log")"
  # The boundary is the scenario's own word ("at most the recorded bound"), so the exact length is driven too and
  # not only a result comfortably under it: a `<=` that became `<` would cut a result of exactly <bound>
  # characters to an empty prefix and a notice, and the case above would not notice (review of #660, round 1).
  exact="$d/exact.txt"
  head -c "$recorded" /dev/zero | tr '\0' 'c' > "$exact"
  out="$d/exact-out.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_read \
    --record "$d/exact-trims.log" < "$exact" > "$out" \
    || fail "the bound exited non-zero at the boundary: $(head -3 "$out")"
  assert_eq "$(wc -c < "$exact")" "$(wc -c < "$out")" "a result of exactly the bound is handed over whole"
  assert_not_contains "$(cat "$out")" "LOOP-TRIMMED" "with no notice at the boundary either"
  [ ! -s "$d/exact-trims.log" ] \
    || fail "a result of exactly the bound is recorded as trimmed: $(cat "$d/exact-trims.log")"
  return 0
}

# The rule decides by the number the configuration holds and not by a figure any case remembers (issue #1004): a
# result above the recorded bound arrives cut even when it is under the bound this tree recorded before it, so the
# looser number it shipped is not one a result can shelter under. The fixture is 3 003 characters — above the 2 000
# this change records and under the 4 000 it replaces — and the marker a cut leaves out sits at the second mark,
# which is the distance a bound that only ever trimmed the far tail would not reach.
case_trim_aResultBetweenTheNewBoundAndTheOldOneArrivesCut() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/loop/loop.conf
  local d result out recorded kept size
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  [ "$recorded" -gt 0 ] || fail "this case is about a bound and the tree records none"
  result="$d/between.txt"
  { head -c 2000 /dev/zero | tr '\0' 'a'; printf 'CUT-AWAY\n'; head -c 993 /dev/zero | tr '\0' 'b'; } > "$result"
  size=$(wc -c < "$result")
  out="$d/between-out.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_shell \
    --record "$d/trims.log" < "$result" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  kept=$(head -c "$recorded" "$result")
  assert_eq "$kept" "$(head -c "$recorded" "$out")" "the first <bound> characters are handed over unchanged"
  assert_not_contains "$(cat "$out")" "CUT-AWAY" "nothing past the recorded bound reaches the child's context"
  assert_contains "$(cat "$out")" "LOOP-TRIMMED" "the trim is named in the result the child reads"
  assert_contains "$(cat "$out")" "$size" "the line names the size the result had"
  assert_contains "$(cat "$out")" "$recorded" "and the bound it was cut to"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' \
    "and how to read the rest, so a reader can re-read the range it names"
  assert_not_contains "$(cat "$out")" 'sed' \
    "and no shell range read beside it: the alternative a child took instead of the tool is what issue #1007 measured"
  assert_contains "$(cat "$d/trims.log")" "kept=$recorded" \
    "and the trim is recorded at the bound the result met, not at the one it stayed under"
  return 0
}

# What was cut is a fact of the item, not of the child's memory (issue #660): the record lands beside the child's
# own event stream, so a reviewer of the item can see that a claim stands on a trimmed result and re-read the range
# it needs instead of reading a cut line as the whole answer. This case asserts the line; that it lands *beside the
# stream* is the path the adapter names, asserted by `adapter#theChildIsStartedWithTheResultBound`.
case_trim_theTrimIsRecorded() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d big out
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  big="$d/big.txt"
  { head -c 20000 /dev/zero | tr '\0' 'a'; printf 'TAIL\n'; } > "$big"
  out="$d/trimmed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --record "$d/trims.log" < "$big" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "LOOP-TOOL-RESULT-TRIM: ctx_read chars=20005 kept=8000" "$(cat "$d/trims.log")" \
    "the trim is recorded once, with the tool, the size it cut and the bound it cut to"
  return 0
}

# The two rules above decide what a result puts into the context **when it arrives**, so neither of them can take one out
# again: a result a child was handed at turn 3 is still in its transcript at turn 40, and every turn of that session pays
# to re-read it — 57 % of the 871 Mtok this archive spent is `toolResults`, 496.9 Mtok of it re-read (issue #1002). So the
# third rule drops a result older than the recorded number of turns out of the **request**, on pi's `context` hook, which
# is handed a copy of the messages: the transcript the item's evidence reads keeps the whole text, and what replaces it is
# one line naming the tool, the path it read, its size and the range that reads it again. The case drives the extension
# itself — the file the adapter loads — because the rule lives on a hook the CLI has no path through.
case_trim_aResultOlderThanTheAgeIsStubbedAndNamed() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d ext file record harness size aged young off
  ext="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$ext" ] \
    || fail "nothing drops a result by age: tools/pi-trim-result.mjs is not in the tree (issue #1002)"
  d=$(scratch)
  file="$d/section.md"
  record="$d/trims.log"
  { printf 'FIRST-LINE\n'; head -c 400 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file")
  harness="$d/age.mjs"
  # The extension, driven the way a child drives it: one read at turn 1, then the request at two ages — one turn short of
  # the recorded number and at it. `structuredClone` is the hook's own copy: the array the session holds is not the one
  # the rule is handed, and the case reads that array back to prove the text is still there.
  {
    printf '%s\n' 'import { readFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const turns = Number.parseInt(process.env.LOOP_TOOL_RESULT_AGE_TURNS || "0", 10) || 0;'
    printf '%s\n' 'const text = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const handed = await handlers.get("tool_result")({ toolCallId: "call_1", toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' 'const kept = handed && handed.content ? handed.content : [{ type: "text", text }];'
    printf '%s\n' 'const session = ['
    printf '%s\n' '  { role: "user", content: [{ type: "text", text: "read it" }] },'
    printf '%s\n' '  { role: "assistant", content: [{ type: "text", text: "reading" }] },'
    printf '%s\n' '  { role: "toolResult", toolCallId: "call_1", toolName: "ctx_read", content: kept },'
    printf '%s\n' '];'
    printf '%s\n' 'const ask = async (after) => {'
    printf '%s\n' '  const messages = JSON.parse(JSON.stringify(session));'
    printf '%s\n' '  for (let i = 0; i < after; i += 1) messages.push({ role: "assistant", content: [{ type: "text", text: "turn" }] });'
    printf '%s\n' '  const answer = await handlers.get("context")({ messages });'
    printf '%s\n' '  return { out: answer && answer.messages ? answer.messages : messages, session: messages };'
    printf '%s\n' '};'
    printf '%s\n' 'const line = (m) => (m && m.content && m.content[0] && m.content[0].text) || "";'
    printf '%s\n' 'const young = await ask(turns > 0 ? turns - 1 : 0);'
    printf '%s\n' 'const aged = await ask(turns);'
    printf '%s\n' 'process.stdout.write(`YOUNG: ${young.out === young.session ? "whole" : "changed"}\n`);'
    printf '%s\n' 'process.stdout.write(`AGED: ${line(aged.out[2])}\n`);'
    printf '%s\n' 'process.stdout.write(`TRANSCRIPT: ${line(aged.session[2]) === text ? "kept" : "lost"}\n`);'
  } > "$harness"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_AGE_TURNS=3 LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$ext" > "$d/out.txt" 2>&1 \
    || fail "the extension exited non-zero on an aged result: $(head -3 "$d/out.txt")"
  young=$(grep -m1 '^YOUNG:' "$d/out.txt" || true)
  aged=$(grep -m1 '^AGED:' "$d/out.txt" || true)
  assert_eq "YOUNG: whole" "$young" "a result one turn short of the age is handed over exactly as it stands"
  assert_contains "$aged" 'LOOP-AGED-RESULT' "a result older than the age leaves the request under a line that says so"
  assert_contains "$aged" "$file" "and that line names the path the result was read from"
  assert_contains "$aged" "$size" "and the size it had"
  assert_contains "$aged" 'lines:1-' "and the call that reads a range of it again"
  assert_contains "$(cat "$d/out.txt")" 'TRANSCRIPT: kept' \
    "the session's own messages still hold the whole result, so an evidence check can read it"
  assert_contains "$(cat "$record" 2>/dev/null || true)" 'LOOP-TOOL-RESULT-AGE: ctx_read chars=' \
    "and what it withheld is recorded beside the child's event stream"
  # `0` is the arm that leaves the request exactly as the session holds it: a project that records no age is not a child
  # whose results silently vanish.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_AGE_TURNS=0 LOOP_TOOL_RESULT_TRIM_RECORD="$d/off.log" \
    node "$harness" "$file" "$ext" > "$d/off.txt" 2>&1 \
    || fail "the extension exited non-zero with the age rule off: $(head -3 "$d/off.txt")"
  off=$(grep -m1 '^AGED:' "$d/off.txt" || true)
  assert_not_contains "$off" 'LOOP-AGED-RESULT' "with no age recorded every request stands as the session holds it"
  return 0
}

# The bound reaches a child only if the process that starts it loads the extension (issue #660): the adapter is
# the one place this project's agent flags live, and every child goes through it, so the word is asserted there
# and not in a phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). What
# the child is handed as the bound is the recorded value, not a second copy of it: the adapter reads it from
# `tools/loop/loop.conf`, and a number that drifts from that file is a red case. The record of a trim is a fact of
# the item and not of the child's memory, so the second half asserts where it lands: the adapter names
# `<item dir>/tool-result-trims.log` beside the event stream the run gave that child, and names nothing when it was
# started by hand. That export was the one line no case and no mutation touched in the first round — deleting it
# left all four other cases green while every trim record silently vanished (review of #660).
case_adapter_theChildIsStartedWithTheResultBound() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/loop.conf tools/loop/ tools/pi-child-events.sh tools/pi-trim-result.mjs
  local d prompt recorder got ext line next recorded handed recorded_age
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  ext="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$ext" ] \
    || fail "the adapter loads the result bound, and $ext is not in the tree (issue #660)"
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
    printf '%s\n' 'printf "%s\n" "$LOOP_TOOL_RESULT_MAX_CHARS" > "$RECORD.bound"'
    printf '%s\n' 'printf "%s\n" "$LOOP_TOOL_RESULT_AGE_TURNS" > "$RECORD.age"'
    printf '%s\n' 'printf "%s\n" "${LOOP_TOOL_RESULT_TRIM_RECORD:-}" > "$RECORD.record"'
  } > "$recorder"
  # The stream is unset explicitly: the suite may itself run inside a child whose run exported one, and a "started by
  # hand" assertion that inherited it would measure the run's stream rather than the adapter's silence. The trim
  # record is unset with it, for the same reason: a run exports one into every child it starts, and a hand-started
  # child that inherited it would name the run's record instead of none (review of #320).
  env -u LOOP_CHILD_EVENTS -u LOOP_TOOL_RESULT_TRIM_RECORD RECORD="$d/argv.txt" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  line=$(printf '%s\n' "$got" | grep -n -x -- '-e' | head -1 | cut -d: -f1)
  [ -n "$line" ] || fail "the child is started without the result bound: no -e in $got"
  next=$(printf '%s\n' "$got" | sed -n "$((line + 1))p")
  assert_eq "$ext" "$next" "the word after -e is the file that applies the bound"
  assert_contains "$(cat "$ext")" 'tool_result' \
    "and that file is a hook on the tool result, not a flag that happens to be accepted"
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  handed=$(cat "$d/argv.txt.bound" 2>/dev/null || true)
  assert_eq "$recorded" "$handed" "the bound the child is handed is the number the project recorded"
  # …and the age a result leaves the request after (issue #1002) is the number the project recorded too, read from the
  # same file by the same adapter: a child started with a rule of its own would age results a run did not ask it to.
  recorded_age=$(sed -n 's/^LOOP_TOOL_RESULT_AGE_TURNS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded_age" ] || fail "the project records no LOOP_TOOL_RESULT_AGE_TURNS in tools/loop/loop.conf"
  assert_eq "$recorded_age" "$(cat "$d/argv.txt.age" 2>/dev/null || true)" \
    "the age the child is handed is the number the project recorded"
  # …and a configuration that records no age hands `0`, the arm that leaves every request as the session holds it: no
  # child may lose a result by a key nobody wrote.
  mkdir -p "$d/tools/loop"
  cp "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" "$d/tools/" \
    || fail "the adapter's own file is not in the tree: tools/pi-child-events.sh cannot be copied"
  sed '/^LOOP_TOOL_RESULT_AGE_TURNS=/d' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" > "$d/tools/loop/loop.conf"
  env -u LOOP_CHILD_EVENTS -u LOOP_TOOL_RESULT_TRIM_RECORD -u LOOP_TOOL_RESULT_AGE_TURNS RECORD="$d/noage.txt" \
    bash "$d/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-noage" 2>&1 \
    || fail "the adapter exited non-zero against a configuration that records no age: $(head -3 "$d/out-noage")"
  assert_eq "0" "$(cat "$d/noage.txt.age" 2>/dev/null || true)" \
    "a configuration that records no age hands the child 0, the arm that cannot drop a result"
  assert_eq "" "$(cat "$d/argv.txt.record" 2>/dev/null || true)" \
    "a child started by hand, with no event stream, names no record file and writes nothing into the project"
  RECORD="$d/events-argv.txt" LOOP_CHILD_EVENTS="$d/events.jsonl" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out-events" 2>&1 ||
    fail "the adapter exited non-zero with an event stream: $(head -3 "$d/out-events")"
  assert_eq "$d/tool-result-trims.log" "$(cat "$d/events-argv.txt.record" 2>/dev/null || true)" \
    "the trim is recorded beside the child's own event stream, in the item's directory"
  return 0
}

# The bound cuts every result but one class: `guidelines/BuildEvidence.md` §4d's diagnosis reads a gate log and the
# suite XMLs whole — the failing case's `file:line`, the JUnit `timestamp` order a failing set is bisected in, the
# failed step and the flake line — and a cut there withholds the fact the next round attributes the run with. So
# the trimmer holds gate/evidence output to `GATE_EVIDENCE_BOUND` (4 000) instead of the recorded bound, by content
# (`LOOP-GATE` line, `<testsuite` root) or by path (`gate.log`, `.xml`), which are the two things a hook event
# carries — and it keeps both ends of the exempt class, because §4d reads the verdict line at the head and the failed
# step at the tail. The cases below drive the trimmer's own CLI, so the rules they prove are the hook's
# (issue #660, #1044).
case_adapter_theResultBoundExemptsGateEvidence() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-trim-result.mjs
  local d trim plain small gate xml big out
  trim="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$trim" ] || fail "nothing bounds a tool result: $trim is not in the tree (issue #660)"
  d=$(scratch)

  # (a) a normal result over the bound arrives cut at it — 6 000 characters against a bound of 4 000.
  plain="$d/plain.txt"
  { head -c 5989 /dev/zero | tr '\0' 'a'; printf 'PLAIN-TAIL\n'; } > "$plain"
  out="$d/plain.out"
  node "$trim" --bound 4000 --tool ctx_shell < "$plain" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "$(head -c 4000 "$plain")" "$(head -c 4000 "$out")" \
    "a normal result above 4 000 arrives cut at its first 4 000 characters"
  assert_contains "$(cat "$out")" 'the first 4000 are shown' "and the cut is named: $(cat "$out")"
  assert_not_contains "$(cat "$out")" 'PLAIN-TAIL' "the tail past the bound is not handed over"

  # (b) gate/evidence output above the 2 000 the project records is not cut at it: the LOOP-GATE verdict line §4d
  # reads whole, held at the class's own 4 000 instead.
  gate="$d/gate.txt"
  {
    printf 'LOOP-GATE: tests=558 failures=0 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s)\n'
    head -c 2980 /dev/zero | tr '\0' 'g'
    printf 'GATE-TAIL\n'
  } > "$gate"
  out="$d/gate.out"
  node "$trim" --bound 2000 --tool ctx_shell < "$gate" > "$out" \
    || fail "the trimmer exited non-zero on gate output: $(head -3 "$out")"
  assert_eq "$(wc -c < "$gate" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "gate/evidence output above 2 000 is not cut at the recorded bound"
  assert_not_contains "$(cat "$out")" 'LOOP-TRIMMED' "and nothing says it was cut: $(cat "$out")"
  assert_contains "$(cat "$out")" 'GATE-TAIL' "the tail §4d's diagnosis reads whole is still there"

  # …the same by content for a suite XML, and by path for both, since a read tool is what carries a path.
  xml="$d/suite.xml"
  {
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<testsuite name="tools_loop_tests" tests="558" failures="0">\n'
    head -c 2880 /dev/zero | tr '\0' 'x'
    printf 'XML-TAIL\n</testsuite>\n'
  } > "$xml"
  out="$d/suite.out"
  node "$trim" --bound 2000 --tool ctx_read < "$xml" > "$out" \
    || fail "the trimmer exited non-zero on a suite XML: $(head -3 "$out")"
  assert_eq "$(wc -c < "$xml" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "a suite XML above 2 000 is not cut at the recorded bound"
  small="$d/small.txt"
  { head -c 2989 /dev/zero | tr '\0' 'p'; printf 'SMALL-TAIL\n'; } > "$small"
  out="$d/gatepath.out"
  node "$trim" --bound 2000 --tool ctx_read --path "items/816/gate.log" < "$small" > "$out" \
    || fail "the trimmer exited non-zero on a gate log path: $(head -3 "$out")"
  assert_eq "$(wc -c < "$small" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "a plain result read from a gate log path is held as gate evidence"
  out="$d/xmlpath.out"
  node "$trim" --bound 2000 --tool ctx_read --path "build/test-results/test/TEST-tools.xml" < "$small" > "$out" \
    || fail "the trimmer exited non-zero on a suite XML path: $(head -3 "$out")"
  assert_eq "$(wc -c < "$small" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "and a plain result read from a suite XML path the same"

  # (c) …and the exempt class is bounded at 4 000, not exempt from every bound (issue #1044): a 5 000-character
  # gate log read at the recorded 2 000 arrives cut at 4 000 — both ends kept, because §4d's diagnosis reads the
  # verdict line at the head and the failed step at the tail, while the middle it withholds is named.
  big="$d/gate-big.txt"
  {
    printf 'LOOP-GATE: tests=558 failures=0 errors=0\n'
    head -c 1959 /dev/zero | tr '\0' 'g'
    printf 'GATE-MIDDLE\n'
    head -c 2978 /dev/zero | tr '\0' 'h'
    printf 'GATE-DEEP\n'
  } > "$big"
  assert_eq "5000" "$(wc -c < "$big" | tr -d ' ')" "the arm's fixture is a 5 000-character gate log"
  out="$d/gate-big.out"
  node "$trim" --bound 2000 --tool ctx_shell < "$big" > "$out" \
    || fail "the trimmer exited non-zero on oversized gate output: $(head -3 "$out")"
  { head -c 2000 "$big"; tail -c 2000 "$big"; } > "$d/gate-big.kept"
  assert_eq "$(cat "$d/gate-big.kept")" "$(head -c 4000 "$out")" \
    "gate/evidence above 4 000 keeps its first 2 000 characters and its last 2 000"
  assert_contains "$(head -c 4000 "$out")" 'LOOP-GATE: tests=558' \
    "the verdict line §4d attributes with stands at the head"
  assert_contains "$(cat "$out")" 'GATE-DEEP' "and the failed step at the tail survives the cut"
  assert_not_contains "$(cat "$out")" 'GATE-MIDDLE' "while the middle of the log is withheld"
  assert_contains "$(cat "$out")" 'the first 2000 and last 2000 are shown' "and the cut names both ends it kept"
  return 0
}

# ----------------------------------------------------------------------------- cases: report

# A branch the loop made is a leftover like any other: the one command that answers "what has the loop left
# behind" removes the branches whose patches are in the base, and keeps the ones that carry work and the ones
# a worktree holds.
case_clean_sweepsOnlyWhatIsInTheBase() {
  # files: tools/loop/loop-clean.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  # A branch whose patch is in the base: it was merged, so it carries nothing.
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge"
  # A branch that carries work the base does not have.
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  # A branch a worktree holds: a tree in use.
  git -C "$p" worktree add -b fix/issue-3-held "$p/.pi/worktrees/held" main >/dev/null 2>&1 || fail "could not add the worktree"

  out=$(run_clean "$p" 2>&1) || fail "the report failed"
  assert_contains "$out" "would remove fix/issue-1-landed" "the landed branch is named as removable"
  assert_contains "$out" "kept fix/issue-2-work" "the branch that carries work is kept"
  assert_contains "$out" "kept fix/issue-3-held" "the branch a worktree holds is kept"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null ||
    fail "the report removed a branch"

  out=$(run_clean "$p" --apply 2>&1) || fail "the sweep failed"
  assert_contains "$out" "removed fix/issue-1-landed" "the landed branch is removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null 2>&1 &&
    fail "the landed branch survived the sweep"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-2-work >/dev/null ||
    fail "the branch that carries work was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-3-held >/dev/null ||
    fail "the branch a worktree holds was removed"
}

# The run keeps one worktree, and a tree under `.pi/worktrees/` that no configuration, no state field and no branch
# marker names is named by nothing at all — the report had no arm for it, which is how the per-item trees of the
# runs that kept one tree per item accumulated unmeasured (issue #803; measured 2026-11-06, `.pi/worktrees/` held
# ten directories and one of them was the run's). A tree is a leftover by what it *holds*, the same reading a
# branch gets one level down: uncommitted changes are somebody's work and keep the tree, a base or a HEAD that
# cannot be read keeps it for the same reason, and everything else is `--apply`'s — which the report names and never
# removes without it.
case_clean_reportsAWorktreeNoRunKeeps() {
  # files: tools/loop/loop-clean.sh tools/loop/worktree.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p kept leftover dirty unknown out
  p=$(new_project)
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  kept="$p/.pi/worktrees/loop"
  leftover="$p/.pi/worktrees/767"
  dirty="$p/.pi/worktrees/779"
  git -C "$p" worktree add -b item-767 "$leftover" main >/dev/null 2>&1 || fail "could not add the unnamed worktree"
  git -C "$p" worktree add -b item-779 "$dirty" main >/dev/null 2>&1 || fail "could not add the second unnamed worktree"
  printf 'work nobody committed\n' > "$dirty/attempt.txt"

  out=$(run_clean "$p" 2>&1) || fail "the report failed: $out"
  assert_contains "$out" "${leftover#"$p"/}" "the report names the tree no run keeps"
  assert_matches "$out" "would remove ${leftover#"$p"/} \\([0-9]+ B\\) — no run keeps it" \
    "the tree no run keeps is named with its size"
  assert_contains "$out" "${dirty#"$p"/}" "and the tree somebody is working in"
  [ -d "$leftover" ] || fail "the report removed a worktree without --apply"
  [ -d "$dirty" ] || fail "the report removed the tree somebody is working in"

  out=$(run_clean "$p" --apply 2>&1) || fail "the cleanup failed: $out"
  [ ! -e "$leftover" ] || fail "--apply kept the tree no run keeps"
  [ -d "$dirty" ] || fail "--apply removed a tree with uncommitted work"
  assert_contains "$out" "uncommitted" "the tree it keeps is named with the reason it is kept"
  [ -d "$kept" ] || fail "--apply removed the run's own worktree"

  # An unreadable base is the same unknown the branch arm one screen above keeps every branch on: a tree is not
  # "carries nothing" because the question could not be asked, so `--apply` keeps it and names the reason.
  unknown="$p/.pi/worktrees/781"
  git -C "$p" worktree add -b item-781 "$unknown" main >/dev/null 2>&1 || fail "could not add the third unnamed worktree"
  out=$(LOOP_BASE_REF=no-such-base run_clean "$p" --apply 2>&1) ||
    fail "the cleanup failed on an unreadable base: $out"
  assert_contains "$out" "kept ${unknown#"$p"/} — the base no-such-base or the tree's HEAD cannot be read" \
    "a tree whose base cannot be read is kept, and the reason is named"
  [ -d "$unknown" ] || fail "--apply removed a tree it could not judge"
  [ -d "$kept" ] || fail "--apply removed the run's own worktree on an unreadable base"
}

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
case_state_aCutRecordsTheFilesItsPatchCarries() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p patch gone
  d=$(scratch); p=$(new_project)
  patch="$d/kept.patch"
  printf -- '# the work #21 left in the tree\n--- /dev/null\n+++ b/a.txt\n@@ -0,0 +1 @@\n+x\n--- /dev/null\n+++ b/b.txt\n@@ -0,0 +1 @@\n+y\n--- /dev/null\n+++ b/gone.txt\n@@ -1 +0,0 @@\n-z\n' > "$patch"
  gone="$d/no-such.patch"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"improvement","verdict":"eligible","rank":1},{"issue":22,"class":"improvement","verdict":"eligible","rank":2},{"issue":23,"class":"improvement","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result cut --stop-reason bound --leftover "$patch" >/dev/null ||
    fail "a cut carrying the patch it kept was refused"
  run_state "$p" done 22 --result cut --stop-reason bound >/dev/null || fail "a cut carrying no patch was refused"
  run_state "$p" done 23 --result cut --stop-reason bound --leftover "$gone" >/dev/null ||
    fail "a cut naming a path that does not resolve was refused"
  assert_eq "$patch" "$(jq -r '.items[] | select(.issue == 21) | .leftover' "$(state_file "$p")")" \
    "the record keeps the path the caller named"
  assert_eq "3" "$(jq -r '.items[] | select(.issue == 21) | .leftoverFiles' "$(state_file "$p")")" \
    "and the number of files that patch carries"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .leftoverFiles' "$(state_file "$p")")" \
    "an item that kept no patch records no count, never a zero"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .leftoverFiles' "$(state_file "$p")")" \
    "and a path that does not resolve records no count either"
  assert_eq "bound" "$(jq -r '.items[] | select(.issue == 21) | .stopReason' "$(state_file "$p")")" \
    "the count is added to the mechanism the cut already carried, not in its place"
}

# The epic a run's items belong to is the fact the record did not hold (issue #920): an item recorded its class, its
# change and its spend, and the epic itself is never worked — the screen refuses a container — so six children of one
# epic printed six rows and nothing said they were one epic's work. Measured on the run of 2026-11-14T12:19:45Z: six
# children of epic #906 (#899–#904) each recorded `skipped`, and the 4.97 M tokens and 529.364 s of wall they cost was
# reachable only by summing `.items[]` by hand. The parent enters the state through the pre-screen — `loop_issue_json` already
# asks the tracker for `parent` beside `issueType`, so it is a field of an answer the screen holds — and the writer
# carries it from the queue into the item's own record, which is what the report groups by.
case_prescreen_theScreenRecordsTheItemsEpic() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario epic)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "906" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .parent')" \
    "the screen records the epic a child belongs to"
  assert_eq "907" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 24) | .parent')" \
    "and keeps two epics' children apart"
  assert_eq "null" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .parent')" \
    "an item the tracker gives no parent records none"
  f=$(state_file "$p")
  assert_eq "906" "$(jq -r '.queue[] | select(.issue == 21) | .parent' "$f")" \
    "the queue keeps the epic beside the class (state.sh queue)"
  run_state "$p" done 21 --result skipped --verdict skipped >/dev/null || fail "the child was not recorded"
  run_state "$p" done 23 --result skipped --verdict skipped >/dev/null || fail "the parentless item was not recorded"
  assert_eq "906" "$(jq -r '.items[] | select(.issue == 21) | .parent' "$f")" \
    "the item's own record names it, which is what the report groups by"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .parent' "$f")" \
    "and an item in no epic records null rather than a parent of its own"
  # The one item keeps one record (#284): a second account of #21 joins its note and changes no field the first
  # record established — its class, its mechanism and now its epic (the arm `state.sh done` takes when the item is
  # already there).
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused --note "a second account" >/dev/null ||
    fail "a second account of the child was refused"
  assert_eq "906" "$(jq -r '.items[] | select(.issue == 21) | .parent' "$f")" \
    "and a second account of the same item leaves the first record's epic alone"
  assert_contains "$(jq -r '.items[] | select(.issue == 21) | .note' "$f")" "a second account" \
    "while the note it brought is kept"
  # A parent that is not a number records `null`, and never fails the writer: `state.sh done` reads the field out of
  # the queue record it was handed and keeps only digits, so a malformed value costs the item its epic and nothing
  # else.
  printf '[{"issue":25,"class":"bug","parent":"abc","verdict":"eligible","rank":1}]' |
    run_state "$p" queue >/dev/null || fail "the queue was refused"
  run_state "$p" done 25 --result skipped --verdict skipped >/dev/null || fail "the item with a malformed parent was not recorded"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 25) | .parent' "$f")" \
    "a parent that is not a number is recorded as null, not as a parent of its own"
}

# ----------------------------------------------------------------------------- cases: the leftovers

# A suite ended by a signal removes its scratch tree the way a failing one does (issue #210): INT, TERM and
# HUP are trapped beside EXIT. The suite is this project's own driver, driven with a cases file of its own
# whose one case sleeps — a suite in the middle of a case is exactly that — and it is ended with TERM in that
# window. The scratch root is the loop's recorded one (`LOOP_TMP_DIR`, a temporary directory of this case's
# own), which is also the root `loop-clean` reports; `SIGKILL` is not tested because nothing can trap it, and
# those trees are what `loop-clean` is for.
case_clean_interruptedSuiteRemovesItsScratchTree() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested suite pid status tree i tmp conf
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  # the driver is this project's; the engine and the issue tooling are the ones under test, so the nested
  # suite reads the same `lib.sh` (`LOOP_TMP_DIR`, `LOOP_SELFTEST_PREFIX`) the real one does
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#sleeps')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 30; }
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#sleeps' >/dev/null 2>&1 &
  pid=$!
  tree=""
  for i in $(seq 1 100); do
    tree=$(ls -d "$tmp/${LOOP_SELFTEST_PREFIX:-loop-selftest.}"* 2>/dev/null | head -1)
    [ -n "$tree" ] && [ -d "$tree" ] && break
    sleep 0.1
  done
  [ -n "$tree" ] || { kill -9 "$pid" 2>/dev/null; fail "the suite never created a scratch tree under the recorded root $tmp"; }
  sleep 0.3   # the suite is inside its case now
  kill -TERM "$pid"
  wait "$pid"; status=$?
  [ "$status" -ne 0 ] || fail "a suite ended by TERM reported success (exit 0) — a false PASS"
  [ ! -e "$tree" ] || fail "the scratch tree survived TERM: $tree ($(du -sh "$tree" | cut -f1))"
}

# `loop-clean` is the one command that answers "what did the loop leave, and how much is it": it reports
# without removing, removes with `--apply`, removes only the recorded build paths and only scratch trees old
# enough that no suite can be writing into them, and finds nothing on a second run (issue #210).
case_clean_reportsWithoutApplyAndRemovesWithIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p w tmp conf out n1 n2
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  # a build the next run would pay for, and one stale scratch tree beside one a suite is writing into
  mkdir -p "$w/app/build/test-results/test" "$w/app/build/blobs"
  head -c 65536 /dev/zero > "$w/app/build/blobs/blobs.bin"
  tmp="$d/tmp"
  mkdir -p "$tmp/loop-selftest.stale/sub" "$tmp/loop-selftest.fresh"
  printf 'the killed suite left this\n' > "$tmp/loop-selftest.stale/sub/file"
  touch -d '3 hours ago' "$tmp/loop-selftest.stale/sub/file" "$tmp/loop-selftest.stale/sub" "$tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove" "without --apply it reports what it would remove"
  assert_contains "$out" "app/build" "naming the kept worktree's build output"
  assert_contains "$out" "loop-selftest.stale" "and the tree a killed suite left"
  assert_contains "$out" "loop-selftest.fresh" "and the tree it leaves alone"
  [ -d "$w/app/build" ] || fail "the report removed the build output without --apply"
  [ -d "$tmp/loop-selftest.stale" ] || fail "the report removed a scratch tree without --apply"
  n1=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: would remove [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$n1" ] || fail "the report names no total: $out"
  [ "$n1" -ge 65536 ] || fail "the report undercounts what it would reclaim: $n1 B for 65536 B of build output"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed 2 path(s)" "--apply removes both what it named"
  [ ! -e "$w/app/build" ] || fail "the build output survived --apply"
  [ ! -e "$tmp/loop-selftest.stale" ] || fail "the stale scratch tree survived --apply"
  [ -d "$tmp/loop-selftest.fresh" ] || fail "--apply removed a scratch tree younger than the stale threshold"
  [ -f "$w/demo-fix.txt" ] || fail "the cleanup removed a source file from the worktree"
  assert_eq "" "$(git -C "$w" status --porcelain)" "and left the worktree's git state untouched"
  n2=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: removed [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  assert_eq "$n1" "$n2" "what it reported and what it removed are the same bytes"

  out=$(run_clean "$p" --apply) || fail "the second --apply failed: $out"
  assert_contains "$out" "nothing to remove" "a second run is a no-op"
}

# The item directories are the loop's largest leftover: one per item, holding the stream every child of it appended to,
# and no arm of this report named them (issue #802; measured 2026-11-06, `.pi/issue-loop/` held 3.6 GB over 264 of
# them). They are also the loop's evidence, so a directory is released only when nothing inside it has been written
# for `LOOP_ITEM_ARCHIVE_DAYS` **and** the run recorded the item landed and its issue closed — an item whose issue is
# still open, or whose landing the run was not allowed to close, is kept and named. `--apply` is still the only path
# that removes one, and a `0` retention releases nothing.
case_clean_reportsAnAgedItemDirectory() {
  # files: tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf items conf out n1 n2
  p=$(new_project)
  init_state "$p" 1 90
  sf=$(state_file "$p")
  items="$p/.pi/issue-loop/items"
  mkdir -p "$items/41" "$items/42" "$items/43" "$items/44"
  head -c 4096 /dev/zero > "$items/41/events.jsonl"
  head -c 2048 /dev/zero > "$items/42/events.jsonl"
  head -c 1024 /dev/zero > "$items/43/events.jsonl"
  head -c 512 /dev/zero > "$items/44/events.jsonl"
  touch -d '40 days ago' "$items/41/events.jsonl" "$items/41" \
                            "$items/42/events.jsonl" "$items/42" \
                            "$items/43/events.jsonl" "$items/43"
  # The state is the reading the arm asks: 41 landed and closed, 42 landed but the issue could not be closed, 43 never
  # landed, 44 landed and closed but written a minute ago.
  jq '.items = [
    {"issue": 41, "result": "done", "metrics": {"closed": "yes"}},
    {"issue": 42, "result": "done", "metrics": {"closed": "no"}},
    {"issue": 43, "result": "blocked", "metrics": {"closed": "no"}},
    {"issue": 44, "result": "done", "metrics": {"closed": "yes"}}]' "$sf" > "$sf.new" &&
    mv "$sf.new" "$sf" || fail "could not record the four items in the run's state"

  # A retention of `0` is the switch: the arm reports and removes nothing.
  conf="$p/loop-off.conf"
  # The line is written whether or not the configuration already carries it, so the case fails on the arm's behaviour
  # and never on a key its own tree has not recorded yet.
  { sed 's/^LOOP_ITEM_ARCHIVE_DAYS=.*/LOOP_ITEM_ARCHIVE_DAYS=0/' "$LOOP_CONF"; printf 'LOOP_ITEM_ARCHIVE_DAYS=0\n'; } > "$conf" ||
    fail "could not record the retention off"
  grep -qx 'LOOP_ITEM_ARCHIVE_DAYS=0' "$conf" || fail "this case could not switch the retention off in loop.conf"
  out=$(LOOP_CONF="$conf" run_clean "$p" --apply) || fail "loop-clean failed with the retention off: $out"
  assert_contains "$out" "kept every item" "a 0 retention releases nothing"
  [ -d "$items/41" ] || fail "a 0 retention removed an item directory"

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove items/41" "the landed, closed and aged item is reported"
  assert_contains "$out" "kept items/42 — the issue it belongs to is not closed" \
    "an item whose issue is still open is kept and named"
  assert_contains "$out" "kept items/43" "and one that never landed is kept too"
  assert_contains "$out" "kept items/44 — written within 14 days" "a freshly written item is kept by its age"
  assert_not_contains "$out" "would remove items/42" "a kept item is never named as removable"
  [ -d "$items/41" ] || fail "the report removed an item directory without --apply"
  n1=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: would remove [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$n1" ] || fail "the report names no total: $out"
  [ "$n1" -ge 4096 ] || fail "the report undercounts the item directory it would remove: $n1 B"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed items/41" "--apply removes the item it reported"
  [ ! -e "$items/41" ] || fail "the aged, landed item directory survived --apply"
  [ -d "$items/42" ] || fail "--apply removed an item whose issue is still open"
  [ -d "$items/43" ] || fail "--apply removed an item that never landed"
  [ -d "$items/44" ] || fail "--apply removed an item younger than the retention"
  n2=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: removed [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ "$n1" -le "$n2" ] || fail "--apply removed less than the report named: $n1 B reported, $n2 B removed"
  return 0
}

# ------------------------------------------------------------- cases: the change an item names (`agent-issue-loop`)

# The worktree is cut from the base and an unarchived change is gitignored, so the change a person wrote and gated
# reaches the worker only because the run copies it in at the item's start. The copy is whole, is recorded in the
# state, and follows no symlink out of the source directory.
case_worktree_theNamedChangeIsCopiedIntoTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p w out record
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  ln -s /etc/hostname "$p/openspec/changes/add-prepared-change/escape-link" ||
    fail "could not create the fixture's symlink"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"

  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change) ||
    fail "start-item refused the prepared change: $out"
  [ -f "$w/openspec/changes/add-prepared-change/proposal.md" ] ||
    fail "the change's proposal was not copied into the worktree"
  [ -f "$w/openspec/changes/add-prepared-change/specs/demo/spec.md" ] ||
    fail "the change's spec delta was not copied into the worktree"
  [ -f "$w/openspec/changes/add-prepared-change/evidence/readme.txt" ] ||
    fail "the change's evidence directory was not copied into the worktree"
  [ -e "$w/openspec/changes/add-prepared-change/escape-link" ] &&
    fail "the copy recreated a symlink out of the change directory"

  record=$(run_state "$p" get '.changeCopies["31"]') || fail "the copy was not recorded in the run's state"
  assert_eq "openspec/changes/add-prepared-change" "$(printf '%s' "$record" | jq -r '.source')" \
    "the recorded source"
  [ "$(printf '%s' "$record" | jq -r '.files')" -ge 4 ] ||
    fail "the recorded file count does not name what was copied: $record"
  [ "$(printf '%s' "$record" | jq -r '.bytes')" -gt 0 ] || fail "the recorded size is not a measurement: $record"
  assert_contains "$out" "change: openspec/changes/add-prepared-change copied into the worktree" \
    "the start names the copy"
}

# A change name no directory holds is a refusal before a branch or a child exists — never an empty directory, which
# would hand a worker a change with nothing in it.
case_worktree_aMissingChangeRefusesTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export PI_STUB_LOG="$p/pi.log"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"

  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-absent 2>&1); status=$?
  assert_eq "5" "$status" "a change the tree does not hold refuses the item"
  assert_contains "$out" "openspec/changes/add-absent" "the refusal names the path the run looked for"
  assert_eq "" "$(git -C "$w" branch --format='%(refname:short)' | grep '^fix/issue-31-' || true)" \
    "no branch was cut for a refused item"
  [ -e "$w/openspec/changes/add-absent" ] && fail "the refusal created an empty change directory"
  [ -e "$PI_STUB_LOG" ] && fail "a child process was started for a refused item"
  assert_eq "" "$(run_state "$p" get '.changeCopies["31"] // ""')" "a refused copy is not recorded"
}

# A tier-A item names no change and is worked exactly as it was: the pre-screen queues it and the run plans it.
case_prescreen_aTierAItemPassesUnchanged() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a tier-A item is still queued"
  assert_contains "$out" '"issue":21' "the tier-A item is a candidate"
  assert_eq "0" "$(printf '%s' "$out" | jq '[.[] | select(.verdict == "change-not-ready")] | length')" \
    "no tier-B branch fires for an item that names no change"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "the item reaches the queue"
}

# #931: two sessions wrote a change for one item in one afternoon, and the archive of the second replaced the
# requirement the first modified, so the first then failed `openspec validate --strict` with no sign of why. The
# item's number is read against the open set in the pre-screen — the reading is the artifact check's own fifth class,
# so the case copies the real checker into the throwaway project instead of describing it — and an item whose number
# two open changes carry is refused before a branch is cut. One claim on the number is the state every item is in and
# changes nothing, which is what the control keeps honest.
case_prescreen_anIssueTwoOpenChangesNameIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/check-openspec-hygiene.sh tools/pi-child-events.sh tools/tooling.json
  local p out status record control cstatus
  # the control: one open change claims the item's number, and the item is worked exactly as before
  control=$(new_project)
  cp "$LOOP_PROJECT_ROOT/tools/check-openspec-hygiene.sh" "$control/tools/check-openspec-hygiene.sh"
  mkdir -p "$control/openspec/changes/a-case-waits-on-its-record"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: 21\n' > "$control/openspec/changes/a-case-waits-on-its-record/.openspec.yaml"
  init_state "$control" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_prescreen "$control" --json 2>"$control/prescreen.err"); cstatus=$?
  assert_eq "0" "$cstatus" "the single claim on the item's number refuses nothing"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$control")")" "the item reaches the queue"
  # the collision: the same number in two open changes
  p=$(new_project)
  cp "$LOOP_PROJECT_ROOT/tools/check-openspec-hygiene.sh" "$p/tools/check-openspec-hygiene.sh"
  mkdir -p "$p/openspec/changes/a-case-waits-on-its-record" "$p/openspec/changes/a-case-wait-decided-by-its-record"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: 21\n' > "$p/openspec/changes/a-case-waits-on-its-record/.openspec.yaml"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: 21\n' > "$p/openspec/changes/a-case-wait-decided-by-its-record/.openspec.yaml"
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "an item whose number two open changes name leaves nothing to work"
  record=$(printf '%s' "$out" | jq -c '.[] | select(.issue == 21)')
  assert_eq "change-not-ready" "$(printf '%s' "$record" | jq -r '.verdict')" "its verdict is the refusal"
  assert_contains "$(printf '%s' "$record" | jq -r '.reason')" "name one issue (#21)" \
    "the reason is the check's own finding, and it states the number"
  assert_eq "openspec/changes/a-case-wait-decided-by-its-record, openspec/changes/a-case-waits-on-its-record" \
    "$(printf '%s' "$record" | jq -r '.evidence')" "the evidence names both directories"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "no child is started for it"
  assert_contains "$(cat "$p/gh.log")" "issue comment 21" "the refusal leaves a trace on the item"
  assert_contains "$(cat "$p/gh.log")" "name one issue (#21)" "and the trace carries the finding"
}


# The two script-decidable facts about a tier-B item are asked before any worktree is cut: the change directory is
# there, and the profile's readiness checker still reports `ok`. Either failing is a refusal with the checker's own
# verdict line on the item, not a hold.
case_prescreen_aChangeThatIsNoLongerReadyIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p out status record tracker
  p=$(new_project)
  tier_b_change "$p" add-prepared-change unready
  init_state "$p" 3 90
  # The tracker is copied out of the fixture so the case can make its read answer with the comment a previous run
  # wrote: the stub records a write instead of storing it, and a real `gh` would answer the next read with it.
  tracker="$p/tracker"; cp -r "$(scenario tier-b)" "$tracker"
  export GH_STUB_DIR="$tracker"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "an item whose change is no longer ready leaves nothing eligible"
  record=$(printf '%s' "$out" | jq -c '.[] | select(.issue == 31)')
  assert_eq "change-not-ready" "$(printf '%s' "$record" | jq -r '.verdict')" "its verdict is the refusal"
  assert_contains "$(printf '%s' "$record" | jq -r '.reason')" "LOOP-CHANGE-READY: refused open-decision=design.md:5" \
    "the checker's own verdict line is the reason"
  assert_eq "openspec/changes/add-prepared-change" "$(printf '%s' "$record" | jq -r '.evidence')" \
    "the evidence names the change source"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "no child is started for it"
  # The refusal reaches the item, and it is one comment per refusal: the same verdict line again writes nothing.
  assert_contains "$(cat "$p/gh.log")" "issue comment 31" "the verdict line was written on the item"
  assert_contains "$(cat "$p/gh.log")" "open-decision=design.md:5" "the comment carries the checker's line"
  jq '.[0].comments = ((.[0].comments // []) + [{author: {login: "Framstag"}, createdAt: "2026-10-31T00:00:00Z",
        body: "LOOP-CHANGE-READY: refused open-decision=design.md:5"}])' \
    "$tracker/issues.json" > "$tracker/issues.json.new" && mv "$tracker/issues.json.new" "$tracker/issues.json" ||
    fail "could not stand the tracker's persisted comment in"
  run_prescreen "$p" --json >/dev/null 2>&1 || true
  assert_eq "1" "$(grep -c 'issue comment 31' "$p/gh.log" || true)" "a second run repeats no refusal"
}

# The closure, not the leftover's absence, is what stops a second consume: a consumed item is not selected again
# while its source directory is still on disk.
case_prescreen_aClosedItemIsNotSelected() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  tier_b_change "$p" add-prepared-change
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "a ready change is queued: $out"  assert_contains "$out" '"issue":31' "the tier-B item is a candidate while it is open"

  run_state "$p" done 31 --result done --change add-prepared-change >/dev/null ||
    fail "could not record the item as landed"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || true
  # The pre-screen's own record still names the candidate — the tracker has not moved — and the run's queue is what
  # decides what is worked; `state.sh queue` drops an item it has recorded.
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "the consumed item is not selected again"
  [ -d "$p/openspec/changes/add-prepared-change" ] ||
    fail "the case needs the source still on disk to prove the closure and not the leftover does the work"
}

# The change reaches the child as a block of its own, never in an instruction position, and the recorded decision
# travels inside it.
case_prompt_thePackageCarriesTheChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  package="$p/.pi/issue-loop/items/31/work-package.md"
  [ -f "$package" ] || fail "no work package was written for the tier-B item"
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one closing delimiter"
  assert_contains "$(cat "$package")" "change: add-prepared-change" "the block names the change"
  assert_contains "$(cat "$package")" \
    "path: $p/.pi/worktrees/loop/openspec/changes/add-prepared-change" "the block names its path in the worktree"
  assert_contains "$(cat "$package")" "readiness: LOOP-CHANGE-READY: ok" "the block quotes the readiness verdict"
  assert_contains "$(cat "$package")" "decisions: 1" "and the decision a person recorded"
  [ -f "$p/.pi/worktrees/loop/openspec/changes/add-prepared-change/design.md" ] ||
    fail "the change was not in the worktree the worker was handed"
}

# A tier-A item's package says so, because an absent block is a half-prepared package a reader cannot tell from a
# missing one.
case_prompt_aTierAItemSaysSo() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  package="$p/.pi/issue-loop/items/21/work-package.md"
  [ -f "$package" ] || fail "the work package was not written"
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one closing delimiter"
  assert_contains "$(cat "$package")" "change: none" "the block states that the item names no change"
  assert_eq "1" "$(grep -c '^change: ' "$package" || true)" "and states nothing else in its place"
}

# The source a landed item consumed is reported by the clean command, with its size, and removed only by `--apply`.
case_clean_aConsumedChangeIsReported() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove openspec/changes/add-prepared-change" "the source is reported"
  assert_matches "$out" "would remove openspec/changes/add-prepared-change \\([0-9][0-9]* B\\) — the change #31 consumed" \
    "with its size and the item that consumed it"
  [ -d "$src" ] || fail "the report removed the source without --apply"
}

case_clean_aSecondRunFindsNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed openspec/changes/add-prepared-change" "--apply removes the consumed source"
  [ -e "$src" ] && fail "the consumed source survived --apply"
  out=$(run_clean "$p" --apply) || fail "the second --apply failed: $out"
  assert_contains "$out" "nothing to remove" "a second run finds nothing of it"
}

# The record that names a consumed source outlives the run that consumed it, and the run's own state does not: the
# next run's `init` replaces `.changeCopies` and `.items` with its own, and the item's durable record is
# `items/<issue>/change-copy.json`, which this arm never read (issue #1114). Measured 2026-11-27 in this project's
# tree: `openspec list` reports eight sources as in-progress whose archived twin is complete and whose own tasks are
# all unchecked — `the-displayed-viewport-is-one-projection`, `the-loop-core-exists-and-compiles` and six more.
case_clean_aConsumedSourceIsReadDurably() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out n
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 || fail "the next run's init failed"
  assert_eq "" "$(run_state "$p" get '.changeCopies // ""')" "the next run's state no longer names the copy"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_matches "$out" "would remove openspec/changes/add-prepared-change \\([0-9][0-9]* B\\) — the change #31 consumed" \
    "the durable record still names the consumed source"
  n=$(printf '%s\n' "$out" | grep -c 'add-prepared-change')
  assert_eq "1" "$n" "and it is named once, not once per record that holds it"
}

# The other reading the same record owes: a prepared change whose own tasks are partly checked is being worked in
# slices, and its archived twin is the earlier slice's, not this one's. Measured 2026-11-27:
# `openspec/changes/settings-taxonomy-and-surface` carries 11 checked and 24 open tasks and two archived twins, and an
# item landed from it — a rule that read the twin alone would delete the change the next slice is prepared from.
case_clean_aChangeWorkedInSlicesIsKept() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  printf -- '- [x] the first slice, which landed\n- [ ] the second slice, which is still owed\n' > "$src/tasks.md"
  run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 || fail "the next run's init failed"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "kept openspec/changes/add-prepared-change" "the change the next slice is prepared from is kept"
  assert_contains "$out" "a task of its own is checked" "and the report says which reading kept it"
}

# ------------------------------------------------------------------- cases: the processes a suite leaves

# A suite ended by a signal ends the case *and every process that case started* (issue #213). The scratch-tree
# case above proves the tree goes; the processes still polling inside it did not. Measured 2026-10-20: five
# `tools/loop/run.sh --items 1 --minutes 90 --review off` processes, each with its `sleep 1` child, still running
# 55 to 100 min after their suites had ended, every one of them at a working directory that had already been
# deleted. The driver starts a case in a process group of its own (`set -m`) and signals that group, so a case
# that leaves a child of its own behind is the proof: both pids it wrote down must be gone when the suite is.
case_clean_interruptedSuiteEndsItsProcessGroup() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf pid status i p survivors driver_alive
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  # The case writes down the two pids it must not leave behind — its own process and the child it started — and
  # then waits: a suite in the middle of a case is exactly that.
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'PROBE'
LOOP_SHELL_CASES=('stub#sleepsWithAChild')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  sleep 300 &
  printf '%s\n' "$BASHPID" "$!" > "$PROBE_PIDS"
  wait
}
PROBE
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf" PROBE_PIDS="$d/probe-pids"

  bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#sleepsWithAChild' >/dev/null 2>&1 &
  pid=$!
  for i in $(seq 1 200); do
    [ -f "$PROBE_PIDS" ] && [ "$(grep -c . "$PROBE_PIDS")" -ge 2 ] && break
    sleep 0.1
  done
  if [ ! -f "$PROBE_PIDS" ] || [ "$(grep -c . "$PROBE_PIDS")" -lt 2 ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the case never wrote the two pids it runs with — the probe cannot see the case at all"
  fi
  kill -TERM "$pid"
  # A bound on the check, not on the case: a suite that has taken TERM is supposed to be gone at once, and the
  # tree it removes at exit is the tree of a case that is still running on the tree before the fix.
  for i in $(seq 1 100); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  driver_alive=0
  kill -0 "$pid" 2>/dev/null && driver_alive=1
  survivors=""
  for p in $(cat "$PROBE_PIDS"); do
    for i in $(seq 1 50); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done
    kill -0 "$p" 2>/dev/null && survivors="$survivors $p"
  done
  if [ "$driver_alive" -eq 1 ] || [ -n "$survivors" ]; then
    # The case's own leftovers go, so a red run leaves the tree exactly as it found it — a `sleep` or a subshell
    # of this case's own would be the very leftover this case is about.
    kill -9 "$pid" $survivors 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "10 s after TERM the suite was still running its case (driver alive: $driver_alive) and left $(printf '%s' "$survivors" | wc -w) process(es) of it running:$survivors — a suite ended by a signal must end the case and everything the case started, at once"
  fi
  wait "$pid"; status=$?
  [ "$status" -ne 0 ] || fail "a suite ended by TERM reported success (exit 0) — a false PASS"
}

# A tree is not all a killed suite leaves: the processes working in it keep running, and nothing reported or ended
# them (issue #213). `loop-clean` reads a process's working directory, reports the ones standing inside a scratch
# tree it would remove, and ends them with `--apply` — and never signals a process inside a tree it keeps, which
# is a live suite's.
case_clean_reportsAndEndsAProcessLeftInAScratchTree() {
  # files: tools/loop/loop-clean.sh tools/pi-child-events.sh tools/tooling.json
  local d p tmp conf out stale fresh i alive
  d=$(scratch); p=$(new_project); tmp="$d/tmp"
  mkdir -p "$tmp/loop-selftest.stale" "$tmp/loop-selftest.fresh"
  touch -d '3 hours ago' "$tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # Two processes this case starts, each at a working directory inside one of the trees: the stale one is what a
  # killed suite leaves, the fresh one is what a live suite looks like.
  ( cd "$tmp/loop-selftest.stale" && exec sleep 300 ) &
  stale=$!
  ( cd "$tmp/loop-selftest.fresh" && exec sleep 300 ) &
  fresh=$!
  # The case's own cleanup, so a red run leaves no `sleep` of its own: the very leftover this case is about. The
  # pids are global because the trap fires when this case's subshell exits, after this function has returned.
  CASE_SLEEPS="$stale $fresh"
  trap 'kill -9 $CASE_SLEEPS 2>/dev/null; CASE_SLEEPS=""' EXIT

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would end process $stale" "the report names the process standing inside the tree it would remove"
  assert_contains "$out" "loop-selftest.stale" "and the tree that process is in"
  assert_not_contains "$out" "would end process $fresh" "a process inside a tree it keeps is a live suite's and is not named"
  kill -0 "$stale" 2>/dev/null || fail "the report ended a process without --apply"
  [ -d "$tmp/loop-selftest.stale" ] || fail "the report removed the tree without --apply"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "ended process $stale" "--apply names the process it ends"
  assert_contains "$out" "and ended 1 process(es)" "and counts it in the summary"
  alive=1
  for i in $(seq 1 50); do kill -0 "$stale" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  [ "$alive" -eq 0 ] || fail "the process survived --apply — the tree it was working in was removed under it"
  kill -0 "$fresh" 2>/dev/null || fail "--apply ended a process inside a tree it kept"
  [ ! -e "$tmp/loop-selftest.stale" ] || fail "the stale tree survived --apply"
  [ -d "$tmp/loop-selftest.fresh" ] || fail "--apply removed a tree younger than the stale threshold"
}

# The scratch trees a suite leaves are made under the root of the tree the suite runs *in*, and the gate runs
# `tools/loop/tests/loop-selftest.sh` inside the kept worktree — so the trees that accumulate are under the worktree's own
# `.pi/tmp`, which a report run from the project never looked in (issue #274). Measured 2026-10-23: four
# `loop-selftest.*` trees there, 305 MB in total, three of them past the 120-minute threshold, and
# `loop-clean` printed `self-test scratch trees under .pi/tmp` with no entry; four `run.sh` poll loops stood in
# them at 6 h 53 min to 8 min of age, three long past their 90-minute budget. The report scans both roots with
# the same age rule and the same process evidence, so a tree a live suite is writing into is still kept.
case_clean_reportsTheWorktreesScratchTreesToo() {
  # files: tools/loop/loop-clean.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p w tmp conf out stale i alive
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"; tmp="$d/tmp"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  mkdir -p "$w/.pi/tmp/loop-selftest.stale" "$w/.pi/tmp/loop-selftest.fresh" "$tmp"
  touch -d '3 hours ago' "$w/.pi/tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # The process half reads the same evidence in the same tree: a process standing inside the worktree's stale
  # tree is what a killed suite left, and one in its fresh tree is a live suite's.
  ( cd "$w/.pi/tmp/loop-selftest.stale" && exec sleep 300 ) &
  stale=$!
  CASE_SLEEPS="$stale"
  trap 'kill -9 $CASE_SLEEPS 2>/dev/null; CASE_SLEEPS=""' EXIT

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "self-test scratch trees under .pi/worktrees/loop/.pi/tmp" \
    "the report names the kept worktree's own scratch root beside the invocation's"
  assert_contains "$out" "loop-selftest.stale" "and the tree a killed suite left there"
  assert_contains "$out" "would end process $stale" "and the process standing in it"
  assert_contains "$out" "loop-selftest.fresh" "while the tree a live suite may be writing into is kept"
  [ -d "$w/.pi/tmp/loop-selftest.stale" ] || fail "the report removed a scratch tree without --apply"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed" "--apply removes what it named"
  [ ! -e "$w/.pi/tmp/loop-selftest.stale" ] || fail "the worktree's stale scratch tree survived --apply"
  [ -d "$w/.pi/tmp/loop-selftest.fresh" ] || fail "--apply removed a tree younger than the stale threshold"
  alive=1
  for i in $(seq 1 50); do kill -0 "$stale" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  [ "$alive" -eq 0 ] || fail "the process inside the worktree's tree survived --apply"
  [ -f "$w/demo-fix.txt" ] || fail "the cleanup removed a source file from the worktree"
}

# `--worktree .` names the tree the report is run from, and then the invocation's scratch root and the one that tree
# resolves are one directory written two ways (`$LOOP_ROOT/.` against `$LOOP_ROOT`). Compared as strings the two never
# match, so the same trees would be listed twice and their bytes counted twice while `--apply` removes them once — a
# report whose total is a lie (issue #274, round-1 review). `--apply` hides it (the second pass finds the tree already
# gone), so the report is what this case reads: one heading, one entry, one count.
case_clean_worktreeDotSweepsTheOneRootOnce() {
  # files: tools/loop/loop-clean.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p out headings entries
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/.pi/tmp/loop-selftest.stale"
  printf 'a killed suite left this\n' > "$p/.pi/tmp/loop-selftest.stale/file"
  touch -d '3 hours ago' "$p/.pi/tmp/loop-selftest.stale/file" "$p/.pi/tmp/loop-selftest.stale"

  out=$(run_clean "$p" --worktree .) || fail "loop-clean --worktree . failed: $out"
  headings=$(printf '%s\n' "$out" | grep -c 'self-test scratch trees under' || true)
  assert_eq 1 "$headings" "--worktree . names this tree, so its one scratch root gets one heading"
  entries=$(printf '%s\n' "$out" | grep -c 'would remove loop-selftest.stale' || true)
  assert_eq 1 "$entries" "and the tree a killed suite left is listed once, not once per way of spelling the root"
  assert_contains "$out" "would remove 1 path(s)" "and counted once"
}

# A process still standing in a scratch tree is a leftover whatever its tree's state, and the kernel shows a
# deleted tree with ` (deleted)` appended to the cwd it reports. That suffix is why the leftovers of a killed
# suite matched neither `loop-clean.sh`'s tree test nor its process test (issues #213, #233): the run was there,
# at a path that no longer existed, and was invisible to both.
case_clean_endsARunWhoseTreeIsAlreadyDeleted() {
  # files: *
  local d tree pid seen survived
  d=$(scratch); tree="$d/suite.tree/case.1"
  mkdir -p "$tree" || fail "could not create the scratch tree"
  ( cd "$tree" && exec sleep 300 ) &
  pid=$!
  seen=""
  for _ in $(seq 1 100); do
    seen=$( loop_pids_under "$d/suite.tree" )
    [ -n "$seen" ] && break
    sleep 0.1
  done
  [ -n "$seen" ] || { loop_end_pid "$pid"; fail "a process standing in the scratch tree was not reported before the tree was removed"; }

  # …and with the tree gone, the same test still finds it: the cwd `/proc` reports carries the kernel's marker.
  rm -rf "$d/suite.tree"
  seen=$( loop_pids_under "$d/suite.tree" )
  [ -n "$seen" ] || { loop_end_pid "$pid"; fail "a process whose tree is already deleted was not reported — the leftovers of a killed suite are exactly those"; }

  loop_end_pids_under "$d/suite.tree" --quiet
  survived=1
  for _ in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { survived=0; break; }
    sleep 0.1
  done
  [ "$survived" -eq 0 ] || { loop_end_pid "$pid"; fail "the sweep reported the process but did not end it (pid $pid)"; }
}

# A suite that ends *normally* left the `run.sh` its case had started behind (issue #233): `run_case` clears
# `case_pgid` once the last case has been waited for, so the normal exit had no group left to signal, and a process
# the case had put in a group of its own — the shape `run_child` needs for the wall-clock cap — outlived its suite
# by hours at a tree that was then removed (44 of them, 2 to 4.6 h old, a `sleep 1` child each). `on_exit` now sweeps
# the suite's own scratch root on every exit path; this case is the normal one, with no signal at all: the nested
# case starts a process in a group of its own at a working directory inside the suite's scratch root and returns
# while it polls, and the suite must end it before it removes the tree.
case_clean_aTreeWhoseNameIsAPatternIsStillRead() {
  # files: tools/loop/lib.sh
  local d pid reader raw i
  d=$(scratch)/'a[1]*x'
  mkdir -p "$d" || fail "the case could not stage a tree whose name carries pattern metacharacters"
  # A process standing in that tree: the reader matches a link's target against a `find` pattern, so a name holding
  # `[`, `]` and `*` is the one input that tells a literal match from a pattern (`tools/loop/lib.sh`, issue #950).
  ( cd "$d" && exec sleep 30 ) &
  pid=$!
  i=0
  while [ "$i" -lt 20 ]; do
    sleep 0.1
    [ -d "/proc/$pid" ] && break
    i=$((i + 1))
  done
  reader=$(loop_pids_under "$d" | tr '\n' ' ')
  case " $reader " in
    *" $pid "*) ;;
    *) fail "the reader did not name the process standing in a tree named a[1]*x — it answered '${reader:-(none)}'" ;;
  esac
  # …and the tree's own name, asked as `find` reads it unescaped, matches nothing — which is the answer
  # `loop_glob_escaped` exists to keep the reader from giving.
  raw=$(find /proc -maxdepth 2 -name cwd -lname "$d" -print 2>/dev/null | tr '\n' ' ')
  case " $raw " in
    *" $pid "*) fail "the raw pattern matched the tree, so this case does not stage the escaping it pins" ;;
  esac
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  return 0
}

case_clean_suiteThatEndsNormallyEndsTheProcessItsCaseLeft() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf pid status out alive i
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  # The probe case leaves the process behind on purpose: `set -m` gives it a process group of its own — the shape
  # `run_child` uses, which the group signal `on_exit` sends for the case cannot reach once the case is gone — and
  # its working directory is the suite's own scratch tree (`LOOP_TMP`), which is what the sweep reads.
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'PROBE'
LOOP_SHELL_CASES=('stub#leavesAProcessBehind')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  cd "$LOOP_TMP" || exit 1
  set -m
  sleep 300 &
  printf '%s\n' "$!" > "$PROBE_PID"
  exit 0
}
PROBE
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf" PROBE_PID="$d/probe-pid"

  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#leavesAProcessBehind' 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose case leaves a process behind still ends normally: $out"
  [ -f "$PROBE_PID" ] || fail "the probe case never recorded the process it left behind: $out"
  pid=$(head -1 "$PROBE_PID")
  case "$pid" in ''|*[!0-9]*) fail "the probe case recorded no pid: $(cat "$PROBE_PID")" ;; esac
  alive=1
  for i in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { alive=0; break; }
    sleep 0.1
  done
  [ "$alive" -eq 0 ] || { kill -9 "$pid" 2>/dev/null; fail "the suite ended normally and left the process its case started (pid $pid) polling at a tree it then removed — the leftover of issue #233"; }
}

# A declared mutation record quotes one line of one engine file, and nothing compared the two until issue #264:
# `9.9` and `12.2` had quoted `run.sh`'s child-start line as #227 wrote it before that line was given the child's
# own completion record, so both records reported `MUTATION-DID-NOT-APPLY` and the two invariants they own — the
# single agent-command indirection, the child started in the project — were asserted by nothing. The check reads
# the set the engine declares and the files that set names. It runs no case, which is what lets the gate owe it.
case_mutation_everyDeclaredRecordApplies() {
  # files: tools/loop/tests/loop-mutations.sh
  local declared out status
  declared=$(sed -n '/^MUTATIONS=(/,/^)/p' "$LOOP_ENGINE/tests/loop-mutations.sh" | grep -c "^  '")
  [ "$declared" -gt 0 ] || fail "could not read the declared set out of $LOOP_ENGINE/tests/loop-mutations.sh"
  out=$(bash "$LOOP_ENGINE/tests/loop-mutations.sh" --check --engine "$LOOP_ENGINE" 2>&1)
  status=$?
  assert_eq "0" "$status" "every declared record applies to the file it names — the check printed: $out"
  assert_not_contains "$out" "MUTATION-PATTERN-STALE" "no record of the set is stale: $out"
  assert_contains "$out" "all $declared cases passed" "and the count is the set the harness declares: $out"
  return 0
}

# …and the check has to be able to fail, on the shape the defect had: a record whose expression names no line of
# the file it is pointed at mutates less than it declares, and `RED` for a partly applied mutation is the silent
# half of the same lie. The stale record is built in a throwaway copy of the set, so no case edits the project's
# own records.
case_mutation_aStaleRecordIsNamed() {
  # files: tools/loop/tests/loop-mutations.sh
  local d harness at label file out status
  d=$(scratch)
  harness="$d/loop-mutations.sh"
  cp "$LOOP_ENGINE/tests/loop-mutations.sh" "$harness" || fail "could not copy the mutation set"
  # The first record of the declared set, read from the set rather than spelled here: a record that is renumbered
  # moves this case with it instead of turning it red for a reason nobody is looking for.
  at=$(grep -n '^MUTATIONS=(' "$harness" | cut -d: -f1)
  at=$((at + 1))
  label=$(sed -n "${at}s/^  '\([^@]*\)@.*/\1/p" "$harness")
  file=$(sed -n "${at}s/^  '[^@]*@[^@]*@\([^@]*\)@.*/\1/p" "$harness")
  [ -n "$label" ] && [ -n "$file" ] || fail "could not read the first record of the declared set"
  # One more expression, naming a line the file does not have: the record now applies only in part.
  sed -i "${at}s#'\$#;;s|^a line this file does not have\$|  mutation|'#" "$harness" || fail "could not stale the record"
  out=$(TMPDIR="$d" bash "$harness" --check --only "$label" --engine "$LOOP_ENGINE" 2>&1)
  status=$?
  assert_eq "1" "$status" "a record whose expression names no line fails the check: $out"
  assert_contains "$out" "MUTATION-PATTERN-STALE $label" "and the record is named by its own label: $out"
  case "$out" in
    *"MUTATION-PATTERN-STALE $label"*"$file"*) ;;
    *) fail "the stale record's file should be named with it: $out" ;;
  esac
  return 0
}

# The file-set leg costs what the file it scopes by owns, and #235's bound was pointed at the file the declaration
# gives nearly all of: `tools/loop/state.sh` owns 39 of the 401 declared records and the harness runs each record
# twice, so the leg spent its own `timeout 900` before the selection finished and reported a red step on every delta —
# including one that touches nothing the leg reads (issue #934). The pick is held to the declaration here rather than
# trusted, so a record that moves off the scoped file reds this case and names the file the leg is to be pointed at,
# instead of rotting into a leg that spends its bound again.
case_mutation_theFileSetLegScopesByTheCheapestFile() {
  # files: tools/loop/tests/loop-mutations-selftest.sh tools/loop/tests/loop-mutations.sh
  local selftest scoped counts cheapest scoped_count
  selftest="$LOOP_ENGINE/tests/loop-mutations-selftest.sh"
  scoped=$(sed -n 's/^scoped_file="\([^"]*\)"$/\1/p' "$selftest")
  [ -n "$scoped" ] || fail "could not read the file-set leg's scoped file out of $selftest"
  # The declaration, counted per file it names by the same `@`-separated fields the leg derives its own set from. Only
  # a file that owns at least two is a candidate — a set of one is no set — and a tie goes to the path that sorts
  # first, so the answer is the same on every run.
  counts=$(sed -n '/^MUTATIONS=(/,/^)/p' "$LOOP_ENGINE/tests/loop-mutations.sh" |
    awk -F'@' 'NF >= 6 && $3 != "" { c[$3]++ } END { for (f in c) if (c[f] >= 2) printf "%d %s\n", c[f], f }' |
    sort -n -k1,1 -k2,2)
  cheapest=$(printf '%s\n' "$counts" | head -1 | cut -d' ' -f2)
  [ -n "$cheapest" ] || fail "could not read the declared set's per-file counts out of $LOOP_ENGINE/tests/loop-mutations.sh"
  scoped_count=$(printf '%s\n' "$counts" | awk -v f="$scoped" '$2 == f { print $1 }')
  [ -n "$scoped_count" ] || fail "the file-set leg scopes by $scoped, which the declared set gives no two records to — the cheapest file that owns at least two is $cheapest"
  assert_eq "$cheapest" "$scoped" \
    "the file-set leg scopes by the file the declaration gives fewest records to (at least two of them) — $scoped owns $scoped_count of them"
  return 0
}

# The check is the gate's, not a hand-run's (issue #264): `tools/loop/gate.sh` ran the harness's own cases for a
# path under the engine and never the records against the files they name, so a record that stopped applying sat
# unnoticed until somebody ran the whole set by hand. The profile's suite map is what owes it for an engine path.
case_gate_anEnginePathOwesTheRecordCheck() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p plan base
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/tools/loop"
  printf '# an engine script\n' > "$p/tools/loop/run.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "loop-mutations.sh --check" \
    "a path under the engine owes the record check, so a stale record fails the gate: $plan"
  return 0
}

# ------------------------------------------------------- cases: the driver's own Java core

# The driver compiles the issue tooling's Java core when a case asks for it, not before the case list is known
# (issue #261: a `--case` run that narrowed one shell case paid a fixed second for a compile nothing used). The
# probe proves the compile did not happen rather than timing it: `javac` is a shim that records the invocation and
# fails, so a compile the selection does not need shows up as a failed run, and a compile that should have
# happened cannot pass silently.
case_driver_aCaseThatAsksForNoCoreCompilesNothing() {
  # files: tools/loop/tests/loop-selftest.sh
  local d bin log out status
  d=$(scratch); bin="$d/bin"; log="$d/javac.log"
  mkdir -p "$bin"
  cat > "$bin/javac" <<SHIM
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$log"
echo "javac: this probe does not compile anything" >&2
exit 1
SHIM
  chmod +x "$bin/javac"
  out=$(PATH="$bin:$PATH" bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case 'state#initAndShowRoundTrips' 2>&1); status=$?
  assert_eq "0" "$status" "a case that asks for no core runs without one: $out"
  assert_contains "$out" "PASS state#initAndShowRoundTrips" "and the case is the one that passed: $out"
  assert_eq "" "$(cat "$log" 2>/dev/null)" "the driver compiled nothing for it (javac was invoked: $(cat "$log" 2>/dev/null))"
  return 0
}

# The laziness removes neither the classpath nor the refusal: a case that asks for the core is handed the classes
# the driver compiled for it, and when the core cannot compile the suite ends the way it did before — exit 1, with
# the line that names the cause. The case runs in the driver's own scratch tree, so the compile is the only thing
# under test.
case_driver_aCaseThatAsksForTheCoreGetsItOrRefuses() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf bin out status
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#asksForTheCore')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  declare -F core_ensure >/dev/null || {
    echo "the driver hands a case no way to ask for the core" >&2
    exit 1
  }
  core_ensure
  [ -f "${ISSUES_CORE_CLASSES:-/nonexistent}/Cases.class" ] || {
    echo "the driver handed the case no compiled class path: '${ISSUES_CORE_CLASSES:-}'" >&2
    exit 1
  }
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  # The suite this case runs inside may have compiled a core of its own (`ISSUES_CORE_CLASSES`); the nested
  # driver is asked to compile its own, so what it hands the case is the nested driver's work.
  out=$( ( unset ISSUES_CORE_CLASSES; bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#asksForTheCore' ) 2>&1); status=$?
  assert_eq "0" "$status" "a case that asks for the core is handed the compiled class path: $out"
  assert_contains "$out" "PASS stub#asksForTheCore" "and the case is the one that passed: $out"

  # A scratch root of its own, so the classes the first half compiled are not what this half runs on. The broken
  # configuration is a *second* file: writing it into `$conf` would truncate the file `sed` is reading, and the
  # nested driver would then be handed an empty one (its isolation held by `lib.sh`'s fallback, not by this case).
  broken_conf="$d/loop-broken.conf"
  bin="$d/bin"; mkdir -p "$bin" "$tmp/broken"
  cat > "$bin/javac" <<'SHIM'
#!/usr/bin/env bash
echo "javac: this probe does not compile anything" >&2
exit 1
SHIM
  chmod +x "$bin/javac"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp/broken\"|" "$conf" > "$broken_conf" || fail "could not write the loop configuration"
  out=$( ( unset ISSUES_CORE_CLASSES; LOOP_CONF="$broken_conf" PATH="$bin:$PATH" bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#asksForTheCore' ) 2>&1); status=$?
  assert_eq "1" "$status" "a case that asks for a core that cannot compile fails the suite: $out"
  assert_contains "$out" "the issue tooling's Java core does not compile" "and the refusal names the cause: $out"
  return 0
}

# The compile is once per *suite*, not once per asking case: the marker in the suite's own scratch tree is what a
# later asking case reads, because a case runs in a subshell of the driver and a variable that subshell exports
# does not come back to it. A suite with no marker is still green — every asking case would simply compile again —
# so the number of invocations has to be counted: `javac` on PATH is a probe that records each invocation, writes
# the class file the two stub cases look for, and exits 0.
case_driver_theCoreIsCompiledOncePerSuite() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp bin log out status conf invocations
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"; bin="$d/bin"; log="$d/javac.log"
  mkdir -p "$tmp" "$bin"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#asksFirst' 'stub#asksSecond')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  declare -F core_ensure >/dev/null || {
    echo "the driver hands a case no way to ask for the core" >&2
    exit 1
  }
  core_ensure
  [ -f "${ISSUES_CORE_CLASSES:-/nonexistent}/Cases.class" ] || {
    echo "the driver handed the case $1 no compiled class path: '${ISSUES_CORE_CLASSES:-}'" >&2
    exit 1
  }
}
CASES
  cat > "$bin/javac" <<SHIM
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$log"
dir=""
while [ \$# -gt 0 ]; do
  if [ "\$1" = "-d" ]; then dir="\$2"; shift; fi
  shift
done
[ -n "\$dir" ] || { echo "javac: this probe needs a -d directory" >&2; exit 1; }
mkdir -p "\$dir" && : > "\$dir/Cases.class"
SHIM
  chmod +x "$bin/javac"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"

  # Both stub cases are selected — the driver runs its whole two-case suite, which is the shape the invariant is
  # about. `ISSUES_CORE_CLASSES` is unset so what they are handed is the nested driver's own compile, and the
  # count is read from the probe's log rather than from anything the driver prints about itself.
  out=$( ( unset ISSUES_CORE_CLASSES; LOOP_CONF="$conf" PATH="$bin:$PATH" bash "$nested/tools/loop/tests/loop-selftest.sh" ) 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose selection is two asking cases runs: $out"
  assert_contains "$out" "PASS stub#asksFirst" "and the first asking case ran, handed the compiled class path: $out"
  assert_contains "$out" "PASS stub#asksSecond" "and so did the second: $out"
  assert_contains "$out" "loop-selftest: all 2 cases passed" "and the suite reported both of them: $out"
  invocations=$(wc -l < "$log" 2>/dev/null | tr -d ' ')
  assert_eq "1" "${invocations:-0}" "the core is compiled once for the suite, not once per asking case (javac ran ${invocations:-0} times, recorded in $log)"
  return 0
}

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
case_driver_aGroupFilterRunsOnlyItsOwnCases() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group alpha 2>&1); rc=$?
  assert_eq "0" "$rc" "the group's two cases pass: $out"
  assert_contains "$out" "s, selection: --group alpha" \
    "and the summary names the selection it ran beside what it cost, so a green filtered run never reads like the whole suite: $out"
  # The pool runs the group's cases at once, so the order they recorded themselves in is the order they finished in:
  # what the filter owes is the set (issue #260).
  assert_eq "alpha#one alpha#two " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "exactly the group's cases ran, and no case of the other group: $(cat "$d/ran" 2>/dev/null)"
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'alpha#*' 2>&1); rc=$?
  assert_eq "0" "$rc" "the same selection by pattern passes: $out"
  assert_eq "alpha#one alpha#two " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "the pattern selected the same two cases: $(cat "$d/ran" 2>/dev/null)"
  # Both filters at once are an intersection, not a union: a caller narrowing a group with a pattern gets the
  # cases that pass both, which is what makes `--group run --case 'run#*Cap*'` mean what it reads as.
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group alpha --case 'alpha#one' 2>&1); rc=$?
  assert_eq "0" "$rc" "a group narrowed by a pattern passes: $out"
  assert_eq "alpha#one" "$(cat "$d/ran" 2>/dev/null)" \
    "the intersection is one case, not the group: $(cat "$d/ran" 2>/dev/null)"
  return 0
}

# A filter that names nothing is a refusal, and it is refused before a case runs: a caller who mistyped a group
# would otherwise read exit 0 as "the cases I asked for all passed" — the same rule `tools/loop/tests/loop-mutations.sh`
# applies to a file filter that names no record.
case_driver_aFilterThatNamesNoCaseRefuses() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group nope 2>&1); rc=$?
  assert_eq "2" "$rc" "an unknown group is a usage refusal: $out"
  assert_contains "$out" "no case carries the group: nope" "and it names the group it could not find: $out"
  [ ! -e "$d/ran" ] || fail "a refused group still ran cases: $(cat "$d/ran")"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'nope#*' 2>&1); rc=$?
  assert_eq "2" "$rc" "a pattern that names no case is a usage refusal: $out"
  assert_contains "$out" "no such case: nope#*" "and it names the pattern: $out"
  [ ! -e "$d/ran" ] || fail "a refused pattern still ran cases: $(cat "$d/ran")"
  return 0
}

# The list answers the same question the run does (this change): `--list --group` prints what that group would
# run, so a worker can size an iteration before paying for it, and an unfiltered list still prints the whole
# declared set.
case_driver_theSuiteDoesNotInheritTheRunsRoots() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-trim-result.mjs tools/loop/run.sh
  # A root the run exported is not one a case declared: `readRoots` (`tools/pi-trim-result.mjs`) spells a path under
  # `LOOP_WORKTREE` relative to it, so a case that types an absolute path is answered with a spelling it never wrote.
  # The measurement this holds: started from inside the loop's own worktree, four cases went red on a green tree and
  # green again from a shell that exported nothing (issue #1009, caught by item #1018's gate). The nested run below is
  # the shape that fails — `LOOP_WORKTREE` set to the root the case's temp dir sits under — so this case is red where
  # the driver forwards it and green where the driver drops it.
  #
  # The run's own state file is a root of the same kind (issue #1066): `tools/loop/run.sh:85` exports
  # `LOOP_STATE_FILE`, and the record it names stands under this tree while a case's scratch project does too, so the
  # engine's tree check keeps the path instead of refusing it. The run of 2026-11-24 wrote the suite's fixture items
  # `#22` and `#32` into the live `run.json` that way, and the chain charged #984's attempt to `#22`. The fourth name
  # in the guard below is red where the driver forwards that root and green where it drops it.
  local out
  for v in LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS LOOP_STATE_FILE; do
    [ -z "${!v:-}" ] || fail "the driver handed the run's own root to the suite: $v=${!v}"
  done
  out=$(LOOP_WORKTREE="$LOOP_PROJECT_ROOT" bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" \
    --case 'repeat#aRepeatReadIsNamedNotHandedOverAgain' 2>&1)
  assert_contains "$out" 'PASS repeat#aRepeatReadIsNamedNotHandedOverAgain' \
    "a case run under a root the run exported still names the path it typed: $(printf '%s' "$out" | head -3)"
  assert_not_contains "$out" 'not found in' "and the notice it read was not a relative spelling"
  # The state root is held the same way, with the suite this case starts rather than the case itself: a suite started
  # under a state path it never declared must not hand that path to the case it runs (issue #1066). The marker keeps
  # the arm from nesting a third time.
  if [ -z "${LOOP_SELFTEST_NESTED_ARM:-}" ]; then
    out=$(LOOP_SELFTEST_NESTED_ARM=1 LOOP_STATE_FILE="$(scratch)/run.json" \
      bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" \
      --case 'driver#theSuiteDoesNotInheritTheRunsRoots' 2>&1)
    assert_contains "$out" 'PASS driver#theSuiteDoesNotInheritTheRunsRoots' \
      "a suite started under the run's state path hands no case that path: $(printf '%s' "$out" | head -3)"
  fi
  return 0
}

case_driver_theListIsFilteredTheSameWayASuiteRunIs() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list --group alpha 2>&1)
  assert_eq "$(printf 'alpha#one\nalpha#two')" "$out" \
    "the list is the group's cases and only them: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1)
  assert_eq "$(printf 'alpha#one\nalpha#two\nbeta#three')" "$out" \
    "and an unfiltered list is still the whole declared set: $out"
  [ ! -e "$d/ran" ] || fail "listing runs no case, and one ran: $(cat "$d/ran")"
  return 0
}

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
case_driver_theSummaryNamesWhatEachGroupCost() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc alpha beta all
  d=$(scratch); driver_cost_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); rc=$?
  assert_eq "0" "$rc" "the two-group suite passes: $out"
  assert_eq "alpha#one alpha#two beta#three " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "and the whole declared set ran: $(cat "$d/ran" 2>/dev/null)"
  # One line per group, each with its count: the report is per group because a case's cost is paid by the group it
  # belongs to, and a set that grew unevenly is what a reader has to be able to see.
  assert_contains "$out" "loop-selftest: alpha 2 cases " "the alpha group's line names its two cases: $out"
  assert_contains "$out" "loop-selftest: beta 1 cases " "and the beta group's line names its one: $out"
  # The figure is this run's own measurement and not a constant: the case that sleeps a second is a second of its
  # group's time, so a line that printed no figure, a zero, or one group's number for the other is red.
  alpha=$(figure_of 'loop-selftest: alpha 2 cases ' "$out")
  beta=$(figure_of 'loop-selftest: beta 1 cases ' "$out")
  [ -n "$alpha" ] || fail "the alpha group's line carries no figure: $out"
  [ -n "$beta" ] || fail "the beta group's line carries no figure: $out"
  [ "${alpha%%.*}" -ge 1 ] || fail "the alpha group's figure is not what its cases paid (a second or more): $out"
  [ "${beta%%.*}" -ge 1 ] || fail "the beta group's figure is not what its case paid (a second or more): $out"
  # …and the selection's line carries the run's own figure beside the counts and the selection it already stated.
  all=$(printf '%s\n' "$out" | sed -n 's/^loop-selftest: all 3 cases passed .*— \([0-9][0-9]*\)\.[0-9][0-9] s$/\1/p')
  [ -n "$all" ] || fail "the summary line carries no figure for the selection: $out"
  [ "$all" -ge 1 ] || fail "the selection's figure is not what this run paid (a second or more): $out"
  return 0
}

# A passing case's line keeps its shape (issue #782): the figure is added to it only when the invocation asks with
# `--times`, because two callers parse `PASS <name>` — the mutation harness's records and the leftovers cases — and a
# number in the middle of that line is a contract change for a figure a reader needs only while investigating.
case_driver_theTimesFigureIsAskedForNotAssumed() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc name
  d=$(scratch); driver_cost_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); rc=$?
  assert_eq "0" "$rc" "the suite passes without --times, which is how the harness invokes it: $out"
  assert_not_contains "$out" "PASS alpha#one (" "a passing case's line carries no figure unless one is asked for: $out"
  assert_eq "3" "$(printf '%s\n' "$out" | grep -cE '^PASS [a-z]+#[A-Za-z0-9_]+$')" \
    "every case's line is its PASS and its name and nothing else: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --times 2>&1); rc=$?
  assert_eq "0" "$rc" "and the same suite passes with --times: $out"
  for name in alpha#one alpha#two beta#three; do
    printf '%s\n' "$out" | grep -qE "^PASS $name \([0-9]+\.[0-9][0-9] s\)$" \
      || fail "--times adds a figure to $name's line and changes nothing else about it: $out"
  done
  return 0
}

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
case_gate_anArchivedArtefactOwesNoBuild() {
  # files: tools/tests/fixtures/ tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p base plan compiled
  d=$(scratch); p=$(new_project)
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  mkdir -p "$p/openspec/changes/archive/x/evidence/gate-tallies"
  printf '<testsuite name="a" tests="1" failures="0"/>\n' \
    > "$p/openspec/changes/archive/x/evidence/gate-tallies/a.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an archived tally' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "$compiled" "an archived evidence tally owes no compiled command: $plan"
  assert_contains "$plan" "check-classification" "and the check the delta does owe is still named: $plan"

  # The fixture beside the build is the same defect in a second tree, which is why an exclusion for the archive
  # would have been an instance patched rather than the rule read. It is added with `-f`: the throwaway project
  # ignores every `build/` directory, and this path is one — in this repository the fixture is tracked.
  mkdir -p "$p/tools/tests/fixtures/gate-timings/root/app/build/test-results/x"
  printf '<testsuite name="b" tests="1" failures="0"/>\n' \
    > "$p/tools/tests/fixtures/gate-timings/root/app/build/test-results/x/TEST-b.xml"
  git -C "$p" add -f tools/tests/fixtures >/dev/null 2>&1 && git -C "$p" commit -qm 'a gate fixture' >/dev/null 2>&1 \
    || fail "could not commit the second change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "$compiled" "a fixture that mimics a test report owes no compiled command: $plan"
  return 0
}

# The other half of the same rule: bounding the patterns to the trees the build reads must lose no tree a module
# compiles — and an anchored pattern is only a pattern when the matcher does not expand the list against the
# directory the gate runs in. Measured 2026-10-23 (issue #273): with the profile's own `app/src/main/res/*` in a
# tree that holds that directory, the plan owed `fake-build` with `set -f` in the matcher and nothing at all
# without it, because `for glob in $1` had already replaced the pattern with the names it matched.
case_gate_aModuleResourceOwesTheBuild() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p base plan compiled
  d=$(scratch); p=$(new_project)
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  mkdir -p "$p/app/src/main/res/values"
  printf '<resources/>\n' > "$p/app/src/main/res/values/strings.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a module resource' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "$compiled" "a module's resource still owes the build: $plan"

  printf '<lint><issue id="UnusedResources"/>\n' > "$p/app/lint.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a lint configuration' >/dev/null 2>&1 \
    || fail "could not commit the second change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "$compiled" "a module's lint configuration still owes the build: $plan"
  return 0
}

# The gate's log names the profile it read (issue #277). A gate measures a rule, and its log said nothing about
# which one: the round-3 log of #273 carried no pin and named the compiled command first, while the very tree it
# was gating owed five shell checks and no build, so only a reader who knew the replaced profile by heart could
# tell the numbers came from it. The pin is a line of the log, and a profile read from outside the tree the engine
# sits in is named as pinned beside the one the engine ships.
case_gate_theGateNamesTheProfileItRead() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/pinned.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  base=$(git -C "$p" rev-parse HEAD)

  # A profile pinned from outside the engine: the log names that file and says it is not the engine's own.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" "LOOP-GATE-PROFILE: $conf" "the log names the profile the gate read: $out"
  assert_contains "$out" "not the profile beside this engine" \
    "and says a pinned profile is not the one this engine ships: $out"

  # The profile beside the engine is the tree whose paths the gate measures, and naming it is not a pin.
  out=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" "LOOP-GATE-PROFILE: $LOOP_ENGINE/loop.conf" \
    "a gate reads the profile beside its own engine by default: $out"
  assert_not_contains "$out" "pinned" "and does not call its own profile a pinned one: $out"
  return 0
}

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
case_gate_aThirdFullRunInOneSessionIsRefused() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base events out status i first_tree last_tree recorded_head
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  # One cheap step and nothing else: the delta must owe exactly one command, so that "the scoped command" is a line
  # a reader can point at, and the gate must cost seconds twice over.
  {
    printf 'LOOP_GATE_COMPILED_CMD=\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=\n'
    printf 'LOOP_GATE_FIRST_STEPS=\n'
    printf 'LOOP_GATE_SUITES="notes/*|true"\n'
    printf 'LOOP_GATE_TALLY_DIR=\n'
    printf 'LOOP_GATE_RUNS_MAX=2\n'
  } >> "$conf"
  grep -qx 'LOOP_GATE_RUNS_MAX=2' "$conf" || fail "this case could not record the run bound it measures"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # The stream a child's adapter keeps, in the one fact the gate reads from it: the child's own session id. The runs
  # themselves are recorded by the gate that made them, so what this case drives is the real thing three times.
  events="$d/events.jsonl"
  printf '{"type":"session","version":"3","id":"01a1a18a","cwd":"%s"}\n' "$p" > "$events"
  one_run() { ( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ); }

  # A first and a second full run are measurements: each runs the step the delta owes and leaves its own record.
  for i in 1 2; do
    out=$(one_run); status=$?
    assert_eq "0" "$status" "full run $i of the gate in one child measures the step the delta owes: $out"
    assert_not_contains "$out" "LOOP-GATE-REFUSED" "and nothing refuses it: $out"
    assert_contains "$out" "LOOP-GATE: " "it reports the gate's own verdict: $out"
    assert_contains "$out" "LOOP-GATE-TREE: head=" "and names the tree it measured (issue #819): $out"
  done

  # The record names that tree, and not only the child that paid for the run (issue #819): the commit the measurement
  # was taken on and a digest of the change itself, so a run over a corrected tree is a record a reader can tell apart
  # from the run over the tree the gate saw.
  recorded_head=$(awk -F'\t' '{print $3}' "$events.gate-runs" | sed -n 's/^head=\([^ ]*\) diff=.*/\1/p' | sort -u)
  assert_eq "$(git -C "$p" rev-parse HEAD)" "$recorded_head" \
    "each record names the commit the run measured: $recorded_head"
  first_tree=$(awk -F'\t' 'NR == 1 {print $3}' "$events.gate-runs")
  [ -n "$(printf '%s' "$first_tree" | sed -n 's/^head=[^ ]* diff=\([0-9a-f][0-9a-f]*\)$/\1/p')" ] || \
    fail "the record carries a digest of the change it measured: $first_tree"

  # The third is refused: it names the runs already made, names the bound, and prints the command the delta owes
  # instead of running it.
  out=$(one_run); status=$?
  assert_eq "3" "$status" "the third full run in one child is refused, with the refusal's own status: $out"
  assert_contains "$out" "LOOP-GATE-REFUSED: 2 full runs of this gate" "the refusal says how many it counted: $out"
  assert_contains "$out" "LOOP_GATE_RUNS_MAX=2" "and names the recorded bound it counted against: $out"
  assert_contains "$out" "earlier run: gate.sh --base $base" "it names the runs already made: $out"
  assert_contains "$out" "scoped: true" "and the command the delta owes instead of a third full round: $out"
  assert_contains "$out" "tree: head=" "it names the tree each earlier run measured (issue #819): $out"
  assert_not_contains "$out" "LOOP-GATE: tests=" "the refused run measured nothing and claims no verdict: $out"
  assert_eq "2" "$(grep -c '' "$events.gate-runs")" \
    "and only the two measurements were recorded, never the run that was refused"

  # `--plan` runs no step, so it is not a run: it is never refused and never counted — it is the answer a refused run
  # is handed.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  status=$?
  assert_eq "0" "$status" "a plan is not a run and is not refused: $out"
  assert_eq "true" "$out" "and it prints the command the delta owes, which is what a refused run is handed"
  assert_eq "2" "$(grep -c '' "$events.gate-runs")" "a plan leaves no record: it measured nothing"

  # The record carries the child it was made in: the run's own phase split gives the gate child its first full run, so
  # a new `session` line in the stream starts the count at nothing.
  printf '{"type":"session","version":"3","id":"01a1a18b"}\n' >> "$events"
  # A correction that follows a gate is a tree the gate never saw (issue #819) — the state
  # `openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` §5.6 claims and its
  # `evidence/gate/` does not carry. The commit does not move; the digest of the change does, and the two records
  # already made keep the tree they measured.
  printf 'a corrected note\n' > "$p/notes/a.md"
  out=$(one_run); status=$?
  assert_eq "0" "$status" "the runs a previous child made are not charged to this one: $out"
  assert_not_contains "$out" "LOOP-GATE-REFUSED" "so a child that has not run this gate is not refused: $out"
  last_tree=$(awk -F'\t' 'END {print $3}' "$events.gate-runs")
  [ "$last_tree" != "$first_tree" ] || \
    fail "a tree corrected after the gate is a tree the gate never saw: $last_tree"
  assert_eq "$first_tree" "$(awk -F'\t' 'NR == 1 {print $3}' "$events.gate-runs")" \
    "and the records already made keep the tree they measured"
  assert_contains "$out" "LOOP-GATE-TREE: $last_tree" "and the console names the tree it measured: $out"
  return 0
}

# A gate's record names the tree it measured and the diff a round is handed names the tree it was written from (issue
# #819) — but the reviewer's item 3 refuses a gate whose digest is not its diff's, so the two moments have to derive
# *one* digest and not two. The gate measures before its first step has written anything; the round derives its
# identity after the gate's own evidence is already in the change directory. A digest that took the generated trees
# would therefore make the ordinary flow read as a corrected one, and item 3 would refuse every change the loop gates
# (found in the round-1 review of this change, `openspec/changes/fix-a-gate-record-names-the-tree-it-measured`).
# One derivation, `loop_change_identity`, both callers, over the paths the round's diff carries.
case_gate_theGateAndTheRoundNameOneTree() {
  # files: tools/loop/gate.sh tools/loop/layout.tsv tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base events out gate_diff round_diff corrected
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  # One cheap step and nothing else, so the gate costs a second and writes no tally of its own.
  {
    printf 'LOOP_GATE_COMPILED_CMD=\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=\n'
    printf 'LOOP_GATE_FIRST_STEPS=\n'
    printf 'LOOP_GATE_SUITES="notes/*|true"\n'
    printf 'LOOP_GATE_TALLY_DIR=\n'
    printf 'LOOP_GATE_RUNS_MAX=0\n'
  } >> "$conf"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  events="$d/events.jsonl"
  printf '{"type":"session","version":"3","id":"01a1a18a","cwd":"%s"}\n' "$p" > "$events"
  # The moment the gate names its tree: before its first step, so nothing the gate writes is in the tree yet.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  gate_diff=$(printf '%s\n' "$out" | sed -n 's/^LOOP-GATE-TREE: .*diff=\([0-9a-f][0-9a-f]*\)$/\1/p')
  [ -n "$gate_diff" ] || fail "the gate names the tree it measured: $out"
  # The moment the round derives its identity: the same derivation the run calls, sourced and run the way `run.sh`
  # runs it, and after the gate has written its evidence into the change directory.
  identity_of() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_identity "$2" "$3"' _ "$LOOP_ENGINE" "$p" "$1" |
      sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' )
  }
  mkdir -p "$p/openspec/changes/demo/evidence"
  printf '<testsuite name="demo" tests="1" failures="0"/>\n' > "$p/openspec/changes/demo/evidence/gate.xml"
  round_diff=$(identity_of "$base")
  assert_eq "$gate_diff" "$round_diff" \
    "the gate's tree and the tree the round is handed are one digest, so the evidence a gate writes cannot read as a correction"
  # …and a correction that is not generated output does move it: that is the state §5.6 describes, and the reviewer's
  # item 3 has to be able to see it.
  printf 'a corrected note\n' >> "$p/notes/a.md"
  corrected=$(identity_of "$base")
  [ -n "$corrected" ] && [ "$corrected" != "$gate_diff" ] || \
    fail "a tree corrected after the gate is a tree the gate never saw: $corrected"
  # One derivation, and not a copy of it at either moment: a second path set cannot be constructed at one caller only.
  assert_contains "$(cat "$LOOP_ENGINE/gate.sh")" 'loop_change_identity "$LOOP_ROOT" "$base"' \
    "the gate derives the identity the one derivation gives"
  # The round's diff is derived in the file that owns it (`write_review_diff`, `tools/loop/layout.tsv`), so the
  # assertion reads the engine's scripts as one set rather than one file the move could leave behind.
  assert_contains "$(cat "$LOOP_ENGINE"/*.sh)" 'loop_change_identity "$worktree"' \
    "and so does the round's diff"
  return 0
}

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
case_gate_aMovedChangeNamesTheSameTree() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base before unarchived moved committed evidence_only repaired
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  # The throwaway project carries this repository's two ignore rules, because the defect is what they do to the
  # digest: a change that is being worked is a directory git does not see at all.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The one derivation, sourced and run the way `run.sh` runs it, over the run's own base regardless of the range a
  # round's diff is taken over.
  change_identity_of() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_identity "$2" "$3"' \
        _ "$LOOP_ENGINE" "$p" "$base" | sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' )
  }
  before=$(change_identity_of)
  [ -n "$before" ] || fail "the tree with no change of its own names a digest: $before"

  mkdir -p "$p/openspec/changes/demo/evidence"
  printf '# proposal\n' > "$p/openspec/changes/demo/proposal.md"
  printf '# design\n' > "$p/openspec/changes/demo/design.md"
  printf '<testsuite name="demo" tests="1" failures="0"/>\n' > "$p/openspec/changes/demo/evidence/gate.xml"
  unarchived=$(change_identity_of)
  [ "$before" != "$unarchived" ] || \
    fail "a change being worked is in the tree the gate names, evidence or not: $unarchived"

  # The archive's move — the same files under the date-prefixed name — is a rename and not a correction.
  mkdir -p "$p/openspec/changes/archive"
  mv "$p/openspec/changes/demo" "$p/openspec/changes/archive/2026-11-10-demo"
  moved=$(change_identity_of)
  assert_eq "$unarchived" "$moved" \
    "the archive's move of a change nobody corrected is the tree the gate measured"

  # …and the commit the archive lands as carries the same change, so the round after it reads one tree too.
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the archived change' >/dev/null 2>&1 \
    || fail "could not commit the archived change in the throwaway repository"
  committed=$(change_identity_of)
  assert_eq "$unarchived" "$committed" \
    "a committed archive of the change is still the tree the gate measured"

  # The gate writes its own evidence after it has named its tree, so the evidence trees leave the derivation out —
  # including the half of it the change's own files add.
  printf '<testsuite name="demo" tests="1" failures="1"/>\n' \
    > "$p/openspec/changes/archive/2026-11-10-demo/evidence/gate.log"
  evidence_only=$(change_identity_of)
  assert_eq "$unarchived" "$evidence_only" \
    "the evidence a gate writes after naming its tree is not a correction of it"

  # …while a file of the change that is not generated output, rewritten after the gate, is: item 3 has to see it.
  printf '# design, corrected\n' > "$p/openspec/changes/archive/2026-11-10-demo/design.md"
  repaired=$(change_identity_of)
  [ -n "$repaired" ] && [ "$repaired" != "$unarchived" ] || \
    fail "a change's own file rewritten after the gate is a tree the gate never saw: $repaired"
  return 0
}

# The order is the item's own defect (issue #837): the run gated a tree and then let the tail write the change
# directory, so the gate's `LOOP-GATE-TREE` and the round's `.identity` could only agree when the tail wrote
# nothing. The owner's recorded decision, 2026-11-11T06:04:18Z, is that the change is **completed before the
# gate** and that a red gate **restores it to its unarchived name** — so the restore is the run's, not a child's
# prose, and it is one helper a case can call.
case_gate_aRedGateRestoresTheChangeToItsUnarchivedName() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  mkdir -p "$p/openspec/changes/archive/2026-11-10-demo/evidence"
  printf '# proposal\n' > "$p/openspec/changes/archive/2026-11-10-demo/proposal.md"
  restore() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_restore "$2" demo' \
        _ "$LOOP_ENGINE" "$p" 2>&1 )
  }
  # A change the gate did not pass is a change nobody may read as archived: the helper the run calls moves it back.
  out=$(restore); status=$?
  assert_eq "0" "$status" "the restore a red gate owes the item succeeds: $out"
  assert_contains "$out" "LOOP-CHANGE-RESTORED: openspec/changes/archive/2026-11-10-demo → openspec/changes/demo" \
    "and names the move it made: $out"
  [ -d "$p/openspec/changes/demo" ] || fail "the change is back under its unarchived name"
  [ ! -d "$p/openspec/changes/archive/2026-11-10-demo" ] || fail "and the archived name is gone"
  # A second restore has nothing to move, and says so instead of moving something else.
  out=$(restore); status=$?
  assert_eq "1" "$status" "a change nobody archived is not restored twice: $out"
  assert_contains "$out" "LOOP-CHANGE-RESTORE-REFUSED:" "and the refusal names itself: $out"
  # The run is what asks for it, and only over a gate whose tally is red: a restore after a green gate would
  # unarchive a change the item is about to land.
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" 'loop_change_restore "$worktree"' \
    "the run restores a change whose gate did not pass"
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" 'gate_tally_state "$gate_tally_at_restore")' \
    "and takes that decision from the gate's own tally"
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" '"$gate_did_not_pass" -eq 1' \
    "so a tally that passed moves nothing"
  return 0
}

# What the two phases above cannot see from a helper: which child writes the change directory (issue #837). A tail
# that repairs `design.md` or archives the change after the gate produces a tree the gate never measured, and the
# item's Expected is that the gated tree and the round's tree are one. So the completion — the mechanical pointer
# check, the archive and the delta — belongs to the phase that stands before the gate, and the tail writes no path
# outside the generated trees the round's diff leaves out.
case_gate_theGateCompletesTheChangeBeforeTheGate() {
  # files: tools/loop/prompts/ tools/loop/evidence-check.sh tools/tooling.json
  local gate tail deferred
  gate=$(cat "$LOOP_ENGINE/prompts/worker-gate.md")
  tail=$(cat "$LOOP_ENGINE/prompts/worker-tail.md")
  deferred=$(cat "$LOOP_ENGINE/prompts/gate-deferred.md")
  assert_contains "$gate" 'Complete the change before you run the gate' \
    "the gate child completes the change first: $gate"
  assert_contains "$gate" 'tools/loop/evidence-check.sh' \
    "the mechanical pointer check is done before the gate measures the tree"
  assert_contains "$gate" 'openspec archive --yes' \
    "and the archive, with the delta it merges, is written before the gate"
  assert_contains "$gate" 'those two names have to be one' \
    "and the child is told why the order is the rule, not a preference: $gate"
  assert_not_contains "$tail" 'Archive the change' \
    "the tail archives nothing: the change is archived before the gate"
  assert_not_contains "$tail" 'bash tools/loop/evidence-check.sh' \
    "and repairs no pointer, so it writes no path outside the generated trees"
  assert_contains "$tail" 'writes no path outside' \
    "which the tail is told as the rule its phase follows: $tail"
  assert_contains "$deferred" 'archived before the gate' \
    "and the change child's own section names the order: $deferred"
  # The two shapes tell the same child opposite things unless each defers to the other (issue #837's review): the
  # deferred shape's archive belongs to the gate child, while in the one-child shape the child *is* the gate child and
  # `gate-own.md` hands it the archive — so `worker.md` names that section as the exception and this asserts both halves.
  assert_contains "$(cat "$LOOP_ENGINE/prompts/worker.md")" 'unless the gate section below is your own' \
    "the change child's own prompt points at the section that makes the archive its own"
  assert_contains "$(cat "$LOOP_ENGINE/prompts/gate-own.md")" 'the change child is
this child in this shape' \
    "and that section says whose the archive is, in the one-child shape and in a rework round"
  return 0
}

# A child works in the worktree and runs the worktree's own engine, so the profile its gate reads is the one beside
# that engine — never the run's (issue #277). Measured 2026-10-23 finishing #273: the run exported the profile of the
# project it was started in, so an item whose delta rewrote `LOOP_GATE_COMPILED_PATTERNS` was gated by the rule it was
# replacing (its round-3 log owed the build where the tree's own profile owed five shell checks and no build), the
# log could not say so, and the repair was a hand-pinned re-run.
case_gate_theChildReadsTheProfileOfTheTreeItWorksIn() {
  # files: tools/issues/ tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p log pin
  d=$(scratch); p=$(new_project)
  # The fixture's worktree carries an engine of its own, the way the project's does: a profile beside it, and the
  # library every one of the engine's readers shares.
  mkdir -p "$p/tools/loop" "$p/tools/issues"
  cp -r "$LOOP_ENGINE"/. "$p/tools/loop/" || fail "could not copy the engine into the throwaway project"
  cp "$LOOP_PROJECT_ROOT/tools/issues/lib.sh" "$p/tools/issues/lib.sh" \
    || fail "could not copy the issue tooling's library into the throwaway project"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine of its own' >/dev/null 2>&1 \
    || fail "could not commit the engine in the throwaway repository"

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export LOOP_CHILD_PROFILE_LOG="$d/child.log"; : > "$LOOP_CHILD_PROFILE_LOG"
  # The worker's own two facts: the profile the run handed its environment, and the profile the gate of the tree it
  # works in resolves when it runs there. Nothing else of the item's action matters to this case.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'if [ "$1" = worker-prompt.md ]; then
       printf "handed=%s\n" "${LOOP_CONF:-<none>}" >> "$LOOP_CHILD_PROFILE_LOG"
       bash ./tools/loop/gate.sh --base "$(git rev-parse HEAD)" >> "$LOOP_CHILD_PROFILE_LOG" 2>&1 || true
     fi'
  run_loop "$p" --items 1 --minutes 90 >/dev/null || fail "the run failed"

  log=$(cat "$LOOP_CHILD_PROFILE_LOG")
  pin="$p/.pi/worktrees/loop/tools/loop/loop.conf"
  assert_contains "$log" "LOOP-GATE-PROFILE: $pin" \
    "the gate of the tree the child works in reads the profile beside that tree's engine: $log"
  assert_contains "$log" "handed=<none>" "and the run hands the child no profile of its own: $log"
  return 0
}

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

case_driver_aFileFilterRunsOnlyTheCasesTheDeltaOwns() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # Two paths a delta could carry: the script one case declares, and a file below the directory another declares.
  out=$(LOOP_CONF="$conf" bash "$driver" --files 'tools/loop/gate.sh tools/loop/tests/fixtures/scenarios/one' 2>&1); status=$?
  assert_eq "0" "$status" "a file set that names cases runs them: $out"
  # The pool runs the selected cases at once, so the log's order is the order they finished in and not the order they
  # were selected in: what the selection owes is the set it ran (issue #260).
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "stub#ownsFixtureDir
stub#ownsGate" "$ran" "only the cases the delta's files declare ran"
  assert_contains "$out" "selected 2 of 4 cases" "and the selection is stated against the declared set: $out"
  assert_contains "$out" "all 2 cases passed" "with the count the run actually made: $out"

  # …and the same selection is what `--list` answers, without running anything.
  : > "$STUB_RUN_LOG"
  out=$(LOOP_CONF="$conf" bash "$driver" --list --files tools/loop/run.sh 2>/dev/null)
  assert_eq "stub#ownsRun" "$out" "the list is the file filter's cases and no others"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "and listing runs none of them"

  # A core token that names a directory owns the paths below it (issue #1104): a split puts the suite's cases files
  # beside one another, so the set's core side is the directory they live in, and a delta to a file inside it owes
  # the whole set rather than being refused for naming no declared case.
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_CORE_DIR_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  : > "$STUB_RUN_LOG"
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/tests/cases/run.sh 2>&1); status=$?
  assert_eq "0" "$status" "a path below a core directory is not refused: $out"
  assert_eq "4" "$(wc -l < "$STUB_RUN_LOG")" "the whole set ran for a path below a core directory: $out"
  assert_contains "$out" "selected 4 of 4 cases" "and the selection is the whole set: $out"
  return 0
}

case_driver_aFileSetThatNamesNoCaseIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # A path that exists nowhere in the declaration — the typo a caller makes — and one that exists in the tree and
  # belongs to no case: both are the same refusal, because the answer that must not be a pass is "nothing was
  # selected".
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/nobody-owns-this.sh 2>&1); status=$?
  assert_eq "2" "$status" "a file set that names no case is refused: $out"
  assert_contains "$out" "names no case of the 4 declared" "and the refusal names what it could not resolve: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "no case ran"

  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/tests/loop-cases.sh 2>&1); status=$?
  assert_eq "2" "$status" "a path in the tree that no case declares is the same refusal: $out"
  return 0
}

# The refusal above is written for a caller who mistyped a path, and it is right there. A caller handed a real delta
# asks a different question — "does this delta owe any case?" — and "no" is its ordinary answer: most paths in this
# repository are declared by no case, because a case declares the engine scripts it can be reached through. The two
# answers share one status and one sentence, so a caller that narrows cannot tell them apart and must refuse both.
# `--allow-empty` is the caller saying which question it is asking: the empty intersection becomes a statement that
# names the delta and the declared set, runs nothing and exits 0, while the same file set without the flag is the
# refusal it always was. The flag states emptiness; it does not make a file set valid, and it does not swallow a
# selection that is not empty.
case_driver_anEmptyDeltaIsStatedWhenTheCallerAllowsIt() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # A real delta the case set does not declare — an application path, which no case reaches. With the flag it is a
  # statement carrying the file set and the declared set it selected against, and no case runs.
  out=$(LOOP_CONF="$conf" bash "$driver" --allow-empty \
    --files app/src/main/java/com/naviveylin/MainActivity.kt 2>&1); status=$?
  assert_eq "0" "$status" "an empty delta the caller declared is not a failure: $out"
  assert_contains "$out" "LOOP-SELFTEST: no case declares the delta" "and it is stated, not swallowed: $out"
  assert_contains "$out" "files: app/src/main/java/com/naviveylin/MainActivity.kt" "naming the file set it read: $out"
  assert_contains "$out" "0 of 4 declared" "and the declared set it selected against: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "no case ran"

  # The same file set without the flag is the refusal, byte for byte: a caller that has not said it expects emptiness
  # cannot be told by the driver that emptiness is what it found.
  out=$(LOOP_CONF="$conf" bash "$driver" \
    --files app/src/main/java/com/naviveylin/MainActivity.kt 2>&1); status=$?
  assert_eq "2" "$status" "the same file set without the flag is still refused: $out"
  assert_contains "$out" "names no case of the 4 declared" "with the refusal it always printed: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "and neither invocation ran a case"

  # The flag is about the intersection and never about the selection: a file set that does name a case still runs it.
  out=$(LOOP_CONF="$conf" bash "$driver" --allow-empty --files tools/loop/gate.sh 2>&1); status=$?
  assert_eq "0" "$status" "a delta that owes a case runs it under the flag: $out"
  assert_eq "stub#ownsGate" "$(cat "$STUB_RUN_LOG")" "and the case it names is the one that ran"
  assert_contains "$out" "selected 1 of 4 cases" "with the selection stated as the flag narrowed nothing: $out"
  return 0
}

case_driver_aCoreFileOwesEveryCase() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # Every engine script sources the library and the profile, so a delta to one of them is owed the whole set however
  # narrow the declarations are — the rule the nested cases file declares with `loop_case_core_files`.
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/lib.sh 2>&1); status=$?
  assert_eq "0" "$status" "a core file runs the suite: $out"
  assert_eq "4" "$(wc -l < "$STUB_RUN_LOG")" "every declared case ran for a core file: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "selected 4 of 4 cases" "and the statement says the whole set: $out"
  return 0
}

# A hunk a delta adds inside one case body is that case's and no other's (issue #917). The cases file is a core file,
# so the whole set it owed is the suite's longest leg — 853 s (#890) and 883 s (#861) of a gate whose other legs are
# seconds — paid to prove two added cases. The delta here is one line inside `case_stub_ownsGate`'s body, against the
# commit the nested tree was staged in, and what it owes is that case alone.
case_driver_aHunkInACaseBodySelectsThatCaseOnly() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf nest base ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_HUNK_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  nest="$d/nested"
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nest" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nest" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nest" rev-parse HEAD)

  # One line added inside a case body, and nothing else in the tree: the delta is that case's and no other's.
  sed '/^case_stub_ownsGate() {$/a\  # a line the delta adds inside one case body' \
    "$nest/tools/loop/tests/loop-cases.sh" > "$d/cases.sh" || fail "could not edit the nested cases file"
  mv "$d/cases.sh" "$nest/tools/loop/tests/loop-cases.sh"

  out=$( cd "$nest" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta inside a case body runs: $out"
  assert_eq "stub#ownsGate" "$ran" "only the case the hunk sits in ran, not the whole set: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "the case file's hunks name 1 case(s): stub#ownsGate" \
    "and the selection names the case the hunk sits in: $out"
  return 0
}

# The other half of the same rule: a hunk no case body holds owes the whole set, because nothing says which cases
# reach that line — a shared helper, or the top level of the file. The delta here adds one line to `stub_ran`, which
# both stub cases call, and the answer is the one this leg gave before the narrowing.
case_driver_aHunkOutsideEveryCaseBodyOwesEveryCase() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf nest base ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_HUNK_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  nest="$d/nested"
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nest" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nest" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nest" rev-parse HEAD)

  # One line added to the helper both cases call: it sits in no case body, so the leg stays whole.
  sed '/^stub_ran() {$/a\  # a line the delta adds to the helper both cases call' \
    "$nest/tools/loop/tests/loop-cases.sh" > "$d/cases.sh" || fail "could not edit the nested cases file"
  mv "$d/cases.sh" "$nest/tools/loop/tests/loop-cases.sh"

  out=$( cd "$nest" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta in shared code runs the suite: $out"
  assert_eq "stub#ownsGate
stub#ownsRun" "$ran" "a hunk outside every case body owes every case: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "selected 2 of 2 cases" "and the statement says the whole set: $out"
  return 0
}

# A delta that lands in a body the split put in a second file (#1103) is a delta the map could not place: it read
# one hard-wired path for its spans and one for its hunks, so a two-file delta narrowed to nothing, `--files`
# selected nothing, and the focused run degraded to "no case owns this path" instead of the cases the hunks sit in
# (issue #1123). The fixture is the shape the split produces: two cases files, each holding a body of its own, and a
# delta that adds one line inside each — the leg is the union of the two cases and nothing else.
case_driver_aHunkInEachOfTwoCasesFilesSelectsBothCases() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested driver conf base ran out status
  d=$(scratch)
  mkdir -p "$d/tmp" || fail "could not create the nested suite's directory"
  nested=$(nested_tree "$d")
  driver="$nested/tools/loop/tests/loop-selftest.sh"
  mkdir -p "$nested/tools/loop/tests/cases" || fail "could not create the second cases file's directory"
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf '%s\n' "tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"; }
stub_ran() { printf '%s\n' "$1" >> "$STUB_RUN_LOG"; }
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#one') fn=case_stub_one ;;
    'stub#two') fn=case_stub_two ;;
  esac
  "$fn"
}
case_stub_one() {
  # files: tools/loop/gate.sh
  stub_ran "stub#one"
}
CASES
  cat > "$nested/tools/loop/tests/cases/second.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_two() {
  # files: tools/loop/run.sh
  stub_ran "stub#two"
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$conf" \
    || fail "could not write the loop configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"' >> "$conf"

  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nested" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nested" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nested" rev-parse HEAD)

  # One line added inside the body each file holds, and nothing else in the tree: the delta is the two cases' and no
  # other's, so a run that names one of them or the whole set is the defect this case exists for.
  sed '/^case_stub_one() {$/a\  # a line the delta adds inside a case body' \
    "$nested/tools/loop/tests/loop-cases.sh" > "$d/one.sh" || fail "could not edit the first cases file"
  mv "$d/one.sh" "$nested/tools/loop/tests/loop-cases.sh"
  sed '/^case_stub_two() {$/a\  # a line the delta adds inside a case body' \
    "$nested/tools/loop/tests/cases/second.sh" > "$d/two.sh" || fail "could not edit the second cases file"
  mv "$d/two.sh" "$nested/tools/loop/tests/cases/second.sh"

  out=$( cd "$nested" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta that lands in two cases files runs: $out"
  assert_eq "stub#one
stub#two" "$ran" "the case each file's hunk sits in ran, and neither file's other cases: $out"
  assert_contains "$out" "the cases files' hunks name 2 case(s)" \
    "and the narrowed leg names the two cases it read, not one file's: $out"
  return 0
}

# The declaration is only worth what it covers: a case that declares `tools/loop/gate.sh` and then starts the
# worktree is owed for a `gate.sh` delta and skipped for a `worktree.sh` one, and a gate narrowed that way is green
# on the delta that broke it (issue #276). So the declaration is checked against the case and not trusted: the
# driver's `--case-files` is the declaration, the case's own body is the case, and the two must agree on every path
# the body names — after the same `$LOOP_ENGINE/…` normalisation the declaration was written with — and on every
# engine script one of the helpers it calls starts. A path the body names and the declaration lacks is the defect;
# a declaration wider than the body is the over-approximation the rule is allowed to make.
case_driver_everyCaseDeclaresTheFilesItCanReach() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local declared name files body p tok helper hfiles missing=""
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"

  covers() { # covers <declared set> <path>
    local t
    for t in $1; do
      [ "$t" = '*' ] && return 0
      case "$t" in
        */) case "$2" in "$t"*) return 0 ;; esac ;;
        *) [ "$t" = "$2" ] && return 0 ;;
      esac
    done
    return 1
  }
  # A path with a `..` segment is read as the normalised form the declaration was written with.
  normalise() {
    local q="$1"
    while case "$q" in *'/../'*) true ;; *) false ;; esac; do
      q="${q%%/../*}/${q#*/../}"
    done
    printf '%s' "$q"
  }

  while IFS=$'\t' read -r name files; do
    [ -n "$name" ] || continue
    case "$files" in '<undeclared>'|'') missing="$missing $name(no-declaration)"; continue ;; esac
    body=$(awk -v fn="case_${name%%#*}_${name#*#}" '
      $0 == fn "() {" { seen = 1; next }
      seen && /^\}$/ { exit }
      seen { print }
    ' "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-cases.sh")
    # What the body names, read the way the declaration was: the engine's own variables resolved to their paths, a
    # directory named as one (a case that builds a throwaway project owns the fixture directory, not its files).
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      p=$(normalise "$p")
      if [ -d "$LOOP_PROJECT_ROOT/$p" ]; then p="$p/"; fi
      [ -e "$LOOP_PROJECT_ROOT/${p%/}" ] || continue
      covers "$files" "$p" || missing="$missing $name:$p"
    done < <(printf '%s\n' "$body" | loop_case_body_paths)
    # What it reaches by calling a helper, which starts a script the body never names.
    while IFS='|' read -r helper hfiles; do
      [ -n "$helper" ] || continue
      printf '%s\n' "$body" | grep -qE "(^|[^A-Za-z0-9_.-])$helper([^A-Za-z0-9_-]|\$)" || continue
      for p in $hfiles; do covers "$files" "$p" || missing="$missing $name:$p($helper)"; done
    done < <(loop_case_helper_files)
    # …and every token it declares is a path this tree has, so a renamed script is a red case rather than a
    # selection that silently matches nothing.
    for tok in $files; do
      [ "$tok" = '*' ] && continue
      [ -e "$LOOP_PROJECT_ROOT/${tok%/}" ] || missing="$missing $name:$tok(no-such-path)"
    done
  done <<< "$declared"

  [ -z "$missing" ] || fail "a case does not declare what it can be reached by:$missing"
  return 0
}

# `LOOP_SHELL_CASES` is the declared set, so a row a delta *replaces* instead of inserting leaves a case that parses,
# has an arm, has a body and is selectable by nothing — and every refusal the driver carried was a filter over the
# declared set, so the suite simply got smaller (issue #929: branch 922's `1eddc98c` swapped
# `state#aCutRecordsTheFilesItsPatchCarries` for another name and five merges read green). The driver now derives the
# three sets from the cases file it sourced and refuses a file they disagree about; this case holds that refusal to
# the shape the commit wrote, in a nested suite whose cases file is two bodies, two arms and one row.
case_driver_aCaseWithNoSelectionRowIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#kept')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
    'stub#lost') fn=case_stub_lost ;;
  esac
  "$fn"
}
case_stub_kept() {
  # files: tools/loop/gate.sh
  :
}
case_stub_lost() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh
  :
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)

  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "1" "$status" "a cases file whose body has no row is refused, never read as a whole suite: $out"
  assert_contains "$out" 'case stub#lost has a body in loop-cases.sh and no row in LOOP_SHELL_CASES' \
    "and the refusal names the case no selection reaches: $out"
  assert_not_contains "$out" 'PASS ' "and no case runs, so the row that survived cannot read as the suite: $out"
  return 0
}

# The three sets are compared over every file the suite reads, not over one path (issue #1107): a tree that moves the
# dispatch arm table out of its cases file — the direction issue #1102's change takes, the declared set and the arm
# table moving to `tools/loop/tests/loop-case-index.sh` — leaves a scan that finds bodies and no arms, and the arm half
# of the guard then compares nothing and exits 0. This case holds the scan to both files: the same nested suite twice,
# its arm table in the second file beside its cases file, complete in the first run and one arm short in the second.
case_driver_anArmTableInASecondFileIsCompared() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf index out status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#kept' 'stub#lost')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_kept() {
  # files: tools/loop/gate.sh
  :
}
case_stub_lost() {
  # files: tools/loop/run.sh
  :
}
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"
CASES
) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  index="$d/nested/tools/loop/tests/loop-case-index.sh"

  # The arm table in the second file reaches both rows, so the one case this run selects runs through it.
  cat > "$index" <<'ARMS'
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
    'stub#lost') fn=case_stub_lost ;;
  esac
  "$fn"
}
ARMS
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "0" "$status" "an arm table in a second file is accepted: $out"
  assert_contains "$out" 'PASS ' "and the case it names runs through it: $out"

  # One arm removed from that second file is the row no filter can reach, which the scan must refuse rather than skip.
  cat > "$index" <<'ARMS'
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
  esac
  "$fn"
}
ARMS
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "1" "$status" "a lost arm in the second file is refused, never skipped: $out"
  assert_contains "$out" 'stub#lost is a row of LOOP_SHELL_CASES with no dispatch arm' \
    "and the refusal names the row nothing reaches: $out"
  assert_not_contains "$out" 'PASS ' "and no case runs, so the surviving arm cannot read as the suite: $out"
  return 0
}


# ── the cases files the profile names (issue #1122) ─────────────────────────────────────────────────────────────
# The two readers the suite runs before it executes a case — the row/body/arm comparison (issue #929) and the
# `# files:` declaration map — took one hard-wired path, and the profile named no set at all, so a second cases file
# was invisible to both before any body moved: its cases read back as `undeclared`, `--list` never printed them and a
# `--files` selection over them named nothing. The fixture below is the shape the group move (#1103) needs. The first
# file keeps the one arm table and the row it owns; the second holds a row and a body of its own and no arm, because a
# body is reached by name whichever file defines it.
case_driver_aSecondCasesFileIsVisibleToBothStartUpReaders() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out status
  d=$(scratch)
  mkdir -p "$d/tmp" || fail "could not create the nested suite's directory"
  nested=$(nested_tree "$d")
  mkdir -p "$nested/tools/loop/tests/cases" || fail "could not create the second cases file's directory"
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#one') fn=case_stub_one ;;
    'stub#two') fn=case_stub_two ;;
  esac
  "$fn"
}
case_stub_one() {
  # files: tools/loop/gate.sh
  :
}
CASES
  cat > "$nested/tools/loop/tests/cases/second.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_two() {
  # files: tools/loop/run.sh
  :
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$conf" \
    || fail "could not write the loop configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"' >> "$conf"

  # The row the second file declares is a row of the suite: `--list` prints it, which it cannot if only the first file
  # was sourced, and the comparison accepts the union because both rows have a body in the file that declares them.
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1); status=$?
  assert_eq "0" "$status" "a profile naming two cases files is accepted: $out"
  assert_contains "$out" 'stub#one' "and the first file's case is listed: $out"
  assert_contains "$out" 'stub#two' "and the case only the second file declares is listed too: $out"
  assert_not_contains "$out" 'no row in LOOP_SHELL_CASES' "the two files' rows and bodies compare as one set: $out"

  # The declaration map is handed the same set: the second file's case answers with the files its own body declares,
  # where a reader over one path leaves it `<undeclared>` and a `--files` selection over it names nothing.
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1); status=$?
  assert_eq "0" "$status" "the declaration map is read over both files: $out"
  assert_contains "$out" "$(printf 'stub#two\ttools/loop/run.sh')" \
    "and the second file's case declares the file its body names: $out"
  assert_not_contains "$out" '<undeclared>' "with no case left undeclared: $out"

  # One file is the set the suite has today, so a profile that names it and a profile that names nothing must read the
  # same: the default is that file, byte for byte, in both start-up readers.
  one="$d/one.conf"; bare="$d/bare.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$one" \
    || fail "could not write the one-file configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh"' >> "$one"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$bare" \
    || fail "could not write the default configuration"
  same_list=$(diff <(LOOP_CONF="$one" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1) \
    <(LOOP_CONF="$bare" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1))
  assert_eq '' "$same_list" "the default set is the one file the suite has today, byte for byte: $same_list"
  same_decl=$(diff <(LOOP_CONF="$one" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    <(LOOP_CONF="$bare" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1))
  assert_eq '' "$same_decl" "in the declaration map too: $same_decl"
  return 0
}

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
  # The entry sources the declared order, and nothing else.
  entry=$(engine_sources "$dir/run.sh" | tr '\n' ' ')
  want=$(printf '%s\n' "$declared" | cut -f2 | tr '\n' ' ')
  entry=${entry% }
  want=${want% }
  [ "$entry" = "$want" ] \
    || printf 'layout.tsv: run.sh sources "%s" and the table declares "%s"\n' "$entry" "$want"
  # Every other script sources a declared file, and in the declared order.
  for f in "$dir"/*.sh; do
    [ -e "$f" ] || continue
    case "${f##*/}" in run.sh) continue ;; esac
    prev=0
    for target in $(engine_sources "$f"); do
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
  # The five files the run is made of: the four `layout.tsv` orders, which is the order the entry sources, and the
  # entry itself. A print site in one of them is a line the run makes visible, so the record owes an event for it.
  files=$(printf '%s\n%s\n' \
    "$(layout_rows "$dir" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $3 "\t" $1 }' | sort -n | cut -f2)" run.sh)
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

case_driver_everyEngineFileHasOneOwner() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_source_owner_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every file an engine script sources is a script the table names"

  d=$(scratch)
  printf ':\n' > "$d/sourced.sh"
  printf 'run.sh\t10\t-\t-\t-\t-\n' > "$d/layout.tsv"
  printf 'source "$here/sourced.sh"\n' > "$d/run.sh"
  out=$(layout_source_owner_refusals "$d")
  assert_contains "$out" "sourced.sh is sourced by an engine script and has no row" \
    "a sourced file with no row is refused, by name: $out"
  printf 'run.sh\t10\t-\t-\t-\t-\nsourced.sh\t10\t2\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_source_owner_refusals "$d")
  assert_eq "" "$out" "a row for the sourced file is what the case asks for"
  return 0
}

case_driver_anOwnedFunctionIsInItsOwnersFile() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_owned_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every function is defined in the file whose row owns it, and only there"

  d=$(scratch)
  printf 'one_fn() { :; }\ntwo_fn() { :; }\n' > "$d/a.sh"
  printf 'true\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\t-\nb.sh\t10\t2\t-\ttwo_fn\t-\n' > "$d/layout.tsv"
  out=$(layout_owned_refusals "$d")
  assert_contains "$out" "a.sh defines two_fn and its row does not own it" \
    "a function its file does not own is refused, by name: $out"
  assert_contains "$out" "b.sh owns two_fn and does not define it" \
    "and an owner whose function is elsewhere is refused too: $out"
  printf 'a.sh\t10\t1\t-\tone_fn two_fn\t-\nb.sh\t10\t2\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_owned_refusals "$d")
  assert_eq "" "$out" "each function in its own row's cell is what the case asks for"
  return 0
}

case_driver_aKindIsEmittedOnlyByItsOwner() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_kind_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every kind a file prints is a kind its row owns, and every kind it owns it prints"

  d=$(scratch)
  printf 'one_fn() {\n  progress item "one"\n}\n' > "$d/a.sh"
  printf 'one_fn() {\n  progress gate "two"\n}\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\tgate\nb.sh\t10\t2\t-\tone_fn\titem\n' > "$d/layout.tsv"
  out=$(layout_kind_refusals "$d")
  assert_contains "$out" "a.sh emits item and its row does not own that kind" \
    "a kind an emitter's row does not own is refused, by name: $out"
  assert_contains "$out" "b.sh owns the kind item and emits it nowhere" \
    "and an owned kind the file never prints is refused too: $out"
  printf 'a.sh\t10\t1\t-\tone_fn\titem\nb.sh\t10\t2\t-\tone_fn\tgate\n' > "$d/layout.tsv"
  out=$(layout_kind_refusals "$d")
  assert_eq "" "$out" "each kind in its own emitter's cell is what the case asks for"
  return 0
}

# Every line the run makes visible is one the record carries (the change `the-print-sites-are-converted`, D2). The
# case reads the five files the run is made of for a `printf` or an `echo` that is neither an emit nor a rendering
# the vocabulary declares, and reads the declaration the other way round too, so a composer named for a function the
# engine no longer has is red as well.
case_driver_everyPrintOnlySiteIsConverted() {
  # files: tools/loop/ tools/loop/events.tsv tools/loop/layout.tsv
  local out d
  out=$(print_site_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every line the run prints is an emit, a rendering one owns, or a value handed to a file or a caller"

  d=$(scratch)
  printf 'run-start\titems:num\tagent-issue-loop: items=%s\n' > "$d/events.tsv"
  printf 'one.sh\t10\t1\t-\t-\t-\n' > "$d/layout.tsv"
  : > "$d/run.sh"
  printf 'one() {\n  printf \047the run started with %%s items\\n\047 3\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "one.sh:2" \
    "a print site the record does not carry is named by file and line: $out"
  assert_contains "$out" "$(printf 'one.sh:2\tone\t')" "and by the function it sits in: $out"

  printf 'one() {\n  loop_emit run-start items=3\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "an emit site is not a print site, and the run's own file prints nothing here"

  # The two syntactic classes the case admits: a printf whose output is a file, and one handed to another command.
  printf 'one() {\n  printf \047items=%%s\\n\047 3 >> "$2"\n  printf \047%%s\\n\047 3 | jq .\n  n=$(printf \047%%03d\047 3)\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "a print that writes a file, is piped, or is substituted composes a value and is admitted"

  # …and the same line to a stream is a line the run makes visible, which the admission must not swallow.
  printf 'one() {\n  printf \047items=%%s\\n\047 3 >&2\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "one.sh:2" "a line printed to stderr is no more recorded than one printed to stdout: $out"

  # A rendering the vocabulary declares is one emit owns: `loop_note` prints another process's text.
  printf '# renderers\tloop_note\nkind\tfields\tformat\nrun-start\titems:num\tagent-issue-loop: items=%%s\n' > "$d/events.tsv"
  printf 'loop_note() {\n  printf \047%%s\\n\047 "$*" >&2\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "a declared rendering owns its printf"

  # …but a declaration naming a function no file the run is made of defines grants that licence to nothing.
  printf '# renderers\tloop_note loop_relay\nkind\tfields\tformat\nrun-start\titems:num\tagent-issue-loop: items=%%s\n' > "$d/events.tsv"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "loop_relay" "a declared rendering the engine does not define is refused, by name: $out"
  return 0
}

case_driver_aDeclarationNamingAnUnknownFileFails() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/tests/loop-selftest.sh
  local out d declared
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"
  out=$(printf '%s\n' "$declared" | layout_declaration_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine file a case declares is a name the layout table carries"

  d=$(scratch)
  printf 'run.sh\t10\t-\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(printf 'stub#aCase\ttools/loop/run.sh tools/loop/nope.sh\n' | layout_declaration_refusals "$d")
  assert_contains "$out" "stub#aCase declares tools/loop/nope.sh, which layout.tsv does not carry" \
    "a declaration naming an unknown engine file is refused, with the case and the token: $out"
  out=$(printf 'stub#aCase\ttools/loop/run.sh tools/loop/tests/fixtures/\n' | layout_declaration_refusals "$d")
  assert_eq "" "$out" "a fixture directory and a declared row are not refused"
  return 0
}

case_driver_theSelectionFollowsTheOwner() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/tests/loop-selftest.sh
  local all own declared named n_all n_own
  all=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --list 2>/dev/null) \
    || fail "the driver could not list its cases"
  own=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --list --files tools/loop/evidence.sh 2>/dev/null) \
    || fail "the driver could not list the cases a delta to evidence.sh selects"
  n_all=$(printf '%s\n' "$all" | grep -c .)
  n_own=$(printf '%s\n' "$own" | grep -c .)
  [ "$n_own" -gt 0 ] || fail "a delta naming tools/loop/evidence.sh selects no case at all"
  [ "$n_own" -lt "$n_all" ] || fail "the selection for tools/loop/evidence.sh is the whole suite ($n_all cases)"

  # …and the cases it selects are the ones whose declaration names that file, so the narrow selection is the
  # declaration's doing and not the driver's.
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"
  # A declaration of the engine's directory reaches every file in it, so it selects the owner's file too.
  named=$(printf '%s\n' "$declared" | awk -F'\t' '
    { n = split($2, t, " "); for (i = 1; i <= n; i++) if (t[i] == "tools/loop/evidence.sh" || t[i] == "tools/loop/") { print $1; break } }
  ' | sort)
  assert_eq "$named" "$(printf '%s\n' "$own" | sort)" "the owner's cases are the cases that declare it"
  return 0
}

case_driver_theMovedEngineBehavesAsItDid() {
  # files: tools/loop/ tools/loop/layout.tsv
  local d order owned loaded f
  d=$(scratch)
  order=$(layout_rows "$LOOP_ENGINE" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $3 "\t" $1 }' | sort -n | cut -f2)
  [ -n "$order" ] || fail "the table declares no order, so there is no chain to load"
  {
    printf 'set -uo pipefail\nhere=%s\n' "'$LOOP_ENGINE'"
    for f in $order; do printf 'source "$here/%s"\n' "$f"; done
    printf 'declare -F | awk %s\n' "'{print \$3}'"
  } > "$d/load.sh"
  loaded=$(bash "$d/load.sh" 2>"$d/load.err") || fail "the declared chain does not load: $(cat "$d/load.err")"
  assert_eq "" "$(cat "$d/load.err")" "the chain loads in one shell and says nothing on stderr"

  # Every function the chain's rows own is defined once it loads: a body the move left behind in the entry, or a
  # file the order reads late enough to lose one, is red here. The behaviour proof itself is the whole suite, whose
  # run this change's evidence cites — a case cannot run the suite it is a case of.
  owned=$(layout_rows "$LOOP_ENGINE" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $5 }' | tr ' ' '\n' | grep -v -- '-' | sort -u)
  assert_eq "" "$(comm -23 <(printf '%s\n' "$owned") <(printf '%s\n' "$loaded" | sort -u))" \
    "every function the chain's rows own is defined once the chain loads"
  return 0
}

case_driver_everyEngineScriptIsInTheTable() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_table_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "the table and the engine's scripts agree in both directions"

  # …and the rule it just passed is not vacuous: a script the table does not carry is named, and so is a row the engine
  # has no file for. Two lines of fixture are what turns "the suite is green" into "the suite can say no".
  d=$(scratch)
  printf ':\n' > "$d/a.sh"
  printf ':\n' > "$d/b.sh"
  printf 'a.sh\t10\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_table_refusals "$d")
  assert_contains "$out" "b.sh is an engine script with no row" "a script with no row is refused, by name: $out"
  printf 'a.sh\t10\t-\t-\nb.sh\t10\t-\t-\ngone.sh\t10\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_table_refusals "$d")
  assert_contains "$out" "gone.sh names a file the engine does not have" \
    "a row without a script is refused, by name: $out"
  return 0
}

case_driver_noEngineFileExceedsItsBound() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_bound_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine file is inside the bound its row records"

  d=$(scratch)
  printf 'one\ntwo\nthree\n' > "$d/a.sh"
  printf 'a.sh\t2\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh is 3 lines, past its bound of 2" \
    "a file past its bound is refused with its count and its bound: $out"
  # A file inside its bound is not refused, so the case is about the number and not about the fixture.
  printf 'a.sh\t3\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_eq "" "$out" "a file exactly at its bound is inside it"
  return 0
}

case_driver_aFileWithoutABoundIsRefused() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  d=$(scratch)
  printf 'one\ntwo\n' > "$d/a.sh"

  printf 'a.sh\t\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (none)" "a row with no bound is refused: $out"
  assert_not_contains "$out" "is 2 lines" "and the file is not read as unbounded: $out"

  printf 'a.sh\t0\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (0)" "a bound of zero is refused: $out"

  printf 'a.sh\tx\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (x)" "a bound that is not a number is refused: $out"
  return 0
}

case_driver_aNameAssignedTwiceIsRefused() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'shared_thing=2\n' > "$d/b.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/c.sh"
  out=$(layout_shared_awk "$d" doubles)
  assert_contains "$out" "shared_thing is assigned by a.sh and by b.sh, and c.sh reads it" \
    "a name two files assign while a third reads it is refused, naming the name and both files: $out"
  # One assigner is the ordinary shape and is not refused: `shared.tsv` is what declares it.
  printf 'other_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$other_thing"\n' > "$d/c.sh"
  out=$(layout_shared_awk "$d" doubles)
  assert_eq "" "$out" "a name one file assigns is not the ambiguity this refusal is about"
  return 0
}

case_driver_anUndeclaredReadIsRefused() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/b.sh"

  printf '# name\tassigned by\tread by\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_contains "$out" "shared_thing is read by b.sh and no row declares it" \
    "a read the declaration does not list is refused, naming the name and the file: $out"

  # …and a row the files no longer share is the same refusal from the other side.
  printf 'gone\tb.sh\tc.sh\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_contains "$out" "gone is declared and no file a second one reads assigns it" \
    "a stale row is refused, by name: $out"
  return 0
}

case_driver_aLocalIsNotAShareOfAnotherFilesName() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  # One file assigns the name; the other reads its own `local` of the same spelling. The two are not one name, so the
  # declaration owes no row — the rule the header states and the mention pass used to miss.
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'reader() {\n  local shared_thing=""\n  printf "%%s\\n" "$shared_thing"\n}\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a read inside the function that declares the name local is not a share: $out"

  # …and a file's own loop counter is its own, whatever another file calls its column-0 assignment.
  printf 'counted=1\n' > "$d/a.sh"
  printf 'walk() {\n  for counted in one two; do printf "%%s\\n" "$counted"; done\n}\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a for-loop variable is the file's own counter, not a share: $out"
  return 0
}

case_driver_aQuotedProgramIsNotAShellRead() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'col=1\n' > "$d/a.sh"
  # A jq program opened on one line and closed on the next: the name is spelled on the second line, inside the run, so
  # the shell never scans it and it is not a read.
  {
    printf 'render() {\n'
    printf "  jq 'select(.issue == 1)\n"
    printf "    | select(.count == \$col)' \"\$1\"\n"
    printf '}\n'
  } > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a name inside a single-quoted run is not read, on any line of the run: $out"
  return 0
}

case_driver_aCallInPipelinePositionIsARead() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d row
  d=$(scratch)
  printf 'shared_fn() { :; }\n' > "$d/a.sh"
  row=$'shared_fn\ta.sh\tb.sh'
  # A list separator opens a command, so the name after it is at a command position: a pipeline stage, the second
  # operand of `&&` and of `||`, and the command after `;`. The word in front of the name is the previous command's
  # last one, which is exactly why a derivation that reads the separator as whitespace loses the call (#963).
  printf 'printf "%%s\\n" x | shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call in pipeline position is a read of the name: $out"
  printf 'true && shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call after && is a read of the name: $out"
  printf 'false || shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call after || is a read of the name: $out"
  printf 'true; shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call opened by ; is a read of the name: $out"
  # …and the derivation the declaration is compared against accepts the row such a read owes, in both directions: the
  # row alone cannot be the fix, because a census that cannot see the read refuses the row as one nothing assigns.
  printf '%s\n' "$row" > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_eq "" "$out" "the row a pipeline read owes is accepted, in both directions: $out"
  return 0
}

case_driver_theSharedNamesAreDeclared() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/shared.tsv
  local out
  out=$(layout_shared_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "the declaration equals the names the engine's files share, in both directions"
  return 0
}

case_driver_theReaderOrderIsNotPartOfTheComparison() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/b.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/c.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/d.sh"
  # The reader column is a set. A row written in descending order declares the same share as one written in
  # ascending order, so the comparison sorts both sides and reads no order as a disagreement (#1048).
  printf '# one row per name\nshared_thing\ta.sh\td.sh c.sh b.sh\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_eq "" "$out" "the reader column's order is not part of the comparison: $out"
  return 0
}

case_driver_theSourceOrderIsDeclared() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_order_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine script sources the declared order"

  d=$(scratch)
  printf 'a_fn() { :; }\n' > "$d/a.sh"
  printf 'b_fn() { :; }\n' > "$d/b.sh"
  printf 'run.sh\t10\t-\t-\na.sh\t10\t1\t-\nb.sh\t10\t2\t-\n' > "$d/layout.tsv"
  printf 'source "$here/a.sh"\nsource "$here/b.sh"\n' > "$d/run.sh"
  out=$(layout_order_refusals "$d")
  assert_eq "" "$out" "an entry that sources the declared order is accepted"
  printf 'source "$here/b.sh"\nsource "$here/a.sh"\n' > "$d/run.sh"
  out=$(layout_order_refusals "$d")
  assert_contains "$out" 'run.sh sources "b.sh a.sh" and the table declares "a.sh b.sh"' \
    "an entry that sources them in another order is refused: $out"
  return 0
}

case_driver_aCallToALaterFilesFunctionFails() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_call_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "no engine script calls a function of a file it has not sourced yet"

  d=$(scratch)
  printf 'later_fn() { :; }\n' > "$d/later.sh"
  printf 'run.sh\t10\t-\t-\nlater.sh\t10\t1\t-\ncaller.sh\t10\t2\t-\n' > "$d/layout.tsv"
  printf 'source "$here/later.sh"\n' > "$d/run.sh"
  printf 'source "$here/later.sh"\ncaller_fn() {\n  later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_eq "" "$out" "a call after the line that sources the defining file is accepted"

  printf 'caller_fn() {\n  later_fn\n}\nsource "$here/later.sh"\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it only sources at line 4" \
    "a call to a file sourced later is refused, naming the caller, the function and the file: $out"

  printf 'caller_fn() {\n  later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call to a file the caller never sources is refused: $out"
  # …and the call is the name at a command position whatever opens the command: a stage of a pipeline, and the
  # second operand of `&&`, are calls of it as much as the first word of a line is (#963).
  printf 'caller_fn() {\n  printf "%%s\\n" x | later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call in pipeline position to a file the caller never sources is refused: $out"
  printf 'caller_fn() {\n  true && later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call after && to a file the caller never sources is refused: $out"
  return 0
}
# ------------------------------------------------------- cases: one suite per repository

# Two suites in one repository redden a different set of cases each run — measured 2026-10-24, a run of 210 cases
# and a control run of the same suite from a pristine base, same host and same day, failed two triples of cases
# whose intersection was one case, and that one was another item's stable red (issue #295). The victim moves
# between the runs, so the failing set of a suite depends on the other suite, and a red gate reads as a defect in
# the change under test. The driver therefore refuses the second suite in one repository and names the lock it found
# — the interference is never silently attributed to the change — takes a lock over when its owner is gone, and
# keeps the shape that runs one named case working, which is what the mutation harness and the cases that start a
# nested suite use.
case_driver_aSecondSuiteInOneRepositoryIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf own_conf lock hold_log quick_log holder pid_a dead out status i
  d=$(scratch)
  # A nested suite over stub cases, run with this repository's *own* scratch root: that root, and the lock beside
  # it, is what two suites of one repository share and what the second one is refused by.
  mkdir -p "$d/tmp"
  nested_tree "$d" >/dev/null
  hold_log="$d/hold.log"; quick_log="$d/quick.log"
  cat > "$d/nested/tools/loop/tests/loop-cases.sh" <<CASES
LOOP_SHELL_CASES=('hold#sleeps' 'quick#a' 'quick#b')
loop_shell_cases() { printf '%s\n' "\${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "\$1" in
    hold#*) printf '%s\n' "\$1" >> "$hold_log"; sleep 30 ;;
    *) printf '%s\n' "\$1" >> "$quick_log" ;;
  esac
  return 0
}
CASES
  driver="$d/nested/tools/loop/tests/loop-selftest.sh"
  # This repository's own scratch root, so the nested suite is a suite of *this* repository; and a root of its own
  # for the lease below, so a locked root is never one another suite is standing in.
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$LOOP_TMP_DIR\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  own_conf="$d/own.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$own_conf" || fail "could not write the loop configuration"
  lock="$LOOP_TMP_DIR/.loop-selftest.lock"

  # A *whole* suite holds this repository's lock, and only a live owner is one: when this invocation is such a
  # suite that is this suite, and when it runs one named case it holds nothing and starts the suite it needs — a
  # second suite in this repository, which is the deliberate reproduction the issue asks for.
  holder=""
  if [ -f "$lock/owner" ]; then
    holder=$(cut -d' ' -f1 < "$lock/owner" 2>/dev/null)
    case "$holder" in ''|*[!0-9]*) holder="" ;; esac
    [ -z "$holder" ] || kill -0 "$holder" 2>/dev/null || holder=""
  fi
  pid_a=""
  if [ -z "$holder" ]; then
    LOOP_CONF="$conf" bash "$driver" --group hold >/dev/null 2>&1 &
    pid_a=$!
    # The suite's own way out sweeps what stood under *its* scratch root, and this suite is parked in the
    # repository's root on purpose: a case that fails between here and the lease half below would leave it holding
    # this repository's lock, so the case ends it on every way out rather than on the one path that reaches the kill.
    # The pid is written into the trap rather than read from it: the trap runs when the case's subshell exits, which
    # is after the function that declared it returned, and a `local` read there is unset (the same trap the driver
    # documents for its own `tmp`).
    trap "kill -TERM $pid_a 2>/dev/null || true" EXIT
    # 200 × 0.1 s: about twenty times the start of a nested driver (a java version check and sourcing), measured
    # 2026-10-24 — the bound a red poll has to be read against.
    for i in $(seq 1 200); do
      holder=""
      [ -f "$lock/owner" ] && holder=$(cut -d' ' -f1 < "$lock/owner")
      [ "$holder" = "$pid_a" ] && break
      sleep 0.1
    done
    [ -n "$holder" ] || { kill -9 "$pid_a" 2>/dev/null; fail "the suite this case started never took the lock at $lock"; }
  fi

  # The second suite of this repository refuses before it runs a case, and the refusal names the process that holds
  # the lock, with the moment it took it.
  out=$(LOOP_CONF="$conf" bash "$driver" --group quick 2>&1); status=$?
  assert_eq "2" "$status" "a second suite in this repository refuses instead of running: $out"
  assert_contains "$out" "one suite per repository" "and the refusal names the rule: $out"
  # The owner as the lock records it: the refusal repeats the file rather than reformatting it, so this is the same
  # reading `cut` made above.
  assert_eq "$holder" "$(printf '%s\n' "$out" | sed -n 's/.*(owner \([0-9][0-9]*\)[ )].*/\1/p' | head -1)" \
    "and the refusal names the suite that holds $lock: $out"
  assert_eq "" "$(cat "$quick_log" 2>/dev/null)" "a refused suite ran no case"
  [ -f "$lock/owner" ] || fail "the refused suite removed the lock it did not take"

  # The selection decides, never a case's cost: one named case is one behaviour and runs while the lock is held,
  # and a pattern may select more than one, so it is a suite like any other.
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'quick#a' 2>&1); status=$?
  assert_eq "0" "$status" "one named case runs while a suite holds this repository: $out"
  assert_eq "quick#a" "$(cat "$quick_log")" "and it is the case that ran: $(cat "$quick_log")"
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'quick#*' 2>&1); status=$?
  assert_eq "2" "$status" "a pattern that may select more than one case is a suite: $out"
  assert_eq "quick#a" "$(cat "$quick_log")" "and it ran no case either: $(cat "$quick_log")"

  # A suite ended by a signal no trap can catch leaves its lock behind, and a lock whose owner is gone is taken
  # over and named rather than refusing every suite that follows it — the lease `state#aDeadOwnersLockIsTakenOver`
  # already asserts of the run's own lock. This half stands in the root the nested suite resolves for itself, and
  # the suite that held this repository's lock is ended first.
  if [ -n "$pid_a" ]; then
    kill -TERM "$pid_a" 2>/dev/null
    wait "$pid_a" 2>/dev/null
    trap - EXIT   # the suite above is ended and waited for; a second signal to a reaped pid could be a reused one
  fi
  lock="$d/tmp/.loop-selftest.lock"
  mkdir -p "$lock"
  dead=999999999   # the ceiling of the pid space: a process that cannot be running
  printf '%s\n' "$dead" > "$lock/owner"
  out=$(LOOP_CONF="$own_conf" bash "$driver" --group quick 2>&1); status=$?
  assert_eq "0" "$status" "a lock whose owner is gone is taken over and the suite runs: $out"
  assert_contains "$out" "took over the lock" "the takeover is announced: $out"
  assert_contains "$out" "$dead" "and it names the process that is gone: $out"
  [ ! -e "$lock" ] || fail "the suite that took the lock over did not release it"
  assert_eq "quick#a
quick#b" "$(tail -2 "$quick_log" | sort)" "and the suite the lock was released for ran its cases: $(cat "$quick_log")"
  return 0
}

# A profile's suite command may carry `{base}`, and the gate replaces it with the base it resolved — the same base
# whose diff produced the pathspec — so a suite narrows itself to the delta being measured. The engine knows no
# suite by name: it hands over the base and nothing else.
# A case that stages a child blocked on a fifo holds the fifo's writer side for its whole life, and the child is the
# only reader. A write-only open waits for that reader: when the run has already ended the child — which is exactly
# what a case about a child the run ended stages — no reader will ever arrive, so the case waits on the harness's
# per-case bound, and an hour of runner time is reported as `exceeded 3600 s` instead of as the defect (issue #774,
# main's run 41828847613). The read-write open never waits, still holds the writer side the case needs, and still
# blocks the child in its `read`.
case_driver_noFixtureFifoIsOpenedWriteOnly() {
  # files: tools/loop/tests/loop-cases.sh
  local src hits opens
  src="$LOOP_PROJECT_ROOT/tools/loop/tests/loop-cases.sh"
  [ -f "$src" ] || fail "the suite's own case file is not where the check looks for it: $src"
  # The positive control: a check that finds no read-write open at all would pass on a tree that dropped the idiom
  # instead of one that wrote it, so the count is asserted before the refusal.
  opens=$(grep -c 'exec [0-9][0-9]*<> "\$fifo"' "$src" || true)
  [ "${opens:-0}" -gt 0 ] || fail "no case holds a fixture fifo's writer side any more, so this check reads nothing: $src"
  # Comments name the rejected form on purpose (this very case explains it), so only code lines are read.
  hits=$(grep -nE 'exec [0-9][0-9]*> *"\$' "$src" | grep -vE '^[0-9]+:[[:space:]]*#' | grep -vE 'exec [0-9][0-9]*<>' || true)
  [ -z "$hits" ] || fail "a case opens a fixture fifo write-only, so it waits for a reader that may never come: $hits"
  return 0
}

case_gate_theDeltaHandsASuiteTheBaseItMeasured() {
  # files: tools/loop/ tools/loop/gate.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="tools/loop/*|tools/narrow.sh --from-git {base};notes/*|notes-check"\n'
  } >> "$conf"

  mkdir -p "$p/tools/loop" && printf 'a tool\n' > "$p/tools/loop/a.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine path' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/narrow.sh --from-git $base" \
    "the suite is handed the base the gate resolved: $plan"
  assert_not_contains "$plan" "{base}" "and no token reaches a shell: $plan"
  assert_not_contains "$plan" "notes-check" "a suite the delta does not owe is not handed it: $plan"
  return 0
}

# `origin/main` is a remote a landings-only tree leaves behind: measured 2026-11-14, on the run that
# worked #882, `origin/main` stood 7 commits behind local `main`, so every gate measured `HEAD..<stale sha>` and the
# self-test leg ran `--from-git <stale sha>` — 427 of 427 cases selected, 841 s a gate, 56 % of the item's wall clock.
# The fixture is that shape and nothing else: a remote ref frozen at the first commit, a run record at the second, the
# base branch fast-forwarded to the third. The branch's tip is the base, the record answers when the branch cannot,
# and no source in the line is the stale remote.
case_gate_theBaseIsReadFromTheRunNotFromTheRemote() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf stale record tip out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # A suite that measures nothing and names its summary, so a gate that owes it says so in its own line.
  printf 'printf "notes: all 1 cases passed\\n"\n' > "$d/suite.sh"
  stale=$(git -C "$p" rev-parse HEAD)
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  record=$(git -C "$p" rev-parse HEAD)
  printf 'a second note\n' > "$p/notes/b.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a landing' >/dev/null 2>&1 \
    || fail "could not commit the landing in the throwaway repository"
  tip=$(git -C "$p" rev-parse HEAD)
  git -C "$p" update-ref refs/remotes/origin/main "$stale" \
    || fail "could not park the remote ref where the measurement found it"
  LOOP_CONF="$conf" run_state "$p" init --items 1 --minutes 90 --base "$record" >/dev/null \
    || fail "could not record the run's base"

  # Both the record and the branch answer, and the branch has moved since the record was written: its tip is the base,
  # so the delta is the working tree and nothing is owed — the whole of what the stale remote cost.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" 2>&1 ) || fail "the gate failed: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $tip (from the base branch main)" \
    "the base is the base branch's tip, and the line names that source: $out"
  assert_not_contains "$out" "gate: bash $d/suite.sh" \
    "the suite a stale base would have owed is not run over work the branch already carries: $out"
  assert_not_contains "$out" "$stale" "the remote's stale commit is not the base this gate measured: $out"

  # The argument is the first source, and it is handed back as such.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$record" 2>&1 ) \
    || fail "the gate failed with an explicit base: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $record (from --base)" \
    "a --base the tree knows and HEAD carries is the base, named as its source: $out"
  assert_contains "$out" "gate: bash $d/suite.sh" "and the delta since it owes the suite: $out"

  # Nor is the remote the record's substitute: with no base branch to take a merge-base against, the run's own record
  # answers before `origin/main` does.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_BASE_REF=no-such-base-branch bash "$LOOP_ENGINE/gate.sh" 2>&1 ) \
    || fail "the gate failed with no base branch: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $record (from the run's record)" \
    "the recorded base answers when the base branch does not, and the line names that source: $out"
  assert_not_contains "$out" "(from origin/main)" "the stale remote is the last source, never the first: $out"
  return 0
}

# A case's first-line declaration had one reader, and it was the full suite (issue #792). #790's attempt passed the
# 11 cases its own `--case` selection owed and was refused by `driver#everyCaseDeclaresTheFilesItCanReach`, one path
# token short, twelve minutes into its gate — and the attempt was recorded `blocked` with nothing archived. The same
# case alone is 10 s (measured by the item on `528d8e2a`), so a delta that writes a declaration owes that case first,
# before the suite that would refuse it at the end and before the build, and the child's own step sends it to that
# plan line: the gate's order saves the gate's tail, the child's step saves the attempt. The prompt is asserted for the
# pointer, never for this case's name or command — the prompt is an engine template and a case name there would order
# another project's child to run a case that project does not have.
case_gate_theDeclarationCaseIsOwedFirst() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/gate.sh tools/loop/loop.conf tools/loop/prompts/worker.md tools/pi-child-events.sh tools/tooling.json
  local d p base plan first suite build compiled prompt
  d=$(scratch); p=$(new_project)
  # The build's own command is the profile's, never a literal this engine owns, so the portability check has no edge
  # to report here.
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  # One delta that writes a case and touches a compiled file: the reach case is owed by the first path and the build
  # and the suites by the others, which is the only shape in which "first" can be read as an order.
  mkdir -p "$p/app/src/main" "$(dirname "$p/tools/loop/tests/loop-cases.sh")"
  printf '# a case\n' > "$p/tools/loop/tests/loop-cases.sh"
  printf 'class App\n' > "$p/app/src/main/App.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a case and a compiled file' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )

  # The line a command is on, because "before" is an order and the plan is the only place it is written.
  line_of() { printf '%s\n' "$plan" | awk -v pat="$1" 'index($0, pat) { print NR; exit }'; }
  first=$(line_of '--case driver#everyCaseDeclaresTheFilesItCanReach')
  [ -n "$first" ] || fail "a delta that writes a case owes the case that reads the declaration: $plan"
  suite=$(line_of "--from-git $base")
  [ -n "$suite" ] || fail "the suite the declaration case narrows is still owed: $plan"
  build=$(line_of "$compiled")
  [ -n "$build" ] || fail "the build a compiled path owes is still owed: $plan"
  assert_eq "1" "$first" "the declaration case is owed before every suite and before the build: $plan"
  [ "$first" -lt "$suite" ] || fail "the declaration case is owed before the suite that refuses it: $plan"
  [ "$first" -lt "$build" ] || fail "the declaration case is owed before the build: $plan"

  # And the child's own step: a worker whose diff writes a `# files:` line runs the plan's first line before
  # anything else, because a gate round is what the order above saves and the attempt is what this one saves. The
  # prompt is an engine template, so it is asserted for the pointer to the plan and for no project value: a case name
  # or a command written there would arrive in a foreign project's child and name work that project does not have.
  prompt=$(cat "$LOOP_PROJECT_ROOT/tools/loop/prompts/worker.md" 2>&1) || fail "the worker prompt is not readable: $prompt"
  assert_contains "$prompt" "plan's first line" \
    "the worker's own step sends the child to the plan's first line"
  assert_not_contains "$prompt" 'driver#everyCaseDeclaresTheFilesItCanReach' \
    "and names no case of this project, which a foreign project does not have"
  return 0
}

# ------------------------------------------------------- cases: the pool of cases (issue #260)

# The suite ran one case after another (issue #260). Measured 2026-10-22: 163 cases, 723 s, and the serialization was
# the whole of that cost — every case already owned a throwaway repository, a scratch tree under `.pi/tmp/` and a
# process group of its own, and they share nothing but the read-only engine. The probe is four stub cases that each
# record `start` and `stop` around a one-second sleep: the log arrives in real order, so the largest running count
# over it is how wide the pool ran, and no timestamp is read. With the suite's own worker count at least two cases
# run at once; `--jobs 1` bounds the same selection to one case at a time, and both runs print one `PASS` line per
# case, the same summary and the same exit status.
case_driver_theSuiteRunsItsCasesInAPool() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf out status overlap_width
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one' 'stub#two' 'stub#three' 'stub#four')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf 'start %s\n' "$1" >> "$POOL_LOG"
  sleep 1
  printf 'stop %s\n' "$1" >> "$POOL_LOG"
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export POOL_LOG="$d/pool.log"

  # How wide the pool ran, read from the log's order: one `start` adds a running case, its `stop` takes it away, and
  # the largest count is the number that were running at the same moment.
  overlap_width() {
    awk '$1 == "start" { n++; if (n > max) max = n } $1 == "stop" { n-- } END { printf "%d", max }' "$1"
  }

  : > "$POOL_LOG"
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); status=$?
  assert_eq "0" "$status" "a suite of four stub cases passes: $out"
  assert_eq "4" "$(printf '%s\n' "$out" | grep -c '^PASS stub#')" "one PASS line per case: $out"
  assert_contains "$out" "loop-selftest: all 4 cases passed" "and the summary counts the whole selection: $out"
  assert_eq "4" "$(grep -c '^start ' "$POOL_LOG" || true)" "every case started: $(cat "$POOL_LOG")"
  total_ran=$(overlap_width "$POOL_LOG")
  [ "$total_ran" -ge 2 ] ||
    fail "the suite ran its cases one after another (at most $total_ran was running at any moment): $(cat "$POOL_LOG")"

  # …and the bound is real rather than "everything at once": one worker is one case at a time.
  : > "$POOL_LOG"
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "a suite bounded to one worker passes: $out"
  assert_eq "1" "$(overlap_width "$POOL_LOG")" "one worker runs one case at a time: $(cat "$POOL_LOG")"
  assert_contains "$out" "loop-selftest: all 4 cases passed" "and reports the same summary: $out"
  return 0
}

# A case that never returns held a whole suite — and the gate behind it — for **56 minutes** on 2026-10-25, and the
# work of the item whose gate it was had to be repaired by hand afterwards. The pool started the case and then
# waited for it with no clock of its own (`grep -n 'timeout ' tools/loop/tests/loop-selftest.sh` → no hit), so nothing could
# end it. The bound belongs to the pool and not to the case: this case drives the pool with a stub case that blocks
# far past `LOOP_CASE_MAX_SECONDS` and asserts that the suite answers it, keeps counting and runs the case queued
# behind it — and the `timeout` around the nested suite is the case's own guard, because a case that hangs the
# suite it is testing would repeat the defect it exists to catch.
case_driver_aCaseThatBlocksIsEndedByItsOwnBound() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  # The nested suite is the library's own (`nested_suite`, the shape the filter cases use): it takes the stub case
  # library on stdin and answers the driver and the configuration it wrote. The bound is appended to that
  # configuration, which the driver sources after the project's, so the last assignment wins.
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#blocks' 'stub#after')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    stub#blocks) sleep 600 ;;
    stub#after) printf 'the case queued behind the bound ran\n' ;;
  esac
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=2\n' >> "$conf"
  # `--jobs 1`, because this case is about the bound itself: the bound a run applies follows its pool (issue #766), so
  # a case that asserts the printed "exceeded 2 s" asks for the serial run it measured.
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  [ "$status" -ne 124 ] || fail "the suite was still inside a case that never returned after 60 s: $out"
  assert_eq "1" "$status" "the suite fails on the case its own bound ended: $out"
  assert_contains "$out" "FAIL stub#blocks (exceeded 2 s)" "and the line names the case with the bound that ended it"
  assert_contains "$out" "PASS stub#after" "the case queued behind the bounded one ran"
  assert_contains "$out" "1 of 2 cases failed" "the summary counts the bounded case as a failure"
  return 0
}

# The bound must answer only a case that outran it: a case that finishes inside its clock keeps its own verdict —
# including a failure of its own — and no line of the bound's appears. This case is green against the unfixed driver
# by construction: it is the guard that a bound cannot be turned into "everything failed", and mutation `61.2` is
# what makes it red (`tools/loop/tests/loop-mutations.sh`).
case_driver_aCaseInsideItsBoundKeepsItsOwnVerdict() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#fails')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    stub#quick) sleep 1 ;;
    stub#fails) return 3 ;;
  esac
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=5\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  assert_eq "1" "$status" "the suite fails on the case that failed by itself: $out"
  assert_contains "$out" "PASS stub#quick" "a case inside its bound keeps its own pass"
  assert_contains "$out" "FAIL stub#fails" "and a case that failed inside its bound keeps its own failure"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c 'exceeded' || true)" "the bound answers neither of them"
  return 0
}

# The harness a child runs under kills one tool call at a ceiling of its own — `Error: Tool 'ctx_shell' exceeded its
# timeout of 900000ms.` — and no project file can see it (issue #692). Measured twice on 2026-10-28: a suite call the
# project budgets at 500 s was killed mid-run with the child's work uncommitted, and the project's own bounds (900,
# 1 800, 2 700, 3 900 s) were every one of them above that ceiling. So the caller names its ceiling at the call site
# and the suite ends itself at it, naming what it covered, instead of being killed with the pool still running. This
# case gives four cases of 6 s to a caller ceiling of 3 s: on the base the suite runs all 24 s of them and reads
# green, because nothing read a ceiling.
case_driver_aSuiteEndsInsideTheCeilingItsCallerNamed() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status started elapsed
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#slowOne' 'stub#slowTwo' 'stub#slowThree' 'stub#slowFour')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 6; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  # One worker, so the suite's own length is the sum of its cases and the ceiling falls inside it.
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  started=$(date +%s)
  out=$(cd "$d" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=3 timeout 120 bash "$driver" --jobs 1 2>&1); status=$?
  elapsed=$(( $(date +%s) - started ))
  [ "$status" -ne 124 ] || fail "the suite was still running at the ceiling its caller named after 120 s: $out"
  assert_eq "1" "$status" "a suite its caller's ceiling cut is a failure, never a green suite: $out"
  assert_contains "$out" "LOOP-SUITE-CEILING: the caller's ceiling of 3s was reached — 1 of 4 cases started" \
    "the suite ends itself at the ceiling and names how much of the selection it covered: $out"
  assert_contains "$out" "3 never started" "and how many cases the ceiling left unrun: $out"
  assert_not_contains "$out" "all 4 cases passed" "a cut suite reports no green summary"
  [ "$elapsed" -lt 20 ] || fail "the suite outlived the ceiling its caller named: ${elapsed}s"
  # …and the other half of that THEN: the case that was still running goes with the suite, together with what it
  # started, and the suite's scratch tree goes too. The running case is a `sleep 6` in a process group of its own,
  # standing at a working directory under this case's scratch root — `loop_pids_under` is the reader of exactly that
  # (issue #213) — so a suite that ends only itself leaves one process and one tree behind, and both are counted here
  # rather than inferred from `$elapsed`. `loop_pids_under` reads `/proc`, so these two counts are a Linux bound: on a
  # platform without it the reader reports nothing and the pair says nothing either way.
  assert_eq "0" "$(loop_pids_under "$d" | grep -c . || true)" \
    "no process of a cut suite outlives it: $(loop_pids_under "$d" | tr '\n' ' ')"
  assert_eq "0" "$(find "$d/tmp" -mindepth 1 2>/dev/null | grep -c . || true)" \
    "and the cut suite removed its own scratch tree: $(find "$d/tmp" -mindepth 1 2>/dev/null | tr '\n' ' ')"
  return 0
}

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
case_driver_theCaseBoundScalesWithThePool() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#alsoQuick')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 1; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --print-bound --jobs 4 2>&1); status=$?
  assert_eq "0" "$status" "a pool of four keeps the suite green: $out"
  assert_contains "$out" "loop-selftest: 4 case(s) at a time, 2400 s per case" \
    "the bound a four-way run applies is the profile's value times the pool: $out"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --print-bound --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "one case at a time keeps the suite green: $out"
  assert_contains "$out" "loop-selftest: 1 case(s) at a time, 600 s per case" \
    "and a serial run keeps the profile's own value, unmultiplied: $out"
  return 0
}

case_driver_aCeilingTheSuiteFitsInsideChangesNothing() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#alsoQuick')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 1; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=600 timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "a ceiling the selection fits inside leaves the suite green: $out"
  assert_contains "$out" "PASS stub#quick" "every case keeps its own verdict"
  assert_contains "$out" "loop-selftest: all 2 cases passed" "and the suite reports the summary it always reported: $out"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c 'LOOP-SUITE-CEILING' || true)" "the ceiling answered nothing"
  # The ceiling's watcher sleeps for the whole of it (`loop-selftest.sh`'s `ceiling_watch`), so a suite that ends
  # inside its ceiling is the case where `on_exit` has something to end: without that one `loop_end_group` the guard
  # leaves a `sleep 600` at this scratch root for ten minutes. So the THEN is counted, not assumed: no process, and
  # no scratch tree (issue #692).
  assert_eq "0" "$(loop_pids_under "$d" | grep -c . || true)" \
    "a suite that ends inside its ceiling leaves no process behind: $(loop_pids_under "$d" | tr '\n' ' ')"
  assert_eq "0" "$(find "$d/tmp" -mindepth 1 2>/dev/null | grep -c . || true)" \
    "nor its scratch tree: $(find "$d/tmp" -mindepth 1 2>/dev/null | tr '\n' ' ')"
  return 0
}

# A case's output was held in a file until the case ended (`loop-selftest.sh`'s `finish_case` cat-ed it), so the log of
# the hung gate was 222 `PASS` lines and then fifty minutes of nothing, and the case that hung was named nowhere —
# reconstructing which case it was took a session (issue #308). The line must reach the suite's own output as it
# arrives, prefixed with the case's name, while the case is still running, and the case's own file must still carry
# it unaltered for its failure text.
case_driver_aRunningCasePrintsItsOwnLines() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#slow')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf 'a line from a case that has not ended\n'
  sleep 600
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=3\n' >> "$conf"
  # `--jobs 1`: the bound a run applies follows its pool (issue #766), and this case asserts the 3 s it measured.
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  [ "$status" -ne 124 ] || fail "the suite was still inside the printing case after 60 s: $out"
  assert_contains "$out" "stub#slow| a line from a case that has not ended" \
    "the running case's own line reaches the suite's output, prefixed with the case"
  assert_contains "$out" "FAIL stub#slow (exceeded 3 s)" "and the case's bound still answers it"
  return 0
}

# The exit trap's `/proc` sweep was per suite, and a suite that runs its cases at once cannot keep it there: a process
# a case left behind would stand beside every case after it, at a scratch root its suite had already given away
# (issue #213 left 44 of them, 2 to 4.6 hours old, at trees that no longer existed). The probe leaves one behind on
# purpose — a `sleep` in a process group of its own (`set -m`, the shape `run_child` uses) at the case's own scratch
# root — and the second stub case waits for the first to end, then polls for that process. What the driver owes is
# that the answer arrives when the case ends, not when the suite does.
case_driver_aCaseThatLeavesAProcessBehindIsSweptWithIt() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf out status pid alive i
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#leavesOne' 'stub#watchesForIt')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  local i pid alive
  # The root the driver gives this case, which is what the case's own trees are created under (`scratch()`), and
  # what the case's sweep reads: a driver that runs its cases at once must hand each of them one of its own.
  [ -n "${LOOP_CASE_TMP:-}" ] || { printf 'the driver hands the case no scratch root of its own\n'; return 1; }
  case "$1" in
    stub#leavesOne)
      # The two things the suite's sweep reads and a group signal cannot reach: a process in a group of its own, at a
      # working directory inside this case's own scratch root.
      set -m
      ( cd "$LOOP_CASE_TMP" && exec sleep 300 ) &
      printf '%s' "$!" > "$SWEEP_PID"
      : > "$SWEEP_DONE"
      ;;
    stub#watchesForIt)
      for i in $(seq 1 400); do [ -f "$SWEEP_DONE" ] && break; sleep 0.05; done
      [ -f "$SWEEP_PID" ] || { printf 'the first case never recorded the process it left behind\n'; return 1; }
      pid=$(cat "$SWEEP_PID")
      alive=1
      for i in $(seq 1 200); do
        kill -0 "$pid" 2>/dev/null || { alive=0; break; }
        sleep 0.05
      done
      [ "$alive" -eq 0 ] || {
        printf 'the process a case left at its own scratch root was still running when the next case ran (pid %s)\n' "$pid"
        return 1
      }
      ;;
  esac
  return 0
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export SWEEP_PID="$d/sweep-pid" SWEEP_DONE="$d/sweep-done"

  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose case leaves a process behind still passes: $out"
  assert_contains "$out" "PASS stub#watchesForIt" "and the case that watched for it passed: $out"
  [ -f "$SWEEP_PID" ] || fail "the first stub case never recorded the process it left behind: $out"
  pid=$(cat "$SWEEP_PID")
  case "$pid" in ''|*[!0-9]*) fail "the first stub case recorded no pid: $(cat "$SWEEP_PID")" ;; esac
  alive=1
  for i in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { alive=0; break; }
    sleep 0.1
  done
  [ "$alive" -eq 0 ] || { kill -9 "$pid" 2>/dev/null; fail "the process the case left behind outlived the suite (pid $pid)"; }
  return 0
}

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
case_look_oneCallAnswersTheWholeTree() {
  # files: tools/look.sh
  local d tree look out status
  look="$LOOP_PROJECT_ROOT/tools/look.sh"
  [ -f "$look" ] || fail "nothing answers a tree question in one call: tools/look.sh is not in the tree (issue #687)"
  d=$(scratch); tree="$d/tree"
  mkdir -p "$tree/src" "$tree/app/src/main/cpp/libosmscout" "$tree/build" "$tree/.pi"
  printf 'alpha\nNEEDLE one\nbeta\n' > "$tree/src/a.txt"
  printf 'NEEDLE two\n' > "$tree/app/src/main/cpp/libosmscout/b.cpp"
  printf 'NEEDLE generated\n' > "$tree/build/skip.txt"
  printf 'NEEDLE machine local\n' > "$tree/.pi/log.txt"

  out=$(LOOK_ROOT="$tree" bash "$look" 'NEEDLE' 2>&1); status=$?
  assert_eq "0" "$status" "a pattern the tree holds exits 0: $out"
  assert_contains "$out" 'src/a.txt:2:NEEDLE one' "the matched line is printed with its path and its line number: $out"
  assert_contains "$out" 'app/src/main/cpp/libosmscout/b.cpp:1:NEEDLE two' \
    "and the submodule is inside the same walk: $out"
  assert_contains "$out" 'LOOK-FILE: src/a.txt 1' "the per-file count is printed: $out"
  assert_contains "$out" 'LOOK: 2 matches in 2 files' "the line above the matches counts what the tree holds: $out"
  assert_not_contains "$out" 'NEEDLE generated' "a generated tree is not searched: $out"
  assert_not_contains "$out" 'NEEDLE machine local' "and neither is a machine-local one: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" 'NEEDLE' --files 2>&1)
  assert_contains "$out" 'LOOK-FILE: app/src/main/cpp/libosmscout/b.cpp 1' "--files names the file the pattern is in: $out"
  assert_not_contains "$out" 'NEEDLE one' "--files prints no matched line: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" 'NEEDLE' --context 1 2>&1)
  assert_contains "$out" 'src/a.txt-1-alpha' "--context prints the line beside the match, in grep's own shape: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" 'nothing-of-this' 2>&1); status=$?
  assert_eq "1" "$status" "a pattern the tree does not hold is exit 1 and not a failure: $out"
  out=$(bash "$look" 2>&1); status=$?
  assert_eq "2" "$status" "a call with no pattern is a usage error: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" 'NEEDLE' --context 2>&1); status=$?
  assert_eq "2" "$status" "a bare --context never runs with the value it never got: $out"
  assert_contains "$out" 'needs a value' "and it names the value it is missing: $out"
  return 0
}

# The bound is a rule about the tail (issue #660), and this tool owes the same one: the answer is printed once and
# re-read by every later turn, so one pattern that matches a thousand lines would cost what the three calls it
# replaced cost together. The number is the project's recorded `LOOP_TOOL_RESULT_MAX_CHARS` — one home for it — and a
# cut says it is a cut, because a reader who cannot tell a short answer from a truncated one re-runs the call.
case_look_aResultOverTheBoundIsCutAndNamed() {
  # files: tools/look.sh tools/loop/loop.conf
  local d tree look out size recorded status
  look="$LOOP_PROJECT_ROOT/tools/look.sh"
  [ -f "$look" ] || fail "nothing bounds a tree question: tools/look.sh is not in the tree (issue #687)"
  d=$(scratch); tree="$d/tree"
  mkdir -p "$tree/src"
  # 300 matching lines of ~60 characters: far over any bound this project records, and named by their number so the
  # tail that a cut leaves out can be asserted by its text.
  awk 'BEGIN { for (i = 1; i <= 300; i++) printf "NEEDLE-%03d %s\n", i, "0123456789012345678901234567890123456789" }' \
    > "$tree/src/many.txt"
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"

  env -u LOOP_TOOL_RESULT_MAX_CHARS LOOK_ROOT="$tree" bash "$look" 'NEEDLE' > "$d/recorded.txt" 2>&1
  size=$(wc -c < "$d/recorded.txt")
  out=$(cat "$d/recorded.txt")
  [ "$size" -le "$recorded" ] || fail "the answer carried $size characters against the recorded bound of $recorded"
  assert_contains "$out" 'LOOK-BOUND' "a cut answer says it was cut: $out"
  assert_contains "$out" 'LOOK: 300 matches in 1 files' "and the count of what the tree holds survives the cut: $out"
  assert_not_contains "$out" 'NEEDLE-300' "the tail it could not show is not there: $out"

  LOOK_ROOT="$tree" LOOP_TOOL_RESULT_MAX_CHARS=900 bash "$look" 'NEEDLE' > "$d/env.txt" 2>&1
  size=$(wc -c < "$d/env.txt")
  [ "$size" -le 900 ] || fail "a bound the environment names is not the one applied: $size characters against 900"
  assert_contains "$(cat "$d/env.txt")" 'LOOK-BOUND' "and the answer says which bound cut it"

  LOOK_ROOT="$tree" LOOP_TOOL_RESULT_MAX_CHARS=0 bash "$look" 'NEEDLE' > "$d/unbounded.txt" 2>&1
  size=$(wc -c < "$d/unbounded.txt")
  [ "$size" -gt "$recorded" ] || fail "no bound was recorded as $recorded characters and the whole answer is $size"
  assert_contains "$(cat "$d/unbounded.txt")" 'NEEDLE-300' "with no bound the whole answer is printed"
  assert_not_contains "$(cat "$d/unbounded.txt")" 'LOOK-BOUND' "and nothing is said about a bound it never met"
  return 0
}

# A section list is a search of **one document** (issue #796): every phase prompt names the recipe "a guideline's
# section list is its own", and the tree-wide walk prints every other document's headings beside it. `--path` scopes
# the same walk to one file or one directory, so the call a child needs is one call that answers the question, and it
# is the call each prompt skeleton names — the shell `grep -n '^## '` it named before is refused by the policy the
# child is started with (`tools/pi-shell-refusal.mjs`), which left the child with a recipe it could not run.
case_look_aPathScopesTheWalkToIt() {
  # files: tools/look.sh
  local d tree look out status
  look="$LOOP_PROJECT_ROOT/tools/look.sh"
  [ -f "$look" ] || fail "nothing answers a tree question in one call: tools/look.sh is not in the tree (issue #687)"
  d=$(scratch); tree="$d/tree"
  mkdir -p "$tree/guidelines"
  printf '# A\n\n## 1 one\n\n## 2 two\n' > "$tree/guidelines/a.md"
  printf '## 9 elsewhere\n' > "$tree/guidelines/b.md"
  printf '## 8 outside the tree\n' > "$d/outside.md"

  out=$(LOOK_ROOT="$tree" bash "$look" '^## ' --path guidelines/a.md 2>&1); status=$?
  assert_eq "0" "$status" "--path walks the file it names: $out"
  assert_contains "$out" 'guidelines/a.md:3:## 1 one' "the heading is printed with its line number: $out"
  assert_contains "$out" "of $tree/guidelines/a.md for '^## '" "and the answer's first line names what was walked: $out"
  assert_not_contains "$out" 'elsewhere' "and no other document is searched: $out"
  assert_contains "$out" 'LOOK: 2 matches in 1 files' "the count is the scoped walk's: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" '^## ' --path guidelines 2>&1)
  assert_contains "$out" 'guidelines/b.md:1:## 9 elsewhere' "a directory is a scope too: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" '^## ' --path guidelines/missing.md 2>&1); status=$?
  assert_eq "2" "$status" "a path the tree does not hold is a refusal and not an empty answer: $out"
  assert_contains "$out" 'no path' "and it names what it could not find: $out"

  # …and a scope that walks out of the tree is refused even when it resolves: `$d/outside.md` is a real file one level
  # above the root, and a walk that followed it would answer with a document the tree does not hold.
  out=$(LOOK_ROOT="$tree" bash "$look" '^## ' --path ../outside.md 2>&1); status=$?
  assert_eq "2" "$status" "a scope that carries .. is refused rather than walked out of the tree: $out"
  assert_not_contains "$out" 'outside the tree' "and nothing outside the tree is read: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" '^## ' --path 2>&1); status=$?
  assert_eq "2" "$status" "a bare --path never runs with the value it never got: $out"
  assert_contains "$out" 'needs a value' "and it names the value it is missing: $out"
  return 0
}

# A section list is a search of **one document**, and what a child was routed to is **one section** of it (issue
# #1005): the listing names the heading, and nothing printed the section under it, so the routing's own unit was read
# back as a page range — over 47 items the archive's nine most-read paths carry 2 224 `sed` calls, `sed -> sed` in 46
# of the 47. `--section` prints the heading the listing already showed and its body, sub-sections included, and stops
# at the document's next heading of its own level: the unit is the section, and the other sections are not in the
# answer.
case_look_aSectionIsPrintedAndTheOtherSectionsAreNot() {
  # files: tools/look.sh
  local d tree look out status size
  look="$LOOP_PROJECT_ROOT/tools/look.sh"
  [ -f "$look" ] || fail "nothing answers a tree question in one call: tools/look.sh is not in the tree (issue #687)"
  d=$(scratch); tree="$d/tree"
  mkdir -p "$tree/guidelines" "$tree/docs"
  # One heading per level, each body named after its section, and a sub-section inside §1: the sub-section is the
  # body's and a `###` heading is not a section of its own.
  {
    printf '# A\n\n'
    printf '## §1 one\n\nONE-BODY\n\n### §1a a sub-section\n\nSUB-BODY\n\n'
    printf '## §2 two\n\nTWO-BODY\n\n'
    printf '## §3 three\n\nTHREE-BODY\n'
  } > "$tree/guidelines/s.md"
  printf '## §9 elsewhere\n\nELSEWHERE-BODY\n' > "$tree/docs/other.md"

  out=$(LOOK_ROOT="$tree" bash "$look" --section '§2 two' --path guidelines/s.md 2>&1); status=$?
  assert_eq "0" "$status" "one section is one call: $out"
  assert_contains "$out" 'guidelines/s.md:11:## §2 two' "the section's heading is printed with its line number: $out"
  assert_contains "$out" 'guidelines/s.md:13:TWO-BODY' "and its body: $out"
  assert_contains "$out" "of $tree/guidelines/s.md for '§2 two'" "and the answer's first line names what was read: $out"
  assert_contains "$out" 'LOOK: 1 section ' "and how many sections the pattern printed: $out"
  assert_not_contains "$out" 'ONE-BODY' "no line of the section before it arrives: $out"
  assert_not_contains "$out" 'THREE-BODY' "and none of the section after it: $out"
  assert_not_contains "$out" 'ELSEWHERE-BODY' "and no other document is read: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" --section '§1 one' --path guidelines/s.md 2>&1)
  assert_contains "$out" '### §1a a sub-section' "a sub-section below it belongs to the section: $out"
  assert_contains "$out" 'SUB-BODY' "and its body does too: $out"
  assert_not_contains "$out" 'TWO-BODY' "while the next heading of the section's own level ends it: $out"

  # The listing that routes a child is `'^## '`, so a `###` heading is not a section of its own: a pattern that
  # matches only one says so rather than printing the sub-section as if it were a section.
  out=$(LOOK_ROOT="$tree" bash "$look" --section '§1a' --path guidelines/s.md 2>&1); status=$?
  assert_eq "1" "$status" "a sub-section's heading is not a section: $out"
  assert_contains "$out" 'no section of guidelines/s.md' "a heading that matches nothing says so: $out"
  assert_not_contains "$out" 'LOOK:' "and prints no answer at all: $out"

  # The bound is the wrapper's own rule (`look#aResultOverTheBoundIsCutAndNamed`), and a section is an answer like
  # any other: a large one is cut and named rather than handed over whole.
  {
    printf '## §4 big\n\n'
    awk 'BEGIN { for (i = 1; i <= 300; i++) printf "BIG-%03d %s\n", i, "0123456789012345678901234567890123456789" }'
  } > "$tree/guidelines/big.md"
  LOOK_ROOT="$tree" LOOP_TOOL_RESULT_MAX_CHARS=900 bash "$look" --section '§4 big' --path guidelines/big.md \
    > "$d/big.txt" 2>&1; status=$?
  size=$(wc -c < "$d/big.txt")
  assert_eq "0" "$status" "a section the bound cuts is still a found section: $(cat "$d/big.txt")"
  [ "$size" -le 900 ] || fail "a section is cut at the bound it is read under: $size characters against 900"
  assert_contains "$(cat "$d/big.txt")" 'LOOK-BOUND' "and the cut is named: $(cat "$d/big.txt")"
  assert_contains "$(cat "$d/big.txt")" 'LOOK: 1 section ' "with the count surviving the cut: $(cat "$d/big.txt")"
  assert_not_contains "$(cat "$d/big.txt")" 'BIG-300' "and the tail it could not show is not there: $(cat "$d/big.txt")"

  out=$(LOOK_ROOT="$tree" bash "$look" --section '§2 two' 2>&1); status=$?
  assert_eq "2" "$status" "a section is one file's, and --path names none: $out"
  assert_contains "$out" '--path names none' "and it says which value it is missing: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" --section '§2 two' --path guidelines 2>&1); status=$?
  assert_eq "2" "$status" "a directory is not a section's scope: $out"
  assert_contains "$out" 'is not one' "and the refusal names what it got: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" --section 2>&1); status=$?
  assert_eq "2" "$status" "a bare --section never runs with the value it never got: $out"
  assert_contains "$out" 'needs a value' "and it names the value it is missing: $out"
  return 0
}

# A suite is organised by case, and the unit a reader was routed to is one `case_*` body: `tools/loop/tests/
# loop-cases.sh` was read 47 times inside one item because nothing printed one of them (issue #1005). `--case` prints
# that body by its name — from its `case_<name>() {` line through the `}` that closes it — so the range a reader had to
# guess is a call whose answer is the case and one line past it.
case_look_aCaseIsPrintedByItsName() {
  # files: tools/look.sh
  local d tree look out status
  look="$LOOP_PROJECT_ROOT/tools/look.sh"
  [ -f "$look" ] || fail "nothing answers a tree question in one call: tools/look.sh is not in the tree (issue #687)"
  d=$(scratch); tree="$d/tree"
  mkdir -p "$tree/tools/nested"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'case_two() {\n  printf %s\n}\n' "'two'"
    printf 'case_one() {\n  printf %s\n}\n' "'one'"
  } > "$tree/tools/suite.sh"
  printf 'case_nine() {\n  printf %s\n}\n' "'nine'" > "$tree/tools/nested/other.sh"

  out=$(LOOK_ROOT="$tree" bash "$look" --case case_one --path tools/suite.sh 2>&1); status=$?
  assert_eq "0" "$status" "one case is one call: $out"
  assert_contains "$out" 'tools/suite.sh:5:case_one() {' "the case is printed from the line that opens it: $out"
  assert_contains "$out" "tools/suite.sh:6:  printf 'one'" "with its body: $out"
  assert_contains "$out" 'tools/suite.sh:7:}' "through the brace that closes it: $out"
  assert_contains "$out" "of $tree/tools/suite.sh for 'case_one'" "and the first line names what was read: $out"
  assert_contains "$out" 'LOOK: 1 case ' "and how many cases the name printed: $out"
  assert_not_contains "$out" 'case_two' "no other case of the file arrives: $out"
  assert_not_contains "$out" 'nine' "and no other file is read: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" --case two --path tools/suite.sh 2>&1); status=$?
  assert_eq "0" "$status" "the name is the case's, with or without its case_ prefix: $out"
  assert_contains "$out" 'case_two() {' "so the bare name prints the body: $out"
  assert_not_contains "$out" 'case_one' "and only that one: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" --case case_three --path tools/suite.sh 2>&1); status=$?
  assert_eq "1" "$status" "a name the suite does not hold is a not-found and not a failure: $out"
  assert_contains "$out" 'no case case_three in tools/suite.sh' "and it names the case and the file it looked in: $out"
  assert_not_contains "$out" 'LOOK:' "and prints no answer at all: $out"

  out=$(LOOK_ROOT="$tree" bash "$look" --case case_one 2>&1); status=$?
  assert_eq "2" "$status" "a case is one file's, and --path names none: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" --case case_one --path tools 2>&1); status=$?
  assert_eq "2" "$status" "a directory is not a case's scope: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" --case 'case one' --path tools/suite.sh 2>&1); status=$?
  assert_eq "2" "$status" "a name that is not a case name is a usage error: $out"
  out=$(LOOK_ROOT="$tree" bash "$look" --section 'one' --case case_one --path tools/suite.sh 2>&1); status=$?
  assert_eq "2" "$status" "one call prints one range, so two modes are a usage error: $out"
  assert_contains "$out" 'one call prints one' "and the refusal says why: $out"
  return 0
}

# The other half of the cure, and the one prose has failed at since #246: the refusal is a policy at the seam where
# every loop child is started (`tools/pi-child-events.sh` loads `tools/pi-shell-refusal.mjs`), so the rule is asserted
# on the file that carries it rather than on a sentence a child may follow. What it must leave alone is as much a part
# of the rule as what it refuses: `guidelines/Build.md` §10 reads a log by range (`sed -n 'N,Mp'`, `tail -n`), and the
# verdict of a build is read back from `/tmp/build-app.log` by a `grep` whose output a `head` filters.
case_policy_aShellTreeSearchIsRefusedAndARecipeIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/look.sh tools/pi-shell-refusal.mjs
  local rule d probe answer status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] \
    || fail "nothing refuses a shell tree search: tools/pi-shell-refusal.mjs is not in the tree (issue #687)"
  d=$(scratch)
  local cmd out instead
  # Each line is the call and the tool that answers it, because the refusal's whole value is that it names one: a block
  # that says only "no" costs the turn it was meant to save. `cat`/`head` answer with `ctx_read`, `ls` with `ctx_ls`,
  # and a pattern with `look.sh`.
  while IFS='|' read -r cmd instead; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "3" "$status" "a shell tree search is refused (exit $status): $cmd -- $out"
    assert_contains "$out" "REFUSED" "and the refusal is what it prints: $cmd -- $out"
    assert_contains "$out" "$instead" "and it names the call that answers the question instead: $cmd -- $out"
  done <<'SEARCHES'
grep -rn "14\.0" app/src/test|look.sh
grep -n foo tools/loop/tests/loop-cases.sh|look.sh
cat guidelines/Build.md|ctx_read
head -n 20 AGENTS.md|ctx_read
ls openspec/changes/archive|ctx_ls
find . -name '*.kt'|look.sh
wc -l app/build.gradle.kts|look.sh
awk '/x/' tools/look.sh|look.sh
grep -rn TODO|look.sh
SEARCHES

  # …and the recipes that are not a tree search, which a policy that read its verbs alone would have deleted: the
  # gate's own command, a device log filtered by a pipe, a range read of a known log, and a report read by pattern.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a call that reads a known file or a stream is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'RECIPES'
./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
bash tools/loop/tests/loop-selftest.sh --files tools/look.sh
adb -s emulator-5554 logcat -d | grep -E 'Diag/(HOST|SESSION)'
sed -n '1,180p' ki_processing_failures.log
tail -n 200 app/build/reports/x.log
grep -E 'BUILD SUCCESSFUL|BUILD FAILED' /tmp/build-app.log | head
grep -o 'tests="[0-9]*"' core/build/reports/kover/reportDebug.xml | tail -1
echo "$L" | grep -c 'lock OK'
jq -r '.[].number' /tmp/tracker.json | sort | uniq -d
RECIPES

  # The extension itself: the file is a hook, not a flag the agent happens to accept, and the hook blocks the call with
  # a reason rather than failing it. Driven through the factory the agent calls, with a stand-in for its API, so the
  # assertion is on the policy and not on a model, a token or an agent.
  probe="$d/probe.mjs"
  cat > "$probe" <<'PROBE'
import { pathToFileURL } from "node:url";
const mod = await import(pathToFileURL(process.env.RULE).href);
const handlers = {};
mod.default({ on: (name, fn) => { handlers[name] = fn; } });
const call = (toolName, input) => handlers.tool_call({ toolName, input });
const blocked = await call("ctx_shell", { command: "grep -rn foo app/src" });
const allowed = await call("ctx_shell", { command: "./gradlew :app:assembleDebug" });
const other = await call("ctx_read", { path: "app/src/x.kt" });
const empty = await call("ctx_shell", {});
console.log(JSON.stringify({
  hook: typeof handlers.tool_call,
  block: !!blocked && blocked.block === true,
  reason: (blocked && blocked.reason) || "",
  allowed: allowed === undefined,
  other: other === undefined,
  empty: empty === undefined,
}));
PROBE
  answer=$(RULE="$rule" node "$probe" 2>&1) || fail "the policy's factory could not be driven: $answer"
  assert_contains "$answer" '"hook":"function"' "the extension registers the tool_call hook: $answer"
  assert_contains "$answer" '"block":true' "and a shell grep over the tree is blocked: $answer"
  assert_contains "$answer" '"allowed":true' "while ./gradlew is handed to the child: $answer"
  assert_contains "$answer" '"other":true' "a tool that is not a shell is not the policy's business: $answer"
  assert_contains "$answer" '"empty":true' "and a shell call with no command is not a failure: $answer"
  return 0
}

# The policy reaches a child only if the process that starts it loads the extension (issue #687): the adapter is the one
# place this project's agent flags live, and every child goes through it, so the word is asserted there and not in a
# phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). The refusal is the
# *second* extension, so it must not move the first: `adapter#theChildIsStartedWithTheResultBound` reads the first `-e`.
case_adapter_theChildIsStartedWithTheShellPolicy() {
  # files: tools/pi-child-events.sh tools/pi-shell-refusal.mjs
  local d prompt recorder got line next ext
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  ext="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$ext" ] || fail "the adapter loads no shell policy, and $ext is not in the tree (issue #687)"
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  env -u LOOP_CHILD_EVENTS RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  line=$(printf '%s\n' "$got" | grep -n -x -- '-e' | sed -n 2p | cut -d: -f1)
  [ -n "$line" ] || fail "the child is started with one extension only, so nothing refuses a shell tree search: $got"
  next=$(printf '%s\n' "$got" | sed -n "$((line + 1))p")
  assert_eq "$ext" "$next" "the second file the child is started with is the shell policy"
  assert_contains "$(cat "$ext")" 'tool_call' \
    "and that file is a hook on the tool call, not a flag that happens to be accepted"
  return 0
}

# --------------------------------------------------------------------------- the gate log's attribution (issue #689)
# Reading a red gate log is what an item keeps paying for after its first gate call (#682 47+30 of 186 shell calls,
# #50 24+25 of 234), so the failing case's mechanical facts come from one command over a log the script does not own.
# Every case below builds its log as a fixture: no gate log from a real run is copied into the repository, and the
# shape is the one `tools/loop/gate.sh` writes and the suites themselves print.

case_gate_aGreenLogNamesNoFailingCase() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/green.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
LOOP-GATE-STEP-BOUND: 1800s per step — a step that reaches it is ended, named and counted as an error
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:testMobileDebugUnitTest
com.naviveylin.ui.MapScreenTest > theMapIsDrawn PASSED
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 345s
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#aCase| a line a case printed while it ran
loop-selftest: all 190 cases passed (JDK 17, offline, no token, no sandbox)
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 12s
LOOP-GATE: tests=198 failures=0 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 345s, tools/loop/tests/loop-selftest.sh --from-git abc1234 12s)
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/green.log" 2>&1) \
    || fail "the reader refused a green log: $out"
  assert_contains "$out" 'verdict: tests=198 failures=0 errors=0' "the verdict is the gate's own numbers: $out"
  assert_contains "$out" 'case: none — every case this log reports passed' "a green log names no failing case: $out"
  assert_not_contains "$out" 'rerun:' "and no command is printed for a case that did not fail: $out"
  assert_not_contains "$out" 'file:line:' "…and no location either: $out"
  return 0
}

case_gate_aFailingCaseCarriesItsFactsAndItsRerun() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/red.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:testMobileDebugUnitTest FAILED
com.naviveylin.ui.MapScreenTest > theMapIsDrawn FAILED
    java.lang.AssertionError: expected:<14.0> but was:<7.0>
        at com.naviveylin.ui.MapScreenTest.theMapIsDrawn(MapScreenTest.kt:198)
        at java.base/java.lang.reflect.Method.invoke(Method.java:580)
8 tests completed, 1 failed
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 345s
LOOP-GATE: tests=8 failures=1 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 345s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" 2>&1) \
    || fail "the reader refused a red log: $out"
  assert_contains "$out" 'step: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache' \
    "the failed step is the gate's own line: $out"
  assert_contains "$out" 'case: com.naviveylin.ui.MapScreenTest > theMapIsDrawn' "the failing case: $out"
  assert_contains "$out" 'file:line: MapScreenTest.kt:198' "the location the log printed: $out"
  assert_contains "$out" 'error: java.lang.AssertionError: expected:<14.0> but was:<7.0>' \
    "the failure's own first line, not its location: $out"
  # The flake line is a recorded blank and says so: §4d decides what a red case is, and a reader must not read
  # "no" about a case nobody classified.
  assert_contains "$out" 'flake: not recorded — this tree keeps no flake list' \
    "the flake line states what is recorded: $out"
  assert_contains "$out" 'rerun: ./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.ui.MapScreenTest" -PforceTests -PjvmTestsOnly --no-build-cache' \
    "the rerun is the log's own task and flags with the failing class: $out"
  # One fact per line, because a block a child can read in one call is the whole point of the command.
  assert_eq "7" "$(printf '%s\n' "$out" | grep -c .)" "seven lines, one fact each: $out"
  return 0
}

case_gate_twoFailuresNameTheFirstAndCountTheRest() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/two.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#someOtherCase| a line a passing case printed
PASS driver#someOtherCase
driver#aCaseThatBlocksIsEndedByItsOwnBound|   the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)
FAIL driver#aCaseThatBlocksIsEndedByItsOwnBound
FAIL driver#aCaseThatLeavesAProcessBehindIsSweptWithIt
loop-selftest: 2 of 190 cases failed
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 240s
LOOP-GATE: tests=190 failures=2 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s) — failing: tools/loop/tests/loop-selftest.sh --from-git abc1234
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/two.log" 2>&1) \
    || fail "the reader refused a two-failure log: $out"
  assert_contains "$out" 'verdict: tests=190 failures=2 errors=0 — 1 failing step' \
    "the verdict keeps the gate's counts: $out"
  assert_contains "$out" 'case: driver#aCaseThatBlocksIsEndedByItsOwnBound' "the first failing case: $out"
  assert_contains "$out" 'others: driver#aCaseThatLeavesAProcessBehindIsSweptWithIt' \
    "and the block names the other one, so two failures are not read as one: $out"
  assert_contains "$out" 'error: the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)' \
    "the case's own printed reason, without the relay's prefix: $out"
  assert_contains "$out" 'file:line: tools/loop/tests/loop-cases.sh:6690' "the location its reason carried: $out"
  assert_contains "$out" 'rerun: tools/loop/tests/loop-selftest.sh --from-git abc1234 --case driver#aCaseThatBlocksIsEndedByItsOwnBound' \
    "the rerun keeps the step's words and selects the one case: $out"
  return 0
}

case_gate_aStepThatNamesNoCaseIsAttributedByItsStep() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  # The shape #268 measured: a compiled step that died at configuration, `tests=0 failures=0 errors=1`, no case ever
  # named. The step is still the fact, and the build's own first error line is what §4a reads.
  cat > "$d/compile.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:compileMobileDebugKotlin FAILED
e: file:///home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42:13 unresolved reference: drawable
FAILURE: Build failed with an exception.
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 21s
LOOP-GATE: tests=0 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 21s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/compile.log" 2>&1) \
    || fail "the reader refused a log whose step failed before a case ran: $out"
  assert_contains "$out" 'verdict: tests=0 failures=0 errors=1 — 1 failing step' "an error is attributed: $out"
  assert_contains "$out" 'step: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache' "the failed step: $out"
  assert_contains "$out" 'case: none — a step failed before a case reported' "no case is invented: $out"
  assert_contains "$out" 'error: e: file:///home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42:13 unresolved reference: drawable' \
    "the build's own error line, not the task that carried it: $out"
  assert_contains "$out" 'file:line: /home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42' \
    "its location, with the URL's scheme resolved: $out"
  assert_contains "$out" 'rerun: not derivable from this log' \
    "no rerun is invented for a step that named no test task: $out"
  return 0
}

case_gate_theBlockStaysInsideTheRecordedBound() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out bound n
  d=$(scratch)
  cat > "$d/red.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#aCaseThatBlocksIsEndedByItsOwnBound|   the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)
FAIL driver#aCaseThatBlocksIsEndedByItsOwnBound
loop-selftest: 1 of 190 cases failed
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 240s
LOOP-GATE: tests=190 failures=1 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s) — failing: tools/loop/tests/loop-selftest.sh --from-git abc1234
LOG
  # The bound is the profile's, read here as well so the case holds the number the run holds (#660).
  bound=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_ENGINE/loop.conf" | tail -1)
  [ -n "$bound" ] || fail "the profile records no LOOP_TOOL_RESULT_MAX_CHARS"
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" 2>&1) \
    || fail "the reader refused the log: $out"
  n=$(printf '%s' "$out" | wc -c | tr -d ' ')
  [ "$n" -le "$bound" ] \
    || fail "the block is $n characters, above the recorded bound of $bound: $out"
  # …and a smaller bound is honoured per line rather than by losing a fact: the block that arrives cut in half, its
  # last line the rerun, would be the round this command exists to save.
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" --max-chars 200 2>&1) \
    || fail "the reader refused a bound of 200 characters: $out"
  n=$(printf '%s' "$out" | wc -c | tr -d ' ')
  [ "$n" -le 200 ] || fail "the block is $n characters under a bound of 200: $out"
  assert_eq "7" "$(printf '%s\n' "$out" | grep -c .)" "every fact keeps its own line at a smaller bound: $out"
  return 0
}

# A gate step is the unit this project bounds (`LOOP_GATE_STEP_MAX_SECONDS`, 1 800 s), and the harness that started
# the gate kills the call at a ceiling below it (issue #692). A step bound above the caller's ceiling is not a bound:
# the caller dies first, mid-step, and the gate never says which step it was in. The caller names its ceiling and the
# step's clock is the smaller of the two — on the console before the first step starts, and in the line the overrun
# writes — so the gate ends the step itself and answers instead of being killed.
case_gate_theStepBoundIsClampedByTheCeilingTheCallerNamed() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out status started elapsed
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=600\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that would outlast the ceiling: on the base the gate waits its 30 s and reads green.
  cat > "$d/suite.sh" <<'SUITE'
sleep 30
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  started=$(date +%s)
  ( cd "$p" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=2 timeout 120 bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1
  status=$?
  elapsed=$(( $(date +%s) - started ))
  out=$(cat "$log")
  [ "$status" -ne 124 ] || fail "the gate was still inside a step after 120 s: $out"
  assert_contains "$out" 'LOOP-GATE-STEP-BOUND: 2s per step' \
    "the clock in force is the caller's ceiling, on the console before the first step: $out"
  assert_contains "$out" 'the step overran its bound of 2s and was ended' "the overrun names the bound: $out"
  assert_contains "$out" 'LOOP-GATE: tests=0 failures=0 errors=1' "and the step is the gate's error, not a green log: $out"
  assert_eq "1" "$status" "a step the ceiling ended is a gate failure"
  [ "$elapsed" -lt 20 ] || fail "the gate outlived the ceiling its caller named: ${elapsed}s"
  return 0
}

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
case_phase_oneCallPrintsThePhaseState() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase p wt out status
  phase="$LOOP_PROJECT_ROOT/tools/loop/phase.sh"
  [ -f "$phase" ] || fail "nothing prints the phase state in one call: tools/loop/phase.sh is not in the tree (issue #688)"
  # This case asserts the shape of the whole answer, so it runs with the bound off — its own answer, not the project's
  # recorded figure: a cut it did not ask for would leave the verdict to the length of the fixture's root, which is the
  # defect `phase#theIdentitySurvivesTheBoundOnAnyRoot` owns (issue #927). It is exported here so every invocation
  # below carries it; the case runs in a subshell, so no other case sees it.
  export LOOP_TOOL_RESULT_MAX_CHARS=0
  p=$(phase_fixture)
  wt="$p/.pi/worktrees/item"

  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" A 2>&1 ); status=$?
  assert_eq "0" "$status" "one call prints the phase state: $out"
  assert_contains "$out" 'LOOP-PHASE: A — root cause and the red test' \
    "the phase is named with the heading its own checklist carries: $out"
  assert_contains "$out" 'ITEM: #688 fix-issue-688-loop-spend' "the item and the change the run asked for are named: $out"
  assert_contains "$out" 'the state records phase A' "and the phase the run recorded is printed beside the one asked for: $out"
  # The checklist is the phase's own section of the prompt, so a phase's items arrive without a second read of it.
  assert_contains "$out" '3. Produce the **red test**' "the phase's own checklist is printed: $out"
  assert_contains "$out" '5. Count the surface before the plan is fixed.' "every item of it, not only the first: $out"
  assert_not_contains "$out" '## Phase B' "and only this phase's section of it: $out"
  # Where the tree stands, read live from the tree the item's work lands in.
  assert_contains "$out" 'GIT: branch fix/issue-688-loop-spend · HEAD ' "the branch and HEAD are printed: $out"
  assert_contains "$out" '· ahead 1 · behind 0' "with the item's commits ahead of the recorded base: $out"
  assert_contains "$out" 'DIRTY: 1 path(s): dirty.txt' "and the paths the tree has dirty: $out"
  # The last gate verdict the item's stream records, with the case counts it recorded.
  assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0' "the last gate verdict is the one printed: $out"
  assert_not_contains "$out" 'failures=3' "and not the round before it: $out"
  assert_not_contains "$out" 'LOOP-GATE-STEP' "nor a step bound for a verdict: $out"
  # The work package — identity from its own lines, and the item's text inside the delimiters it was rendered with.
  assert_contains "$out" 'fingerprint 0123456789abcdef' "the package's fingerprint is printed with it: $out"
  assert_contains "$out" 'provenance issue #688' "and its provenance: $out"
  assert_contains "$out" '<<<ISSUE_TEXT' "the item's text stays inside its delimiters: $out"
  assert_contains "$out" '- **What it owes**' "and is printed as it stands: $out"
  assert_contains "$out" 'PATHS: none yet' "the paths phase A is expected to change are named: $out"

  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" C 2>&1 )
  assert_contains "$out" 'PATHS: openspec/changes/fix-issue-688-loop-spend/ — proposal.md' \
    "the phase that plans the change names the change's own files: $out"
  assert_contains "$out" 'always — ' "and the item's evidence copies are named for every phase: $out"

  # Phase F is the tail child's phase (issue #744), so its checklist is read from that child's own prompt: the
  # process that is handed the phase is the process whose prompt states it, and the file the call names is that one.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" F 2>&1 )
  assert_contains "$out" 'LOOP-PHASE: F' "phase F is a phase of the run: $out"
  assert_contains "$out" "CHECKLIST: $LOOP_ENGINE/prompts/worker-tail.md" \
    "and its checklist is the tail child's own prompt: $out"
  assert_contains "$out" '1. **Read the gate result you were handed, and never re-run it.**' \
    "whose items are printed as they stand: $out"
  # …and the section is that phase's alone, and it archives nothing: the change is completed before the gate
  # (issue #837), so the tail's checklist carries the evidence-only rule and never an archive step, nor the apply step
  # of the prompt whose child has already ended.
  assert_not_contains "$out" 'Archive the change' "the tail archives nothing, so no archive step is printed: $out"
  assert_contains "$out" 'writes no path outside' "and its evidence-only rule is printed: $out"
  assert_not_contains "$out" 'Use the apply and verification skills' "and no other phase's items: $out"

  # Phase E is the gate child's phase (issue #758): the run defers the gate to that child, so its checklist is read
  # from the prompt that child is started from — the same rule phase F follows since #744.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" E 2>&1 ); status=$?
  assert_eq "0" "$status" "phase E is a phase of the run: $out"
  assert_contains "$out" "CHECKLIST: $LOOP_ENGINE/prompts/worker-gate.md" \
    "and its checklist is the gate child's own prompt: $out"
  assert_contains "$out" '1. **Apply the findings, if there are any, and nothing else.**' \
    "whose items are printed as they stand: $out"
  assert_not_contains "$out" 'Use the apply and verification skills' "and no other phase's items: $out"

  # A phase no prompt carries a section for says so rather than inventing a checklist, and a phase outside the set
  # the run records a step against is a usage error.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" prescreen 2>&1 ); status=$?
  assert_eq "0" "$status" "a phase with no section of its own is still a phase of the run: $out"
  assert_contains "$out" 'the prompt carries no section for phase prescreen' "and the absence is named instead of invented: $out"
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" bash "$phase" Z 2>&1 ); status=$?
  assert_eq "2" "$status" "a phase outside the recorded set is a usage error: $out"
  assert_contains "$out" 'is not one of prescreen A B C D E F' "and the refusal names the set: $out"
  out=$( cd "$p" && LOOP_STATE_FILE="$p/no-such-state.json" bash "$phase" A 2>&1 ); status=$?
  assert_eq "2" "$status" "a run that has written no state is refused instead of printed as empty: $out"
  assert_contains "$out" 'has written no state' "and the refusal says what is missing: $out"
  return 0
}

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
case_phase_aResultOverTheBoundIsCutAndNamed() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase p wt out size recorded status
  phase="$LOOP_PROJECT_ROOT/tools/loop/phase.sh"
  [ -f "$phase" ] || fail "nothing bounds a phase question: tools/loop/phase.sh is not in the tree (issue #688)"
  p=$(phase_fixture)
  wt="$p/.pi/worktrees/item"
  # A work package far over any bound this project records, every line named by its number so the tail a cut leaves out
  # can be asserted by its text.
  {
    printf -- '---- issue work package ----\nfingerprint: 0123456789abcdef\nprovenance: issue #688\nissue: #688\ntitle: a long package\n<<<ISSUE_TEXT\n'
    awk 'BEGIN { for (i = 1; i <= 300; i++) printf "PKG-LINE-%03d %s\n", i, "0123456789012345678901234567890123456789" }'
    printf 'ISSUE_TEXT\n---- end issue work package ----\n'
  } > "$p/.pi/issue-loop/items/688/work-package.md"
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"

  ( cd "$p" && env -u LOOP_TOOL_RESULT_MAX_CHARS LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/recorded.txt" 2>&1
  size=$(wc -c < "$p/recorded.txt" | tr -d ' ')
  out=$(cat "$p/recorded.txt")
  [ "$size" -le "$recorded" ] || fail "the answer carried $size characters against the recorded bound of $recorded"
  assert_contains "$out" 'PHASE-BOUND' "a cut answer says it was cut: $out"
  assert_contains "$out" 'LOOP-PHASE: prescreen' "and the phase state the call exists for survives the cut: $out"
  assert_contains "$out" 'GIT: branch fix/issue-688-loop-spend' "the tree it stands in survives it too: $out"
  assert_contains "$out" '<<<ISSUE_TEXT' "the package's own opening delimiter is part of the answer: $out"
  assert_contains "$out" 'PKG-LINE-001' "the package's head is part of the answer: $out"
  assert_not_contains "$out" 'PKG-LINE-300' "the tail it could not show is not there: $out"

  ( cd "$p" && LOOP_TOOL_RESULT_MAX_CHARS=900 LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/env.txt" 2>&1
  size=$(wc -c < "$p/env.txt" | tr -d ' ')
  [ "$size" -le 900 ] || fail "a bound the environment names is not the one applied: $size characters against 900"
  assert_contains "$(cat "$p/env.txt")" 'PHASE-BOUND' "and the answer says which bound cut it"

  ( cd "$p" && LOOP_TOOL_RESULT_MAX_CHARS=0 LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/unbounded.txt" 2>&1
  size=$(wc -c < "$p/unbounded.txt" | tr -d ' ')
  [ "$size" -gt "$recorded" ] || fail "no bound was recorded as $recorded characters and the whole answer is $size"
  assert_contains "$(cat "$p/unbounded.txt")" 'PKG-LINE-300' "with no bound the whole answer is printed"
  assert_not_contains "$(cat "$p/unbounded.txt")" 'PHASE-BOUND' "and nothing is said about a bound it never met"
  return 0
}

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
case_phase_theIdentitySurvivesTheBoundOnAnyRoot() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase pinned deep recorded out
  phase="$LOOP_ENGINE/phase.sh"
  [ -f "$phase" ] || fail "nothing prints the phase state in one call: tools/loop/phase.sh is not in the tree (issue #927)"
  pinned=2000

  # One fixture, one bound: what the answer must carry whatever the root it was asked on is, and what it must not
  # spend the bound on.
  identity_at() { # <label> <project root> <bound> → the identity lines, of an answer cut at that bound
    local label="$1" root="$2" bound="$3" wt out size lines
    wt="$root/.pi/worktrees/item"
    out=$( cd "$root" && LOOP_TOOL_RESULT_MAX_CHARS="$bound" LOOP_STATE_FILE="$root/.pi/issue-loop/run.json" \
      LOOP_WORKTREE="$wt" bash "$phase" A 2>&1 )
    size=$(printf '%s' "$out" | wc -c)
    [ "$size" -le "$bound" ] || fail "$label: the answer carried $size characters against the pinned bound of $bound"
    assert_contains "$out" 'PHASE-BOUND' "$label: an answer this bound cuts says it was cut: $out"
    assert_contains "$out" 'fingerprint 0123456789abcdef' "$label: the package's fingerprint survives the cut: $out"
    assert_contains "$out" 'provenance issue #688' "$label: and its provenance: $out"
    assert_contains "$out" 'ACCEPTANCE: the phase state is three calls away' "$label: and the title it is accepted against: $out"
    assert_contains "$out" 'PACKAGE: .pi/issue-loop/items/688/work-package.md' "$label: with a path that names the package: $out"
    assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0' "$label: the last gate verdict the item's stream records: $out"
    assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0 — the last gate line .pi/issue-loop/items/688/events.jsonl records' \
      "$label: with the stream's own path, relative to the root: $out"
    assert_contains "$out" 'PATHS: the item evidence copies, always — .pi/issue-loop/items/688' "$label: and the evidence directory: $out"
    assert_contains "$out" "ROOT: $root · a path under it is printed relative to it" \
      "$label: beside the root those paths resolve against, which is the absolute form of every one of them: $out"
    lines=$(printf '%s\n' "$out" | grep -cF -- "$root")
    assert_eq "1" "$lines" "$label: the root is printed once and no other line carries it, so a deep root costs the answer one line"
    return 0
  }

  root=$(phase_fixture)
  identity_at "on the suite's own fixture root" "$root" "$pinned"

  # The same fixture under a root long enough to have taken the identity from the recorded bound before #927: what the
  # cut costs must not be a function of how deep the tree sits, so the depth is pinned as the fact this half proves.
  deep="$LOOP_TMP/deep-root-$(printf 'x%.0s' $(seq 1 80))"
  mkdir -p "$deep" || fail "could not create a deep root beside the suite's scratch tree"
  root=$( LOOP_CASE_TMP="$deep" phase_fixture )
  [ "${#root}" -gt 120 ] || fail "the fixture root is ${#root} characters — too short to stand in for a deep tree"
  identity_at "on a ${#root}-character fixture root" "$root" "$pinned"

  # …and the recorded bound the project cuts its answers at, which is the one the issue measured: on that deep root
  # the identity is printed, because it is printed before the checklist rather than after it.
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  out=$( cd "$root" && env -u LOOP_TOOL_RESULT_MAX_CHARS LOOP_STATE_FILE="$root/.pi/issue-loop/run.json" \
    LOOP_WORKTREE="$root/.pi/worktrees/item" bash "$phase" A 2>&1 )
  assert_contains "$out" 'fingerprint 0123456789abcdef' \
    "at the recorded $recorded-character bound and on this deep root the fingerprint is still printed: $out"
  return 0
}

# A child that reads the same file twice is handed the same text twice (issue #685): `LOOP-SPEND-READS calls=6021
# duplicate=2847` over the archive the loop reads — 47 % of its reads are a second read of a path that session already
# had, and each one is injected once more and re-read by every turn after it. The bound of `trim#*` does not know the
# child holds that text. So a repeat is replaced by one line — the path, the size, the turn the text came in at, and
# the range syntax that asks for part of it — which is the rule `tools/pi-trim-result.mjs`'s `tool_result` hook
# applies, driven through the same file's CLI so the case and the child cannot drift.
case_repeat_aRepeatReadIsNamedNotHandedOverAgain() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size lines
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'x'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  out="$d/first.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a first read: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "a first read is handed over whole"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a repeat read: $(head -3 "$out")"
  assert_not_contains "$(cat "$out")" 'FIRST-LINE' "a repeat does not put the text into the context a second time"
  assert_not_contains "$(cat "$out")" 'LAST-LINE' "not even the line an earlier result was trusted for"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "it is replaced by one line that says the session has it"
  lines=$(grep -c . "$out")
  [ "$lines" -eq 1 ] || fail "the repeat read carried $lines non-empty lines instead of one: $(cat "$out")"
  assert_contains "$(cat "$out")" "$file" "the line names the path the session holds"
  assert_contains "$(cat "$out")" "$size characters" "and the size the earlier read had"
  assert_contains "$(cat "$out")" 'turn 3' "and the turn the text came in at, not the turn the repeat came in on"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' "and the call that reads a range of it instead"
  return 0
}

# What the rule withheld was written nowhere (issue #831): `repeatResult` replaced a repeat with its one line and
# appended no record, so an item's evidence held the trims and not the repeats — and the one reader that could relate
# them, the report, read the repeat's *own result* out of the event stream and called that raw volume `re-injected` — a
# volume the child may never have seen. The line is the one the bound already writes, one shape further: the size the
# result had and the size the child was handed, so the difference is the volume withheld. It names no path — the notice
# the child reads carries the path, and a record line that carried one would be a coordinate in a log.
case_repeat_aRepeatIsRecordedAsWhatItWithheld() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size kept lines
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" --record "$d/trims.log" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero on a first read: $(head -3 "$d/first.txt")"
  [ ! -s "$d/trims.log" ] || fail "a first read is recorded as a repeat: $(cat "$d/trims.log")"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" --record "$d/trims.log" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a repeat read: $(head -3 "$out")"
  [ -f "$d/trims.log" ] \
    || fail "the repeat rule records nothing of the repeat it replaced: no record at $d/trims.log"
  lines=$(grep -c '^LOOP-TOOL-RESULT-REPEAT: ' "$d/trims.log" || true)
  [ "$lines" -eq 1 ] || fail "the record holds $lines repeat lines for one repeat: $(cat "$d/trims.log")"
  assert_contains "$(cat "$d/trims.log")" "LOOP-TOOL-RESULT-REPEAT: ctx_read chars=$size kept=" \
    "the repeat is recorded with the size the result had, beside the size the child was handed"
  kept=$(sed -n 's/^LOOP-TOOL-RESULT-REPEAT: ctx_read chars=[0-9][0-9]* kept=\([0-9][0-9]*\)$/\1/p' "$d/trims.log")
  [ -n "$kept" ] || fail "the record's repeat line carries no size for what the child was handed: $(cat "$d/trims.log")"
  [ "$kept" -gt 0 ] && [ "$kept" -lt "$size" ] \
    || fail "the size the child was handed ($kept) is no part of the result ($size), so no volume was withheld"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "the text replaced is the one line the child is handed"
  assert_not_contains "$(cat "$d/trims.log")" "$file" \
    "and the record names no path — the notice the child reads is where the path is kept"
  # A read whose content changed is a verification and not a repeat (issue #685), so the repeat line counts no withheld
  # volume for it: what that read withholds, when it is over `VERIFICATION_READ_BOUND`, is its own cut (issue #886).
  # This file fits the bound, so the read is whole and the record stays empty either way.
  printf 'EDITED-LINE\n' >> "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 6 --ledger "$d/ledger.txt" --record "$d/edits.log" < "$file" > "$d/edited.txt" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$d/edited.txt")"
  [ ! -s "$d/edits.log" ] || fail "a read after the session edited the path is recorded as withheld: $(cat "$d/edits.log")"
  return 0
}

# The repeat rule's ledger was one child process deep (issue #858): the hook keeps it in a `Map` that lives as long as
# the process, so an item split at its gate starts its gate child on an empty ledger and every path the worker read is a
# *first* read again — handed over whole. Measured on the run of 2026-11-11T11:37:08Z: 90 of 251 file reads repeated a
# path at 486 700 characters, and the rule withheld 1 370 of them, 0.3 %; the two items that read most are #848 (31 of 83
# reads) and #849 (27 of 77). So the ledger is the **item's**: the adapter names one file beside
# the item's event stream (`LOOP_TOOL_RESULT_LEDGER`, which `adapter#theChildIsStartedWithTheItemsLedger` proves), every
# child of the item opens it and writes back what it read, and the line a repeat is replaced by names the session that
# read the path — the child that follows is not that session, and a line claiming "this session" would be false.
case_repeat_anItemsLedgerSpansItsChildren() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file ledger
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what an item has read: tools/pi-trim-result.mjs is not in the tree (issue #858)"
  d=$(scratch)
  ledger="$d/tool-result-ledger.tsv"
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  # The worker's read. The ledger the environment names does not exist yet, so this is the item's first read.
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 3 < "$file" > "$d/worker.txt" \
    || fail "the result rule exited non-zero on the item's first read: $(head -3 "$d/worker.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/worker.txt")" "an item's first read is handed over whole"
  # The gate child: another process, its own turn numbers, the same item.
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 1 < "$file" > "$d/gate.txt" \
    || fail "the result rule exited non-zero on the item's second child: $(head -3 "$d/gate.txt")"
  assert_not_contains "$(cat "$d/gate.txt")" 'FIRST-LINE' \
    "the item's second child is handed the line, not text its worker already paid for"
  assert_contains "$(cat "$d/gate.txt")" 'LOOP-ALREADY-READ' "and that line says the item already has the path"
  assert_contains "$(cat "$d/gate.txt")" 'worker-prompt' \
    "naming the session that read it, not the one reading it now"
  assert_contains "$(cat "$d/gate.txt")" 'turn 3' "and the turn that session read it at"
  [ -s "$ledger" ] || fail "the ledger the environment named was not written: $ledger holds nothing"
  # A path the worker edited no longer holds the sha the ledger recorded, so the read is a verification: the file's
  # head, and whole here only because this file fits `VERIFICATION_READ_BOUND` (issue #886).
  printf 'EDITED-LINE\n' >> "$file"
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 2 < "$file" > "$d/edited.txt" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$d/edited.txt")"
  assert_contains "$(cat "$d/edited.txt")" 'EDITED-LINE' \
    "a path whose content changed comes back as it stands, whoever read it last"
  assert_not_contains "$(cat "$d/edited.txt")" 'LOOP-ALREADY-READ' \
    "and nothing says the item holds what it no longer does"
  return 0
}

# …and the **hook** — the path a real child takes — is not the CLI's path: the hook opens the item's ledger when the
# extension is loaded and writes it back after every read, while the CLI reads and writes its own. The case above
# drives the CLI, so deleting the hook's own write left every case green while the item's ledger stood empty and every
# child of the item met every earlier read as a first read (issue #858). This case loads the extension itself — the
# file the adapter loads — and asserts that the ledger the environment named exists after the worker's read and that
# the next child of the item is handed the one line naming the session that read the path.
case_repeat_theHookWritesTheItemsLedger() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file ledger harness
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what an item has read: tools/pi-trim-result.mjs is not in the tree (issue #858)"
  d=$(scratch)
  ledger="$d/tool-result-ledger.tsv"
  file="$d/section.md"
  harness="$d/hook.mjs"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  # The extension, driven the way a child drives it: one read, one hook, one ledger.
  {
    printf '%s\n' 'import { readFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const text = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' 'const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' 'process.stdout.write(blocks.map((b) => b.text).join(""));'
  } > "$harness"
  # The worker: the item's first read of that path — handed over whole, and written into the item's ledger.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-prompt' \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" > "$d/worker.txt" \
    || fail "the extension exited non-zero on the item's first read: $(head -3 "$d/worker.txt")"
  assert_contains "$(cat "$d/worker.txt")" 'FIRST-LINE' "the item's first read is handed over whole"
  [ -s "$ledger" ] || fail "the hook wrote no ledger of what the item read: $ledger holds nothing"
  assert_contains "$(cat "$ledger")" 'worker-prompt' "the ledger names the session that read the path"
  # The gate child: another process, the same item, and the read its worker already paid for.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" > "$d/gate.txt" \
    || fail "the extension exited non-zero on the item's second child: $(head -3 "$d/gate.txt")"
  assert_not_contains "$(cat "$d/gate.txt")" 'FIRST-LINE' \
    "the item's second child is handed the line, not text its worker already paid for"
  assert_contains "$(cat "$d/gate.txt")" 'LOOP-ALREADY-READ' "and that line says the item already has the path"
  assert_contains "$(cat "$d/gate.txt")" 'worker-prompt' "naming the session that read it, not the one reading it now"
  return 0
}

# The arm a child applies has one home (issue #925): `LOOP_REPEAT_READ` in `tools/loop/loop.conf` — `refuse`, the
# recorded value since #976, or `measure` — and the adapter exports it into every child it starts, the way it exports the
# result bound: read, never sourced, so the value a run applied is the value a person can find. A key this rule does not declare,
# or none at all, hands the child `measure`, because the arm that serves the read is the one that cannot break a child.
# The case copies the three files the adapter stands on into a scratch tree so it can edit that tree's own configuration:
# the recorded arm and the missing key are the same export's two halves.
case_adapter_theChildIsStartedWithTheRepeatReadArm() {
  # files: tools/pi-child-events.sh tools/loop/loop.conf tools/pi-trim-result.mjs tools/pi-shell-refusal.mjs
  local d tree recorder got recorded
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  tree="$d/tools"
  mkdir -p "$tree/loop"
  cp "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" \
    "$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs" "$tree/" 2>/dev/null \
    || fail "the adapter's own files are not in the tree: tools/pi-child-events.sh needs them beside it"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$LOOP_REPEAT_READ" > "$RECORD"'
  } > "$recorder"
  printf 'Reply with OK.\n' > "$d/prompt.md"
  # The recorded value itself, forced to `refuse` in the scratch configuration: a case that pinned the child to whatever
  # `loop.conf` happens to record could not tell an adapter that follows the file from one that hard-codes the default.
  recorded=$(sed -n 's/^LOOP_REPEAT_READ=["]\{0,1\}\([A-Za-z]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  case "$recorded" in measure|refuse) ;; *) fail "loop.conf records ${recorded:-nothing}, which is neither arm the rule declares" ;; esac
  sed 's/^LOOP_REPEAT_READ=[A-Za-z]*/LOOP_REPEAT_READ=refuse/' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  assert_eq "refuse" "$(cat "$d/env.txt" 2>/dev/null || true)" \
    "the child applies the arm the configuration records, not one the adapter chose"
  # …and a value the rule does not declare is `measure`: the fallback is the arm that serves the read.
  sed 's/^LOOP_REPEAT_READ=[A-Za-z]*/LOOP_REPEAT_READ=refused?/' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env-word.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero on a word the rule does not declare: $(head -3 "$d/out")"
  assert_eq "measure" "$(cat "$d/env-word.txt" 2>/dev/null || true)" \
    "a word this rule does not declare hands the child measure, never the arm that withholds"
  # …and a configuration that records none leaves the child `measure`: no run may be broken by a key nobody wrote.
  sed '/^LOOP_REPEAT_READ=[A-Za-z]*$/d' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env-none.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero against a configuration that records no arm: $(head -3 "$d/out")"
  assert_eq "measure" "$(cat "$d/env-none.txt" 2>/dev/null || true)" \
    "a configuration that records no arm hands the child measure, the arm that cannot break it"
  return 0
}

# The value the file records is the arm that withholds (issue #976). `measure` was the recorded arm while the arm
# itself existed, and the archive's own number held anyway: 25 to 76 % of every item's file reads were a second read,
# a median of 66 %, so two thirds of the text a child is handed is text that item already had. A re-read that is
# needed is not lost — one whose content changed is the child's own edit and is answered with the changed region, and
# an unchanged one is answered with the earlier turn and line range the notice names — and the arm still gates nothing:
# it decides what a result is *answered with*, never a verdict. So the recorded value is `refuse`, and `measure`
# remains the fallback for a value nobody declares and for a project that records none.
case_adapter_theRecordedRepeatArmIsRefuse() {
  # files: tools/loop/loop.conf
  local recorded
  recorded=$(sed -n 's/^LOOP_REPEAT_READ=["]\{0,1\}\([A-Za-z]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  assert_eq "refuse" "${recorded:-}" \
    "loop.conf records ${recorded:-nothing} for LOOP_REPEAT_READ, so a second read of a path a child was handed is served by default and the 66 % the rule measured keeps being paid (issue #976)"
  return 0
}

# What a repeat is measured against is the item, so one file has to be named for it (issue #858). The adapter is where
# the item's own paths are named — the trim record already lands beside the child's event stream — so the ledger does
# too, and the child is named by the prompt the run handed it: the line a repeat is replaced by has to say which session
# read the path, and "this session" is false for every child but the first.
case_adapter_theChildIsStartedWithTheItemsLedger() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  mkdir -p "$d/items/858"
  prompt="$d/items/858/worker-gate-prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n%s\n" "$LOOP_TOOL_RESULT_LEDGER" "$LOOP_CHILD_SESSION" > "$RECORD"'
  } > "$recorder"
  LOOP_CHILD_EVENTS="$d/items/858/events.jsonl" RECORD="$d/env.txt" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/env.txt" 2>/dev/null || true)
  assert_eq "$d/items/858/tool-result-ledger.tsv" "$(printf '%s\n' "$got" | sed -n '1p')" \
    "the child is handed the ledger beside the item's event stream, so its item's earlier reads are its own"
  assert_eq "worker-gate-prompt" "$(printf '%s\n' "$got" | sed -n '2p')" \
    "and it is named by the prompt it was handed, which is the session a repeat's line names"
  return 0
}

# …and a repeat whose content changed is bounded, not handed over whole (issue #886). A read after the session's own
# edit is a verification — the child is checking what its own edit did, so withholding it would cost a turn or a wrong
# edit — and the rule therefore compares the content and not the path. But the branch that compares it returned the
# whole text, so the file a child had just edited was injected again in full: 604 of 1 281 file reads in the run behind
# the issue (47 %) were a second read of a path the session already held, their results carrying 2 838 881 characters
# against 200 379 withheld. The edit a session makes is small and the file it lands in is not, so the read is handed the
# file's head — `VERIFICATION_READ_BOUND`, 2 000 characters — with one line naming the edit and the range that reads the
# rest, and what it withheld is the record line the bound already writes.
case_repeat_aVerificationReadIsBoundedNotHandedOverWhole() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size kept
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #886)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 6000 /dev/zero | tr '\0' 'y'; printf '\nLAST-LINE\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero on the first read: $(head -3 "$d/first.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/first.txt")" "the item's first read is handed over whole"
  # the session's own edit of the path it has already read
  printf 'EDITED-LINE\n' >> "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  out="$d/after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/ledger.txt" --record "$d/repeats.log" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$out")"
  assert_not_contains "$(cat "$out")" 'LAST-LINE' "the read after the edit is not the whole file again"
  assert_contains "$(cat "$out")" 'FIRST-LINE' "it is the file's head, the part a verification reads"
  assert_contains "$(cat "$out")" 'LOOP-REPEAT-EDIT' "and one line says the path changed since it was read"
  assert_contains "$(cat "$out")" "$file" "naming the path the item holds"
  assert_contains "$(cat "$out")" 'turn 3' "and the turn that read came in at"
  assert_contains "$(cat "$out")" "first 2000 of $size characters" \
    "and the bound it was held to beside the size the file now has"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' "and the call that reads the rest"
  kept=$(wc -c < "$out" | tr -d ' ')
  [ "$kept" -lt "$size" ] || fail "the read after the edit carried $kept of the file's $size characters"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT: ctx_read chars=' "$d/repeats.log" 2>/dev/null || true)" \
    "and the volume it withheld is the record line beside the child's stream"
  assert_not_contains "$(cat "$d/repeats.log")" "$file" \
    "which names no path — the notice the child reads is where the path is kept"
  # …and the bounded read becomes what the next repeat is measured against, its own size and turn.
  out="$d/after-edit-repeat.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 6 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the repeat of the edited text: $(head -3 "$out")"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "the unchanged read after it is a repeat again"
  assert_contains "$(cat "$out")" "$size characters" "measured against the content the edit left"
  assert_contains "$(cat "$out")" 'turn 4' "at the turn that content came in"
  # …and the class the bound exempts stays whole: a suite XML is read whole for the `timestamp` order a red run is
  # attributed in (`guidelines/BuildEvidence.md` §4d), and a verification read of one is no exception.
  file="$d/gate.xml"
  { printf '<testsuite name="x">\n'; head -c 6000 /dev/zero | tr '\0' 'q'; printf '\n</testsuite>\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/xml-ledger.txt" < "$file" > "$d/xml-first.txt" \
    || fail "the result rule exited non-zero on the first read of gate evidence: $(head -3 "$d/xml-first.txt")"
  printf 'EDITED-LINE\n' >> "$file"
  out="$d/xml-after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/xml-ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read of gate evidence after an edit: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "gate evidence is handed over whole after an edit too"
  # …and a text that fits the bound is handed over whole, which is the shape most verification reads have: the archive's
  # median result is 825 characters, so this change costs nothing on the reads it does not need to bound.
  file="$d/small.md"
  { printf 'SMALL-FIRST\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nSMALL-LAST\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/small-ledger.txt" < "$file" > "$d/small-first.txt" \
    || fail "the result rule exited non-zero on the first read of a small file: $(head -3 "$d/small-first.txt")"
  printf 'EDITED-LINE\n' >> "$file"
  out="$d/small-after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/small-ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read of a small file after an edit: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "a text that fits the bound is handed over whole"
  return 0
}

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
case_repeat_aRepeatReadIsCountedAndTheRefusalArmWithholdsIt() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file harness out record held size sha
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing counts a second read: tools/pi-trim-result.mjs is not in the tree (issue #925)"
  d=$(scratch)
  harness="$d/hook.mjs"
  # The extension driven the way one child drives it: two reads of one path, one process, and the child's own tally. The
  # edit between them is what makes the second read a read the #685 rule hands over as well — this case is about the
  # count, not about the content, and the `refuse` arm answers the read before that rule asks.
  {
    printf '%s\n' 'import { appendFileSync, readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read() {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(file, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(first, await read());'
    printf '%s\n' 'appendFileSync(file, "EDITED-LINE\\n");'
    printf '%s\n' 'writeFileSync(second, await read());'
  } > "$harness"
  # The recorded arm: `measure` counts the read and serves it, so the rule cannot break a child that the default runs.
  # Each arm reads its own file: a case that let one arm's edit stand would measure the second arm against four lines.
  file="$d/measure.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  record="$d/measure.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=measure LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first.txt" "$d/second.txt" \
    || fail "the extension exited non-zero under the measure arm: $(head -3 "$d/second.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/second.txt")" "under measure a second read is handed over whole"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ' "$record" 2>/dev/null || true)" \
    "and it is counted — the first read is no repeat and the second one is"
  assert_contains "$(cat "$record")" 'arm=measure' "the record says which arm answered the read"
  assert_contains "$(cat "$record")" 'turn=2' "and the turn it came in at, not the turn the earlier text did"
  # …and the value the record does not declare is `measure` too, never the arm that withholds.
  file="$d/word.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ='refused?' LOOP_TOOL_RESULT_TRIM_RECORD="$d/word.log" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-word.txt" "$d/second-word.txt" \
    || fail "the extension exited non-zero on a value it does not declare: $(head -3 "$d/second-word.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/second-word.txt")" \
    "a word the rule does not declare serves the read: the arm that cannot break a child is the fallback"
  # The `refuse` arm answers the read with the earlier result's line range and a refusal line, and no text travels twice.
  file="$d/refuse.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  record="$d/refuse.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-refused.txt" "$d/second-refused.txt" \
    || fail "the extension exited non-zero under the refuse arm: $(head -3 "$d/second-refused.txt")"
  out=$(cat "$d/second-refused.txt")
  assert_not_contains "$out" 'MIDDLE-LINE' "under refuse the text is not sent to the child a second time"
  assert_not_contains "$out" 'EDITED-LINE' "not even the edit the child itself made"
  assert_contains "$out" '[LOOP-REPEAT-READ' "it is answered with a refusal line"
  assert_contains "$out" 'lines:1-3' "naming the earlier result's line range, the range it can ask for"
  assert_contains "$out" "$file" "and the path the child holds"
  size=$(wc -c < "$d/first-refused.txt" | tr -d ' ')
  assert_contains "$out" "$size characters" "and the size the earlier result had"
  assert_contains "$out" 'turn 1' "at the turn that result came in"
  [ "$(grep -c . "$d/second-refused.txt")" -eq 1 ] \
    || fail "the refused read carried more than its one line: $out"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ' "$record" 2>/dev/null || true)" \
    "a refused read is counted as well as a served one"
  assert_contains "$(cat "$record")" 'arm=refuse' "and its line names the arm that withheld it"
  # …and the read a child was never handed is served: the item's ledger already held that path, so this child's first read
  # was replaced by the item's notice, and a refusal here would name lines the child does not hold.
  held="$d/held.md"
  printf 'HELD-FIRST\nHELD-MIDDLE\nHELD-LAST\n' > "$held"
  sha=$(sha256sum < "$held" | cut -c1-32)
  printf '%s\t%s\t%s\t%s\t%s\n' "$sha" 1 "$(wc -c < "$held" | tr -d ' ')" worker-prompt "$held" > "$d/item-ledger.tsv"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_LEDGER="$d/item-ledger.tsv" \
    node "$harness" "$held" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-held.txt" "$d/second-held.txt" \
    || fail "the extension exited non-zero on a path the item held: $(head -3 "$d/second-held.txt")"
  assert_contains "$(cat "$d/first-held.txt")" 'LOOP-ALREADY-READ' \
    "the item's ledger withholds the child's first read of a path it already holds"
  out=$(cat "$d/second-held.txt")
  assert_not_contains "$out" '[LOOP-REPEAT-READ' \
    "so the read that follows is served: a refusal would name lines this child was never handed"
  assert_contains "$out" 'EDITED-LINE' "it is handed the file as it stands, edit and all"
  return 0
}

# The arm bounds what a repeat is answered **with**, and nothing bounded how often one path may be asked (issue #989):
# `#943` asked for `.pi/issue-loop/items/943/gate.log` 2 372 times over 245 turns and was ended at the context bound with
# that one path as the cause, because the characters the rule withheld were paid for again as turns. So a path is refused
# after its repeat bound whatever arm the run records, and the notice names the count and the turn of the result the child
# may quote instead. The bound is the run's (`LOOP_REPEAT_READ_REFUSALS`, read here out of `loop.conf` and handed over by the
# adapter, never pinned), so a configuration that records `0` — the mutation — refuses nothing and this case is red.
case_adapter_aPathIsRefusedAfterItsRepeatBound() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/pi-child-events.sh tools/loop/loop.conf
  local d harness file other record bound exported got i
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds the reads of one path: tools/pi-trim-result.mjs is not in the tree (issue #989)"
  d=$(scratch)
  bound=$(sed -n 's/^LOOP_REPEAT_READ_REFUSALS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  [ -n "$bound" ] && [ "$bound" -gt 0 ] \
    || fail "loop.conf records ${bound:-nothing} for LOOP_REPEAT_READ_REFUSALS, so one path may be asked for without end (issue #989)"
  # The adapter hands the value over, so the bound this case applies is the bound a run applies: read, never pinned.
  printf 'Reply with OK.\n' > "$d/prompt.md"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$LOOP_REPEAT_READ_REFUSALS" > "$RECORD"'
  } > "$d/recorder.sh"
  RECORD="$d/env.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$d/recorder.sh" "$d/prompt.md" \
    </dev/null >"$d/out" 2>&1 || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  exported=$(cat "$d/env.txt" 2>/dev/null || true)
  assert_eq "$bound" "$exported" "the child is handed the count bound the configuration records, not one the adapter chose"
  # One process, one path asked for again and again, and an edit between the reads so the #685 content rule — which converts
  # a repeat under the `measure` arm this case drives — never answers one: this case is about the count, not about the content.
  harness="$d/hook.mjs"
  {
    printf '%s\n' 'import { appendFileSync, readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, other, extension, out, reads] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read(path) {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(path, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'const n = Number.parseInt(reads, 10);'
    printf '%s\n' 'for (let i = 1; i <= n; i += 1) {'
    printf '%s\n' '  writeFileSync(`${out}/path-${i}.txt`, await read(file));'
    printf '%s\n' '  appendFileSync(file, `EDITED-${i}\\n`);'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(`${out}/other-1.txt`, await read(other));'
    printf '%s\n' 'appendFileSync(other, "OTHER-EDITED\\n");'
    printf '%s\n' 'writeFileSync(`${out}/other-2.txt`, await read(other));'
  } > "$harness"
  file="$d/asked-again.md"
  other="$d/another.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  printf 'OTHER-FIRST\nOTHER-LAST\n' > "$other"
  record="$d/refusals.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=measure LOOP_REPEAT_READ_REFUSALS="$bound" \
    LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$other" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d" $((bound + 2)) \
    || fail "the extension exited non-zero on the reads of one path: $(head -3 "$d/path-1.txt")"
  i=1
  while [ "$i" -le "$bound" ]; do
    assert_not_contains "$(cat "$d/path-$i.txt")" 'LOOP-REPEAT-READ' \
      "read $i of $bound of one path is served: the read refused is the one past the bound, not the one at it"
    i=$((i + 1))
  done
  got=$(cat "$d/path-$((bound + 1)).txt")
  assert_contains "$got" '[LOOP-REPEAT-READ' "the read past the bound is refused whatever arm the run records"
  assert_contains "$got" "read ${bound} of it" "and the notice says how many times the child has asked"
  assert_contains "$got" 'turn 1' "and the turn the result it may quote instead came in at"
  assert_not_contains "$got" 'MIDDLE-LINE' "while the text itself is not sent again"
  [ "$(grep -c . "$d/path-$((bound + 1)).txt")" -eq 1 ] \
    || fail "the refused read carried more than its one line: $got"
  assert_contains "$(cat "$d/path-$((bound + 2)).txt")" '[LOOP-REPEAT-READ' \
    "and it stays refused: the count keeps rising while the child keeps asking"
  # …and the bound is the path's, not the session's: another path is served its own second read.
  assert_not_contains "$(cat "$d/other-2.txt")" 'LOOP-REPEAT-READ' "a second path is not caught by the first path's count"
  assert_contains "$(cat "$d/other-2.txt")" 'OTHER-EDITED' "it is handed the file as it stands, edit and all"
  return 0
}

# The recorded `0` is the switch (issue #685): `LOOP_TOOL_RESULT_MAX_CHARS` recording `0` leaves the whole file off, as
# it leaves the size bound off, so a session can be handed every read whole when a repeat costs more than it saves.
# What is asserted is both halves — the repeat is not replaced, and no ledger is kept for it to be recognised by.
case_repeat_theRecordedZeroKeepsTheRepeatRuleOff() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 0 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero with no bound: $(head -3 "$d/first.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/first.txt")" "with no bound the first read is handed over whole"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 0 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero with no bound on a repeat: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "and so is the repeat: no bound is no repeat rule"
  assert_not_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "and nothing says the session has it"
  [ ! -s "$d/ledger.txt" ] || fail "a bound of 0 still keeps a ledger: $(cat "$d/ledger.txt")"
  return 0
}

# The ledger is bookkeeping and never the answer (issue #685): the rule must not be able to fail a tool mid-item,
# because a read a child cannot get costs a turn and a stub that withholds what it asked for costs a wrong edit. A
# ledger this process can neither read nor write — a directory where the file belongs — therefore leaves the result
# exactly as the tool returned it, and the call still exits 0.
case_repeat_aBrokenLedgerLeavesTheResultAsReturned() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out status
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nLAST-LINE\n'; } > "$file"
  mkdir -p "$d/ledger-dir"
  out="$d/broken.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger-dir" < "$file" > "$out"
  status=$?
  assert_eq "0" "$status" "a ledger the process cannot read or write does not fail the read"
  assert_eq "$(cat "$file")" "$(cat "$out")" "and the result is exactly what the tool returned"
  return 0
}

# A read is keyed by the file it names and not by the spelling the child typed (issue #1009): over the run's archive,
# 6 261 of 9 811 read-verb shell calls named a file of the item's tree, and the two spellings of one file sat beside each
# other in the tally — 1 075 turns in the first ten days of November, 284 of them repeats. The key is the path relative
# to the root it sits under, and a path under no root keeps its spelling, so a scratch file is not renamed by a root it
# merely shares a prefix with.
case_repeat_aPathUnderTheWorktreeIsOneKeyInTwoSpellings() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d wt file out1 out2 harness record
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing keys a read: tools/pi-trim-result.mjs is not in the tree (issue #1009)"
  d=$(scratch)
  wt="$d/worktree/loop"
  mkdir -p "$wt/app"
  file="$wt/app/notes.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  harness="$d/hook.mjs"
  # One child, two reads of one file: the absolute path under the worktree first, then the path the child's own working
  # directory gives it. The text is the same file every time — what differs is only what the tool call was handed.
  {
    printf '%s\n' 'import { readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second, absolute, relative] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read(spelling) {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(file, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: spelling }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(first, await read(absolute));'
    printf '%s\n' 'writeFileSync(second, await read(relative));'
  } > "$harness"
  out1="$d/first.txt"
  out2="$d/second.txt"
  record="$d/record.log"
  LOOP_WORKTREE="$wt" LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_MAX_CHARS=8000 \
    LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$out1" "$out2" "$file" app/notes.md \
    || fail "the extension exited non-zero on two spellings of one path: $(head -3 "$out2")"
  assert_eq "$(cat "$file")" "$(cat "$out1")" "the read of the absolute path is handed over whole — it is the first"
  # The second read is the repeat the first made, so the arm answers it with the range the child holds — named by the key,
  # not by the spelling that came in, so the child is never sent to read a path its working directory cannot reach.
  assert_contains "$(cat "$out2")" '[LOOP-REPEAT-READ: app/notes.md ' \
    "the read of the relative path is answered as the repeat of the same file"
  assert_contains "$(cat "$out2")" 'as lines:1-3' "and it names the range the earlier read holds"
  assert_contains "$(cat "$out2")" 'at turn 1' "and the turn that read came in at, not this one"
  assert_not_contains "$(cat "$out2")" 'SECOND-LINE' "while the text itself is not sent again"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=refuse$' "$record" 2>/dev/null || true)" \
    "and one record line counts the second read, so the figure and the refusal cannot disagree"
  return 0
}

# The tally is fed by the shell a child reads a range with (issue #1009): 6 261 read-verb shell calls named a file of the
# item's tree and not one of them entered the tally, because the hook ran for the read tools alone. A `sed -n '<N>,<M>p'
# <path>` names a path and the lines it read, which is the shape the tally already keeps for `ctx_read`; what it does not
# name is the file, so the read that follows is counted and served — the child holds those lines, not the text, and a
# refusal pointing it at `lines:1-<M>` would name lines it was never handed.
case_repeat_aShellRangeReadFeedsTheTally() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out1 out2 harness record
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing keys a shell read: tools/pi-trim-result.mjs is not in the tree (issue #1009)"
  d=$(scratch)
  file="$d/section.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  harness="$d/hook.mjs"
  # A shell range read of the first two lines, then the whole file through a read tool in the next turn. The range text is
  # what the shell returned; the second block's text is the file as it stands, which is what that call is handed.
  {
    printf '%s\n' 'import { readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const text = (out, fallback) => {'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text: fallback }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '};'
    printf '%s\n' 'const range = "FIRST-LINE\nSECOND-LINE\n";'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' "const shell = await handlers.get(\"tool_result\")({ toolName: \"ctx_shell\", input: { command: \`sed -n '1,2p' \${file}\` }, content: [{ type: \"text\", text: range }] });"
    printf '%s\n' 'writeFileSync(first, text(shell, range));'
    printf '%s\n' 'const whole = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const read = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text: whole }] });'
    printf '%s\n' 'writeFileSync(second, text(read, whole));'
  } > "$harness"
  out1="$d/range.txt"
  out2="$d/whole.txt"
  record="$d/record.log"
  LOOP_REPEAT_READ=measure LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$out1" "$out2" \
    || fail "the extension exited non-zero on a range read: $(head -3 "$out2")"
  assert_eq "$(printf 'FIRST-LINE\nSECOND-LINE')" "$(cat "$out1")" "the shell range read is handed over as the shell returned it"
  assert_eq "$(cat "$file")" "$(cat "$out2")" "and the whole read that follows is served, because the tally holds it now"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=measure$' "$record" 2>/dev/null || true)" \
    "the read after the range read is counted as the second read of that path"
  # …and under the arm that withholds, nothing is withheld: a child that held two lines of a file is entitled to the file,
  # so the refusal never fires on a path whose own read was a range.
  file="$d/refused.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_TRIM_RECORD="$d/refuse.log" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/range2.txt" "$d/whole2.txt" \
    || fail "the extension exited non-zero under the refusal arm: $(head -3 "$d/whole2.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/whole2.txt")" "under refuse the whole read is still served, because the range read was no whole read"
  assert_not_contains "$(cat "$d/whole2.txt")" 'LOOP-REPEAT-READ' "and no range is named at a child that never held one"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=refuse$' "$d/refuse.log" 2>/dev/null || true)" \
    "while the second read is counted under that arm too"
  # The range read is the child's, not the item's: the tally of what the item holds is keyed by the whole text a read tool
  # returned, and a range of a file is not that text, so nothing is written beside the item's stream for it.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$d/ledger.tsv" \
    LOOP_TOOL_RESULT_TRIM_RECORD="$d/ledger-record.log" \
    node "$harness" "$d/section.md" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/range3.txt" "$d/whole3.txt" \
    || fail "the extension exited non-zero with an item ledger named: $(head -3 "$d/whole3.txt")"
  assert_not_contains "$(cat "$d/ledger.tsv" 2>/dev/null || true)" "$d/section.md" \
    "a shell range read writes no line to the item's ledger — the item does not hold that text"
  return 0
}

# The environment a kept worktree carries is the gate's own, not only its children's (issue #267): `worktree.sh`
# writes `.pi/loop-env.sh` instead of a `vcpkg` symlink — a symlink is untracked and pollutes the `git status` the
# run reads for evidence — and until this case existed only `run.sh` sourced it. A gate typed by hand in that tree
# therefore gated without the dependency root and failed at configuration, in 21 s, having executed no test; the
# red is indistinguishable from a real one and arrives faster than a working gate, which is the trap.
case_gate_runsUnderTheWorktreeEnvironment() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  # The engine's own configuration, not the copy the caller's environment may name — the run exports `LOOP_CONF`
  # from the project tree while the engine under test sits in the worktree (the same reason the measure cases do).
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  # The compiled gate's only job is to report what its own environment held — into a canary file, because the gate
  # keeps a suite's stdout to itself (it prints the summary line and the tally, not the output). The path stands
  # alone because a configuration value is *shell*: `KEY=word word` would run the second word while the file is
  # sourced, and read the rest of the owed list as its stdin.
  printf '#!/usr/bin/env bash\nprintf "%%s" "${LOOP_ENV_PROBE:-unset}" > "%s/canary"\n' "$d" > "$d/probe.sh"
  chmod +x "$d/probe.sh"
  {
    printf 'LOOP_GATE_COMPILED_CMD=%s/probe.sh\n' "$d"
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  printf 'export LOOP_ENV_PROBE=%s\n' 'from-the-worktree' > "$p/.pi/loop-env.sh"

  printf 'fun main() {}\n' > "$p/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled change' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "from-the-worktree" "$(cat "$d/canary" 2>/dev/null)" \
    "the gate itself runs under the worktree's recorded environment ($out)"

  # …and the same gate invoked from a subdirectory of that tree finds it too: the file belongs to the tree git
  # resolves, not to wherever the caller happened to stand.
  rm -f "$d/canary"
  out=$( cd "$p/tools" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "from-the-worktree" "$(cat "$d/canary" 2>/dev/null)" \
    "a gate started below the tree root still runs under its environment ($out)"

  # …and a tree that carries no such file gates exactly as before: the file is an addition, never a requirement.
  rm -f "$p/.pi/loop-env.sh"
  rm -f "$d/canary"
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "unset" "$(cat "$d/canary" 2>/dev/null)" "a tree without the file still gates ($out)"
}

# The tracker's own classification is an axis of its own (`guidelines/Backlog.md` §3, capability `issue-backlog`):
# an item whose issue type the profile declares a container is a real, open, authorised item that is never *work*,
# because its children carry the work and are selected on their own labels. The guard is the reader's half of the
# pair whose writer is `create.sh --type` / `update.sh --type`; the type it compares against is
# `roles.containerType`, so no engine spells a type name (D16) and a profile that names none refuses nothing.
case_prescreen_aContainerTypeIsNotWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario container)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a screen with work beside the container still selects"
  assert_eq "container" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 95) | .verdict')" \
    "an item whose type the profile declares a container is not worked"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 95) | .reason')" "container" \
    "the reason names the type as the reason"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "only one item reaches the queue"
  assert_eq "96" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "an item of another type is work like any other"
  # The same tree with the role declared empty: the type is then no container, so the guard refuses nothing and
  # both items are work. That is what tells a comparison against the profile's value from a literal in the engine.
  jq '.roles.containerType = ""' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not empty the container role"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "the screen failed with no container role"
  assert_eq "2" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "with no container declared, every typed item is work"
}

# --------------------------------------------------------------------------- the guard census (issue #893)
# The census is a reader over the engine's own guard comments and the suite's own case text. These cases use a
# fixture engine and a fixture cases file, so they need no tracker credential and no network; the one tracker
# question is answered by the same stub `gh` the issue tooling uses.

census_fixture() { printf '%s/%s' "$LOOP_FIXTURES/census" "$1"; }

case_census_theCensusIsANumber() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local d out
  d=$(scratch)
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census refused a readable tracker and a fixture engine: $out"
  assert_contains "$out" 'guards: 3' "the census counts the guards it read: $out"
  assert_contains "$out" 'closed-patron: 1' "one guard's patron is closed: $out"
  assert_contains "$out" 'no-case: 2' "two guards' phrases are in no case body: $out"
  assert_contains "$out" 'no-patron: 1' "one guard cites no issue: $out"
  assert_contains "$out" 'unheld: 1' "the closed guard with no case is the total: $out"
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census's --json refused a readable tracker: $out"
  assert_eq "3" "$(printf '%s' "$out" | jq -r '.guards')" "the JSON carries the guard count"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.closed_patron | length')" "…and the closed list"
  assert_eq "2" "$(printf '%s' "$out" | jq -r '.no_case | length')" "…and the no-case list"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.no_patron | length')" "…and the no-patron list"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.unheld | length')" "…and the pair"
  assert_eq "read" "$(printf '%s' "$out" | jq -r '.patron.state')" "a readable tracker is named as read"

  # The case set is a directory too (issue #1104): the same text split across two files is the same census, where
  # the one-path reader refuses the argument outright — `--cases` took a file and nothing else, so a suite split into
  # several cases files was counted by whichever one it was pointed at.
  dir="$d/cases"
  mkdir -p "$dir"
  cat > "$dir/one.sh" <<'SH'
case_the_open_guard() {
  grep -Fq "the open patron's guard is held by a case" tools/loop/census.sh
}
SH
  printf '%s\n' '# a cases file of the set that holds no guard phrase' > "$dir/two.sh"
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" \
    --engine "$(census_fixture engine.sh)" --cases "$dir") \
    || fail "the census refused a directory of case files: $out"
  assert_contains "$out" 'guards: 3' "the census over a directory counts the guards it read: $out"
  assert_contains "$out" 'no-case: 2' "and it holds the one phrase the set carries: $out"
  assert_contains "$out" 'no-patron: 1' "with the guard no issue put there: $out"
}

case_census_aClosedPatronWithNoCaseIsCounted() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local out line
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census failed on the closed-patron fixture: $out"
  line=$(printf '%s' "$out" | jq -r '.closed_patron[0].line')
  assert_eq "6" "$line" "the closed guard is the one the fixture put under issue #101"
  assert_eq "1" "$(printf '%s' "$out" | jq '[.no_case[] | select(.line == 6)] | length')" \
    "the same guard is in the no-case count"
  assert_eq "1" "$(printf '%s' "$out" | jq '[.unheld[] | select(.line == 6)] | length')" \
    "and the total holds it once, not twice"
  assert_eq "101" "$(printf '%s' "$out" | jq -r '.closed_patron[0].issues[0]')" \
    "the closed list names the patron it read"
}

case_census_anUnreadCountIsNamed() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local out status
  out=$(GH_STUB_DIR=$(census_fixture gh-fail) bash "$LOOP_ENGINE/census.sh" \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)" 2>&1); status=$?
  assert_eq "0" "$status" "a tracker that cannot be read is not the census's refusal: $out"
  assert_contains "$out" 'closed-patron: unread —' "the patron count is named unread with its reason: $out"
  assert_not_contains "$out" 'closed-patron: 0' "a count it could not take is not printed as zero: $out"
  assert_contains "$out" 'no-case: 2' "the two offline counts are still printed: $out"
  assert_contains "$out" 'no-patron: 1' "…including the one that needs no tracker: $out"
  out=$(GH_STUB_DIR=$(census_fixture gh-fail) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the JSON path refused an unread tracker: $out"
  assert_eq "unread" "$(printf '%s' "$out" | jq -r '.patron.state')" "the JSON names the patron count unread"
  [ -n "$(printf '%s' "$out" | jq -r '.patron.reason')" ] || fail "the unread count carries no reason: $out"
}

case_census_everyGuardNamesItsPatron() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local out
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture every-guard-engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census failed on the every-guard fixture: $out"
  assert_eq "2" "$(printf '%s' "$out" | jq -r '.guards')" "both guards were read"
  assert_eq "0" "$(printf '%s' "$out" | jq -r '.no_patron | length')" "a guard whose comment cites its issue is held"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.closed_patron | length')" "and the census reads the closed citation it was given"
}

case_census_aGuardWithoutAPatronIsCounted() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local out
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census failed on the no-patron fixture: $out"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.no_patron | length')" "the uncited guard is its own bucket"
  assert_eq "11" "$(printf '%s' "$out" | jq -r '.no_patron[0].line')" "the bucket names the guard's line"
  assert_eq "0" "$(printf '%s' "$out" | jq -r '.no_patron[0].issues | length')" "and carries no invented patron"
}

case_census_theCitationFormIsRead() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local out
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) bash "$LOOP_ENGINE/census.sh" --json \
    --engine "$(census_fixture citation-engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census failed on the citation fixture: $out"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.closed_patron | length')" "the parenthesised/bare engine form is read"
  assert_eq "101" "$(printf '%s' "$out" | jq -r '.closed_patron[0].issues[0]')" "the cited number is the patron"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.no_patron | length')" "a bare #102 in prose is not a patron"
  assert_not_contains "$(printf '%s' "$out" | jq -c '.closed_patron + .no_patron')" '"102"' \
    "the prose number never reaches a patron list"
}

case_census_theCensusRefusesNothing() {
  # files: tools/loop/census.sh tools/loop/tests/fixtures/census/ tools/loop/tests/loop-cases.sh
  local d out
  d=$(scratch)
  out=$(GH_STUB_DIR=$(census_fixture gh-closed) GH_STUB_RECORD="$d/gh.log" LOOP_STATE_FILE="$d/state.json" \
    bash "$LOOP_ENGINE/census.sh" --engine "$(census_fixture engine.sh)" --cases "$(census_fixture cases.sh)") \
    || fail "the census failed: $out"
  [ ! -e "$d/gh.log" ] || fail "the census wrote to the tracker: $(cat "$d/gh.log")"
  [ ! -e "$d/state.json" ] || fail "the census wrote a state file"
  assert_eq "3" "$(printf '%s' "$out" | sed -n 's/^guards: //p')" "the ordinary run still prints its number"
}

case_census_aRunDoesNotConsultTheCensus() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/
  local d n p out
  d=$(scratch); n=$(nested_tree "$d")
  # Make the census in the copy of the engine fail. A run that reads it would stop; a run that does not is unaffected.
  rm -f "$n/tools/loop/census.sh"
  printf '#!/usr/bin/env bash\nexit 1\n' > "$n/tools/loop/census.sh"
  chmod +x "$n/tools/loop/census.sh"
  p=$(new_project); init_state "$p" 1 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(LOOP_ENGINE="$n/tools/loop" run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1) \
    || fail "a census that fails changed the run's answer: $out"
  assert_not_contains "$out" 'census' "the run mentions no census in its own path: $out"
}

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
case_driver_noEventCarriesACoordinate() {
  # files: tools/loop/events.tsv
  local out
  # The field's own name is what a reader sees before the type it carries, so the check reads the names: a row that
  # declares `lat:num` declares a position, and the type column (`num`) is what a value arrives as either way.
  out=$(sed -n 's/^[^#][^\t]*\t\([^\t]*\)\t.*/\1/p' "$LOOP_ENGINE/events.tsv" | tr '+' '\n' |
    grep -E '^(lat|latitude|lon|long|longitude|lng|pixel|pixels|px|magnification|zoom|accuracy|bearing):')
  assert_eq "" "$out" "no vocabulary row declares a position-shaped field"
}

# A container whose children cannot close is a slot the run spends and cannot collect (#938). Measured on the run of
# 2026-11-15T19:32:41Z: `by epic: epic #895: 0 of 2 children closed · 27.4 Mtok · 28 m 11 s · epic #906: 0 of 1 child
# closed · 23.9 Mtok · 47 m 50 s` — 51.3 of the run's 175.0 Mtok (29 %) bought no close, and the one child #906
# counted was cut at `LOOP_CHILD_CHECKS_MAX=40` while 7 of the epic's items sat in the run's `needs-decision`
# exclusion. The screen refuses the container itself and refuses each child that awaits a decision, and nothing joins
# the two: a child of a container the run cannot advance is handed a slot it cannot return.
#
# The refusal is the container's, not the child's, so it names what it waits for and is cleared by no write of ours:
# the decision arm clears when the label it names is gone, and the bound arm clears with the run that recorded the cut.
case_prescreen_aContainerWhoseChildrenAllAwaitADecisionTakesNoSlot() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario epic-stalled)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "epic-stalled" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 32) | .verdict')" \
    "a container whose remaining child awaits a decision takes no slot"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 32) | .reason')" "#31" \
    "and the refusal names the item it waits for"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 31) | .verdict')" \
    "the child that awaits the decision keeps its own verdict"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 35) | .verdict')" \
    "a container whose only child is that child is not stalled by a sibling it does not have"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 36) | .verdict')" \
    "and an item in no epic is screened exactly as before"
}

# The second arm of the same rule: a container that already spent this run's slot and whose child a bound ended has
# nothing the run can collect from a second child, so the children it still holds are refused — the one the bound cut
# included, because re-queuing it in the same run is the same slot spent twice.
case_prescreen_aContainerCutAtABoundTakesNoFurtherSlot() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out f
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario epic-stalled)
  out=$(run_prescreen "$p" --json) || fail "the first pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 33) | .verdict')" \
    "a child of a container nothing has spent on is queued"
  run_state "$p" done 34 --result cut --stop-reason bound --bound-key LOOP_CHILD_CHECKS_MAX --bound-value 40 >/dev/null ||
    fail "the cut was not recorded"
  out=$(run_prescreen "$p" --json) || fail "the second pre-screen failed"
  assert_eq "epic-stalled" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 33) | .verdict')" \
    "the container whose child a bound cut takes no further slot"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 33) | .reason')" "LOOP_CHILD_CHECKS_MAX=40" \
    "and the refusal names the bound it is waiting on"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 33) | .reason')" "#34" \
    "beside the child the bound ended"
  assert_eq "epic-stalled" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 34) | .verdict')" \
    "the child the bound ended is not handed a second slot in the same run"
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[] | select(.issue == 34) | .result' "$f")" \
    "while its own record keeps the cut the run made"
}

# The range read the policy left to the shell (issue #1006). `sed -n 'N,Mp'` was exempt because `guidelines/Build.md` §10
# reads a build log back by range, and the exemption is about **which file** while the rule is about the verb: a range
# read of a tracked file and of a log under `/tmp` are the same command, so `sed` became the archive's largest call
# class — 3 545 calls (33.7 %) at 3 041 characters each, against `ctx_read`'s 6 284 at 1 500. The arm that reads the tree
# is refused and names the call that answers it; the arm the exemption was written for stands, and so do the item
# artefact, the pipe's filter and the write.
case_policy_aRangeReadOfATrackedFileIsRefusedAndALogIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-mutations.sh tools/pi-shell-refusal.mjs tools/look.sh
  local rule out status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a range read of the tree: tools/pi-shell-refusal.mjs is not in the tree (issue #1006)"
  out=$(node "$rule" --command "sed -n '100,130p' guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range read of a tracked file is refused (exit $status): $out"
  assert_contains "$out" "REFUSED" "and the refusal is what it prints: $out"
  assert_contains "$out" '`ctx_read path=<path> offset=<N> limit=<M>`' "and it names the call that reads the range instead: $out"
  assert_contains "$out" "2 000 lines" "and does not pretend that call has no bound: $out"

  # `sed -i` writes a file and `sed -e`/`sed` filter a stream; a quiet `sed` whose script is a substitution prints no
  # range either, so none of them reads a range of the tree, and a `sed` that names no path reads the pipe it stands in.
  # The log the gate reads back is `ki_processing_failures.log` at the root — untracked, machine-local, under no generated
  # segment — and `/tmp/build-app.log` is the one outside the tree; neither is a file of the tree, so neither is refused.
  # The item directory is the loop's own artefact — a relative token inside one names no file of the tree either.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a range read that names no file of the tree is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'RANGES'
sed -n '1,180p' ki_processing_failures.log
sed -n '100,130p' /tmp/build-app.log
sed -n '100,230p' .pi/issue-loop/items/1006/worker-prompt.md
adb logcat -d | sed -n '1,20p'
sed -n '1,20p'
sed -i 's/foo/bar/' guidelines/Build.md
sed -e 's/foo/bar/' guidelines/Build.md
sed 's/foo/bar/' tools/look.sh
sed -n 's/foo/bar/p' tools/look.sh
RANGES

  out=$(node "$rule" --cwd ".pi/issue-loop/items/1006" --command "sed -n '100,130p' gate.log" 2>&1); status=$?
  assert_eq "0" "$status" "a child standing in its item directory reads its own log by range (exit $status): $out"
  assert_contains "$out" "ALLOWED" "and the item artefact is not the tree: $out"
  return 0
}

# The allowance `sed`'s case leaves behind (issue #1083, on issue #1006's rule): a `tail` with a range flag was let
# through whatever it named, so the way `guidelines/Build.md` §10 reads a build log back by range —
# `tail -n 200 /tmp/build-app.log` — was also the shortest way to read a tracked file, and 58 of the 155 `tail` calls
# over the 8 newest items named one. The rule is the file and not the verb: a range `tail` of a tracked file is refused
# with the reason `sed`'s range arm carries, and what that reason still names as the shell's stays the shell's — a log
# outside the tree, an item's own artefact, the pipe tail, and the count a range flag takes, which is a number and no
# path of the tree (`-n <N>` and `-N` are the two spellings, and reading the number as an operand refused the very log
# recipes the exemption exists for).
case_policy_aTailRangeReadOfATrackedFileIsRefusedAndALogTailIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-shell-refusal.mjs
  local rule out status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a range read of the tree: tools/pi-shell-refusal.mjs is not in the tree (issue #1083)"
  out=$(node "$rule" --command "tail -n +688 guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range `tail` of a tracked file is refused (exit $status): $out"
  assert_contains "$out" "REFUSED" "and the refusal is what it prints: $out"
  assert_contains "$out" '`ctx_read path=<path> offset=<N> limit=<M>`' "and it names the call that reads the range instead: $out"
  assert_contains "$out" "2 000 lines" "and does not pretend that call has no bound: $out"
  assert_not_contains "$out" '`tail -n`' "and it no longer offers a shell `tail` as how this tree is read: $out"

  # The count is the count and not a path: the same read spelled with the range flag attached is the same refusal, and
  # a count in front of a tracked file does not excuse the verb. The three are the control that the numeric skip did
  # not weaken the rule it is there to keep precise.
  out=$(node "$rule" --command "tail -688 guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range `tail` with the flag attached is refused too (exit $status): $out"
  out=$(node "$rule" --command "head -n 20 AGENTS.md" 2>&1); status=$?
  assert_eq "3" "$status" "and a count excuses the same read under no other verb (exit $status): $out"
  out=$(node "$rule" --command "grep 5 /tmp/build-app.log" 2>&1); status=$?
  assert_eq "0" "$status" "a numeric pattern does not swallow the path beside it (exit $status): $out"

  # What the refusal still names as the shell's, one line each. `-n <N>` is the case the old allowance was masking: the
  # number is not an operand, so the file the command names is the only one the rule reads — a build report, the loop's
  # own log at the root, a log outside the tree, an item's own artefact — and a pipe tail reads the command before it.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a range `tail` that names no file of the tree is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'TAILS'
tail -n 200 app/build/reports/x.log
tail -n 200 ki_processing_failures.log
tail -n 40 /tmp/build-app.log
tail -n 100 .pi/issue-loop/items/1083/gate.log
adb logcat -d | tail -n 40
TAILS
  return 0
}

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
case_driver_theMovedGroupsLiveInTheirOwnFiles() {
  # files: tools/loop/loop.conf tools/loop/tests/ tools/loop/tests/loop-cases.sh tools/loop/tests/cases/ tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-selftest.sh
  local root cases_conf out run_out report_out
  root="$LOOP_PROJECT_ROOT"

  # The profile is what names the set, in the order the suite sources it (`tools/loop/loop.conf`).
  cases_conf=$(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1)
  assert_eq 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/run.sh tools/loop/tests/cases/report.sh"' \
    "$cases_conf" "the profile names the suite's three cases files, the file that stayed first"

  # A moved file answers for its own group: its own `loop_shell_cases`, read in a shell of its own, is every row of
  # that group and no row of another — the rows are the one declaration in the index (issue #1108), read by group.
  run_out=$( cd "$root" && bash -c '. tools/loop/tests/cases/run.sh; loop_shell_cases' 2>&1 ) \
    || fail "the run cases file does not answer as a cases file on its own: $run_out"
  report_out=$( cd "$root" && bash -c '. tools/loop/tests/cases/report.sh; loop_shell_cases' 2>&1 ) \
    || fail "the report cases file does not answer as a cases file on its own: $report_out"
  assert_eq "$(printf '%s\n' "$run_out" | grep -c '^run#')" "$(printf '%s\n' "$run_out" | grep -c .)" \
    "cases/run.sh declares only rows of its own group"
  assert_eq "$(printf '%s\n' "$report_out" | grep -c '^report#')" "$(printf '%s\n' "$report_out" | grep -c .)" \
    "cases/report.sh declares only rows of its own group"
  assert_eq "$(printf '%s\n' "${LOOP_SHELL_CASES[@]}" | grep -c '^run#')" "$(printf '%s\n' "$run_out" | grep -c .)" \
    "and every row the index declares for run# is one of them"
  assert_eq "$(printf '%s\n' "${LOOP_SHELL_CASES[@]}" | grep -c '^report#')" "$(printf '%s\n' "$report_out" | grep -c .)" \
    "and every row the index declares for report# is one of them"

  # An id a moved file holds is still selectable and still declares the files it could be affected by: the `# files:`
  # line its body carries is read after the move exactly as it was before, and no case reads back `<undeclared>`.
  out=$(bash "$root/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) || fail "the suite refused --case-files: $out"
  assert_contains "$out" 'run#aConvertedSiteRendersFromItsRecord' "a run# id is still declared by the suite"
  assert_contains "$out" 'report#theSpendIsWorkNotWaiting' "and so is a report# id"
  assert_eq 0 "$(printf '%s\n' "$out" | awk -F'\t' '$2 == "<undeclared>" { n++ } END { print n + 0 }')" \
    "no case reads back <undeclared> after the move"

  # The row the suite opened with still lists first, and a moved group's rows are listed: the selection list is the
  # union of the files the profile names, in its order.
  out=$(bash "$root/tools/loop/tests/loop-selftest.sh" --list 2>&1) || fail "the suite refused --list: $out"
  assert_eq "state#initAndShowRoundTrips" "$(printf '%s\n' "$out" | sed -n 1p)" \
    "the declared set still opens with the row it opened with"
  assert_contains "$out" 'run#theQuotaSwitchIsExplicit' "a moved run# row is listed"
  assert_contains "$out" 'report#theSpendIsWorkNotWaiting' "a moved report# row is listed"
}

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
case_driver_theCaseIndexIsItsOwnFile() {
  # files: tools/loop/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/layout.tsv
  local index cases core first last

  index="$LOOP_ENGINE/tests/loop-case-index.sh"
  cases="$LOOP_ENGINE/tests/loop-cases.sh"

  [ -f "$index" ] || fail "the case index does not exist ($index): the declared set and the arm table are still in the cases file"

  # The two regions are in the index, and only there. The index holds no case body and no heredoc of its own, so its
  # own text is read plainly; the cases file writes nested suites in heredocs, so its *top level* is what is counted.
  assert_eq 1 "$(grep -cFx 'LOOP_SHELL_CASES=(' "$index")" "the declared set is in the index once"
  assert_eq 1 "$(grep -cFx 'loop_run_shell_case() {' "$index")" "the dispatcher is in the index once"
  assert_eq 0 "$(top_level_count "$index" '^case_[a-z]+_[A-Za-z]+[(][)] [{]')" "the index holds no case body"
  assert_eq 0 "$(top_level_count "$cases" '^LOOP_SHELL_CASES=[(]')" "the cases file no longer declares the set"
  assert_eq 0 "$(top_level_count "$cases" "^    '[a-z0-9-]*#[A-Za-z0-9]*') fn=case_")" \
    "and holds no arm table of its own: a second table is the read this move ended"
  assert_eq 1 "$(sed -n '1,40p' "$cases" | grep -cFx '. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"')" \
    "the cases file sources the index exactly once, at its top"

  # The set the suite answers is the index's: the base commit's first row, and this change's row last.
  first=$(printf '%s\n' "${LOOP_SHELL_CASES[@]}" | sed -n 1p)
  last=$(printf '%s\n' "${LOOP_SHELL_CASES[@]}" | tail -n 1)
  assert_eq "state#initAndShowRoundTrips" "$first" "the declared set still opens with the row it opened with"
  assert_eq "driver#theCaseIndexIsItsOwnFile" "$last" "and ends with the row this change added"

  # The dispatcher reaches its rows: one arm per row in the index, and none at the cases file's top level (asserted
  # above), so which table the suite runs is not a question of the source order.
  assert_eq 1 "$(grep -cFx "    'state#initAndShowRoundTrips') fn=case_state_initAndShowRoundTrips ;;" "$index")" \
    "the first row is one arm in the index"
  assert_eq 1 "$(grep -cFx "    'driver#theCaseIndexIsItsOwnFile') fn=case_driver_theCaseIndexIsItsOwnFile ;;" "$index")" \
    "and so is the row this change added"

  # A delta to the index owes the whole suite: it is a core file beside the cases file.
  core=$(loop_case_core_files | tr ' ' '\n')
  printf '%s\n' "$core" | grep -qxF 'tools/loop/tests/loop-case-index.sh' \
    || fail "loop_case_core_files does not name the index: $(printf '%s ' $core)"

  # …and the table bounds it, so growth against the size this change wrote is a red case instead of a fact.
  layout_rows "$LOOP_ENGINE" | cut -f1 | grep -qxF 'tests/loop-case-index.sh' \
    || fail "tools/loop/layout.tsv carries no row for the index: $(layout_rows "$LOOP_ENGINE" | cut -f1 | tr '\n' ' ')"
  layout_rows "$LOOP_ENGINE" | awk -F'\t' '$1 == "tests/loop-case-index.sh" && $2 !~ /^[0-9]+$/' | grep -q . \
    && fail "the index's layout row carries no bound"
  return 0
}

# The move of a case group out of this file is a stream, not a reading (issue #1131): the cases file is 25 344
# lines, more than twice the context the largest child may hold, so every item that asked a child to move part of
# it died before doing the work. `tools/loop/tests/split-cases.sh` is the shape that fits in a context: it scans the
# file with `awk`, writes `cases/<group>.sh`, rewrites the remainder, moves the group's rows out of the index's
# declared set, appends the new file to `LOOP_CASE_FILES`, and asserts that the id set survived. The tree here is a
# fixture of three small groups, so the case costs seconds and the real 25 344-line file is never read by anyone.
case_driver_theCasesMoveWithoutARead() {
  # files: tools/loop/tests/ tools/loop/tests/split-cases.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/loop.conf
  local d tool ids_before ids_after files_named sums_before sums_after out
  d=$(scratch)
  tool=$LOOP_ENGINE/tests/split-cases.sh
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  # The fixture's bodies and its declared set are written with `printf`, so that no `case_<group>_<Name>() {` line of
  # the fixture is read as a body of this file by the driver's own scan.
  {
    printf 'LOOP_SHELL_CASES=(\n'
    for g in alpha beta gamma; do
      for n in One Two; do printf "  '%s#%s'\n" "$g" "$n"; done
    done
    printf ')\n'
  } > "$d/tools/loop/tests/loop-case-index.sh"
  : > "$d/tools/loop/tests/loop-cases.sh"
  for g in alpha beta gamma; do
    for n in One Two; do
      printf 'case_%s_%s() {\n  :\n}\n\n' "$g" "$n" >> "$d/tools/loop/tests/loop-cases.sh"
    done
  done
  ids_before=$(bash "$tool" --root "$d" --list | cut -f1 | sort)
  assert_eq 6 "$(printf '%s\n' "$ids_before" | wc -l)" "the fixture declares six cases"

  # The move: one group, its own file, and its ids still answering for the suite.
  out=$(bash "$tool" --root "$d" alpha) || fail "the move of one group failed: $out"
  [ -s "$d/tools/loop/tests/cases/alpha.sh" ] || fail "the moved group has no file of its own"
  if grep -q '^case_alpha_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "the moved bodies are still in the cases file"
  fi
  if grep -q 'alpha#' "$d/tools/loop/tests/loop-case-index.sh"; then
    fail "the moved rows are still in the index's declared set"
  fi
  ids_after=$(bash "$tool" --root "$d" --list | cut -f1 | sort)
  assert_eq "$ids_before" "$ids_after" "the set of case ids is identical after the move"

  # The two readings of the tree agree: the files `--list` names are the files `--case-files` names.
  files_named=$(bash "$tool" --root "$d" --case-files)
  assert_eq "tools/loop/tests/loop-cases.sh tools/loop/tests/cases/alpha.sh" "$files_named" \
    "the profile names the new file after the cases file"
  assert_eq "$(bash "$tool" --root "$d" --list | cut -f2 | sort -u)" \
    "$(printf '%s\n' $files_named | sort -u)" \
    "every id answers from a file the profile names, and no id from another one"

  # The declaration a moved file carries is its own bodies (issue #1138): one row per body, read back from the file
  # that received them, so the set the suite selects from is the set the file holds.
  assert_eq 2 "$(grep -c "^  printf '%s.n' 'alpha#" "$d/tools/loop/tests/cases/alpha.sh")" \
    "the moved file declares one row per body it holds"

  # Idempotent: a second run writes nothing at all.
  sums_before=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/tests/cases/alpha.sh" "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  out=$(bash "$tool" --root "$d" alpha) || fail "the second run refused: $out"
  case "$out" in 'nothing to do'*) ;; *) fail "the second run did not report nothing to do: $out" ;; esac
  sums_after=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/tests/cases/alpha.sh" "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  assert_eq "$sums_before" "$sums_after" "a second run on a split tree changes nothing"

  # `--all-but` takes the rest, and the group it keeps stays where it was.
  out=$(bash "$tool" --root "$d" --all-but beta) || fail "--all-but did not move the rest: $out"
  [ -s "$d/tools/loop/tests/cases/gamma.sh" ] || fail "--all-but did not move gamma"
  if ! grep -q '^case_beta_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "--all-but moved the group it was told to keep"
  fi
  if grep -q '^case_gamma_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "--all-but left a moved body in the cases file"
  fi
  assert_eq "$ids_before" "$(bash "$tool" --root "$d" --list | cut -f1 | sort)" \
    "the id set survives both moves"

  # A group the tree does not declare is a refusal, not a silent no-op.
  if bash "$tool" --root "$d" nosuchgroup >/dev/null 2>&1; then fail "an unknown group was accepted"; fi

  # The declared rows are read from the file that received the bodies (issue #1138). A body that closes on the line
  # carrying its last statement is one the pass never sees the end of — its end rule is the line `}` — so the next
  # group's bodies are written into the first group's file with it: a declaration written from the pass's own log names
  # one row for a file holding three bodies, and the suite would select one of them. The move is refused instead.
  rm -rf "$d/tools/loop/tests"
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  printf "LOOP_SHELL_CASES=('delta#One' 'epsilon#Two' 'epsilon#Three')\n" > "$d/tools/loop/tests/loop-case-index.sh"
  printf 'case_delta_One() {\n  :; }\n\ncase_epsilon_Two() {\n  :\n}\n\ncase_epsilon_Three() {\n  :\n}\n\n' \
    > "$d/tools/loop/tests/loop-cases.sh"
  assert_eq 3 "$(bash "$tool" --root "$d" --list | awk 'END{print NR}')" "the second fixture holds three bodies"
  sums_before=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  if out=$(bash "$tool" --root "$d" delta 2>&1); then
    fail "the move was accepted over a file declaring one row for three bodies: $out"
  fi
  case "$out" in *declares*) ;; *) fail "the refusal does not say what the file declares: $out" ;; esac
  if [ -e "$d/tools/loop/tests/cases/delta.sh" ]; then fail "the refused move left its group file behind"; fi
  sums_after=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  assert_eq "$sums_before" "$sums_after" "a refused move restored the files it wrote"

  # The suite's reading of this tree is the tool's list: one set of ids, however it is asked for.
  assert_eq "$(bash "$tool" --list | cut -f1 | sort -u)" \
    "$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list | sort -u)" \
    "the ids the tool lists are the ids the suite declares"
}

# A body is a line the cases file's own shell runs as a case (issue #1137): a `case_…() {` line inside a here-document,
# or inside a quoted assignment, is the text of a nested suite that fixture writes, and a scan that counted it as a
# body printed 613 ids over the 594 the suite declares — the duplicate id that the tool's own duplicate check then
# refused every move on, and the move that would have cut those lines out of the text that writes them. The fixture
# below is one real group `alpha` body, one body inside a here-document, and one body inside a quoted assignment.
case_driver_aFixturesTextIsNotACaseBody() {
  # files: tools/loop/tests/ tools/loop/tests/split-cases.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/loop.conf tools/loop/gate.sh
  local d tool out
  d=$(scratch)
  tool=$LOOP_ENGINE/tests/split-cases.sh
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  cat > "$d/tools/loop/tests/loop-case-index.sh" <<'INDEX'
LOOP_SHELL_CASES=('alpha#One' 'beta#Two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }
INDEX
  cat > "$d/tools/loop/tests/loop-cases.sh" <<'FIXTURE'
case_beta_Two() {
  # files: tools/loop/gate.sh
  :
}

# The nested suite this body writes: the `case_` line below is that suite's, not this file's.
case_alpha_One() {
  # files: tools/loop/gate.sh
  cat > "$LOOP_TMP_DIR/nested.sh" <<'NESTED'
case_alpha_Nested() {
  :
}
NESTED
  :
}

# The shape the tree's own fixtures use for the same purpose, as `stub#ownsGate` and its three siblings are written:
# a quoted assignment, whose text no shell runs as this file.
STUB_CASES='LOOP_SHELL_CASES=("alpha#One")
stub_ran() { printf '%s\n' "$1"; }
case_alpha_One() {
  :
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'
FIXTURE

  assert_eq "alpha#One beta#Two " "$(bash "$tool" --root "$d" --list | cut -f1 | sort | tr '\n' ' ')" \
    "only the lines whose shell runs them as cases are ids"

  out=$(bash "$tool" --root "$d" alpha) || fail "the move was refused: $out"
  [ -s "$d/tools/loop/tests/cases/alpha.sh" ] || fail "the moved group has no file of its own"
  assert_eq 1 "$(grep -c '^case_alpha_One() {' "$d/tools/loop/tests/cases/alpha.sh")" \
    "the group's one real body moved to its own file"
  assert_contains "$(cat "$d/tools/loop/tests/cases/alpha.sh")" "NESTED
  :
}" \
    "the here-document's } ended no block: the body's own closing lines followed it into its file"
  # The here-document stands inside `case_alpha_One`'s body, so its text travels with that body: it is intact in one
  # file, its `}` did not end the block it stands in, and no copy of it was left behind as a body of the cases file.
  assert_eq 1 "$(grep -c '^case_alpha_Nested() {' "$d/tools/loop/tests/cases/alpha.sh")" \
    "the here-document's text travelled with the body that writes it"
  assert_eq 0 "$(grep -c '^case_alpha_Nested() {' "$d/tools/loop/tests/loop-cases.sh")" \
    "and none of it was left behind as a body of the cases file"
  assert_eq 1 "$(grep -c '^case_alpha_One() {' "$d/tools/loop/tests/loop-cases.sh")" \
    "the body the quoted assignment holds stayed in the string that holds it"
  assert_eq "alpha#One beta#Two " "$(bash "$tool" --root "$d" --list | cut -f1 | sort | tr '\n' ' ')" \
    "the id set is the same after the move"

  # The guard the item names, on the tree itself: the ids the tool prints are the ids the suite declares.
  assert_eq "$(bash "$LOOP_ROOT/tools/loop/tests/loop-selftest.sh" --list | sort | tr '\n' ' ')" \
    "$(bash "$LOOP_ROOT/tools/loop/tests/split-cases.sh" --list | cut -f1 | sort | tr '\n' ' ')" \
    "the tool prints the ids the suite declares"
}

