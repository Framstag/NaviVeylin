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
  printf '%s\n' "${LOOP_SHELL_CASES[@]}"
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
case_run_theQuotaSwitchIsExplicit() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p1 p2 p3 out
  d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # A reader that records that it was asked and then lets the run go, committed into the project: the reader's path
  # is the one the configuration names, so this is the project the engine would ask. Committed, because an untracked
  # file makes the project dirty and the run refuses that before its pre-screen (issue #284).
  reader_stub() { # reader_stub <project>
    local q="$1"
    cat > "$q/tools/loop-quota.sh" <<EOF
#!/usr/bin/env bash
: > "$q/.pi/quota-was-asked"
printf 'quota: go\n'
exit 0
EOF
    git -C "$q" add -A >/dev/null 2>&1
    git -C "$q" commit -qm "the project's own quota reader" >/dev/null 2>&1 ||
      fail "could not commit the project's quota reader"
  }
  # 1. the configuration: armed by default, and the header says so.
  p1=$(new_project); reader_stub "$p1"
  out=$( run_loop "$p1" --items 1 --minutes 90 --review off 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=loop-quota.sh" "the header names the reader the configuration armed"
  [ -e "$p1/.pi/quota-was-asked" ] ||
    fail "the configured reader was never asked, so this case would pass on a run that ignores the key"
  # 2. the flag a person holds: `--no-quota`, and nothing is asked at all.
  p2=$(new_project); reader_stub "$p2"
  out=$( run_loop "$p2" --items 1 --minutes 90 --review off --no-quota 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=off" "--no-quota turns the reader off for this run"
  [ ! -e "$p2/.pi/quota-was-asked" ] || fail "a reader this run was told to skip was still asked"
  # 3. the environment, for a caller that cannot pass a flag (a scheduler, another script): a **set** value wins over
  #    the file, and set-but-empty is the switch — the reason the key is a fill-if-unset expansion rather than a plain
  #    assignment, which would silently ignore an empty one.
  p3=$(new_project); reader_stub "$p3"
  out=$( ( export LOOP_QUOTA_CMD=""; run_loop "$p3" --items 1 --minutes 90 --review off ) 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=off" "a set-but-empty environment value turns the reader off too"
  [ ! -e "$p3/.pi/quota-was-asked" ] || fail "a set-but-empty LOOP_QUOTA_CMD did not turn the reader off"
}

# The report's `spent` figure is the run's **work**, and a wait is not work: it moves the deadline with it, so
# counting it would print `budget left 3 items / -30 min` for a run that waited an hour of its two and worked
# nothing — a number nobody can act on. The wait is named beside the figure, because the items' own wall times
# cannot span a hold (they start and end inside a child). The state's window is rewound by hand, because a case
# may not spend two hours waiting to read a number (`BuildTests.md` §6e).
case_report_theSpendIsWorkNotWaiting() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf started deadline out summary
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 3 90
  run_state "$p" hold --seconds 3600 --reason "a window outside the run clears in an hour" >/dev/null ||
    fail "the hold was refused"
  started=$(( $(date +%s) - 7200 ))
  deadline=$(( $(date +%s) + 1800 ))
  jq --argjson started "$started" --argjson deadline "$deadline" \
     --arg startedAt "$(date -u -d "@$started" +%Y-%m-%dT%H:%M:%SZ)" \
     --arg deadlineAt "$(date -u -d "@$deadline" +%Y-%m-%dT%H:%M:%SZ)" \
     '.run.startedEpoch = $started | .run.deadlineEpoch = $deadline
      | .run.startedAt = $startedAt | .run.deadlineAt = $deadlineAt' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not rewind the run's window"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  summary=$(printf '%s\n' "$out" | grep 'min · spent ' || true)
  [ -n "$summary" ] || fail "the summary carries no spend figure: $out"
  assert_contains "$summary" "spent 60 min" "two hours of clock with one waited is an hour of work"
  assert_contains "$summary" "paused 60 min in 1 wait(s)" "and the wait is named beside the figure"
  assert_contains "$summary" "budget left 3 items / 30 min" \
    "so the budget the summary derives is the work left and never a negative"
}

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





# The pause and the resume, end to end: the reader holds once, naming an instant one second away, and goes the
# second time. The run prints the pause, records it, and works the item — and the state it leaves says the end was
# the item cap, never a quota.
case_run_aQuotaHoldPausesTheRunAndResumesIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p out reader
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # `state.sh` is a **child** of the run, and `run.sh` takes `LOOP_CONF` out of every child's environment so a child
  # reads the profile beside its own engine (issue #277) — so what this case hands the engine is not a scratch
  # profile but a project whose own reader holds once. The command comes from the project's configuration rather than
  # from this case: a conf whose reader key names something else is a case that has stopped testing anything, and it
  # fails here instead of passing by never asking. Both shapes the key may have are read — the plain command, and the
  # fill-if-unset expansion that makes the key switchable per run — because the case is about the *command*, not about
  # how the file spells it.
  reader=$(sed -n 's/^LOOP_QUOTA_CMD="\(.*\)"$/\1/p' "$LOOP_CONF" | tail -1)
  case "$reader" in
    *'${'*)
      # ${LOOP_QUOTA_CMD-<command>}: drop the closing brace, then everything up to the operator. The *first* `-` is
      # the operator — the key's own name carries none — so a `:-` is read the same way.
      reader="${reader%\}}"
      reader="${reader#*-}"
      ;;
  esac
  [ "$reader" = "bash tools/loop-quota.sh" ] ||
    fail "this case reads the project's quota reader out of loop.conf, and the key now names '$reader'"
  # The reader is committed rather than left beside the tree: an untracked file makes the project dirty, which the
  # run refuses before its pre-screen (issue #284). The counter it keeps is under the gitignored `.pi/`.
  cat > "$p/tools/loop-quota.sh" <<EOF
#!/usr/bin/env bash
calls=\$(cat "$p/.pi/quota-calls" 2>/dev/null || printf 0)
printf '1\\n' >> "$p/.pi/quota-calls"
if [ "\${calls:-0}" = "0" ]; then
  printf 'quota: the weekly window has 0%% left\\n'
  printf 'resume-at %s\\n' "\$(( \$(date +%s) + 1 ))"
  exit 3
fi
printf 'quota: go\\n'
exit 0
EOF
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the project's own quota reader" >/dev/null 2>&1 ||
    fail "could not commit the project's quota reader"
  stub_success "$d"
  out=$( run_loop "$p" --items 1 --minutes 90 --review off 2>&1 ) ||
    fail "a paused run is not a failed run"
  assert_contains "$out" "pause: quota: the weekly window has 0% left" "the run pauses with the reader's own reason"
  assert_eq "1" "$(jq -r '.run.holds | length' "$(state_file "$p")")" "the wait is kept in the run's record"
  assert_eq "1" "$(jq -r '.run.holds[0].seconds' "$(state_file "$p")")" "for the second the reader named"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item runs once the window returns"
  assert_contains "$(jq -r '.run.stop.reason' "$(state_file "$p")")" "item cap" "and the run ends on its own cap"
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
  for f in "$LOOP_ENGINE"/*; do
    [ "${f##*/}" = tests ] && continue
    ln -s "$f" "$d/tools/loop/${f##*/}" || fail "could not link ${f##*/} into the nested tree"
  done
  ln -s "$LOOP_PROJECT_ROOT/tools/issues" "$d/tools/issues" || fail "could not link the issue tooling into the nested tree"
  git -C "$d" init -q >/dev/null 2>&1 || fail "could not make the nested tree a repository"
  cp "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" "$d/tools/loop/tests/loop-selftest.sh" \
    || fail "could not copy the driver"
  # The suite sources the files the profile names, and the nested tree inherits this project's profile (`LOOP_CONF` is
  # exported), so a tree that carries one cases file and is handed a profile naming twenty-two would source twenty-one
  # paths that do not exist here — and, because a `source` that found nothing leaves the previous file's
  # `loop_shell_cases` in place, the fixture's three rows were read once per missing file (issue #1130: measured as
  # `alpha#one alpha#two beta#three` twenty-two times, `--list` 66 rows where three were declared). Every file the
  # profile names gets a stand-in answering no row of its own, so the fixture's own cases file stays the only one with
  # rows and bodies.
  for f in $(. "$LOOP_PROJECT_ROOT/tools/loop/loop.conf"; printf '%s\n' "${LOOP_CASE_FILES:-tools/loop/tests/loop-cases.sh}"); do
    [ "$f" = tools/loop/tests/loop-cases.sh ] && continue
    mkdir -p "$d/$(dirname "$f")" || fail "could not create the directory of the nested stand-in $f"
    printf '%s\n' 'loop_shell_cases() { :; }' > "$d/$f" || fail "could not write the nested stand-in for $f"
  done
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

































# ----------------------------------------------------------------------------- cases: prescreen




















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






















# ----------------------------------------------------------------------------- cases: worktree





































# ----------------------------------------------------------------------------- cases: prompts





case_run_skipEscalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: the two rows disagree about the same number\nLOOP-RED-TEST: none — nothing compiled was touched\nLOOP-DECISION: merge the two rows, or keep both and mark the newer authoritative?\nMerging loses the older wording; keeping both costs one row. Recommend merging.')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  # The item must be answerable from itself: the escalation carries the question, not only the news that one
  # is needed.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "one escalation comment"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD")" 'merge' \
    "the escalation comment carries the worker's question"
  assert_contains "$(cat "$GH_STUB_RECORD")" '--add-label agent/needs-decision' "and marks the item as awaiting one"
}
















# The answer a person recorded has to reach the worker's package (issue #196). Without it a fresh child
# re-derives the question the answer settled: `Decision: 2` was recorded at 04:52, the same fork was asked again
# at 08:48 with its options renumbered, and the recorded `2` came to mean a different option than the one it
# answered. The item's body still says "bounds to settle", because nothing amends it — the package is where a
# settled question has to be readable.
case_run_workPackageCarriesTheRecordedDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decided)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run failed"
  package="$p/.pi/issue-loop/items/22/work-package.md"
  [ -f "$package" ] || fail "no work package was written for the decided item"
  assert_contains "$(cat "$package")" '<<<ITEM_DECISION' "the package carries a decision block"
  assert_contains "$(cat "$package")" 'recorded: 2026-10-21T04:52:39Z' "with the answer's own timestamp"
  assert_contains "$(cat "$package")" 'question: **The decision:** which bound' "and the question it answered"
  assert_contains "$(cat "$package")" 'decision: 2' "and the answer itself"
  assert_eq "1" "$(grep -c '^ITEM_DECISION$' "$package" || true)" "exactly one closing marker"
}





# A shaping verdict (capability `shaping-inbox`) writes the shaping label in the *same* call as the hold and its
# one-line accounting: one `update.sh` write, so there is no window in which the item is held and nameless to the
# queue that exists for it. The comment the same call posts opens with the verdict word, because the queue prints
# the item's own record rather than a summary of it.
case_run_aShapingVerdictWritesTheLabel() {
  # files: tools/loop/labels.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p log out status edit
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-shaping.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" too-wide 21 --reason "six capability deltas would have to land together" \
    --evidence "the item dir, the branch, the red test" 2>&1); status=$?
  assert_eq "0" "$status" "a shaping verdict writes its hold: $out"
  assert_eq "1" "$(grep -c 'issue edit' "$log" || true)" "the hold and the label are one write"
  edit=$(grep 'issue edit' "$log")
  assert_contains "$edit" "--add-label agent/needs-shaping" "the shaping label rides that write"
  assert_contains "$edit" "--add-label status/on-hold" "beside the hold it explains"
  assert_contains "$edit" "--remove-label status/open" "and replaces the state the item carried"
  assert_contains "$out" "agent/needs-shaping" "the call reports the label it wrote"
  # The first line names the verdict and states what it means for the reader: the item wants splitting, and no
  # verb in this tooling can split it.
  assert_contains "$(cat "$log")" "too-wide: the item wants splitting" "the comment's first line names the verdict"
  assert_contains "$(cat "$log")" '**The shaping:** six capability deltas' "and carries the clause that produced it"

  # The other two verdicts the profile names behave the same way, and `needs-diagnosis` keeps the decision label
  # it already wrote and takes no shaping label (#738).
  for verdict in unspecifiable not-spec-shaped; do
    : > "$log"
    run_labels "$p" "$verdict" 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
      fail "$verdict was refused"
    assert_contains "$(cat "$log")" "--add-label agent/needs-shaping" "$verdict writes the shaping label"
  done
  : > "$log"
  run_labels "$p" needs-diagnosis 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "needs-diagnosis was refused"
  assert_contains "$(cat "$log")" "--add-label agent/needs-decision" "needs-diagnosis keeps the decision label"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and writes no shaping label, which the profile does not name"
}

# A verdict the profile does not name as a shaping verdict keeps the bare hold it wrote before this capability:
# the list is the project's judgement, and `needs-target` is a hold without a reshaping in it.
case_run_aVerdictOutsideTheListWritesNoLabel() {
  # files: tools/loop/labels.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-hold.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" needs-target 21 --reason "the claim names no target" --evidence "the item dir" 2>&1); status=$?
  assert_eq "0" "$status" "a hold outside the list is still written: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "the hold is the state it wrote before"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and no shaping label is written"
  assert_not_contains "$(cat "$log")" "**The shaping:**" "nor does its comment claim a shaping statement"

  # A project that names no shaping verdict declares the list empty, and then no verdict at all writes the label
  # (capability `shaping-inbox`, D2): the list is a declaration, and the hold is still written and accounted for.
  jq '.roles.shapingVerdicts = []' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not empty the shaping list"
  : > "$log"
  out=$(run_labels "$p" too-wide 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "0" "$status" "a skip in a project with no shaping verdicts is still written: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "with its hold"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and no shaping label, because no verdict is named"

  # A profile written before this capability omits both shaping keys altogether. That is the empty declaration,
  # not a half-adapted profile: the run starts, writes its hold, and names no shaping label (task 1.3).
  jq 'del(.roles.shapingAgent, .roles.shapingVerdicts)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not drop the shaping keys"
  : > "$log"
  out=$(run_labels "$p" too-wide 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "0" "$status" "a profile that omits the keys still runs: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "and writes the hold it always wrote"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "with no shaping label"
}

# Shaping work is unbounded by nature, and the ceiling exists because unanswered *decisions* stop new work: an
# item carrying the shaping label must therefore not count against it, or a run refuses for a queue it cannot
# fill (capability `shaping-inbox`, Non-Goals).
case_run_theShapingInboxDoesNotCountAgainstTheCeiling() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prescreen.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario shaping)
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 2 2>&1); status=$?
  assert_eq "0" "$status" "five shaping items do not stop a run under a ceiling of two: $out"
  assert_not_contains "$out" "await a decision" "the ceiling counts the decision label only"
  assert_contains "$out" "nothing eligible" "the shaping items are holds, so no work is queued"
  assert_eq "0" "$(grep -c 'needs-decision' "$GH_STUB_RECORD" || true)" "and nothing is escalated for them"
}

# The profile's declaration and the run's write agree (issue #738): `roles.shapingVerdicts` is the one place that
# says which skip verdicts carry the shaping label, so the labels a `needs-diagnosis` skip leaves on the item are
# exactly the set that list implies — no more. On the base the two disagreed: the list named the verdict while the
# run's skipped arm escalates it, so the item landed in the decision queue carrying no shaping label at all, and
# nothing said the two artifacts were meant to be one answer.
case_run_aNeedsDiagnosisSkipCarriesTheLabelsTheProfileNames() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log expected adds
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: two mechanisms explain the symptom
LOOP-RED-TEST: Demo#case was never reached
LOOP-DECISION: split the item into the two mechanisms, or retire it?' 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  log=$(cat "$GH_STUB_RECORD")
  # The set is read from the profile itself, so the case asserts the two artifacts agree rather than repeating one
  # of them: the decision label the escalation always writes, the hold it records, and the shaping label only when
  # `roles.shapingVerdicts` names the verdict. The write read is the skip's own — the one that adds the hold — so
  # the `agent/in-progress` the run's pick added earlier is not counted as part of the skip.
  expected=$(jq -r --arg v needs-diagnosis '.roles
    | ([("agent/" + .decisionAgent), "status/on-hold"]
       + (if ((.shapingVerdicts // []) | index($v)) then ["agent/" + .shapingAgent] else [] end))
    | sort | join(" ")' "$p/tools/tooling.json") || fail "could not read the label set the profile names"
  adds=$(printf '%s\n' "$log" | grep 'issue edit' | grep -- '--add-label status/on-hold' \
    | grep -o -- '--add-label [a-z/-]*' | sed 's/--add-label //' | sort | paste -sd' ' -)
  assert_eq "$expected" "$adds" \
    "the item carries exactly the labels roles.shapingVerdicts names for a needs-diagnosis skip (issue #738)"
}

# A blocked verdict that carries no question of its own leaves the run one two-way choice to state — retry the item,
# or abandon it — so the queue holds something a person can answer rather than a reason nobody can act on (issues
# #225, #194). The run's own sentence is the last resort: a worker that wrote `LOOP-DECISION` is quoted instead
# (`run#aBlockedItemCarriesTheWorkersDecision`, #960).
case_run_blockedItemAsksItsOwnQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_contains "$body" 'The decision:' "the escalation carries a decision field, not only a reason"
  assert_contains "$body" 'retry' "the question names the first option"
  assert_contains "$body" 'abandon' "and the second"
}

# The run's own sentence is the fallback, not the rule: a worker that reached a fork writes it in `LOOP-DECISION`,
# and a block that ends before any review round has no reviewer to quote — so the escalation carries the worker's
# question. Measured on #894 (2026-11-17): the child's report held three options and a recommendation, the item was
# escalated with "retry the item, or abandon it", and the fork was only findable by reading the child's evidence
# directory — the state a person cannot answer, which is the defect #194/#225 closed from the other side (filed as
# #960).
case_run_aBlockedItemCarriesTheWorkersDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: blocked
LOOP-ROOT-CAUSE: the conversion is 170 sites and one child cannot finish them
LOOP-DECISION: land the writer alone and file the conversion, or chain a child per phase | recommended: land the writer' \
    'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_contains "$body" 'land the writer alone and file the conversion' \
    "the escalation carries the question the worker wrote"
  assert_not_contains "$body" 'retry the item, or abandon it' \
    "and not the run's own sentence, which is the fallback for a block that holds no question"
}

# One item the tracker will not answer for is *unknown*: not a verdict about that item, and not the end of the run.
# The pre-screen has read that rule since #231 — a candidate it cannot read is recorded as unreadable and the screen
# continues — and the run's own per-item read was the last place that turned the same unknown into a `stop_run`, so
# one unanswered read cost a run the budget it had left (measured 2026-11-06: the 480-minute run ended at 03:31Z
# with 108 minutes and 69 item slots unspent — `.pi/issue-loop/runs/2026-11-06T21:19:06Z.json`: 480 min − 372 min
# elapsed = 108 min, 80 item slots − 11 recorded = 69). The read is the seam's own (`tools/issues/lib.sh`), so what
# reaches the run is the failure the seam handed back: a refusal it passes through without retrying, or a transport
# failure it retried and reported as `tracker-unreachable`.
case_run_anUnreadableItemIsNotTheEndOfTheRun() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local p out reason note
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The run's read is the one that asks for the comments (`run.sh`, the per-item read); the pre-screen's asks for the
  # six fields alone, so this refusal reaches the read that happens once per item and leaves the screen that built
  # the queue answered.
  export GH_STUB_READ_FAIL="author,state,comments"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1)
  unset GH_STUB_READ_FAIL
  assert_eq "21" "$(jq -r '.items[0].issue // "none"' "$(state_file "$p")")" \
    "the item the tracker did not answer for is recorded rather than left unrecorded: $out"
  assert_eq "blocked" "$(jq -r '.items[0].result // "none"' "$(state_file "$p")")" \
    "recorded as a block, the result the refusal streak and the report's tallies read"
  assert_eq "unreadable" "$(jq -r '.items[0].verdict // "none"' "$(state_file "$p")")" \
    "recorded as unreadable, the word the pre-screen already writes for the same unknown"
  assert_contains "$out" "could not be read" "the console says the item was not answered for"
  assert_contains "$out" "Could not resolve" "and carries the CLI's own words, as the pre-screen's line does"
  note=$(jq -r '.items[0].note // ""' "$(state_file "$p")")
  assert_contains "$note" "Could not resolve" "and the record carries the CLI's own words"
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  assert_not_contains "$reason" "could not read" "the run does not end on that one item"
  assert_eq "item cap reached (1/1)" "$reason" \
    "it ends on its own bound instead, having spent the slot on the item it could not read"
}

# A falsification is the one skip whose finding is not a question: the run holds the number that settles the
# item, so closing it as mis-diagnosed is the same two artifacts a fix closure posts (openspec change
# `falsified-items-close-in-the-loop`).
case_run_falsifiedSkipClosesWithItsMeasurement() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # a falsification leaves the tree at the base\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "item cap reached (1/1)" "$(jq -r '.run.stop.reason // "-"' "$(state_file "$p")")" \
    "the run worked its one item and stopped on the cap"
  assert_eq "falsified" "$(jq -r '.items[0].result // "none"' "$(state_file "$p")")" \
    "the item is recorded apart from a fix and from a skip: $(jq -c '.items' "$(state_file "$p")")"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure happened"
  assert_contains "$log" "issue close" "the item is closed"
  assert_contains "$log" "12-17 ms" "the closure carries the measurement"
  assert_contains "$log" "mis-diagnosed" "and names the reason: the named cause does not hold"
  assert_not_contains "$log" "--add-label agent/needs-decision" "no decision label is written"
  # A falsification reports no gate line, so the run starts no tail child (issue #744): the item's one measurement is
  # the whole of its work, and a second child would have an archive to write that this item never made.
  assert_eq "0" "$(grep -c '^prompt: worker-tail-prompt.md' "$PI_STUB_LOG" || true)" \
    "a report with no gate line starts no tail child"
}

# Without the number the claim is a question again: two of the three halves is an escalation, not a finding.
case_run_falsificationWithoutAMeasurementIsEscalated() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf '%s\n' "$STUB_FALSIFIED_REPORT" | grep -v '^LOOP-MEASURED:')" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # nothing was changed\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "without a measurement it is a skip"
  assert_contains "$log" "--add-label agent/needs-decision" "and it is escalated"
  assert_contains "$log" "--add-label status/on-hold" "with the state that holds it"
  assert_not_contains "$log" "issue close" "nothing is closed"
}

# Closure disabled: the evidence is posted and the item stays open — the run does not reopen the question it
# already answered.
case_run_mayCloseNoKeepsAFalsificationOpen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # a falsification leaves the tree at the base\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --may-close no 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "falsified" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the finding is recorded"
  assert_eq "skipped" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure is left to a person"
  assert_contains "$log" "issue comment" "the evidence is still posted"
  assert_not_contains "$log" "issue close" "the item stays open"
  assert_not_contains "$log" "status/retired" "no settled state is written"
  assert_not_contains "$log" "--add-label agent/needs-decision" "no decision label is written"
}

# A falsification is a claim about an unchanged tree. The review round may run a corrective worker that commits,
# so the claim is read again after the review: a falsified item whose tree moved is a change, and closing it as
# mis-diagnosed would close on evidence nobody reviewed.
case_run_falsificationWithAChangedTreeIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'BLOCKING: the measurement does not cover the blamed mechanism
LOOP-BLOCKING: 1
VERDICT: FAIL'
  # the round-2 worker commits; the round-2 reviewer then accepts, so the only thing that changed between the
  # claim and the closure is the tree
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker-prompt-round2.md)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the fix\n' > demo-fix.txt
    ;;
  reviewer-prompt-2.md)
    printf 'VERDICT: PASS\n' > "$PI_STUB_REPORT_REVIEWER"
    ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a falsification whose tree moved is blocked, not closed"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "the tree moved during its review" \
    "and the note names what contradicted the claim"
  assert_not_contains "$log" "issue close" "nothing is closed"
  assert_contains "$log" "--add-label agent/needs-decision" "the item is escalated instead"
}

# ----------------------------------------------------------------------------- cases: run

case_run_preflightRefusalStopsBeforeAnyWork() {
  # files: tools/issues/tests/fixtures/scenarios/outsider/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR="$LOOP_ISSUE_FIXTURES/scenarios/outsider"
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "3" "$status" "an unauthorised identity stops the run"
  assert_contains "$out" "not authorised" "the stop names the reason"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created before the identity was checked"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "no label was written"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}

# A run whose project tree is not checked out on the base branch cannot land anything: the landing step merges
# into that tree (`worktree.sh` merge-item, and adopt-item from the pre-screen), and nothing there verifies it. The
# run is refused before the pre-screen is paid for, and the reason and the remedy are on the record — the two
# alternatives were measured: refusing at the merge spends an item's whole budget, and a checkout that merely
# fast-forwards to the item's branch closes the item with its fix never on the base (issue #301's review,
# 2026-10-24).
case_run_aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  git -C "$p" switch -c fix/issue-44-a-feature-branch >/dev/null 2>&1 ||
    fail "could not create the feature branch"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose checkout is not the base branch is refused"
  assert_contains "$out" "fix/issue-44-a-feature-branch" "the refusal names the branch the tree is on"
  assert_contains "$out" "git -C $p switch main" "and the remedy, as a command"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "not the base branch main" "the reason is recorded, so the report can say why"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "the pre-screen was not paid for"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  return 0
}

# The start-time pre-flight reads the checkout this tree holds (issue #301) and the dirt in the kept worktree, and not
# the uncommitted work in the tree the landing step merges into — which only `worktree.sh`'s `merge-item` and
# `adopt-item` read, at the end of an item's life. Measured over this loop's archive (#798): four items were recorded
# `unmergeable` for exactly that reason (#668, #675, #769, #782), the last of them for the two files a person had left
# in the tree, so one dirty pair cost a run and two items before any refusal was read. The refusal is the pre-flight's
# and not a cleanup: the run's own leftovers are already kept as the item's own patch, and what is left in this tree
# may be an edit its owner made while no run was live — which is why `--reset-worktree` is not offered here.
case_run_aDirtyProjectTreeIsRefusedBeforeThePreScreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  printf 'wip\n' > "$p/tools/wip-notes.txt"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose project tree carries uncommitted work is refused"
  assert_contains "$out" "tools/wip-notes.txt" "the refusal names the path its tree carries"
  assert_contains "$out" "the run cannot tell its own leftover" "and says what it may not decide, so nothing is discarded"
  assert_not_contains "$out" "loop: pre-screen ·" "the pre-screen was not paid for"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "tools/wip-notes.txt" "the reason records the path, so a later reader has it"
  assert_contains "$out" "$reason" "and the printed report names it too"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "no queue was built"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "no label was written — no adoption was attempted and nothing was escalated"
  [ -f "$p/tools/wip-notes.txt" ] || fail "the refusal discarded the file it found"
  return 0
}

case_run_decisionCapRefusesToStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "5" "$status" "the decision cap refuses to start"
  assert_contains "$out" "await a decision" "the refusal names the condition"
  assert_contains "$out" "#41" "the open decisions are printed"
  assert_contains "$out" "#43" "all of them are printed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}

# The cap counts the questions a person can answer, and only those (#745). An item whose owner removed
# `agent/eligible` is parked: the pre-screen never offers it, so no run may answer it, and it must not spend a
# slot of the cap that stops work on the items a person can answer. Measured 2026-11-02 on the live tracker —
# 13 items carried the decision label, 9 of them were candidates, and the recorded cap of 10 refused every run.
case_run_decisionCapCountsOnlyCandidates() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario parked-decisions)
  stub_success "$d"

  # The candidates alone reach a cap of two: the run refuses, names the count it compared, and prints the
  # candidates — never the parked decision, which nobody can answer.
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 2 2>&1); status=$?
  assert_eq "5" "$status" "two candidate decisions reach a cap of two"
  assert_contains "$out" "2 of the 3 item(s) that await a decision are candidates" \
    "the refusal names both counts, so the count it compared is visible"
  assert_contains "$out" "#41" "the candidate decisions are printed"
  assert_contains "$out" "#42" "both of them"
  assert_not_contains "$out" "#45" "the parked decision is not printed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"

  # The parked decision carries the label but is no candidate: three items are labelled, two are questions. A cap
  # of three is therefore free, and the run works the one item that asks nothing instead of refusing (#745).
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "0" "$status" "a parked decision does not stop a run whose candidates are below the cap: $out"
  assert_not_contains "$out" "refusing to start" "and nothing is refused"
  assert_eq "46" "$(jq -r '.items[0].issue' "$(state_file "$p")")" "the eligible item is the one worked"
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "and it is the only item the run spent"
}

# The cap that refuses a run is a refusal, and a refusal records why the run ended: this arm printed its two
# counts and the candidates and then left through a bare `exit`, so `run.stop` stayed empty and `report.sh` read
# the state as a process that was killed — "budget left unknown: … it was killed and recorded no stop" — once
# the pid was gone. The pre-screen arm was repaired the same way (#227); this is the arm that was left behind
# (#787). The reason carries the two counts the refusal compared and the decisions it printed, because the
# record is the only thing a later reader of a refusal has.
case_run_theDecisionCapRecordsItsStopReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "5" "$status" "three candidate decisions reach a cap of three"
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "3 of the 3 item(s) that await a decision are candidates, and the cap is 3" \
    "the refusal is the run's stop reason, naming both counts it compared: $out"
  assert_contains "$reason" "#41" "and one of the decisions it printed"
  assert_contains "$reason" "#43" "all of them"
  assert_contains "$out" "stop: the decision cap refuses the start" "the end is announced as the run's own stop"

  # What a later reader has is the record, read after this run's process is gone: a state whose `run.stop` is
  # empty is the shape of a crash, so the report prints the refusal it now holds and neither of those sentences.
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "stop: the decision cap refuses the start" "the report prints the recorded refusal"
  assert_not_contains "$out" "recorded no stop" "not the shape of a run that recorded nothing"
  assert_not_contains "$out" "it was killed" "and not the sentence a killed process leaves"
}

# A run that ends because the pre-screen could not reach a verdict records that reason. Before 2026-10-27 the `*)`
# arm of the pre-screen verdict was a bare `exit "$prescreen_status"`: the lock came off through the EXIT trap while
# `run.stop` stayed empty, so the state file then read "the run that wrote this state is gone — its process is not
# running and it recorded no reason", which is the shape of a crash rather than of a refusal.
case_run_aFailedPreScreenRecordsItsStopReason() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prescreen.sh tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local d p out status reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_success "$d"
  export GH_STUB_READ_FAIL="gh issue view"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  unset GH_STUB_READ_FAIL
  assert_eq "2" "$status" "an unanswered tracker ends the run"
  assert_contains "$out" "stop: the pre-screen ended with exit 2" "the end is announced as itself"
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  assert_contains "$reason" "pre-screen" "and the state keeps the reason: $reason"
  assert_contains "$reason" "no work was started" "naming what the exit did not do"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although no item was picked"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}

# A repository whose `core.bare` is true is not a work tree. `git status` still answers, so the run looks healthy
# and lands nothing: every merge, fast-forward and commit in it is refused, and the run reports a merge it could
# not take (issue #241, measured 2026-10-21: five refused fast-forwards in the project tree, `core.bare` → `true`,
# `rev-parse --is-inside-work-tree` → `false`). The run refuses before it writes, and says what repairs it.
case_run_refusesARepositoryThatIsNotAWorkTree() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  git -C "$p" config core.bare true || fail "this case could not put the fixture's repository into the state it tests"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  git -C "$p" config core.bare false
  assert_eq "5" "$status" "a repository that is not a work tree refuses the run: $out"
  assert_contains "$out" "core.bare=true" "the refusal names the setting behind it"
  assert_contains "$out" "git config core.bare false" "and the one command that repairs it"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
































case_run_oneItemOrderIsFixed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompts
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompts=$(grep '^prompt:' "$PI_STUB_LOG" | awk '{print $2}')
  # One item is three processes since issue #744: the gate child, the tail child the run starts from its gate line,
  # and the reviewer of the change they produced — in that order.
  assert_eq "3" "$(printf '%s\n' "$prompts" | grep -c .)" "one item starts exactly three processes"
  assert_eq "worker-prompt.md worker-tail-prompt.md reviewer-prompt-1.md" "$(printf '%s' "$prompts" | paste -sd' ' -)" \
    "the gate child runs first, the tail second and the reviewer third"
  # the child is given a prompt file and nothing else: no tracker credential, no token, no label. The adapter
  # a project names in `LOOP_AGENT_CMD` legitimately adds its own flags (the output mode it selects), so the
  # assertion is on where the prompt sits and on what must be absent — not on a word count a wrapper changes.
  first_argv=$(sed -n 's/^argv://p' "$PI_STUB_LOG" | head -1)
  assert_eq "$p/.pi/issue-loop/items/21/worker-prompt.md" "$(printf '%s' "$first_argv" | awk '{print $NF}')" \
    "the prompt file is the child's last argument, and nothing follows it"
  assert_not_contains "$first_argv" "GH_TOKEN" "no tracker credential reaches the child"
  assert_not_contains "$first_argv" "label" "no label-writing argument reaches the child"
}

case_run_childClaimWithoutCommitIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # a child that reports success and produces nothing: the wrapper must not close the item
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "the item was recorded"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a claim without a commit is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "base commit" "the reason names what was missing"
  # …and a record that carries no outside-write reading keeps the sentence as it is (issue #983): the clause the
  # sibling case `run#anEmptyTreeWithAnOutsideWriteNamesThePaths` reads is a qualification, not a replacement, and a
  # child that wrote nowhere else must not be told its work is in the caller's tree.
  assert_not_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "caller's tree" \
    "a child that wrote nothing outside its tree carries no claim about the caller's tree"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item was not closed"
}

# The same claim read where the run can still refuse what follows it (issue #797). The outcome block's arm names an empty
# tree and stays there as the invariant, but it is the *last* thing the run reads: eight records over the archive (seven
# issues, #91 twice) were recorded `blocked` on it, and every one of them learned it after the item's most expensive phase
# had been paid — a gate phase is 20–22 min of a 40–50 min item (measured 2026-11-06, `runs/2026-11-06T11:44:21Z.json`).
# With the gate deferred to a child of its own (issue #758) the run holds the child's answer and the tree *before* that
# child starts, so an answer that claims a change beside a tree still at the base is refused there: no reviewer, no gate
# child, no tail, and the item blocked on the reason that arm writes anyway.
case_run_anEmptyTreeIsRefusedBeforeTheGateChild() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out prompts item state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child answers the shape a deferred gate is read from — the diff marker and no verdict — and leaves the
  # tree exactly as it found it, which is the whole of what a child that committed nothing leaves behind.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child claims the change and leaves the tree exactly as it found it\n' \
    > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  state=$(state_file "$p")
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  # The item is recorded at all: a run that ends on its own stop writes none, and that is a different fault (the arm
  # `run#aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault` owns) — so it is named here with the run's own last words.
  assert_eq "1" "$(jq -r '.items | length' "$state")" \
    "the item is recorded — the run said: $(printf '%s' "$out" | grep '^stop:' | tail -1)"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "a claim with nothing committed is blocked"
  assert_contains "$(jq -r '.items[0].note' "$state")" \
    "reported success but the tree is still at the base commit — nothing was committed" \
    "and the reason is the one the outcome block's arm already writes"
  # …and the block names the class of the arm that stopped it (issue #865): `stopReason` was `null` on 108 of the
  # archive's 127 blocked items and the table's `stop` column printed `-` for each, so "items blocked at a bound"
  # counted 6 of 127 and a reader could not tell a tree that committed nothing from an escalation or a broken child.
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "the block names the class of the arm that stopped it, not a null mechanism"
  # …and it is stated as the item's block, not as the run's own stop: a child that answered the diff marker read the
  # item, so nothing here is "no part of it was read".
  assert_not_contains "$out" "could not start" "the answer is not read as a child that never started"
  # One child and no more: the reviewer and the gate child the split would start, and the tail the gate's own line would
  # start, are exactly what the reading refuses.
  prompts=$(grep '^prompt:' "$PI_STUB_LOG" | awk '{print $2}')
  assert_eq "worker-prompt.md" "$(printf '%s' "$prompts")" "the change child is the only child the run starts"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "empty-tree")] | length' "$state")" \
    "the reading that ended the item is recorded as a step of its own"
  assert_contains "$(jq -r '[.steps[] | select(.name == "empty-tree") | .note] | join(" | ")' "$state")" \
    "before any gate child" "and the step says the item ended at that reading"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "pre-gate-review" or .name == "worker-gate" or .name == "worker-tail")] | length' "$state")" \
    "no round, no gate child and no tail is started for a tree there is nothing to read, run a gate on or archive"
  [ ! -e "$item/worker-gate-report.md" ] || fail "a gate child ran for a tree at the base"
  [ ! -e "$item/worker-tail-report.md" ] || fail "a tail ran for a tree at the base"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item was not closed"
}

case_run_blockedItemIsEscalatedWithItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # a child that reports success and commits nothing: the run blocks the item for a reason that is not a
  # failed review, and the reason must reach the tracker in the same pass — the state that holds it is
  # rewritten wholesale by the next run (issue #174)
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is blocked"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "a blocked item is marked as awaiting a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the block's reason is named in one comment"
  assert_contains "$log" "base commit" "the comment carries the reason the run blocked it"
  assert_contains "$log" "fix/issue-21-" "and the branch that carries the attempt"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel // ""' "$(state_file "$p")")" \
    "the run records the label its own escalation wrote"
}

# The block's two tracker writes are the only thing that makes a blocked item found again, and both were
# swallowed: measured 2026-10-23T11:38Z, item #260 of a real run ended `blocked` with `escalatedLabel: ""` while
# its six neighbours carried `agent/needs-decision` and no comment at all was posted — the run's own account and
# the tracker diverged silently, and the decision cap never counted it (issue #279). A write that failed is a fact
# of the run, so the run records it with the item and its report names the item nobody can find on the tracker.
case_run_aFailedEscalationWriteIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  # The escalation's own label write fails the way a socket does, on every attempt. `pick` adds the in-progress
  # mark and the unpick removes it, so the decision label is the only write this names — the one the block needs
  # most, because an item with no decision label is an item no reader of the tracker knows a question about.
  export GH_STUB_TRANSIENT_FAIL="--add-label agent/needs-decision"
  export GH_STUB_TRANSIENT_TIMES=99
  export GH_STUB_TRANSIENT_STATE="$d/transient-count"
  export ISSUES_GH_RETRY_DELAYS="0 0 0"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  unset GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
  state=$(state_file "$p")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "the item is still recorded blocked"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" "the run claims no label it did not write"
  assert_eq "escalate" "$(jq -r '(.items[0].labelFailures // []) | join(" ")' "$state")" \
    "the write the tracker refused is recorded with the item"
  assert_contains "$out" "set #21's tracker state by hand" "the report names the item whose escalation was not written"
  assert_contains "$out" "could not write escalate" "and says which write the tracker refused"
}

# The other half of the same block: the escalation lands and the in-progress mark cannot be taken off, so the
# tracker shows an item being worked while nothing holds it. The run clears its own `in_progress` variable on that
# path, so no later step retries the write — the record is what a person acts on (issue #279).
case_run_aFailedUnpickIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  # Only the write that takes the mark off fails: `pick` adds the label in another call, so the item is worked
  # and marked exactly as usual before this write is refused.
  export GH_STUB_TRANSIENT_FAIL="--remove-label agent/in-progress"
  export GH_STUB_TRANSIENT_TIMES=99
  export GH_STUB_TRANSIENT_STATE="$d/transient-count"
  export ISSUES_GH_RETRY_DELAYS="0 0 0"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  unset GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
  state=$(state_file "$p")
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "the escalation itself was written"
  assert_eq "unpick" "$(jq -r '(.items[0].labelFailures // []) | join(" ")' "$state")" \
    "the write the tracker refused is recorded with the item"
  assert_contains "$out" "set #21's tracker state by hand" "the report names the item whose mark was not cleared"
  assert_contains "$out" "could not write unpick" "and says which write the tracker refused"
}

case_run_childStartsInTheProjectRoot() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p logs prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  logs=$(grep '^cwd:' "$PI_STUB_LOG" || true)
  [ -n "$logs" ] || fail "no child invocation was recorded"
  # Both children were started in the project, not in the worktree: a fresh process resolves the project's
  # own policy at the directory it is started in, and the worktree lies inside that directory.
  assert_eq "" "$(printf '%s\n' "$logs" | grep -vxF "cwd: $p" || true)" \
    "every child was started in the project root"
  # …and the tree it is told to change is the worktree, by path, which is what keeps the work off the
  # project's own tree.
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "$p/.pi/worktrees/loop" "the worker prompt names its change root"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  assert_contains "$(cat "$prompt")" "$p/.pi/worktrees/loop" "the reviewer prompt names its change root"
}

case_run_childReportsWhileItWaits() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A child that says nothing while it works is the normal case, not the exception: print mode writes only the
  # final assistant text, so `pick #N` used to be followed by silence for the whole item and a working child
  # was indistinguishable from a hung one. The wait itself therefore has to report.
  #
  # A child that is merely *slow* proves it, and a blocked one does not: the first version of this case held the
  # stub on a fifo, and whenever a suite was killed before the case released the writer, the stub and the run it
  # blocked outlived the suite and held the caller's stdout open — the suite then hung instead of reporting
  # (measured 2026-10-20: four orphaned runs in one worktree, and a suite stalled at this case twice). A sleep
  # needs no second process to rendezvous with.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\nsleep 3\n' > "$d/slow-child.sh"
  out=$(PI_STUB_ACTION="$d/slow-child.sh" LOOP_PROGRESS_SECONDS=1 \
    run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  # The child worked for seconds and printed nothing until it exited: every line below is the run's own.
  assert_contains "$out" "loop: worker-prompt started" "the wait is announced when the child starts"
  assert_contains "$out" "loop: worker-prompt running" "the wait reports while the child cannot"
  assert_contains "$out" "changed file(s)" "what it reports is read from the worktree"
  assert_contains "$out" "loop: worker-prompt finished in" "and the end is reported"
  assert_contains "$out" "exit 0" "with the child's own exit status"
}

# The wait's granularity, not the child's speed (issue #259): the poll that watches for the child's completion record
# slept a whole second, and the heartbeat subshell the wait is joined through slept one as well, so a child that
# answered at once still cost the run 1–2 s of pure sleep — and one run case drives up to three children. Measured
# 2026-10-22 on the item: a copy of the engine whose `sleep 1` became `sleep 0.05` ran
# `run#recordsAFailedReviewOnTheBranch` in 9 s instead of 15 s, i.e. 40 % of that case was the sleep.
case_run_theWaitEndsWhenTheChildDoes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p stamp t0 t1 ms exit_line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The worker answers at once, and the 0.15 s floor is what makes the reading about the wait: without it a stub that
  # lost the race against the parent's first `[ -e ]` would let a one-second poll pass.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 0.15 ;; esac'
  # Every console line is stamped as it arrives: the transcript carries no clock, and timing the whole item would mix
  # the wait's sleep with the engine's own work — the item's bound is the sleep, not the work.
  stamp="$d/stamped.log"
  {
    while IFS= read -r line; do
      printf '%s\t%s\n' "$(date +%s%N)" "$line"
    done < <( run_loop "$p" --items 1 --minutes 90 --review off 2>&1; printf 'RUN-EXIT %s\n' "$?" )
  } > "$stamp"
  exit_line=$(sed -n 's/^[0-9]*\tRUN-EXIT \(.*\)$/\1/p' "$stamp")
  assert_eq "0" "$exit_line" "the run itself finished cleanly (its console is in $stamp)"
  read -r t0 t1 < <(awk -F'\t' '
    /loop: worker-prompt started/ { if (s == "") s = $1 }
    /loop: worker-prompt finished in/ { e = $1 }
    END { print s + 0, e + 0 }' "$stamp")
  [ "$t0" -gt 0 ] && [ "$t1" -gt "$t0" ] ||
    fail "the wait's start and its end were not both announced (console in $stamp)"
  ms=$(( (t1 - t0) / 1000000 ))
  # 900 ms is the bound the wait must stay inside and not the child's own 150 ms: the second the wait may not spend
  # is what this case is about, and the margin on either side is the difference between a fraction of a second and a
  # whole one.
  [ "$ms" -lt 900 ] || fail "the run took ${ms} ms to notice a worker that answered in 150 ms: the wait's granularity is not below a second (issue #259; console in $stamp)"
  printf 'the wait for a 150 ms child cost %s ms\n' "$ms"
}

# The heartbeat counts elapsed seconds, not wake-ups (issue #259): lowering the poll's granularity without this would
# have made `LOOP_PROGRESS_SECONDS` mean "this many looks" — a line every 1.5 s for a configured 30 once the poll was
# 0.05 s — so the interval is read as seconds lived and the case pins that it still prints one line per interval.
case_run_theProgressLineKeepsItsInterval() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out n
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 4 ;; esac'
  out=$(LOOP_PROGRESS_SECONDS=2 run_loop "$p" --items 1 --minutes 90 --review off 2>&1) \
    || fail "the run itself failed"
  n=$(printf '%s\n' "$out" | grep -c '^loop: worker-prompt running' || true)
  # A band and not a number: where in the second the child starts decides whether the line at its own last interval
  # is still printed, and the heartbeat's wake can land either side of it. One line per look would be dozens.
  [ "$n" -ge 1 ] && [ "$n" -le 3 ] ||
    fail "the progress line does not keep the configured 2 s interval: ${n} running line(s) for a 4 s child — $out"
  printf '%s running line(s) for a 4 s child at a 2 s interval\n' "$n"
}

# The console named neither the pre-screen nor any view into the run: measured 2026-10-20, the pre-screen of the
# real backlog is a 53 s call (`tools/loop/prescreen.sh --dry-run --json`, 84 records over 188 items) that reached
# the terminal only after it returned, two runs of that day were interrupted by hand inside that window, and
# nothing on the console said where a person could look meanwhile (issue #191). The header therefore names the
# step that follows it, the state directory, and the command that shows what the run is doing.
case_run_headerNamesTheLiveView() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1) || fail "the run itself failed"
  assert_contains "$out" "state.sh show" "the header names the command that shows the run's progress"
  assert_contains "$out" ".pi/issue-loop" "the header names the state directory"
  assert_contains "$out" "pre-screen" "the header names the step that runs next"
  assert_contains "$out" "not instant" "and says that step does not return at once"
}

# The pre-screen's own text has to reach the terminal *while* the call runs and not after it returns, and the
# same bytes have to stay where a path can read them afterwards. Both halves are measured against a stand-in
# *pre-screen* — one line, a 3 s hold, a second line — because that shape is the only one that separates
# streaming from capture-and-replay: the console must carry the first line while the stand-in holds and must not
# carry the second, and the kept text must carry both once the run is over (issue #191). Holding the issue
# listing instead left the run's own phase line as the only mid-flight evidence, which a capture-and-replay would
# also print.
#
# The reading *waits* for that first line instead of taking it at an instant fixed before the run can have
# reached it (issue #287, measured 2026-10-24): the run compiles the issue tooling's Java core, writes its state
# and counts the open decisions before it calls the pre-screen — the compile alone is 4.1 s on a cold host, and
# the phase line lands 0.628–0.760 s in even when it is warm — so the `sleep 1.5` this case used to sample at read
# an empty console when the case ran alone and, on a loaded host, a console holding only the header. Both readings
# reported the host's own start-up cost as a red case, on an engine that had printed the line. The wait has a
# bound of its own (30 s), so a phase whose text never reaches the console still fails here — the mutation
# record `34.1` is what keeps that half honest — and so does one that is replayed after the call returns,
# because the moment the first line is read then already carries the line the stand-in had not printed yet (that
# shape is exercised by a hand probe rather than by a record, because the harness's one-line substitution cannot
# restructure the pipeline into a capture; the probe's reading is kept as `replay-probe.log` beside this
# change's evidence).
case_run_prescreenAnnouncesItselfBeforeItReturns() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p log pid out tools p2 rc
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The copy is of the whole `tools` tree, not of `tools/loop`: `lib.sh` sources `../issues/lib.sh`, and an
  # engine beside no tooling dies in its own first line instead of reaching the pre-screen.
  tools="$d/tools"
  cp -r "$(dirname "$LOOP_ENGINE")" "$tools"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'printf "pre-screen: first record\\n"\n'
    printf 'sleep 3\n'
    printf 'printf "pre-screen: second record\\n"\n'
  } > "$tools/loop/prescreen.sh"
  log="$d/console.log"
  ( LOOP_ENGINE="$tools/loop" run_loop "$p" --items 1 --minutes 90 --review off ) > "$log" 2>&1 &
  pid=$!
  # Wait for the stand-in's own first line: it is printed after the phase line the run writes before the call and
  # while the call still runs, so it is the earliest a reader can tell streamed from replayed — and waiting for it
  # is independent of how long the run's own start-up took (the comment above).
  out=""
  for _ in $(seq 600); do
    out=$(cat "$log")
    case "$out" in *'pre-screen: first record'*) break ;; esac
    sleep 0.05
  done
  assert_contains "$out" "loop: pre-screen" "the phase is announced on the console"
  assert_contains "$out" "started" "as started, while the pre-screen is still running"
  assert_matches "$out" '^loop: pre-screen · [0-9]+(m[0-9]{2})?s · started — .*prescreen\.log$' \
    "and its start line names the file that keeps the text"
  assert_contains "$out" "pre-screen: first record" \
    "the pre-screen's own first line reaches the console while the call runs"
  assert_not_contains "$out" "pre-screen: second record" \
    "and the line it has not printed yet does not: the text is streamed, not replayed"
  wait "$pid" || fail "the run itself failed"
  out=$(cat "$log")
  assert_contains "$out" "pre-screen: second record" "the rest of it reaches the console too"
  assert_contains "$out" "finished" "and the end of the phase is printed with it"
  # The kept bytes: a path that reads the state directory afterwards sees what the terminal saw.
  assert_contains "$(cat "$(dirname "$(state_file "$p")")/prescreen.log")" "pre-screen: first record" \
    "the pre-screen's text is kept in the state directory"
  assert_contains "$(cat "$(dirname "$(state_file "$p")")/prescreen.log")" "pre-screen: second record" \
    "the whole of it, not only its first line"
  # The status the run decides on is the pre-screen's own and not the stream's: a stand-in pre-screen that fails
  # with 7 has to leave the run with 7 too, which is what `pipefail` on the pipeline buys. Without it the pipeline
  # would report the `tee`'s 0 and the run would walk past a pre-screen that never answered.
  p2=$(new_project)
  printf '#!/usr/bin/env bash\nprintf "pre-screen: a stand-in that fails\\n"\nexit 7\n' > "$tools/loop/prescreen.sh"
  out=$( LOOP_ENGINE="$tools/loop" run_loop "$p2" --items 1 --minutes 90 --review off 2>&1 )
  rc=$?
  assert_eq "7" "$rc" "the run's exit status is the pre-screen's, not the stream's"
}

# Silence never exceeds a bounded interval, and outside a child the run's own boundaries are what bound it: the
# run prints one line where the pre-screen starts and ends, where the worktree comes ready, where the item is
# picked, where the gate's evidence is read and where the item's work is committed (issue #191). One format
# with an elapsed field, one line per crossing, and terminal output only — a line that leaked into the state
# file or into the report would make a heartbeated run a different run from a quiet one.
case_run_everyPhaseBoundaryIsPrinted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out sf report
  d=$(scratch); p=$(new_project)
  out=$(run_one_item "$p" "$d" --review off 2>&1) || fail "the run failed"
  assert_line_count "$out" '^loop: pre-screen · [0-9]+(m[0-9]{2})?s · ' 2 "the pre-screen is announced and reported"
  assert_line_count "$out" '^loop: worktree · [0-9]+(m[0-9]{2})?s · ' 1 "the worktree coming ready"
  assert_line_count "$out" '^loop: item · [0-9]+(m[0-9]{2})?s · ' 1 "the item being picked"
  # The item's line is the live view the item was filed for, so its second half is asserted as well: the phase and
  # the elapsed field alone stay green if the report path is dropped from `run.sh:728`, and the one artifact an
  # operator is told to tail while the item is worked stops being named (issue #191, review round 2, mutation
  # 34.5).
  assert_matches "$out" '^loop: item · [0-9]+(m[0-9]{2})?s · picked #[0-9]+ — its report is written to .*/worker-report\.md$' \
    "the item's line names the report a person can read while the item is worked"
  assert_line_count "$out" '^loop: gate · [0-9]+(m[0-9]{2})?s · ' 1 "the gate's evidence being read"
  assert_line_count "$out" '^loop: commit · [0-9]+(m[0-9]{2})?s · ' 1 "the item's work being committed"
  sf=$(state_file "$p")
  assert_not_contains "$(cat "$sf")" "loop: " "no progress line is written to the state file"
  report=$(run_report "$p")
  assert_not_contains "$report" "loop: " "and none is carried into the report's text"
}

# A child that never returns used to be waited for with no bound at all: the run's deadline is consulted
# between items, so a hung gate could spend the whole budget inside one `wait` (measured 2026-10-19: item
# #126's worker phase ran 83 min that way, issue #203). The bound the run gives it is not one constant for every
# item (issue #663): an item owes a red gate round and a green one, and one gate round of a `tools/loop/**` item
# measured 971 s over 23 suites on 2026-10-26 — 957 s + 233 s + 972 s of gate and 542 s of phases, i.e. 2 704 s
# against the 2 700 s constant, so the child was ended 8 s after its green `gate-summary.xml` was written. #664
# and #666 ended the same way. The case holds both halves: what the profile records is not below that
# measurement, and the run gives the child what the gate owes rather than the floor — three dry runs, because the
# bound is printed in the header before anything is started.
case_run_theChildCapIsNeverBelowWhatOneItemsGateOwes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out cap owes
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  [ -n "$owes" ] ||
    fail "the profile records no LOOP_ITEM_GATE_SECONDS: what one item's gate owes is not a recorded number, so the child's bound cannot follow it"
  case "$owes" in ''|*[!0-9]*) fail "LOOP_ITEM_GATE_SECONDS is not a number: $owes" ;; esac
  # The measurement the number is derived from, as one floor: two gate rounds (957 s red + 972 s green), one
  # focused falsification suite (233 s) and the phases beside them (542 s).
  [ "$owes" -ge 2704 ] ||
    fail "LOOP_ITEM_GATE_SECONDS=$owes is below the 2704 s one item measured on 2026-10-26: the profile would record a bound its own item outlives"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1) || fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  [ -n "$cap" ] || fail "the run's header names no child-max-seconds: $out"
  [ "$cap" -ge "$owes" ] ||
    fail "the child's bound ($cap s) is below what one item's gate owes ($owes s): a child ended inside its own item's cost is a green change the run pays for and discards"
  # …and the bound follows the gate rather than the floor, which is the half a single constant cannot answer: a
  # one-minute floor under an hour of gate gives the child the hour.
  conf="$d/follows.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=60/' \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=3600/' "$LOOP_CONF" > "$conf"
  p=$(new_project)
  out=$( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1 ) ||
    fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  assert_eq "3600" "$cap" "the child is given what the gate owes, not the floor under it"
  # …and a project that records no gate cost keeps its floor, so the derivation invents no bound for a tree whose
  # gate costs nothing.
  conf="$d/floor.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=1200/' \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=/' "$LOOP_CONF" > "$conf"
  p=$(new_project)
  out=$( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1 ) ||
    fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  assert_eq "1200" "$cap" "a profile with no gate cost keeps the floor a child may run"
}


# A child that never returns used to be waited for with no bound at all: the run's deadline is consulted
# between items, so a hung gate could spend the whole budget inside one `wait` (measured 2026-10-19: item
# #126's worker phase ran 83 min that way, and its retry died inside the same module that had taken 30 min).
# The cap is a recorded value; the run ends the child and everything the child started, the transcript carries
# the one line that says so, and the item is recorded with that transcript instead of spending the run's clock
# (issue #203). The result is `cut`, not `blocked` (issue #790): the cap is a bound the run enforces on its own
# child, so what it leaves is a phase the next run resumes rather than a finding about the item.
case_run_childOutlastingTheWallClockIsCut() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The recorded default is 45 min, which no case can wait for: the same seam the other cases use for the
  # configuration (`LOOP_CONF`) carries a two-second cap here.
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: with no cap the run is still there after the bound this
  # case gives it, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life (`exec 8<>`), so releasing a child never blocks and
  # never leaves a writer behind: the stub opens the fifo for reading, this descriptor opens against it. The open is
  # read-write on purpose (issue #774): a write-only open waits for the reader, and when the run has already ended
  # the child there is no reader left to arrive, so the case would wait on the harness's bound instead of failing.
  exec 8<> "$fifo"
  # The bound on this case, not on the run (issue #308): the run is supposed to end itself inside a second or two,
  # but the host need not be free — 60 s is a wide margin, and the failing reading is a host's slowness reported as
  # a defect in the engine.
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The tree before the fix only reaches this line, and the diagnosis has to clean up after itself: the run's
    # own group dies here, and the line the fifo never got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait is reported as finished, not abandoned"
  assert_contains "$out" "exit 124" "with the timeout's own status, distinct from a child's failure"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the report carries the one machine-readable line that says the child was ended"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child was ended is recorded cut, not blocked"
  assert_eq "cut" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "and its verdict is the cut too, which is what a reader counts"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "exceeded 2 s" \
    "and the reason on the item names the cap that ended it"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
  # The item's own wall-clock cap is not the run's deadline (issue #674): the cap ended a child whose item was
  # started and worked. It is still a bound the run enforces, and not a finding about the item (issues #786,
  # #790): the item's tree was left mid-phase, its work is kept beside it and its branch is still at the base, so
  # the next run resumes it — the record says `cut`, carrying `bound` as the mechanism that cut it, writes no
  # decision label and spends no decision slot, and the report names it on the run's own bound line rather than in
  # the block tally. Measured 2026-11-05: six of one day's eight blocks were bound cuts (three of them this clock,
  # #781, #744, #740), and five of six runs stopped on that pair.
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "an item its own child's wall-clock cap ended records the bound as its mechanism"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "left for the next run rather than asked about" \
    "and says the attempt is the next run's to resume"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$(state_file "$p")")" \
    "and is not escalated as a decision, because a bound asks nobody a question"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for a cap-ended item"
}

# The child cap is not the only clock a child can outlive (issue #227): the run's deadline is consulted between
# items, so a child started before it holds the run past the budget it was given. Measured 2026-10-20: of fifteen
# stuck runs eleven were past their own `--minutes 90`, the longest heartbeat read `291m30s`, and not one carried
# a `LOOP-TIMEOUT` line although the cap was 2 700 s — the budget was spent invisibly and no stop reason was
# recorded. The wait reads the run's own deadline from the state it wrote, ends the child and everything it
# started when the deadline passes, names the clock that ended it in the transcript, and records the stop.
case_run_childIsEndedAtTheRunsDeadline() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child cap is an hour, so only the deadline can end this child.
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: only the deadline can end it. The item cap is three, so
  # the run's own stop is the deadline and not a cap it would reach first with a budget of one.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 3 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  # The run's deadline arrives now. The clock the poll must read is the run's own recorded one — the state file
  # `report.sh` and `next` read — and moving it is the only way to reach the bound without waiting the 90
  # minutes the budget names: a shorter `--minutes` is refused by the item floor before any child starts, which
  # is the run behaving correctly. The hand edit is reported as drift by the state's next reader, as designed.
  state=$(state_file "$p")
  jq '.run.deadlineEpoch = ((now | floor) + 2) | .run.deadlineAt = "an earlier moment"' "$state" > "$state.tmp" &&
    mv "$state.tmp" "$state" || fail "this case could not move the run's recorded deadline"
  # 60 s is a bound on this case, not on the run: the deadline is 2 s away and a poll that reads it ends the
  # child a second or two after it passes.
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s after its own recorded deadline passed"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run ended at its own deadline is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait is reported as finished, not abandoned"
  assert_contains "$out" "exit 124" "with the timeout's own status, distinct from a child's failure"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the deadline ended"
  assert_contains "$(cat "$report")" "LOOP-DEADLINE: the run's deadline passed at an earlier moment" \
    "the transcript names the clock that ended the child"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded" \
    "and still carries the machine-readable line the run reads as its own timeout"
  assert_not_contains "$(cat "$report")" "3600 s" "the cap is not the bound that ended it"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "an item whose child was ended is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "and carries bound as its stop reason, the fact its note spells out in prose (issue #790)"
  assert_contains "$(jq -r '.items[0].note' "$state")" "exceeded" \
    "and the reason on the item names the bound that ended it"
  # The clock that ended it is the run's, not the item's (issue #674): the item is left for the next run, so the
  # run asks the tracker no question about it. A decision label here would spend one of the run's decision slots
  # on a question nobody can answer — the item was cut because its budget ran out, not because it failed.
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "an item the run's own deadline cut is not escalated as a decision"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report asks the owner no question about the item cut at the deadline"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$state")" "deadline passed at" \
    "the run records the deadline as its stop reason"
}

# A child's own record is the one event the wait ends on, and nothing in that wait asks whether the writer that
# would write it still exists (issue #795). A writer killed before it wrote one — the session that owned the run
# died and the run was reparented to `systemd --user` — is then waited for until the child's wall clock, which is
# 45 minutes of a run that neither works nor stops: measured 2026-11-06, item #793 sat in that poll 17 minutes into
# a 600-minute budget, with its lock still held and its item still `agent/in-progress`, and had nobody looked the
# cap would have blocked the item for a dead child and the lock would have refused every run after it. The wait
# reads the pid of its own writer as **one more** condition, and only while the record is absent.
case_run_aVanishedWriterEndsTheWait() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report state pgid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # An hour of child clock, so only the writer's own liveness can end this wait: every other clock the wait reads
  # is out of reach of a case.
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  export SLOW_FIFO="$fifo" SLOW_PGID="$d/child.pgid"
  # The child writes down the process group `set -m` made of the run's own subshell — the subshell *is* the writer
  # of the completion record, and its group is the only handle on it a case has — and then blocks on the fifo. The
  # case kills that group while the child is still working, so the writer dies before the record is written: that is
  # the shape a killed session leaves, and it is not the child's own exit. Only the change child blocks; the gate
  # child and the tail are answered at once, which is the shape `stub_per_item_worker` already gives a case.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    printf "%s\n" "$(ps -o pgid= -p $$ | tr -d " ")" > "$SLOW_PGID"
    : > "$SLOW_FIFO.ready"
    read -r _ < "$SLOW_FIFO" || true
'
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  wait_for_stub_child "$d/child.pgid" || true
  [ -e "$d/child.pgid" ] || fail "the stub child never recorded the group it was started in"
  pgid=$(tr -cd '0-9' < "$d/child.pgid")
  [ -n "$pgid" ] || fail "the stub child wrote no process group"
  kill -KILL -- -"$pgid" 2>/dev/null || fail "this case could not kill the group the child's writer lives in"
  # 60 s is a bound on this case, not on the run: the wait looks once a second and a pid bash has reaped answers
  # `kill -0` with nothing, so the run ends itself a second or two after its writer died.
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s after the writer of its child's record was killed"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a wait the run itself ended is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait is reported as finished, not abandoned"
  assert_contains "$out" "exit 124" "with the timeout's own status, distinct from a child's failure"
  state=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child whose writer vanished"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child's writer" \
    "the transcript names the writer that vanished as the reason the wait ended"
  assert_contains "$(cat "$report")" "vanished before it wrote its completion record" \
    "and says what it was gone before doing"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "an item whose child's writer vanished is recorded cut, not blocked (issue #790)"
  assert_contains "$(jq -r '.items[0].note' "$state")" "vanished before it wrote its completion record" \
    "and the reason on the item names the vanished writer"
  # The run ended this child, so the mechanism is the bound and not a finding about the item (issue #786): the
  # item is left for the next run, and the next run's pre-screen is what takes it up again.
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "a vanished writer is a bound the run enforced, not a refusal of the change"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "and is not escalated as a decision, because a bound asks nobody a question"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for an item whose writer vanished"
}

# …and the other half of that condition is the one #227 paid for: a poll that believes the child gone blocks for
# ever behind a `wait`, and a child that is merely slow must never be read as one whose writer vanished. The stub
# here is alive and has written nothing, which is what a worker reading its package looks like; the run keeps
# waiting, and the case releases it and lets the run finish.
case_run_aSlowChildIsNotMistakenForAVanishedWriter() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  export SLOW_FIFO="$fifo"
  # The change child is alive and has written nothing — a worker reading its package looks exactly like this — and
  # then does the item's work once the case releases it. The gate child and the tail answer at once, so the item
  # closes and the run ends by itself; what the case is about is only what happened in the five seconds before.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    : > "$SLOW_FIFO.ready"
    read -r _ < "$SLOW_FIFO" || true
    change=openspec/changes/archive/2026-01-01-fix-demo
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix\n" > demo-fix.txt
'
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  # The case's own wait, not the run's: the wait looks once a second, so five seconds of a live child that has
  # written nothing is five looks at a child that is there. What the case asserts is that not one of them ended it.
  for i in $(seq 1 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  kill -0 "$pid" 2>/dev/null ||
    fail "the run stopped on a live child that had not finished yet; it said: $(cat "$d/out")"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  assert_not_contains "$(cat "$report" 2>/dev/null || true)" "vanished" \
    "a live child that is merely slow is never read as one whose writer vanished"
  printf 'go\n' >&8 2>/dev/null || true
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run did not finish after the slow child answered"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose live child answered at last is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait ends on the record the child wrote itself"
  assert_not_contains "$out" "exit 124" "and not at the run's own timeout"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the item the slow child finished is the item the run recorded"
}

# The item's worker is not the only child the run's clock can end (issue #674): the deadline is consulted while a
# child runs, and a reviewer is a child. Its transcript carries the same `LOOP-DEADLINE` line, and a round the clock
# ended was cut rather than answered — so the run asks the tracker no question about the item, retries no round and
# starts no rework worker for a verdict nobody wrote, and leaves the item for the next run.
case_run_reviewerEndedAtTheRunsDeadlineIsNotADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out state retry rework review_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child cap is an hour, so only the deadline can end the reviewer.
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  # The worker finishes the item, so the run reaches its review round; the reviewer is the child the clock ends.
  # The action blocks on the fifo for the reviewer only: the stub's own `PI_STUB_WAIT` blocks every child started
  # while it is set, and a worker that never answered never gets the run as far as a review.
  printf 'case "$1" in\n  reviewer*)\n    : > %q\n    read -r _ < %q || true\n    ;;\nesac\n' \
    "$fifo.ready" "$fifo" > "$d/block-reviewer.sh"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$d/block-reviewer.sh")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 3 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  # The run's deadline arrives while the reviewer waits — the same hand edit the worker's own case takes, and for
  # the same reason: a shorter `--minutes` is refused by the item floor before any child starts.
  state=$(state_file "$p")
  jq '.run.deadlineEpoch = ((now | floor) + 2) | .run.deadlineAt = "an earlier moment"' "$state" > "$state.tmp" &&
    mv "$state.tmp" "$state" || fail "this case could not move the run's recorded deadline"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s after its own recorded deadline passed while the reviewer ran"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose reviewer the deadline ended is not a failed run"
  assert_contains "$out" "exit 124" "the wait ends with the timeout's own status"
  review_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$review_report" ] || fail "the round the deadline ended kept no transcript"
  assert_contains "$(cat "$review_report")" "LOOP-DEADLINE: the run's deadline passed at an earlier moment" \
    "the reviewer's transcript names the clock that ended it"
  retry="$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md"
  [ ! -f "$retry" ] || fail "a retry was started past the deadline, for a round the clock ended rather than the transport"
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ ! -f "$rework" ] || fail "the cut round was read as a refusal and bought a rework worker"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_contains "$(jq -r '.items[0].note' "$state")" "deadline passed while the reviewer" \
    "and the reason on the item names the clock and the child it ended"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "an item whose reviewer the run's own deadline cut is not escalated as a decision"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report asks the owner no question about the item cut at the deadline"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$state")" "deadline passed at" \
    "the run records the deadline as its stop reason"
}

# A round the reviewer's own turn bound ended has no answer to read: its transcript carries `LOOP-TIMEOUT` and no
# `VERDICT:` line, and reading that silence as a refusal named a reviewer that refused nothing and bought a rework
# worker for it — measured on item #51, whose round 1 ended at the 250-turn bound while the record said
# `blocked`/`reviewRounds 1` (issue #247, review round 2). The round is cut: no worker is started for it, and the
# state records the verdict a rate counts as undecided rather than as a refused round.
#
# The item is then recorded `cut`, not `blocked` (issue #785). A round the run's own bound ended is a phase the next
# run resumes, not a finding about the item: the change is archived, the gate answered and the branch carries the
# commits, so a `blocked` item spent a decision slot and a person's evening on #780, #783, #767 and #763 on
# 2026-11-05 — each of them with a green gate and a `LOOP-VERDICT: closed` tail behind it. What the cut leaves on the
# branch is a **cut** round, not an announcement nobody answered, so `branch-state` reads the attempt as work the
# loop finishes rather than as `review-unanswered`, a question only its owner can answer.
case_run_aReviewerEndedAtItsTurnBoundIsNotARefusal() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state review_report retry rework branch tree actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock is an hour, so only the reviewer's own turns can end it, and three turns is that bound.
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" || fail "this case could not shorten the reviewer's turn bound in loop.conf"
  # The reviewer takes three turns and then waits. The stream has to exist while the child runs, so its own action
  # writes it — the stub prints `PI_STUB_EVENTS` only after it has been released.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  review_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$review_report" ] || fail "the round the turn bound ended kept no transcript"
  assert_contains "$(cat "$review_report")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns" \
    "the reviewer's transcript names the bound that ended it"
  retry="$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md"
  [ ! -f "$retry" ] || fail "a round the run's own bound ended was retried as if the transport had cut it"
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ ! -f "$rework" ] || fail "the cut round was read as a refusal and bought a rework worker"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "the item is recorded cut, not blocked: its work finished and the round the run ended is nobody's question"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its record carries the cut, not a refusal no reviewer made"
  assert_contains "$(jq -r '.items[0].note' "$state")" "turn bound of 3 turns" \
    "the reason on the item names the bound that ended the round and the figure it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_REVIEWER" \
    "and the key that bound is recorded in, so the two bounds are not offered in place of the one that fired (issue #829)"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the run ended the reviewer of round 1" \
    "and the round the run ended is still named beside the bound it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the round was cut, not refused, so the change is left for the next run" \
    "with the cut and the sentence that leaves the change for the next run"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "a cut round writes no decision label on the item"
  assert_contains "$out" "decisions the owner owes: none" "and the report asks the owner no question about it"
  assert_contains "$out" "cut short by the run's own bound: #21 cut-short" \
    "the report names the item the run's bound cut, beside the blocks it did not cause"
  # A cut item is work and not a question (issue #788): the caller's list says to resume it, and never to re-run a gate
  # it was not owed — the phase the run ended came before the gate.
  actions=$(actions_block "$out")
  assert_contains "$actions" "resume #21" \
    "the action list names the item the run's bound cut as work the next run takes up"
  assert_not_contains "$actions" "re-run the gate for #21" \
    "and does not ask for a gate a cut item never owed"
  # The branch is what the next run reads, and the round the run ended is written on it as a cut: the announcement
  # the run itself withdrew, and a state the pre-screen offers as work the loop finishes rather than as a decision
  # a person owes (#262's `review-unanswered` is the branch of a round nobody graded, which this is not).
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is not there to be read"
  tree=$(git -C "$p" ls-tree -r --name-only "$branch")
  assert_contains "$tree" "review-round-1-cut.md" "the round the bound ended is recorded on the branch as a cut"
  assert_not_contains "$tree" "review-round-1-requested.md" \
    "and its announcement is withdrawn: the run made both statements, so it may not leave them contradicting"
  assert_eq "adoptable" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "the branch reads as work the next run can finish, not as a round nobody answered"
  assert_contains "$out" "review: - · no round of this run ended in a verdict · 1 undecided · 0 never reviewed" \
    "the run's own rate counts the cut round as undecided, never as a refused round"
}

# Which bound ended an item was readable only in the prose a reader had to parse (issue #923): `bound` says the run ended
# the item and not what it had spent, so the archive could be totalled by the class and never by the key — six items a
# bound ended, and no figure for which of the three it was. The child appends a fixture stream of three turns and then
# blocks, the recorded worker bound is 3, and the run reads the key and the figure out of the `LOOP-TIMEOUT` line the
# child's own transcript carries — the same line the reason quotes.
case_run_aBoundEndedItemRecordsItsBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the worker's turn one, and the
  # class it records can only be the turn bound's key.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The tracker's writes are recorded, because the stub refuses a write nothing records: this run's own unpick is
  # answered here, and what the arm puts on the item beside it is the sibling case's subject (issue #1040).
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state")" "with the run's own bound as its class"
  assert_eq "LOOP_CHILD_TURNS_MAX_WORKER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "and the key the bound is recorded in, read from the child's own LOOP-TIMEOUT line"
  assert_eq "3" "$(jq -r '.items[0].boundValue // ""' "$state")" \
    "with the figure that key holds, so the archive can be totalled by the bound and not only by the class"
  # The state's own table is where a caller reads an item, so the key travels into its `stop` cell too: `bound` alone
  # left the figure in the note the table prints as prose.
  assert_contains "$(run_state "$p" report)" "bound LOOP_CHILD_TURNS_MAX_WORKER=3" \
    "the run's own table names the bound the item was cut at"
  # …and the figure is the record's, not a second reading of the note: a mechanism with no key keeps its class and
  # prints it bare rather than a figure guessed from a neighbouring value.
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "the report names the item the run's bound cut"
  return 0
}

# What the cut arm *writes* is a claim of its own (issue #1040): the case above measures the bound a cut item records —
# its `result`, `stopReason`, `boundKey` and `boundValue` — and stops there, so an arm reverted to the bare unpick was
# held only by whichever of that case's assertions a reader happened to leave in the record. The two findings have two
# readers: the record answers the archive, the write answers the shaping inbox and the next run's pre-screen.
#
# A child the run ends at the worker role's own turn bound merged nothing (issue #1039 measured #1021 three times and
# #984 twice, 200 turns and 0 commits each), so its tree is still the base and there is nothing the next run could
# resume. The item is therefore held as `too-wide` — the verdict, its hold and its shaping label in the one write
# `labels.sh` makes — and its note says so instead of handing the attempt to the next run.
case_run_aBoundCutItemAtTheWorkerTurnBoundIsHeldAsTooWide() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/pi-child-events.sh tools/tooling.json tools/issues/
  local d p conf fifo fixture action pid i status state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # Only the worker's own turn bound can end this child: the wall clock keeps its recorded default and no reviewer runs,
  # so the bound the arm reads is this one and no other.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The tracker's writes are read, never assumed: the stub refuses a write nothing records, so this log is what the
  # arm actually put on the item and not what the case expects it to put there.
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  state=$(state_file "$p")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out")"
  # The premise of the finding, stated so the case cannot pass on a run that merged something: the item was cut at the
  # worker's own turn bound with nothing merged, which is why no next run could finish it.
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "LOOP_CHILD_TURNS_MAX_WORKER=3" \
    "$(jq -r '.items[0].boundKey // ""' "$state")=$(jq -r '.items[0].boundValue // ""' "$state")" \
    "at the worker role's own turn bound, the only bound this run can reach"
  assert_eq "" "$(jq -r '.items[0].merged.sha // ""' "$state")" \
    "with nothing merged, so the tree it leaves is the base the next run would start from again"
  # The write the arm makes, read from the tracker's own log: one hold, the shaping label beside it, no decision label
  # (a size finding is not a question a person answers — the verdict is what they reshape the item from), and the
  # in-progress mark off.
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label agent/needs-shaping" \
    "the item is held for a person to reshape, not handed back at the size that just failed"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label status/on-hold" \
    "beside the hold that keeps it out of the next run's queue"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--remove-label agent/in-progress" \
    "and the in-progress mark comes off, as it does on every exit path"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is spent on an item whose finding is its size"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "the hold carries the one comment that names it"
  assert_contains "$(cat "$GH_STUB_RECORD")" "too-wide: the item wants splitting into children" \
    "and that comment opens with the verdict word, so a reader of the item has the finding before its clause"
  # The clause is the half that gives a person the reason to reshape it: a hold whose comment carried only the verdict
  # word would leave them without the bound it was derived from, and the comment names that bound and the figure it
  # reached.
  assert_contains "$(cat "$GH_STUB_RECORD")" "turn bound of 3 turn(s)" \
    "while its own clause names the bound that ended the attempt and the figure it reached"
  # The item's own note is what the next run's pre-screen and the report's resume line print, and the two sentences are
  # exclusive: a note that said both that the item is held and that it is the next run's to resume is the state #1040
  # exists to replace.
  assert_contains "$(jq -r '.items[0].note' "$state")" "held as too-wide" \
    "the item's own note says it was held rather than handed to the next run"
  assert_not_contains "$(jq -r '.items[0].note' "$state")" "left for the next run" \
    "and does not also call the attempt the next run's to resume"
  return 0
}

# The other half of the same figure (issue #923): the round's own held (`metrics.roundBound`) names the round, the key
# and the figure, so a reader can count the rounds a bound ended without reading the reason's prose. The item's class
# travels beside it and is owned by the case below (the run's item #898) — #898 was ended by the reviewer's turn bound at 110
# turns and #883 by the item's context bound inside the reviewer phase, and both read `cut` with an empty `stop` cell.
case_run_aRoundTheRunEndedRecordsItsBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "1" "$(jq -r '.items[0].metrics.roundBound.round // ""' "$state")" \
    "the round the run ended records itself under the round's own field"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].metrics.roundBound.key // ""' "$state")" \
    "with the key the bound is recorded in"
  assert_eq "3" "$(jq -r '.items[0].metrics.roundBound.value // ""' "$state")" "and the figure it reached"
  # The figure is counted apart from the item's class (issue #923): the archive's bound rate answers how many items the
  # run threw away, and this line answers how many rounds it paid for and could not read. Neither figure is folded
  # into the other — the round's number is what the class cannot carry, and the class is what this line does not need.
  assert_contains "$out" "rounds a bound ended: 1 of 1 item(s) · #21 1 LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "the report counts the round the run ended at its bound, beside the class the item does not carry"
  assert_contains "$out" "bound: 1 of 1 items" "and the item's own bound rate counts the cut, as it did before"
  return 0
}

# A bound a review round hit is the item's stop class, not only the round's (the run's item #898): #898 was ended by the
# reviewer's turn bound at 110 turns and #883 by the item's context bound inside the reviewer phase, and both read
# `cut` with an empty `stop` cell, so a reader could not tell a bound that ended the item from an arm that recorded
# nothing without the child's transcript — the class the run writes for its own child's ending. The class and the key
# are read by the same reader, from the round's own `LOOP-TIMEOUT` line, and the round keeps the round's own field
# beside them (issue #923). On the tree before this change the item carries `stopReason: null`.
case_run_aReviewRoundBoundIsTheItemsStopClass() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // "null"' "$state")" \
    "and carries the class a bound leaves on the item, whichever phase of it the run ended"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "with the key the bound the round reached is recorded in"
  assert_eq "3" "$(jq -r '.items[0].boundValue // ""' "$state")" "and the figure it reached"
  assert_eq "1" "$(jq -r '.items[0].metrics.roundBound.round // ""' "$state")" \
    "the round keeps its own field beside the class, not instead of it"
  assert_contains "$(run_state "$p" report)" "bound LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "the report's stop cell names the bound the round hit, so a reader needs no transcript to tell it"
  assert_contains "$out" "bound: 1 of 1 items" "and the item's bound rate counts it as a bound rather than an arm"
  return 0
}

# A round the run's own bound ended is **restarted in this run**, in a fresh session, with what the cut round had
# written handed to it (issue #918). A cut was right about the item and wrong about the round: measured on the run the
# item cites, #861's round ended at `LOOP_CHILD_TURNS_MAX_REVIEWER=110` turns with **no refusal in any of the 110**, and
# the item then became a person's round — 21.08 M of that run's 65.21 M cache-read (32.3 %) and 70 m 26 s of its 209
# item minutes (33.7 %) for no verdict. The restart reads the same bounded input again, so the bound ends a reading
# rather than the round's question: the item closes on the restart's answer, its record names the round the bound
# ended and the file it had written, and the prompt the restart is handed carries the cut round's findings.
case_run_aBoundCutRoundIsRestartedWithItsFindings() {
  # files: tools/loop/tests/fixtures/ tools/loop/prompts/ tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture fifo action pid i status out state cut_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  grep -qx 'LOOP_REVIEW_RESTART_MAX=1' "$conf" ||
    fail "this case needs the one restart the shipped configuration records (LOOP_REVIEW_RESTART_MAX)"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  cut_report='BLOCKING: item 4 names no case
LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer-prompt-1.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    # What the round had written when the run ended it: the child's own stream, which is the report the run reads.
    # The stub prints its report at the end of its run and the run ends this child first, so the findings a real
    # reviewer would have written turn by turn are written here, before the child blocks.
    printf '%s\\n' $(printf '%q' "$cut_report") >&2
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "the item closes on the restarted round's answer, not on the bound that ended the reading before it"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" "and the round's verdict is the one it reached"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "a restart is the same round: the round count stays 1 and the review budget is not spent twice"
  assert_eq "null" "$(jq -r '.items[0].metrics.roundBound // "null"' "$state")" \
    "and no round carries a bound's ending, because the ending was answered"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md" ] ||
    fail "the round the bound ended was not restarted in a fresh session"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-retry.md" ] ||
    fail "the restart was written as a transport retry, which says the answer was cut on its way to the file"
  # What the restart is handed: the round it continues, the bound that ended it and the findings that round wrote.
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" \
    "BLOCKING: item 4 names no case" \
    "the findings the cut round wrote are handed to the restart, not left in its own report"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" \
    "LOOP_CHILD_TURNS_MAX_REVIEWER" "beside the bound that ended the reading, quoted from its own line"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" "pre-gate-review.md" \
    "and the round before the gate, whose findings are an input to this one"
  # …and the record says so, because a round that answered after a restart must not read as one that answered first.
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" \
    "round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=3 · reviewer-report-1.md" \
    "the item names the round, the bound and the file the cut round had written"
  assert_contains "$out" \
    "rounds a bound cut and the run restarted: #21 round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=3 · reviewer-report-1.md" \
    "and the report prints the restart beside the item"
  return 0
}
# it: the run recorded the child as ended at 23:48 and the mutation harness the child had started kept mutating
# and restoring the worktree until 23:55, its last restore being what left that tree dirty, so the next run
# refused to start (measured 2026-10-22, issue #272). A survivor still names the tree it is working in as its
# working directory — the reader `loop_pids_under` already owns — so the case is a stub child that starts a
# writer in the worktree and leaves it in a session of its own. On the tree before the fix that writer outlives
# the run, with the fix it is ended and named before the item's outcome is written.
case_run_detachedProcessInTheWorktreeIsEndedByTheCap() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status report tree writer alive out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  tree="$p/.pi/worktrees/loop"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work: a writer at the worktree's root, in a session of its own, which names itself and then
  # keeps writing the tree the run reads — the shape of the harness that survived the cap in #272.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    setsid bash -c %s >/dev/null 2>&1 &\n' \
      "'printf \"%s\\n\" \"\$\$\" > $d/writer.pid; while :; do printf x >> survivor.txt; sleep 0.2; done'"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  # The case holds the fifo's writer side for its whole life, so releasing a child never blocks and never leaves a
  # writer behind.
  exec 8<> "$fifo"
  writer=""
  for i in $(seq 1 100); do [ -f "$d/writer.pid" ] && { writer=$(cat "$d/writer.pid"); break; }; sleep 0.1; done
  # Twenty seconds is a bound on this case, not on the run: the run is supposed to end itself well inside it.
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    [ -n "$writer" ] && kill -9 "$writer" 2>/dev/null
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  [ -n "$writer" ] || fail "the stub child's detached writer never named itself"
  # The survivor is the whole of what this case is about: an assertion that only read the report would stay green
  # while the process went on writing the tree.
  alive=1
  for i in $(seq 1 100); do kill -0 "$writer" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  if [ "$alive" -eq 1 ]; then
    kill -9 "$writer" 2>/dev/null
    fail "the process the ended child left in the worktree (pid $writer) outlived the run — the cap must end what the child started, and a session of its own is not a group the cap reaches"
  fi
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-ENDED: ended $writer — its working directory is inside" \
    "the transcript names the process the group signal could not reach"
  out=$(loop_pids_under "$tree")
  [ -z "$out" ] || fail "process(es) of the ended child are still working in the worktree: $out"
}

# A child the run itself ended is unfinished, and the tree at that moment is whatever it was doing: a
# half-applied mutation, a half-written file, a gate's scratch directory. The run committed that tree by calling
# `end-item` before it knew the child was over — measured 2026-10-22 (issue #271): the worker of #262 was ended at
# 23:48 with mutation 19.2 applied (`if false; then` in place of the corrective-round test), `end-item` committed
# the tree 18 s later, and the dead arm stayed on `origin/fix/issue-262-…` until it was amended by hand at 05:05.
# The assertion is the branch, not the report: a commit that carries the child's half-written file is the whole
# defect, and the tree the child left is kept rather than discarded (nothing is discarded without
# `--reset-worktree`, `run.sh`'s own rule for the kept worktree).
case_run_treeOfAChildTheCapEndedIsNotCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base report files
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work, half applied: a file in the worktree it never finished, written before it blocks on the
  # fifo. The mutation harness of #262 has the same shape — the tree carries the edit and the child has no report.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  # The case holds the fifo's writer side for its whole life, so releasing a child never blocks and never leaves a
  # writer behind. The child is never released: the 2 s cap ends it with its file written.
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the report carries the line that says the run ended the child"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child was ended by the cap is recorded cut, not blocked"
  # The work the ended child left is named in the item's own record (issue #790): the patch is where the next
  # run's reader finds it, and the item is a phase to resume rather than a question to answer.
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "its work is kept at" \
    "and the cut names the patch the child's leftover work was written to"
  # The run's own line is part of the contract, not only the branch: a person reads the log to learn that the
  # commit was skipped rather than made, so the sentence the requirement states is asserted here too.
  assert_contains "$out" "end-item skipped" \
    "the run's own line says the commit was skipped — the branch is not the only record of it"
  # The branch is the assertion: `end-item` committed the tree the ended child left, so the item's branch carries a
  # commit of work the child never claimed — and the half-applied file with it.
  assert_eq "$base" "$(git -C "$tree" rev-parse HEAD)" \
    "the tree a child the run ended left behind is not committed — the branch stays at the base"
  files=$(git -C "$tree" status --porcelain)
  assert_contains "$files" "half-applied.txt" \
    "and the tree the ended child left is kept as it left it, named for the person who repairs it"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
}

# A run ended by a signal ended its child but not the heartbeat subshell beside it (`on_exit` knew `active_child`
# and nothing else, and the `$stop` file the heartbeat loops on is only created after the wait loop returns), so a
# process of a run that was gone kept reading its tree — measured 2026-10-25, an orphan still printing
# `running 56m00s` long after its run had exited, and another, from a self-test of the day before, still alive the
# next afternoon. What the case asserts is the run's own promise: after the signal, nothing that names the case's
# tree as its working directory is left.
case_run_noProcessOfASignalledRunOutlivesIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first waited left i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"; export PI_STUB_WAIT="$block"
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/run.log" 2>&1 &
  first=$!
  # The fifo is held read-write: the run's trap may end the child before this case releases it, and an open that
  # waited for a reader would hang the case instead of testing it (issue #259's own lesson).
  exec 8<> "$block"
  waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' >&8; wait "$first"; fail "the run never reached its child"; }

  kill -TERM "$first"
  printf '\n' >&8
  wait "$first" 2>/dev/null
  exec 8>&-
  unset PI_STUB_WAIT
  # What is left is read the way `loop-clean.sh` reads it: a process that still names this case's tree as its
  # working directory is a process of this run, whatever its argv says. The root is the case's own
  # (`LOOP_CASE_TMP`), not the first scratch directory: `new_project` takes one of its own beside it, and the
  # run's processes name *that* one.
  left=""
  for i in $(seq 1 50); do left=$(loop_pids_under "$LOOP_CASE_TMP"); [ -z "$left" ] && break; sleep 0.1; done
  [ -z "$left" ] || fail "a process of the signalled run outlived it: $(printf '%s' "$left" | tr '\n' ' ') (run said: $(tail -2 "$d/run.log" | tr '\n' ' '))"
  return 0
}

# The tree a child the run ended left is kept — but it was only kept *in the tree*: 2026-10-25 the item whose gate
# hung was repaired by hand from `git status` and a diff, because the run recorded that the tree was dirty and
# wrote the diff nowhere, and the only repair it named was `--reset-worktree`. The patch is the record: the tracked
# change the child left and the untracked files beside it, written into the item's own evidence directory before the
# run moves on, and named in the transcript a reader of the blocked item is handed.
case_run_treeOfACapEndedChildIsKeptAsAPatch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree report patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo. The repo the case runs in is a throwaway, so appending to a tracked file costs
  # nothing and is what makes the patch's tracked half observable.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    printf "unfinished edit\\n" >> tools/tooling.json\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $out"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work a child the cap ended left was not kept as a patch (transcript: $(cat "$report" 2>/dev/null))"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch carries the untracked file the child left"
  assert_contains "$(cat "$patch")" "unfinished edit" "and the tracked change it left"
  assert_contains "$(cat "$report")" "LOOP-LEFTOVERS: " "the transcript names the record a reader of the blocked item is handed"
  assert_contains "$(cat "$report")" "leftover-from-killed-run.patch" "with the file itself"
  # The record is persisted beside the transcript (issue #674): the run's own state names the patch, so the report
  # the run prints can point a caller at the work an ended child left without a reader having to find the item's
  # transcript first. `state.sh done --leftover` is what writes it, and the action list is where it is printed — on
  # the one line that names the item (issue #850): the cap is a bound the run enforces, so the item is the caller's
  # to resume and the patch it kept is part of that line, not a second entry saying a clock ended it.
  assert_eq "$patch" "$(jq -r '.items[0].leftover // ""' "$p/.pi/issue-loop/run.json")" \
    "the item's state record names the patch the ended child's work is kept in"
  assert_contains "$out" "resume #21" "and the report's action list names the item as the caller's to resume"
  assert_contains "$out" "leftover-from-killed-run.patch" "with the path the work it left is kept at"
  assert_not_contains "$out" "recover #21" \
    "and names it once, not again as work the run's clock ended — the cap is a bound the run ended it at (issue #850)"
  assert_eq "$(git -C "$tree" status --porcelain | grep -c 'half-applied.txt' || true)" "1" \
    "and the tree still carries what the child left, so the patch is a record beside it and not a replacement"
  return 0
}

# An item the run's own bound ended is named once, and never as the run's clock (issue #850). The action list took
# `resume` from `.result == "cut"` and `recover` from the presence of a leftover, and a cut child leaves a leftover
# whenever it left work — so #847 and #839 of the run of 2026-11-11T11:37:08Z were actions 10 and 11 (`resume`) and
# again 12 and 13 (`recover`), 2 of the 12 lines it printed, while the run's own window closed at 15:14:07Z against a
# 23:05:00Z deadline and neither child was ended by a clock. The record cannot tell the two causes apart: a `cut`
# carries `bound` and no other mechanism, the run's own deadline included (`state.sh done --stop-reason`, and
# `run#childIsEndedAtTheRunsDeadline` reads the deadline's own record as `bound`), so the cause a line names is the
# one the result states — a phase the run ended and the next run resumes — and the item's own note says which bound
# it was. The recovery line is left to the record that carries kept work and no bound cut, which is the shape a tree
# wrote before `cut` existed, and whose end was the run's clock.
case_report_aCutItemIsNamedOnceAndItsKeptWorkWithIt() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out resume_line cut_patch old_patch
  d=$(scratch); p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' \
    | run_state "$p" queue >/dev/null
  # The item a bound ended, carrying the work its child left: the shape #847's record has.
  cut_patch="$d/leftover-from-killed-run.patch"
  printf 'half-applied\n' > "$cut_patch"
  run_state "$p" done 21 --result cut --verdict cut --stop-reason bound --leftover "$cut_patch" \
    --note "the child reached the recorded context bound of 200000 tokens at 200174 tokens · the run ended this attempt at a bound it enforces, so the item is left for the next run rather than asked about" \
    >/dev/null || fail "the state refused the record of a cut item that kept a patch"
  # …and the record a tree wrote before `cut` existed for the same end, which is the one whose cause the run's own
  # clock is: `blocked`, with the mechanism outside the item's vocabulary and the work still kept beside it.
  old_patch="$d/leftover-from-an-older-tree.patch"
  printf 'unfinished edit\n' > "$old_patch"
  run_state "$p" done 22 --result blocked --verdict blocked --leftover "$old_patch" \
    --note "the run's deadline passed at an earlier moment — the child running then was ended" \
    >/dev/null || fail "the state refused the record of a block that kept a patch"
  out=$(run_report "$p") || fail "the report failed"
  assert_eq "1" "$(printf '%s\n' "$out" | grep -c 'resume #21' || true)" \
    "a cut item is the caller's to resume, on one line: $out"
  assert_not_contains "$out" "recover #21" \
    "and the same item is not named again as one the run's clock ended, which its record denies"
  resume_line=$(printf '%s\n' "$out" | grep 'resume #21' || true)
  assert_contains "$resume_line" "$cut_patch" \
    "the line that names the item carries the work its child left, so the one entry is the whole of what a caller owes it"
  assert_contains "$resume_line" "200174 tokens" \
    "and the item's own note, which is where the bound that ended it is named"
  assert_eq "1" "$(printf '%s\n' "$out" | grep -c 'recover #22' || true)" \
    "the record that carries kept work and no bound cut is the recovery line's own: $out"
  assert_not_contains "$out" "resume #22" \
    "and it is not named as a cut item, because nothing recorded a bound that ended it"
  assert_contains "$(printf '%s\n' "$out" | grep 'recover #22' || true)" "$old_patch" \
    "the recovery line still names the patch the work is kept in"
  return 0
}

# The item path an action names is the loop root's, from either shape of the state (issue #855). The two arms that
# print one — the gate line's transcript and the resume line's item directory — built it as `$state_dir/items/$issue`
# (`report.sh:631`, `:687`, `:701` as HEAD has them), and `state_dir` is the loop directory only while the state is
# the one in place: `state.sh init` keeps the state it replaces under `runs/` (`state.sh:183-199`, `RUNS_DIR` defaulting
# to `<state dir>/runs`, `state.sh:109`), so the report of any *finished* run printed its item paths as
# `<loop>/runs/items/<n>` — a directory the tree does not hold, measured on the run of 2026-11-11T11:37:08Z, whose
# `resume #847` and `resume #839` lines named `.pi/issue-loop/runs/items/847` and `…/839` while
# `.pi/issue-loop/items/847/` held the item's 34 files. The same two lines printed `its work is kept at <patch>`
# twice, because the note `run.sh:3433` wrote already carries the sentence the line appends. So the case prints both
# shapes of the state and reads what each line names: the path is the one the tree holds, in both reports, and the
# sentence the note carries is printed once.
case_report_anActionNamesAnItemPathThatExists() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p patch archived started out block
  d=$(scratch); p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' \
    | run_state "$p" queue >/dev/null
  # The item directories the two arms name, where the tree keeps them: beside the state in place, and never under the
  # `runs/` directory the archive lives in.
  mkdir -p "$p/.pi/issue-loop/items/21" "$p/.pi/issue-loop/items/22"
  printf 'the item transcript\n' > "$p/.pi/issue-loop/items/21/worker-report.md"
  printf 'the item transcript\n' > "$p/.pi/issue-loop/items/22/worker-report.md"
  # #21 is the shape #847 and #839 carry: cut at a bound, with the work its child left kept as a patch, and a note the
  # run already appended the patch's sentence to (`run.sh:3433`).
  patch="$d/leftover-from-killed-run.patch"
  printf 'half-applied\n' > "$patch"
  run_state "$p" done 21 --result cut --verdict cut --stop-reason bound --leftover "$patch" \
    --note "the child reached the recorded context bound of 200000 tokens at 200174 tokens · its work is kept at $patch" \
    >/dev/null || fail "the state refused the record of a bound-cut item that kept a patch"
  # #22 is the item whose gate never completed, which is the arm that names a file inside the item directory. It
  # carries a change, because the arm reads one (issue #881: an item that recorded no change is asked for no gate).
  run_state "$p" done 22 --result blocked --verdict blocked --change fix-demo >/dev/null || fail "the state refused a block with no gate"
  started=$(run_state "$p" get run.startedAt)
  # The report of the state in place, before a later run replaces it.
  out=$(run_report "$p") || fail "the report failed"
  local inplace="$out"
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  archived="$p/.pi/issue-loop/runs/$started.json"

  # A later run replaces the state in place and keeps the one above under `runs/` — the only shape a finished run's
  # report can be printed from.
  init_state "$p" 1 30
  [ -f "$archived" ] || fail "the replaced state was not kept at $archived"

  check_item_paths() { # <the state the report was read from> <its output>
    local shape="$1" out="$2" line path gline gpath
    block=$(actions_block "$out")
    line=$(printf '%s\n' "$block" | grep 'resume #21' || true)
    [ -n "$line" ] || fail "the $shape report names no resume line for #21: $block"
    path=$(printf '%s\n' "$line" | sed -n 's/^.* · transcript \(.*\)$/\1/p')
    [ -d "$path" ] || fail "the $shape report names the item's transcript at $path, which does not exist"
    assert_eq "$p/.pi/issue-loop/items/21" "$path" \
      "the $shape report names the item directory the loop root holds, and not one under runs/"
    assert_eq "1" "$(printf '%s\n' "$line" | grep -o 'its work is kept at' | grep -c .)" \
      "the $shape report prints the sentence the item's own note already carries once, not twice: $line"
    assert_contains "$line" "$patch" "and names the path the work is kept at"
    gline=$(printf '%s\n' "$block" | grep 're-run the gate for #22' || true)
    [ -n "$gline" ] || fail "the $shape report names no gate line for #22: $block"
    gpath=$(printf '%s\n' "$gline" | sed -n 's/^.* — transcript \(.*\)$/\1/p')
    [ -f "$gpath" ] || fail "the $shape report names #22's transcript at $gpath, which does not exist"
    assert_eq "$p/.pi/issue-loop/items/22/worker-report.md" "$gpath" \
      "and its gate line names the transcript under the loop root's items directory"
  }

  out=$(run_report "$p" --state "$archived") || fail "the report from the archived state failed"
  check_item_paths "in-place" "$inplace"
  check_item_paths "archived" "$out"
  return 0
}

# The patch a cap-ended child left was a record nobody read (issue #754). The run commits nothing the child did not
# claim, so the item's branch stood at the base and the next run started the item from zero — 44 kept patches the
# archive never looked at again, #791's 7728 lines among them. The resume input is the patch itself, applied on the
# branch `start-item` cuts from the base and before a worker exists: the item is worked on what it had already done,
# and still nothing the child did not claim is committed.
case_run_aBoundEndedItemsKeptWorkIsResumedByTheNextStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The first child's work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo — the shape `run#treeOfACapEndedChildIsKeptAsAPatch` measures as the patch.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    printf "unfinished edit\\n" >> tools/tooling.json\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out1" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the first run never reached its child: $(cat "$d/out1")"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the first run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out1")"
  [ -s "$patch" ] || fail "the first run kept no patch for the next attempt to resume from"
  # The second run. The tree the cap ended is discarded by the repair that names it (`--reset-worktree`), and the item is
  # started on a branch cut from the base — where the kept patch is applied, before a worker exists. The child writes
  # what it was handed before it blocks, which is the assertion: the tree, and the branch it is on.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git rev-parse --abbrev-ref HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action-2.sh"
  export PI_STUB_ACTION="$d/worker-action-2.sh"
  rm -f "$fifo.ready"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off --reset-worktree > "$d/out2" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the second run never reached its child: $(cat "$d/out2")"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "the run that resumed the item is not a failed run: $(cat "$d/out2")"
  [ -f "$started" ] || fail "the worker of the resumed item never started"
  assert_contains "$(cat "$started")" "half-applied.txt" \
    "the worker starts on the tree the kept patch was applied to — the untracked half of the earlier work is there"
  assert_contains "$(cat "$started")" "tools/tooling.json" "and so is the tracked half"
  assert_contains "$(cat "$started")" "fix/issue-21-" "on the item's branch, which is not the base"
  assert_eq "$base" "$(head -1 "$started")" \
    "and the branch still points at the base: the resumed work is applied, never committed"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "starts on the work a child an earlier run ended at a bound left" \
    "and the item's record carries the resume, so a reader of the attempt knows it began on earlier work"
  return 0
}

# The other half of the same step, and the case the owner's decision settled (issue #754): what a patch that does not
# apply does. Measured read-only on 2026-11-08: `git apply --check` on items/791 exits 1, on items/729 exits 1, and on
# items/16 exits 128 (`no valid patches in input`), so a resume path with no answer for those three is a path that
# strands the item. `--3way` is tried for a base that moved under the diff; when that also fails the tree is put back
# on the base — including the part `--3way` may already have staged — the item is worked from the base, and the
# non-apply is recorded in the item's note rather than discarded unrecorded.
case_run_aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  # A kept patch of the shape `keep_leftovers` writes, whose second half cannot apply: the file it creates is a patch
  # `git apply` takes, the hunk that follows matches no tree this base can produce. The first half is what proves the
  # undo — a step that only reported the failure would leave the created file for the worker to build on.
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  mkdir -p "$(dirname "$patch")" || fail "could not create the item's directory"
  {
    printf '# the work #21 left in %s\n' "$tree"
    printf '# tracked changes (staged and unstaged, against HEAD):\n'
    printf 'diff --git a/half-applied.txt b/half-applied.txt\n'
    printf -- '--- /dev/null\n'
    printf -- '+++ b/half-applied.txt\n'
    printf '@@ -0,0 +1 @@\n'
    printf '+half-applied\n'
    printf 'diff --git a/tools/tooling.json b/tools/tooling.json\n'
    printf -- '--- a/tools/tooling.json\n'
    printf -- '+++ b/tools/tooling.json\n'
    printf '@@ -1,2 +1,3 @@\n'
    printf ' a line this base does not have\n'
    printf '+unfinished edit\n'
    printf ' and neither does this one\n'
  } > "$patch"
  git -C "$tree" apply --check "$patch" >/dev/null 2>&1 &&
    fail "the patch this case calls non-applying would have applied"
  # The child writes what it was handed before it blocks, so the assertion is the tree the worker started on.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the run never reached its child: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a patch that does not apply does not refuse the item: $out"
  [ -f "$started" ] || fail "no worker started, so the item was not workable from the base"
  # The tree the worker was handed is the base: nothing of the patch's first half was left behind, and nothing was
  # committed — the item started from where the run left the base, which is what the sentence in its note says.
  assert_eq "$base" "$(head -1 "$started")" "the worker starts on the base commit"
  assert_not_contains "$(cat "$started")" "half-applied.txt" \
    "and on the base tree — the half of the patch the 3-way apply had taken is undone, not left for the worker"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "does not apply to this base" \
    "the item's note records the non-apply instead of discarding it unrecorded"
  assert_contains "$out" "does not apply to this base" \
    "and the report a caller reads names it beside the item, so the base is named as the one it started from"
  return 0
}

# The same rule at the second commit site (issue #271, found by that change's round-1 review): a reviewer's refusal
# sends the same change to a rework worker, and the run commits that worker's tree at `end-item` there without
# reading its status either. A rework worker the cap ends leaves the tree in whatever state it was doing, exactly
# as the item's own worker does — and a refusal is not a licence to assert work nobody claimed — so the commit is
# skipped there too, the item is blocked with the round's own transcript, and the tree stays as the child left it.
# Measured 2026-10-23: the shipped requirement was universal while this call site was left as it stood.
case_run_treeOfACapEndedReworkOfARefusingRoundIsNotCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf status out tree report files branch carried
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # Round 1's reviewer refuses the change, so the run starts the rework worker; that worker writes its
  # half-applied file and then outlasts the 2 s cap, which is the tree the run must not commit.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
VERDICT: FAIL' "case \"\$1\" in
  worker-prompt-round2.md)
    printf \"half-applied\\n\" > half-applied.txt
    sleep 30
    ;;
esac"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1; status=$?
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a rework worker the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report-round2.md"
  [ -f "$report" ] || fail "the rework round kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the round's report carries the line that says the run ended the child"
  # The branch is the assertion: `end-item` would have committed the tree the ended rework worker left, on top of
  # whatever the item's own worker and the round's announcement already earned, and the half-applied file with it.
  assert_eq "0" "$(git -C "$tree" log --format=%H --name-only | grep -c 'half-applied.txt' || true)" \
    "the tree a rework worker the cap ended left behind is committed nowhere — the branch carries only what the item's own worker earned"
  files=$(git -C "$tree" status --porcelain)
  assert_contains "$files" "half-applied.txt" \
    "and the tree that worker left is kept as it left it, for the person who repairs it"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose rework worker was ended by the cap is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the mechanism the bound ended it with is kept beside the result"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "not committed" \
    "and the reason says the round's tree was not committed"
  # The branch is what a later run reads, so the cut of the rework is recorded there (issue #788): beside the round's
  # announcement and the refusal it answers, so nothing on the branch reads as a question its owner owes.
  branch=$(git -C "$tree" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is gone: $(git -C "$tree" branch --list 'fix/issue-21-*')"
  carried=$(git -C "$tree" ls-tree -r --name-only "$branch")
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-rework-cut.md' || true)" \
    "the branch records the rework the run's own bound ended"
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-requested.md' || true)" \
    "beside the announcement, which stays: the round was asked and its refusal answered"
  # …and the refusal itself is on the branch (issue #975): the rework being cut withdraws neither the announcement
  # nor the answer the announcement got, so a later run reads a round that answered no rather than a silence.
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-failed-round-1.md' || true)" \
    "and the refusal the rework was repairing is recorded beside them both"
  assert_eq "rework-cut" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "so a later run reads the branch as a phase its next attempt resumes, not as a question it must ask"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" \
    "nothing is closed on a rework worker the run ended"
  # …and nothing else is written for it either (issue #788): the requirement's "nothing else is written for it" is
  # the clause a case that stops at the branch never observes, so the four lines the sibling case carries for the
  # same rule (`run#childPastItsTurnBoundIsCut`) are here too, and the cap's own count is read from the report the
  # state was written for rather than inferred from the label writes alone.
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for the rework a bound ended, so the cap's population does not grow"
  assert_eq "0" "$(grep -c 'status/on-hold' "$GH_STUB_RECORD" || true)" \
    "and the item is not parked on a hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "and no question is posted for it"
  out=$(run_report "$p")
  assert_contains "$out" "blocked 0 · cut 1" "the report counts the rework the bound ended as a cut, not as a block"
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "and names it on the line the run's own bound owns"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report's decisions the owner owes do not hold it, so the cap's count for this state does not grow"
}

# `run_child` returns the child's status and nothing else, so the caller could not tell a child whose argv the
# adapter refused from a child that worked the item and failed. Measured 2026-10-20: every child of a run died
# in under 4 s with the same 35-byte answer (`Error: Unknown option: --mode json`), the run recorded the two
# items `blocked`, escalated both with `agent/needs-decision` and `status/on-hold`, and stopped on "two
# consecutive items ended blocked" 3 minutes into an 8 h budget — two questions nobody had asked, and two of
# the three decision slots the run had (issue #212). A child that ends non-zero, writes no verdict and leaves
# the tree at the base never read the item: that is the run's own fault, recorded once as its stop, and the
# item stays exactly as its owner set it.
case_run_childThatNeverStartedIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The retry budget is turned off here (issue #752): this case is about the stop the shape earns, and the
  # budgeted retry that now precedes it is the sibling cases' work. Zero is a project that records no retry.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's own words and a non-zero status, with no report block and no change in the tree behind it —
  # which is the whole of what an adapter that refused its argv leaves. No action is installed, so nothing of
  # the item is touched.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # A child that never started is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named in the child's own words, and recorded once as the run's own stop.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$out" "Error: Unknown option: --mode json" "and carries the child's own message"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "could not start" \
    "the stop is recorded, not only printed"
  # …and no refusal is invented for a child whose stream carries none (issue #828): the adapter refused this child's
  # argv, so the stream holds no `auto_retry_end` and the reason keeps the shape the base wrote.
  assert_not_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "refused by" \
    "and a stream with no refusal adds no refusal clause"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# The retry the never-started stop owes (issue #752). A refusal whose cause is outside the item — an adapter
# that refuses the child's argv, a provider that refuses every request — is not a verdict about the item, and
# the run used to read it as one about the whole window: the pair of them ended a 360-minute run 125 s in. The
# run now spends a recorded, capped retry on the class before it stops. This case stages the refusal-then-work
# shape: the first worker child leaves an empty answer and the tree at the base, the second does the item's work.
case_run_aChildThatNeverStartedIsRetriedBeforeTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The recorded delays are named in the retry line the run prints, so the case reads them back from there.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=3/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export RETRY_DIR="$d"
  # The worker's answer is a file the stub prints after its action runs, so the action can leave the first
  # child with an empty answer and the second with the real one — the tree untouched, then the item's work.
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/worker-real-report.txt"
  export PI_STUB_REPORT_WORKER="$d/worker-report.txt"
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker-tail*|worker-gate*) ;;
  worker*)
    n=$(cat "$RETRY_DIR/count" 2>/dev/null || printf 0)
    n=$((n + 1)); printf '%s\n' "$n" > "$RETRY_DIR/count"
    if [ "$n" -eq 1 ]; then
      : > "$PI_STUB_REPORT_WORKER"
    else
      cp "$RETRY_DIR/worker-real-report.txt" "$PI_STUB_REPORT_WORKER"
      mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
      mkdir -p app/build/test-results/loop-gate
      printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
      cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
      printf 'the fix\n' > demo-fix.txt
    fi ;;
esac
ACT
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # The run retries instead of stopping, and names the delay it waited and the key it read it from.
  assert_eq "0" "$status" "the run does not end on the refused child"
  assert_contains "$out" "waiting 0 s" "the retry names the delay it waited"
  assert_contains "$out" "LOOP_RETRY_MAX=3" "and the cap it read from loop.conf"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the worker child was started a second time"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21 and .result == "done")] | length' "$sf")" \
    "and the retried child worked the item"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no question about a transient refusal reaches the item"
}

# The other half (issue #752): the cap is a cap. A class that fails `LOOP_RETRY_MAX` times is an answer about the
# run, so the retries stop rather than loop, and the stop reason names the retries it spent and the keys it read.
case_run_theRetryCapIsSpentAndTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=2/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child always refuses: the cap is what ends it, not a working child after it.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  assert_eq "3" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the run spent the two retries and started no fourth child"
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_MAX=2" "the stop names the cap it read"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_DELAYS=0 0" "and the delays"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
}

# The same fault with the status a provider leaves behind (issue #742). A child that exits 0 while every request it
# made was refused writes an answer of nothing: measured 2026-11-01T23:30:01Z, #739 and #740 each left a 0-byte
# `worker-report.md`, each had all four of its `turn_end` events on `stopReason: error`, and every request had been
# refused by the provider — yet the run recorded both with `piExit=0`, both as `blocked` on "reported success but the
# tree is still at the base commit", and escalated both with `agent/needs-decision` and `status/on-hold`: two
# questions no reviewer and no worker asked spent two of the ten decision slots the project records, and the run then
# stopped on two consecutive blocked items 125 s into a 360-minute budget. The status is not what separates the two
# kinds of child; the answer is: a tree at the base beside an answer that carries no closing verdict line is "no
# part of it was read" whatever status the child ended with.
case_run_aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf report reason conf
  d=$(scratch); p=$(new_project)
  # The retry budget is off here, like its sibling: this case is about the stop the shape earns (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's status is the stub's own default 0 and its answer is empty: no report block, no words of its own and
  # no action in the tree behind it, which is the whole of what a provider that refuses every call leaves. Nothing is
  # installed, so nothing of the item is touched.
  unset PI_STUB_SAY PI_STUB_REPORT PI_STUB_REPORT_WORKER PI_STUB_REPORT_REVIEWER PI_STUB_EVENTS PI_STUB_ACTION
  export PI_STUB_EXIT=0
  # …and the refusal that produced the empty answer lives in the child's own event stream and nowhere else (issue
  # #828): the last request the provider would not answer — the provider and model it named, and the refusal it
  # returned. It is the shape `.pi/issue-loop/items/85/events.jsonl` ends on, and the run has to read it back out of
  # the stream, because the reason a person reads is where a refused provider must be told from a broken child.
  cat > "$d/refusal-events.jsonl" <<'JSONL'
{"type":"turn_end","message":{"role":"assistant","content":[],"provider":"ollama-cloud","model":"deepseek-v4.1-flash","stopReason":"error","errorMessage":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"},"toolResults":[]}
{"type":"auto_retry_end","success":false,"attempt":3,"finalError":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"}
JSONL
  export PI_STUB_EVENTS="$d/refusal-events.jsonl"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  # The shape this case is about is both halves at once: a child that ran and answered nothing. A run that started no
  # child at all is a different case (the host floor's), and this one must not pass by being that.
  assert_eq "1" "$(grep -c '^invocation' "$PI_STUB_LOG" || true)" "one child was started and it answered"
  assert_eq "0" "$(wc -c < "$report" 2>/dev/null || printf 0)" "the answer it left is empty"
  # A child that never read the item is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named as the run's own stop, and the stop carries the measurement that decided it — the empty
  # answer — instead of a status that says the child succeeded.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$reason" "could not start" "the stop is recorded, not only printed"
  assert_contains "$reason" "0 B" "and names the empty answer, not the status alone"
  # …and, because the empty answer was a refusal, the stop names the refusal too (issue #828). Without this a person
  # reading the record cannot tell a provider that refused every call from a child that broke — the reading that had
  # #85's own refusal taken for the item's failure, and that stops a run at its first refused child.
  assert_contains "$reason" "ollama-cloud/deepseek-v4.1-flash" \
    "the stop names the provider and model the answer was refused by"
  assert_contains "$reason" "weekly usage limit" "and quotes the refusal itself, so a refused provider reads as one"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# The other half of that reading (issue #827): the same answer of nothing, on a branch that carries a commit. The
# silence was read as the item's own tree there only because the tree stood at the base; one commit further, the
# same 0-byte report fell through the whole gate phase — no round before the gate, no gate child, no tail — and reached
# the arm that names the item's diff. Measured 2026-11-07 (item #85 of the run 2026-11-07T19:53:44Z →
# 2026-11-08T02:35:28Z): `worker-report.md` = 0 B, the child's stream ending `auto_retry_end success=false`, the
# branch carrying a commit, and `.pi/issue-loop/run.json` recording `blocked` with "reported success but no archived
# change appears in the run's diff" — 0 review rounds, no gate step, while the run's other empty answer (#95) was its
# own stop. One silence, two readings, and the wrong one is the reason a person reads.
case_run_anEmptyAnswerOverACommitIsTheChangePhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out f note branch
  d=$(scratch); p=$(new_project)
  # The retry budget is off: this case reads the shape the answer earns, not the retry above it (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child leaves half a change in its tree — a path, no archive, no gate result — and an answer of nothing. The
  # run commits what it finds, which is the branch #85's record was read off.
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker*) printf 'half a change\n' > half-a-change.txt ;;
esac
ACT
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_WORKER="$d/no-answer.txt"
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # The shape is both halves at once: a child that answered nothing, and a tree the run committed. The sibling above
  # records no item at all for the same silence at the base, so a recorded item is what says this one is the commit.
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item is recorded, so the tree was not at the base this time"
  assert_eq "0" "$(wc -c < "$p/.pi/issue-loop/items/21/worker-report.md" 2>/dev/null || printf 0)" \
    "and the child's answer is still empty"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)' | head -1)
  [ -n "$branch" ] || fail "the run committed nothing, so this case did not stage a branch to read the reason off"
  assert_eq "half a change" "$(git -C "$p" show "$branch:half-a-change.txt" 2>/dev/null)" \
    "the branch carries the run's own commit of the child's tree"
  # The phase that would follow is not started on a report that says nothing, and the skip is not silent: the run says
  # so and the item's own steps record it.
  assert_eq "1" "$(grep -c 'prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is the item's one child"
  assert_eq "0" "$(grep -c 'prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "no gate child is started on an answer that carries no diff marker"
  [ ! -e "$p/.pi/issue-loop/items/21/review-pre-gate.diff" ] ||
    fail "a round before the gate read a report that answered nothing"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] ||
    fail "a tail ran for a change that never answered"
  assert_contains "$out" "the change child's answer is not an answer" "the run says what it did not do"
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-answer") | .status] | join(",")' "$f")" \
    "the item's steps carry the reading as a failed phase"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's diff.
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the change worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no answer" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "not the item's diff, which claims the child reported success"
  assert_not_contains "$note" "still at the base commit" "nor a tree that committed nothing"
  assert_not_contains "$note" "could not start" "nor the run's own stop, which the empty tree earns"
  # A block is the item's and reaches its tracker, with the branch that carries the attempt.
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" "a blocked item is marked as awaiting a decision"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# A change child that exits 0 and writes no line the run reads is asked **once more**, from the checkpoint prompt, before
# the item is blocked (issue #970). Measured 2026-11-18: item #892 spent 2 166 s and 6.29 Mtok, its `worker-report.md`
# was 0 B with status 0 while a finished diagnosis stood beside it as `evidence-diagnosis.md`, and the item blocked
# `child-failed` with no gate verdict — 5 of 18 archived items ended in that class. The retry is the same composition
# the checkpoint continuation renders, written to a name of its own (`worker-prompt-retry.md`), and the item records
# that it was asked twice: a phase that answers at the second asking decides the item as it always would.
case_run_aPhaseThatWroteNothingIsAskedOnceMore() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child's answer is an empty file and the retry writes the item's own answer into it: the stub prints the
  # file it is handed, so the action is what tells the two askings apart.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  export PI_STUB_REPORT_WORKER="$d/answer.txt"; : > "$PI_STUB_REPORT_WORKER"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/answered.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-prompt-retry.md) printf 'the rest of the change\n' > half-a-change.txt; cp "$d/answered.txt" "$PI_STUB_REPORT_WORKER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # Exactly one relaunch: the change child, and the same phase asked once more under a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is started once"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and the phase is asked once more when its answer carries no line the run reads"
  # The retry renders the checkpoint skeleton at a second site, so the placeholders a continuation is owed are owed
  # here too — and the ledger the first process read is exactly as absent from this new session's context (issue #1084).
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled at this second asking too"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "$p/.pi/issue-loop/items/21/tool-result-ledger.tsv" \
    "and the retried phase is told the ledger of what its first process read, as the continuation is"
  [ -s "$p/.pi/issue-loop/items/21/worker-report-retry.md" ] || fail "the retry's own report was not written"
  assert_contains "$out" "wrote no line the run reads" "the run says what it read and what it is doing about it"
  # The item's record names the retry, beside the phase's other readings.
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "the item records the second asking"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-answer-retry") | .note] | join(" | ")' "$f")" \
    "the phase was asked once more" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the second asking wrote"
  note=$(jq -r '.items[0].note // ""' "$f")
  assert_not_contains "$note" "wrote no answer" "the silence is not carried into the item's reason"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}

# The other half of the same rule (issue #970): a child the **run** ended is not asked again. `LOOP_CHILD_TIMEOUT` and a
# report carrying `LOOP-TIMEOUT` are the run's own bound, and retrying one would double a spend the run had already
# decided to stop (#224). The case stages the status the bound leaves, so the guard — and not the fixture — is what the
# assertion reads.
case_run_aChildTheRunEndedIsNotAskedAgain() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # 124 is `LOOP_CHILD_TIMEOUT` (`tools/loop/lib.sh`): the status a child the run ended at one of its bounds returns,
  # and the one the guard above the retry reads.
  export PI_STUB_EXIT=124
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  unset PI_STUB_EXIT
  f=$(state_file "$p")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "a child the run ended is not asked again"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "and the item records no retry it did not take"
  assert_not_contains "$out" "wrote no line the run reads" "the run does not offer to ask it again"
  # The bound is the item's class, exactly as it was before the retry existed.
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item is still the run's cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$f")" "with the run's own bound as its class"
}

# A phase's report is the phase's **answer**, not optional text beside it (issue #810). Measured 2026-11-06 on item
# #755: the gate child exited 0 and left a 0-byte `worker-gate-report.md`, so `tail_after_gate` found no `LOOP-GATE`
# line and started no tail, the item's final report stayed that empty file, and the outcome block — whose first three
# arms read a verdict the file does not carry — fell through to the arm that names the item's own tree: "reported
# success but no archived change appears in the run's diff", over a branch that carries a commit. The item's work was
# kept and its record named the wrong cause, and the run paid 11 m 49 s (#755's tracker text; the run's state record)
# for a phase that produced no evidence and no
# gate. The rule the review rounds already follow (#224) is asked of the phase here: an answer that is not complete
# is asked once more, and the second silence is that phase's failure — named as such, never read as the item's tree.
case_run_aPhaseThatAnswersNothingIsThatPhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child stops at the diff and leaves the work the run commits; the round that reads it passes; the gate
  # child then exits 0 with an answer of nothing at all, twice.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  f=$(state_file "$p")
  # The phase is asked once more, and the retry is the same prompt contract written to a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the phase that would run the gate is started"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and is asked once more when its answer is not an answer"
  # The phase's own record says what happened, in the words of the reading rather than the exit status.
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-gate") | .status] | join(",")' "$f")" \
    "the phase is recorded failed although its child exited 0"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-gate") | .note] | join(" | ")' "$f")" \
    "exit 0 and no report" "and its note names the reading, not the status"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's own tree.
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the gate worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no report" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "and never reads the silence as a missing archive in the item's tree"
  assert_not_contains "$note" "still at the base commit" "nor as a tree that committed nothing"
  # Nothing was archived, so nothing is closed and no tail is invented for a phase whose answer never arrived.
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] || fail "a tail ran for a gate that never reported"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
  out=$(cat "$GH_STUB_RECORD")
  assert_contains "$out" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
}

# An answer of 0 bytes is no answer wherever the tree stands (issue #882). Measured 2026-11-14: a continuation child
# exited 0 and wrote a 0-byte report over a tree that carried work, the run's only reading of an empty answer asked
# it while HEAD was still the base, so the retry budget was never spent — the item was recorded `blocked` and 14.5
# Mtok were lost. The empty answer now spends one retry of the same budget, and the item's record names the class
# `answer-empty` beside the step that spent it.
case_run_anEmptyAnswerOverWorkIsRetriedBeforeTheStop() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out conf
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The retry's delay is the case's cost and not its subject: the budget stays the project's own and the delay is
  # zero, so the retry is read at once.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_RETRY_DELAYS=0' "$conf" || printf 'LOOP_RETRY_DELAYS=0\n' >> "$conf"
  export LOOP_CONF="$conf"
  # The change child stops at the diff, the gate child runs the gate, and the tail child — the one whose report the
  # item is decided from — answers nothing the first time and writes the item's verdict the second.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-answer.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-tail*)
    if [ -e "$d/answered-once" ]; then cp "$d/tail-answer.txt" "\$PI_STUB_REPORT_TAIL"
    else : > "\$PI_STUB_REPORT_TAIL"; : > "$d/answered-once"; fi
    ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The empty answer is retried once, and the run says which class spent the retry and what it was spent on.
  assert_contains "$out" "answered nothing (answer-empty, retry 1 of 3" \
    "the empty answer spends one retry of the recorded budget"
  assert_eq "2" "$(grep -c '^prompt: worker-tail-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the child that answered nothing is asked the same question again"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "answer-empty")] | length' "$f")" \
    "the item's record names the retry"
  assert_contains "$(jq -r '[.steps[] | select(.name == "answer-empty") | .note] | join(" | ")' "$f")" \
    "0-byte report" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the tail wrote"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}

# ── the host the run works on (issue #209) ──────────────────────────────────────────────────────────
# The reading is driven through the recorded keys — the floor (`LOOP_MIN_FREE_MIB`) and the file the number is
# read from (`LOOP_MEMINFO_PATH`) — so these cases never depend on how much memory the machine running the
# suite happens to have, and the third one can point the reading at a file that does not exist.

case_run_hostBelowTheFloorBlocksTheItemAndStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A floor no host reaches: what blocks the item is the reading, not this machine. The key is appended, because
  # `loop.conf` is sourced top to bottom — the last assignment wins — so the case does not depend on the tree it
  # runs against already carrying the key.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=99999999' ] ||
    fail "this case could not raise the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "a blocked item is not a failed run"
  # Nothing was started: the item is recorded before its first child exists, so there is no transcript and no
  # branch either.
  assert_eq "" "$(cat "$d/pi.log")" "no agent process is started on a host below the floor"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-report.md" ] ||
    fail "the worker's transcript exists although no child was started"
  assert_eq "" "$(git -C "$p" branch --list 'fix/issue-*')" "a starved item creates no branch"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  printf '%s\n' "$note" | grep -qE 'the host has [0-9]+ MiB available' ||
    fail "the item's reason carries the measurement, not a claim: $note"
  assert_contains "$note" "below the recorded floor of 99999999 MiB" \
    "and the number the check compared it against"
  # The run stops on that measurement, and the stop is the run's own record as well as its printed line.
  assert_contains "$out" "stop: " "the run prints the stop it recorded"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "99999999" \
    "the recorded stop reason names the floor it was compared against"
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "the run stopped instead of taking the next item"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

case_run_hostAboveTheFloorRunsTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The other direction of the same check, with a floor any host is above: an item on a host that can pay for it
  # runs exactly as before, and the header names the host it ran on.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=0\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=0' ] || fail "this case could not lower the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "min-free-mib=0" "the header names the floor it compared against"
  printf '%s\n' "$out" | grep -q 'free-mib=[0-9]\+' ||
    fail "the header names the free memory beside the budget: $out"
  # The item is worked by its two worker-phase children — the gate child and the tail it starts — with the review off.
  assert_eq "2" "$(grep -c 'prompt:' "$d/pi.log" || true)" "the item's two children are started"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "an item above the floor runs as today"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and closes through the same path"
}

case_run_hostWithoutTheReadingPasses() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A host that publishes no `MemAvailable`: the file the recorded key names does not exist. The floor is the
  # unreachable one of the first case, so the only thing that can let the item run is the missing reading — a
  # check that cannot be made is not a refusal, and the engine has to run in a container without procfs.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF";
    printf 'LOOP_MEMINFO_PATH="%s"\n' "$d/no-such-meminfo";
    printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  grep -qxF "LOOP_MEMINFO_PATH=\"$d/no-such-meminfo\"" "$conf" ||
    fail "this case could not point the memory reading at an absent file"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "free-mib=unknown" "the header says the reading is unavailable instead of inventing one"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a host without the reading is not refused"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and the item closes as usual"
}

# The placement reading belongs to the run, not to the suite (issue #703). `loop_tree_pids` asks `pgrep` for the
# child's process group and for every level below it, and both calls swallow their stderr: on a host without procps
# the walk names only the child, `outside_write_seen`'s two filters drop that pid, and every difference is recorded
# and none is ever placed with no line saying so. `--strict-outside-write yes` still blocks, but the placement half
# of the rule never fires — and a run started by hand never consults the suite that refuses such a host. So the run
# refuses at its header, before a worktree, a branch or a child exists.
#
# The host is simulated with a PATH of symlinks: every executable the current PATH reaches is linked into one
# directory except `pgrep`, so what is missing is exactly the one tool the suite requires and the run now does too.
case_run_aHostWithoutThePlacementReadingIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p farm dir entry name out status
  local -a dirs
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  farm="$d/path"; mkdir -p "$farm"
  IFS=: read -r -a dirs <<< "$PATH"
  for dir in "${dirs[@]}"; do
    [ -d "$dir" ] || continue
    for entry in "$dir"/*; do
      name=${entry##*/}
      [ "$name" = pgrep ] && continue
      [ -x "$entry" ] || continue
      if [ -e "$farm/$name" ] || [ -L "$farm/$name" ]; then continue; fi
      ln -s "$entry" "$farm/$name" 2>/dev/null || true
    done
  done
  if PATH="$farm" command -v pgrep >/dev/null 2>&1; then
    fail "this case could not take pgrep off the host it simulates"
  fi
  out=$( ( PATH="$farm" run_loop "$p" --items 0 --minutes 90 ) 2>&1 ); status=$?
  assert_eq "2" "$status" "a host without the placement reading is a usage refusal: $out"
  assert_contains "$out" "pgrep" "the refusal names the command the reading is missing"
  assert_contains "$out" "and place none" "and the outcome it would cause, not a bare tool name"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was prepared on a host that cannot place a write"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}

# The project's own tree is not the child's: the run's own landings fast-forward the base there
# (`worktree.sh merge-item`), a peer session writes it, and the two readings the run compares are taken up to a
# child's whole wall-clock apart. Measured 2026-10-23 (#274, #276, #285): 5 of 139 items were blocked by that
# comparison and the three cases of that day had written nothing there — every write target in the three
# transcripts lay under `.pi/worktrees/loop/` or the item's evidence directory. So the difference is recorded and
# the item keeps the outcome its work earned; `--strict-outside-write yes` restores the verdict for a tree that is
# exclusive, and the two strict cases pin it.
case_run_aWriterTheRunCanPlaceBlocksTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note item
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A child that writes the project's own tree and leaves a process of its own standing there: the file is taken
  # back before the child ends, so the reading at its exit sees nothing. Only the reading taken *while* it ran can
  # tie the write to the child — that is the evidence this change adds, and it decides the item (#286).
  #
  # On the engine this case was repaired against (HEAD before the reading got a cadence of its own), the run read
  # the project's tree only on its reporting cadence — `LOOP_PROGRESS_SECONDS`, which this case does not lower — so
  # a reading could land outside the writer's life, nothing was placed, and the item was recorded `done`.
  #
  # The write outlives the run's reading by a wide margin, and the process standing beside it outlives the write
  # (issue #673): the reading is taken once per whole second of the child's life, and the difference has to be there
  # when it is taken. Measured on HEAD 2026-10-26, the reading that saw the difference landed 0.45–0.76 s after the
  # write; the writer below stands for 10 s and the file for 8 s, so the margin is ~7 s against a 1 s cadence instead
  # of the ~1 s that a 2 s writer left — the width is what a busy host cannot eat, and the tracker entry's own
  # rate for this case is 1 run in 3 recorded `done` (issue #673). The process is ended with the child's group by
  # the run's own cap, and the case's group is ended by the driver, so nothing is left standing either way.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
       ( cd "$LOOP_CHILD_ROOT" && exec sleep 10 ) &
       sleep 8; rm -f "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write the run can place in the child's own tree decides the item"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "outside the worktree" "the reason names the tree that changed"
  assert_contains "$note" "attributed to this child" "and says the run tied the difference to this child"
  # …and the reading decides the item **where it is taken**, not at the outcome block after a gate (issue #800): the
  # item's steps carry the reading under the name a later reader looks it up by, and no gate child was started for
  # work the run cannot vouch for — the price the tracker entry names was a whole item *and* its gate.
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the reading that ended the item is recorded as a step of its own"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "attributed to this child" \
    "and the step names the child the process was tied to, which is what the requirement asks the note for"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "before any gate child" "and the step says the item ended at that reading"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-gate" or .name == "pre-gate-review")] | length' "$(state_file "$p")")" \
    "no pre-gate round and no gate child is started for an item a placed write already ended"
  [ ! -e "$item/worker-gate-report.md" ] || fail "a gate child ran for an item a placed write already ended"
}

# A child has one place beside its change to write (issue #800): the run starts every child in the project's own
# tree, so a write with a project-relative path lands in the tree the landing step needs clean — and "write beside
# the change" was the only path it had. The directory is created before the child starts and named in its prompt;
# what a child writes there is inside the item's own directory, so it is no difference in the project's tree and the
# item keeps the outcome its work earned.
case_run_aChildIsGivenOneScratchDirectory() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/pi-child-events.sh tools/tooling.json
  local d p item scratch prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child reads its own prompt the way a real child does — the scratch path is in there and nowhere else — so a
  # prompt that names no directory, or names one the run did not create, fails here rather than in a reader's eye.
  cat > "$d/scratch-write.sh" <<'EOF'
case "$1" in worker*) ;; *) exit 0 ;; esac
prompt=$(find "$LOOP_CHILD_ROOT/.pi/issue-loop/items" -name worker-prompt.md | head -1)
scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
if [ -z "$scratch" ]; then printf 'the prompt names no scratch directory: %s\n' "$prompt" >&2; exit 9; fi
if [ ! -d "$scratch" ]; then printf 'the scratch directory %s does not exist\n' "$scratch" >&2; exit 9; fi
printf 'notes\n' > "$scratch/notes.txt"
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in worker*) bash '$d/scratch-write.sh' \"\$1\" ;; esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  prompt="$item/worker-prompt.md"
  scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
  [ -n "$scratch" ] || fail "the worker's prompt names no scratch directory"
  assert_contains "$scratch" "$item" "the scratch directory lies inside the item's own directory"
  assert_eq "notes" "$(cat "$scratch/notes.txt" 2>/dev/null || true)" \
    "the directory existed while the child ran, and what it wrote there is still there"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write into the child's own scratch is no difference in the project's tree"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
}

case_run_aPeerWriteWhileAChildStandsDoesNotDecideTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The run starts the child **in the project** (`run_child`), so the child itself and every shell it was started
  # through stand in the project's own tree for the whole item. A difference a peer made while such a child is alive
  # must not decide it, or every difference in that tree would: measured 2026-10-24 (issue #288), an attribution
  # that marked the child's own standing chain turned a peer's write into `blocked` for an item whose work was never
  # touched. The child here does nothing to the tree; this case is the peer.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 14 ;; esac'
  # The peer keeps the difference in the project's tree until the run has recorded it, and then restores it. The
  # write has to land after the state the run compares against was read (`run_child`'s `before=$(project_state)`,
  # which happens just before the transcript file is created), and it has to still be there at a heartbeat tick;
  # writing once and waiting lands outside that window in about 1 of 40 runs (measured 2026-10-24: the item came
  # back `blocked`, because the peer's own restoration never happened). Writing until the run has recorded it is
  # independent of both, and it is what a peer rewriting a tree looks like from the run's side.
  ( item=""
    for _ in $(seq 300); do
      item=$(ls -d "$p"/.pi/issue-loop/items/* 2>/dev/null | head -1)
      [ -n "$item" ] && break
      sleep 0.2
    done
    [ -n "$item" ] || exit 0
    for _ in $(seq 300); do [ -e "$item/worker-report.md" ] && break; sleep 0.1; done
    for _ in $(seq 60); do
      printf "peer\n" >> "$p/demo-owned.txt"
      [ -e "$item/worker-report.md.outside-write" ] && break
      sleep 0.2
    done
    sleep 0.5; rm -f "$p/demo-owned.txt" ) &
  ( export LOOP_PROGRESS_SECONDS=1
    run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the child's own standing shell did not make must not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
}

case_run_theWorkersOwnShellWriteIsRecordedAndNotPlaced() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note transcript alive shell_pid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The narrow rule marks a process only when an ancestor of it worked in the worktree (`pid_left_the_worktree`), so
  # a shell the child forks in the project and never `cd`s out of is found by the walk and placed by nothing — and
  # `run_child` starts every child in the project (`tools/loop/run.sh:1140`), which makes that shell the worker's
  # own. The difference is recorded and the item keeps the outcome its work earned (#704); what this case guards is
  # that it stays so, because the sentence in `guidelines/Backlog.md` §7 that names the shape is not a test of it.
  #
  # The shape is staged by the fixture's `PI_STUB_PROJECT_SHELL` and not by the action: the action is run after a
  # `cd "$LOOP_WORKTREE"` (`tools/loop/tests/fixtures/pi`), a cwd no real child has, so a writer forked from it carries a
  # worktree ancestor and the mark places it. The shell below is forked while the stub still stands in the project,
  # as the child a person starts does, and it stands long enough for the heartbeat's one-second reading to find the
  # difference, then takes it back before the item lands.
  #
  # The shell records its own pid, because the *found* half of the reading is what the case has to pin and
  # `attributed=none` alone cannot: a run whose walk of the child's tree returned nothing prints the same
  # `attributed=none`. The `LOOP-OUTSIDE-WRITE-ALIVE:` field is the reading's other half — the processes that stood
  # in the project at the moment the difference was read — so naming this shell there is what separates "found and
  # placed by nothing" from "never found at all" (issue #704's review, round 1).
  #
  # It stages for the **gate child** only (issue #744): the worker phase is two children now, and both would stage a
  # shell and overwrite the recorded pid, so the pid the case reads would be the tail child's — a process no reading
  # ever saw. The shape under test is one child's own shell, and that child is the one that ran the gate.
  cat > "$d/project-shell.sh" <<'EOF'
case "$1" in worker-tail*) exit 0 ;; esac
printf '%s' "$$" > "${0%/*}/project-shell.pid"
printf 'own\n' >> "$LOOP_CHILD_ROOT/demo-owned.txt"
sleep 8
rm -f "$LOOP_CHILD_ROOT/demo-owned.txt"
EOF
  export PI_STUB_PROJECT_SHELL="$d/project-shell.sh"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_PROJECT_SHELL
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the mark cannot place is recorded and does not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
  transcript=$(find "$p/.pi/issue-loop/items" -name 'worker-report.md.outside-write' | head -1)
  alive=$(grep -m1 '^LOOP-OUTSIDE-WRITE-ALIVE:' "$transcript" || true)
  shell_pid=$(cat "$d/project-shell.pid" 2>/dev/null || true)
  [ -n "$shell_pid" ] || fail "the staged shell recorded no pid, so the found half cannot be read"
  assert_contains "$alive" " $shell_pid " \
    "the reading names the shell that wrote among the processes standing in the project — the shape was found"
  assert_contains "$(cat "$transcript")" "attributed=none" \
    "and places no process of the child's own tree, so the difference does not decide the item"
  # …and the reading states what it cost, which is the half this case could not see (issue #950): the writer above
  # stands for eight seconds, and a reading that answers in twenty-two — 1 010 processes, 6 194 ms for the child's
  # tree and 16 125 ms for the sweep, measured at a pool of forty instances — prints `(none)` about a moment that
  # has passed, honestly and uselessly. One figure per half, with the count the walk paid for, so the transcript
  # says how far from the difference its own answer arrived.
  assert_line_count "$(cat "$transcript")" \
    '^LOOP-OUTSIDE-WRITE-COST: procs=[0-9]+ attributed_ms=[0-9]+ standers_ms=[0-9]+$' 1 \
    "the reading states the processes it walked and what each of its two halves cost"
}

# A child that writes the caller's own tree instead of its branch (issue #983). Item #894 of the run of
# 2026-11-20T09:58:14Z wrote six modified paths and one untracked file into `/home/tim/projects/NaviVeylin` by
# absolute path, left its own tree at the run's base, and answered `LOOP-DIFF-READY`; the run recorded it `blocked`
# with `stop uncommitted` on "reported success but the tree is still at the base commit — nothing was committed",
# which reads as an item nobody worked. The record the run already holds says otherwise — its own outside-write
# reading names every path — so the reason has to carry it, or the work stands uncommitted in the caller's tree with
# nothing naming it as an item's. The write is staged from the action, which the stub runs after its own
# `cd "$LOOP_WORKTREE"`, so no ancestor of the writer worked in the worktree: the difference is recorded
# (`attributed=none`, #704), decides nothing, and the empty tree is what the outcome block reads. The other half — a
# record that carries no reading keeps today's sentence — is pinned beside `run#childClaimWithoutCommitIsBlocked`.
case_run_anEmptyTreeWithAnOutsideWriteNamesThePaths() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\nprintf "stray\\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"\n' > "$d/worker-action.sh"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a claim with nothing committed is blocked"
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "and the block keeps the class of the arm that stopped it"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  # The sentence stays: the tree is empty and every arm that reads it says so. What follows it is the reading the run
  # took, because a reader told only "nothing was committed" has no way to find the work at all.
  assert_contains "$note" "the tree is still at the base commit — nothing was committed" \
    "the block is still the one the empty tree earns"
  assert_contains "$note" "if that difference is this item's work it is in the caller's tree" \
    "…and an item whose child wrote the project's own tree says where the work went"
  assert_contains "$note" "demo-owned.txt" "with the path the run's own reading recorded"
}

# The run's own stop names one child — "the child could not start — the $last_child exited …" — and the clause it
# appends must be the reading taken around that child and no other (issue #991). The clause's default order prefers
# the change child's reading, which is right where the sentence names no child; here the sentence names the gate
# child, so a change child's earlier write must not stand under the words "while that child ran". Narrow arm: the
# tree is at the base, the answer carries no verdict line and the retry budget is spent — the gate child reaches it by
# rewinding the branch to the base it was handed, and writes a path of its own into the project's own tree first.
case_run_aStopThatNamesAChildReadsThatChildsOwnWrite() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  # Zero retries: this case is about the stop the shape earns, and the budgeted retry that would run the item again
  # first is the sibling `run#theRetryCapIsSpentAndTheRunStops`.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child makes the change and writes `demo-owned.txt` into the project's own tree; the gate child answers
  # nothing, rewinds the branch to the base it was handed and writes a path of its own there — a new name on each of
  # its attempts, because a phase that answered nothing is asked once more and a path the previous attempt already
  # wrote is no difference to the second attempt's own reading. Both readings are the run's own, and only the gate
  # child's is about the child the stop names.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) n=\$(cat \"$d/gate-attempts\" 2>/dev/null || printf 0); n=\$((n + 1)); printf '%s\\n' \"\$n\" > \"$d/gate-attempts\";
                     printf 'late\n' >> \"\$LOOP_CHILD_ROOT/demo-gate-\$n.txt\"; git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop an empty tree with no verdict line earns"
  assert_contains "$reason" "the gate worker" "…whose sentence names the child that ran last"
  assert_contains "$reason" "demo-gate-" "and the clause appended to it is that child's own reading"
  assert_not_contains "$reason" "demo-owned.txt" \
    "never a reading taken around the change child, which is not the child the sentence speaks of"
}

# The other half of the same sentence (issue #991): a stop that names the last child carries a clause only when the
# reading it holds is that child's own. The change child wrote into the project's own tree and the gate child did not,
# so the difference the item carries was recorded around a child the stop does not name — under the words "while that
# child ran" there is nothing to say, and the stop keeps the sentence it wrote before the clause existed.
case_run_aStopWhoseChildWroteNothingGetsNoClause() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child writes into the project's own tree and commits its change; the gate child answers nothing and
  # rewinds the branch, and writes nothing outside the tree it stands in.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop the empty tree earns is still the one that is written"
  assert_contains "$reason" "the gate worker" "and it names the child that ran last"
  assert_not_contains "$reason" "caller's tree" "a child that wrote nothing outside its tree carries no clause"
  assert_not_contains "$reason" "demo-owned.txt" "…and never the change child's reading under that child's name"
}

case_run_childWriteOutsideTheWorktreeIsNoted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out note kept
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change records are gitignored, so the status reading every difference is taken from cannot show a write there
  # (issue #1099). The fixture ignores them the way the project does, so the round below can write one and the reading
  # still reports nothing.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  git -C "$p" commit -qam 'fixture: the change records are gitignored' >/dev/null 2>&1 ||
    fail "could not commit the fixture's .gitignore"
  # The measured shape: another process wrote the project's own tree while a child ran, and took it back again
  # before the item landed. The run records the difference twice — the worker's write and the reviewer's
  # removal — and the item keeps the outcome its work earned, because a difference is not a verdict about the
  # child the run started (#274, #276, #285). The tail child writes a **different** path (issue #744): a file the
  # gate child already made dirty is no difference to the run's reading, which compares the set of paths, and the
  # second child's own write would go unrecorded.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in
       worker-prompt.md) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
                         mkdir -p "$LOOP_CHILD_ROOT/openspec/changes/demo"
                         printf "the change\n" > "$LOOP_CHILD_ROOT/openspec/changes/demo/x.md" ;;
       worker-tail*) printf "tail\n" >> "$LOOP_CHILD_ROOT/demo-tail.txt" ;;
       reviewer*) rm -f "$LOOP_CHILD_ROOT/demo-owned.txt" "$LOOP_CHILD_ROOT/demo-tail.txt"; rm -rf "$LOOP_CHILD_ROOT/openspec/changes/demo" ;;
     esac'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference outside the worktree is recorded, not turned into a verdict about the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "the project tree changed while this process ran" "the run records each difference it saw"
  assert_contains "$note" "demo-owned.txt" "and names the path that changed, so the note is answerable"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the worker's own difference is recorded, not only the round that followed it"
  # …and the tail child's own reading under a name of its own: two children are two readings, and the tail writes the
  # project's tree too (its arm is in this case's action), so a run that recorded only the last child would lose the
  # gate child's and one that recorded only the first would lose this one (issue #744).
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-tail")] | length' "$(state_file "$p")")" \
    "and the tail child's own difference is recorded beside it"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-review-1")] | length' "$(state_file "$p")")" \
    "and the review round that ran during one is recorded under its own name"
  assert_contains "$out" "loop: note ·" "the difference is on the transcript a person tails, not only in the state"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "LOOP-OUTSIDE-WRITE:" \
    "the child's own transcript carries it as a machine-readable line, not only the run's note"
  # …and the difference itself is kept, not only counted (issue #1092). A person facing a round that wrote the
  # project's own tree had the reading, the path and no diff: the four measured instances each cost the same repair,
  # re-derived by hand. The patch is `git apply`-able because the run's pre-flight refuses a dirty project tree.
  kept=$(find "$p/.pi/issue-loop/items" -path '*/outside-write/worker-prompt.patch' | head -1)
  [ -n "$kept" ] || fail "the difference a round leaves in the caller's own tree is kept as a patch of it"
  assert_contains "$(cat "$kept")" "+++ b/demo-owned.txt" "and the patch carries the path the round wrote"
  git -C "$p" apply --check "$kept" || fail "the kept patch applies to the tree the run started on"
  # …and the record directory is walked too (issue #1099): an ignored write is exactly the work a person cannot
  # re-derive from the tree, and the comparison's own reading never names it, so the patch has to carry it.
  assert_contains "$(cat "$kept")" "+++ b/openspec/changes/demo/x.md" \
    "the patch carries a write under the ignored change records, which no status reading could name"
  assert_not_contains "$note" "openspec/changes/demo" \
    "while the comparison records nothing for it, so carrying it decides nothing"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "the difference is kept in" \
    "and the note the item carries names the file, so the reading leads to what it recorded"
  assert_contains "$out" "the difference is kept in" \
    "and the note the run records names the file too, not only the line the report carries"
  assert_eq "2" "$(find "$p/.pi/issue-loop/items" -path '*/outside-write/*.patch' | wc -l | tr -d ' ')" \
    "one patch per difference that left something to keep, and none for the round that took it back"
  assert_eq "1" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is closed"
}

# The landing step is where the run disagreed with its own rule (issue #862): a worker's write that the reading
# could not place is recorded and decides nothing (#704), so the merge onto the project's own tree has to record it
# too and land anyway. Issue #862's count over this loop's archive: 5 of 145 states carry `stopReason: unmergeable`,
# the oldest of them #229's, and what each refused was a path no child of the run had been tied to.
case_run_mergesOverADifferenceItCannotPlace() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out base branch note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  base=$(git -C "$p" rev-parse main)
  # The difference is still in the project's own tree when the item lands. The worker's own shell wrote it and never
  # `cd`s out of the project, so no ancestor of the writer worked in the worktree: the reading that runs while the
  # child is alive finds the path and places no process (`attributed=none`, #704). What this case measures is the
  # landing step's half of the same rule — recorded, and merged over — because dropping the item there is what the
  # tracker entry reports: green, red-tested and reviewed, and left on a branch for a person.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the run placed in nothing of its own does not end the item at its landing"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  branch=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  case "$branch" in
    fix/issue-21-*) ;;
    *) fail "the item is closed without a recorded merge: $branch" ;;
  esac
  [ -f "$p/demo-fix.txt" ] || fail "the fix the run committed did not reach the base"
  [ "$base" != "$(git -C "$p" rev-parse main)" ] || fail "the base did not advance to the item's merge"
  # The difference the landing merged over is the item's record of it, under the name a later reader looks a reading
  # up by, and on the run's own console while it happens — not only in a transcript nobody opens.
  note=$(jq -r '[.steps[] | select(.name == "outside-write-landing") | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "merges over a difference no process of this run was tied to" \
    "the landing records the difference it merged over"
  assert_contains "$note" "demo-owned.txt" "and it names the path it read, so the owner can act on it"
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the record is printed as the landing is taken"
  # Nothing was attributed to the merge: the path is still the person's, uncommitted, in the tree it was written in.
  assert_eq "?? demo-owned.txt" "$(git -C "$p" status --porcelain -- demo-owned.txt)" \
    "the difference stays in the tree the owner left it in, and is in no commit of the merge"
  assert_contains "$(cat "$GH_STUB_RECORD")" "merged $branch" \
    "the closure's evidence names the merge, so the tracker's fixed-by claim carries what backs it"
}

# The arm that *produces* a refused landing, driven through the run's own merge attempt (issue #883). Both halves of
# the record were pinned at the ends and this one in between was not: `report#theRefusedLandingIsReadFromTheRecord`
# reads what `state.sh done --merge-refused-branch/--merge-refused-path` writes, and builds that record by calling
# `run_state done` itself — a record the run never wrote. `run.sh`'s `merge_committed_branch` records the branch at
# `:516` and the paths at `:520`, and `run.sh:4343` hands both to the state, and no case drove any of it, so the run
# could stop recording a refused landing and every case stayed green while the report printed a landing the run never
# saw.
#
# The difference the landing refuses is the one no reading of *this* item can see. A child that dirties the project's
# tree is a difference the run places in nothing of its own, and since #862 the landing is handed that reading and
# merges over it (`run#mergesOverADifferenceItCannotPlace`); a run that declared the tree exclusive, and one whose
# write a process of the child's own tree made, block the item at `run.sh:3657` with `outside-write` before the merge is
# asked (`run#strictOutsideWriteBlocksTheItem`). So the tree is dirtied by the first item of a two-item run, whose own
# landing merges over it: the second item's readings open on a tree that already carries the paths,
# `project_state_diff` of two equal readings is empty, no reading is handed to its landing, and `merge-item` refuses
# with every path it read.
case_run_doesNotCloseOnAMergeTheBaseCannotTake() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p branch paths log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
    if [ "$n" -eq 1 ]; then
      printf "work in progress\n" > "$LOOP_CHILD_ROOT/uncommitted.txt"
      printf "left behind\n" > "$LOOP_CHILD_ROOT/left-behind.txt"
    fi'
  run_loop "$p" --items 2 --minutes 90 --review on >"$d/run.txt" 2>&1 ||
    fail "the run itself failed: $(tail -25 "$d/run.txt")"
  # The first item's landing merged over the difference it could not place, which is what leaves the paths standing in
  # the tree the second item works in: without the second clause there is nothing for the second landing to refuse.
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the first item closes over the difference the run placed in nothing of its own"
  assert_eq "?? uncommitted.txt" "$(git -C "$p" status --porcelain -- uncommitted.txt)" \
    "and the path it merged over is still uncommitted in the project's own tree"
  # The refusal the run reached, and the record it wrote from its own two values rather than from the note's prose.
  assert_eq "blocked" "$(jq -r '.items[1].result' "$(state_file "$p")")" \
    "a closure whose merge the base cannot take is blocked, not settled"
  assert_eq "unmergeable" "$(jq -r '.items[1].stopReason' "$(state_file "$p")")" \
    "and the record names the base's refusal as the mechanism that stopped it"
  branch=$(jq -r '.items[1].mergeRefused.branch // ""' "$(state_file "$p")")
  case "$branch" in
    fix/issue-22-*) ;;
    *) fail "the refused landing did not record the branch the run asked the merge for: '$branch'" ;;
  esac
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "$branch" \
    "the branch the record carries is the branch the block's own note names"
  paths=$(jq -r '.items[1].mergeRefused.paths // [] | .[]' "$(state_file "$p")")
  assert_contains "$paths" "?? uncommitted.txt" "the path the refusal named is recorded"
  assert_contains "$paths" "?? left-behind.txt" "every path it named, not the first"
  assert_eq "2" "$(jq -r '.items[1].mergeRefused.paths | length' "$(state_file "$p")")" \
    "and exactly the paths it printed after onto the base:, no more"
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "not clean" \
    "the reason names the tree the merge would have landed in"
  # A refused landing is not a landing: nothing of the item is in the base, and no merge is recorded beside the
  # refusal.
  assert_eq "" "$(jq -r '.items[1].merged.branch // ""' "$(state_file "$p")")" \
    "no merge is recorded for an item whose landing was refused"
  [ ! -f "$p/item2-fix.txt" ] || fail "the second item's fix reached the base although its merge was refused"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'issue close 22' "$GH_STUB_RECORD" || true)" \
    "the item is not closed on a fix the base does not have"
  assert_contains "$log" "agent/needs-decision" "it is escalated instead"
  assert_contains "$log" "$branch" "and the escalation names the branch a person must merge"
}

case_run_strictOutsideWriteBlocksTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # `--strict-outside-write yes` is the run that asks to judge the tree: the same write blocks the item, as it did
  # for every run before 2026-10-23
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write outside the worktree blocks the item when the run asked to judge it"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "outside the worktree" "the reason names the tree that changed"
  assert_contains "$note" "demo-owned.txt" "and the path, because the strict run is answerable too"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is not closed"
}

# A swap file in the project tree is not a write the child made (issue #958): the outside-write comparison read every
# difference between two status readings, so an open editor's `*.swp` stopped an item — #950 ended `outside-write` after
# 61 minutes and 15.9 Mtok on `?? .mise.local.toml.swp`. The paths no child could have written are the loop's own
# configuration (`LOOP_WRITE_IGNORE`), and with them the strict run judges the tree as it did before the file appeared.
case_run_anEditorSwapFileIsNotAChildsWrite() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    case "$1" in
      worker*) printf "swap\n" > "$LOOP_CHILD_ROOT/.mise.local.toml.swp"
               mkdir -p "$LOOP_CHILD_ROOT/newmodule/bin"
               printf "class\n" > "$LOOP_CHILD_ROOT/newmodule/bin/x.class" ;;
    esac'
  run_loop "$p" --items 1 --minutes 90 --review off --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a swap file in the project tree does not stop the item"
  assert_not_contains "$note" "outside the worktree" "and no difference is recorded for it: $note"
  assert_eq "class" "$(cat "$p/newmodule/bin/x.class" 2>/dev/null)" \
    "a build directory inside an untracked directory is read file by file, so the pattern sees it"
}

case_run_strictOutsideWriteDiscardsTheReviewRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # the strict run reads a reviewer that wrote anywhere it may not as no reviewer at all
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a reviewer that wrote in the project cannot have been the reviewer under --strict-outside-write yes"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "the review round was discarded" "the round is discarded with a reason"
  assert_contains "$note" "demo-owned.txt" "and the reason names the path that changed"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a discarded round"
}

case_run_leftoverBranchIsRecordedNotDropped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log branch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the first attempt archives a change but leaves no tally in the gate's directory, so the run blocks it — and the
  # branch it committed on stays behind (issue #170)
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the evidence the change cites\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the first attempt\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the first run failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the first attempt is blocked"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)')
  [ -n "$branch" ] || fail "the first attempt left no branch behind"
  git -C "$p" merge-base --is-ancestor "$(git -C "$p" rev-parse main)" "$branch" ||
    fail "the leftover branch carries no work, so this case is not exercising the refusal"

  # The next run's pre-screen can see the branch, so the item is a recorded decision before anything is
  # picked: no budget slot, no worker process, and the branch named on the tracker (issue #175).
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "nothing eligible is an explicit non-error"
  assert_contains "$out" "nothing eligible" "the run says why it stopped"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "no budget slot was spent on the item"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$(state_file "$p")")" \
    "the item is recorded as awaiting a decision rather than dropped"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$(state_file "$p")")" "fix/issue-21-" \
    "the recorded verdict names the branch"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started for it"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the previous attempt's work is escalated, not thrown away"
  assert_contains "$log" "status/on-hold" "and the item is put on hold"
  assert_contains "$log" "fix/issue-21-" "the comment names the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# The pre-screen cannot see a branch that did not exist when it ran, so the start's own check stays the
# authoritative one — and what that check does with the branch is decided by what the branch carries: a blocked
# attempt (commits, no archived change of its own) is renamed aside and the item worked, so an attempt that
# appears while the run is open cannot park the item on a decision nobody stated (#232).
case_run_branchThatAppearsWhileTheRunIsOpenIsSetAside() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # the first item's worker leaves a previous attempt's branch behind for the second item: the two fixture
  # titles slug to the same tail on purpose, so the case can name the second item's branch without
  # duplicating the run's own slugify. The branch points at the base — every patch it carries is the base's —
  # so #228 reads it as a leftover to reuse rather than as work, and the guarantee this case owns is that the
  # run works #22 instead of parking it (the set-aside path for an unarchived *unlanded* attempt is
  # `worktree#setsAsideABlockedAttemptAndStartsFresh`'s). Each worker also writes a branch-named file, so the
  # two items' patches differ: `merge-item` (#229) reads patch identity, and two byte-identical changes would
  # otherwise be one patch the base already carries.
  # Each worker also writes an archived change of its own, named after the branch it found itself on: the base
  # advances with every merge (issue #252), so a second item whose only change repeated the first item's would be a
  # tree that genuinely carries no change of its own — which the run blocks on purpose, and which is not this
  # case's subject.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*)
       current=$(git rev-parse --abbrev-ref HEAD)
       printf "%s\n" "$current" > "branch-$(printf %s "$current" | tr / _).txt"
       change="openspec/changes/archive/2026-01-01-fix-$(printf %s "$current" | tr / _)"
       mkdir -p "$change/evidence"
       printf "archived\n" > "$change/proposal.md"
       cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
       case "$current" in
         fix/issue-21-*)
           git branch "fix/issue-22-${current#fix/issue-21-}" HEAD
           ;;
       esac
       ;; esac'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1) || { printf '%s\n' "$out" | tail -25 >&2; fail "the run itself failed"; }
  assert_eq "2" "$(jq -r '.items | length' "$(state_file "$p")")" "both items were recorded"
  assert_eq "done" "$(jq -r '.items[] | select(.issue == 22) | .result' "$(state_file "$p")")" \
    "the item whose leftover branch appeared while the run was open is worked, not parked"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-22-*' | wc -l | tr -d ' ')" \
    "a branch whose patches the base carries needs no set-aside"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision is stated for a branch that carries no patch of its own"
  assert_contains "$log" "issue close 22" "the item is closed on its own work"
}

# An item whose earlier attempt *finished* — its branch carries one archived change the base does not have
# and a verification record that is green — is an item no later path could take: `start-item` refuses the
# branch and two such refusals end a run (issue #176). The branch is merged onto the base and the item is
# closed through the run's own closure path, with the branch, its commits and the evidence it was checked
# for recorded in the run state and named in the report.
# A branch is a later run's only view of an earlier attempt, so the verdict a reviewer reached has to live on
# it: the run commits the refusal into the change's own evidence directory, on the item's branch (#185).
case_run_recordsAFailedReviewOnTheBranch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p branch files out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the fix is claimed over a scenario the diff never exercises
LOOP-BLOCKING: 1
VERDICT: FAIL'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"

  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "two failed rounds block the item"
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the run left no item branch"
  files=$(git -C "$p" ls-tree -r --name-only "$branch")
  printf '%s\n' "$files" | grep -q 'openspec/changes/archive/.*/evidence/review-failed-round-2\.md' ||
    fail "the reviewer's verdict does not travel with the change: $(printf '%s' "$files" | grep evidence || true)"
  assert_contains "$(git -C "$p" log --format=%s "$branch" | head -1)" "failed round 2" \
    "and it is a commit on the branch, not a machine-local file"
  # The round's answer is written once (issue #975): the same record is written when the answer arrives, so the write
  # the run makes on its way out of a last-round refusal finds it already there and adds nothing — a second commit,
  # or a death on git's "nothing to commit", is what the idempotent arm exists to prevent.
  assert_not_contains "$out" "could not be recorded" \
    "the last-round write finds the answer already on the branch and adds nothing"
  assert_eq "1" "$(git -C "$p" log --format=%s "$branch" | grep -c 'failed round 2' || true)" \
    "and the round carries one answer, not two"
  assert_contains "$out" "already recorded" \
    "and the write the run makes on its way out reports the record as already on the branch"
}

# A round that answered *no* is an answer, and it is written beside the round it answers (#975). The refusal used to
# be written after the loop, where only the last round is known, so a round that refused and was then repaired left
# its announcement and nothing else: measured over the archive 2026-11-19, 156 `review-round-1-requested.md`, 76
# `review-round-1-passed.md`, 62 `review-round-2-requested.md` and 2 `review-failed-round-1.md`, against roughly 80
# rounds that did not pass at their first round — the rate was derivable only by subtracting two other markers, and
# only where both survived.
case_run_aRefusedRoundLeavesAnAnswerBesideItsAnnouncement() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p files
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  printf 'BLOCKING: the change restates the requirement instead of stating a contract\nLOOP-BLOCKING: 1\nVERDICT: FAIL\n' > "$d/reviewer-fail.txt"
  printf 'VERDICT: PASS\n' > "$d/reviewer-pass.txt"
  # Round 1 refuses and round 2 accepts the rework, so the refusal is *not* the last round: it is exactly the round
  # the post-loop write never reaches.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "case \"\$1\" in
  reviewer-prompt-1.md) cp \"$d/reviewer-fail.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
  reviewer-prompt-2.md) cp \"$d/reviewer-pass.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the round that accepted the rework closes the item"
  files=$(git -C "$p" ls-tree -r --name-only main -- openspec/changes/archive/2026-01-01-fix-demo/evidence)
  assert_contains "$files" "review-round-1-requested.md" "the refused round was announced before its reviewer ran"
  assert_contains "$files" "review-failed-round-1.md" "and the round that answered no is recorded beside it"
  assert_contains "$files" "review-round-2-passed.md" "the round that answered yes is still recorded as it was"
  assert_not_contains "$files" "review-failed-round-2.md" "no refusal is written for the round that passed"
}

# The round is readable from the branch in both directions, which is what makes an unanswered one a fact rather
# than a silence: the run announces the round before its reviewer starts and records the answer when it arrives
# (issue #262). Without the announcement the only record of a round is its refusal or its pass, so a reviewer
# killed mid-answer left a branch that read exactly like a passed one.
case_run_announcesAndRecordsTheReviewRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p evidence commits
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"

  evidence=$(git -C "$p" ls-tree -r --name-only main -- openspec/changes/archive/2026-01-01-fix-demo/evidence)
  assert_contains "$evidence" "review-round-1-requested.md" \
    "the round is announced on the branch before the reviewer runs"
  assert_contains "$evidence" "review-round-1-passed.md" "and the answer is recorded when it arrives"
  commits=$(git -C "$p" log --format=%s main)
  assert_contains "$commits" "round 1 requested" "the announcement is a commit on the branch"
  assert_contains "$commits" "round 1 passed" "and so is the answer"
}

# The order the two judgements happen in, which is the whole of issue #758: the diff is read **before** the item's one
# gate, so a finding a reader can make from the diff alone costs one pass instead of a gate and a second full pass —
# measured on the loop's archive, 61 % of 227 items' spend (1 581 of 2 591 Mtok) is charged after the earlier of an
# item's first gate and its first focused suite run (`tools/loop-spend.py`'s predicate before #1008 split the two),
# and 117 child sessions ran the gate three times or more. The case stages the sequence a real item takes: the change
# child stops at the diff, the reviewer refuses what it reads, and the child that runs the gate is handed the findings.
# What it asserts that the older order cannot produce: the reviewer's round is logged before the gate command is
# reached, the findings are in the gate child's prompt, and the item still spends exactly one gate.
case_run_thePreGateReviewRunsBeforeTheGate() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p order extra out state pre_prompt gate_prompt refuse
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The order the work happened in, written by the children themselves: the stub stands in for a child, so a child's
  # own action is where "this round was read" and "the gate was reached" are observable at all. The round that reads
  # before the gate refuses the diff (one blocking finding), and the round after the gate passes it — the shape the
  # split exists for, because the refusal is answered before the item's one gate is spent.
  order="$d/order.log"; : > "$order"
  refuse="$d/pre-gate-fail.txt"
  printf 'LOOP-BLOCKING: 1\nBLOCKING: the tasks the change claims are done name a case the tree does not hold\nVERDICT: FAIL\n' \
    > "$refuse"
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) printf 'review\n' >> $(printf '%q' "$order"); cp $(printf '%q' "$refuse") "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-*) printf 'VERDICT: PASS\n' > "\$PI_STUB_REPORT_REVIEWER" ;;
  worker-gate-prompt.md) printf 'gate\n' >> $(printf '%q' "$order") ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The tail is the child that writes the item's verdict, and the shape it answers in is the one it always had.
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "review gate" "$(paste -sd' ' "$order")" \
    "the round is read before the gate child is started"
  # The prompt the change child was handed is what tells it to stop at the diff; the other fragment would have run the
  # gate in that child, and a round after it would have nothing left to read.
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt.md")" "The gate is not yours this item" \
    "the change child is told the gate is deferred"
  pre_prompt="$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md"
  [ -f "$pre_prompt" ] || fail "the run read no diff before the gate: no prompt at $pre_prompt"
  assert_contains "$(cat "$pre_prompt")" "This round is read before the gate" \
    "the reviewer is told it reads the diff before the gate"
  gate_prompt="$p/.pi/issue-loop/items/21/worker-gate-prompt.md"
  [ -f "$gate_prompt" ] || fail "the run started no gate child: no prompt at $gate_prompt"
  assert_contains "$(cat "$gate_prompt")" "BLOCKING: the tasks the change claims are done name a case the tree does not hold" \
    "the round's findings reach the prompt of the child that runs the gate"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item runs exactly one gate child"
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-round2.md$' "$PI_STUB_LOG" || true)" \
    "and the refusal bought no rework pass, which is where a second gate would have come from"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")] | length' "$state")" \
    "the round before the gate is a step on the item"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" "the item closes on the same one gate"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "the round before the gate is not a round of the review budget"
}

# The round before the gate reads a diff its own cap halved (issue #969). The cap cuts each part of the round's input
# at `LOOP_REVIEW_INPUT_MAX_BYTES`, and an input cut past half is a diff whose middle the round cannot see. The record
# of 2026-11-18T22:18Z does not make such a cut the cause of a round ending at `LOOP_CHILD_TURNS_MAX_REVIEWER_PRE_GATE`:
# the three pre-gate rounds that ended there with no verdict had no pre-gate input cut past half. The same record has
# the cap cutting 5 of 8 review inputs — 67 % of #901's, 67 % of #902's, 47 % of #894's, 38 % of #931's, 5 % of #963's
# — and `reviewer-pre-gate` spending 60.3 Mtok (25 % of the run's 240.6 Mtok). A larger cap moves the cut rather than
# removing it, so the share the cut already measured is read as the round's precondition: past half, no child is
# launched and the item records why, while the gate child and the item's first round run exactly as they did.
case_run_aPreGateRoundItsCapHalvedIsSkipped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf order extra out state pct scale
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The order the work happened in, written by the children themselves: the point of the case is which children the
  # run started, and the stub is the only place a child's own start is observable at all.
  order="$d/order.log"; : > "$order"
  extra=$(cat <<EOF
case "\$1" in
  worker-prompt.md) awk 'BEGIN { for (i = 1; i <= 100; i++) printf "line %03d of the diff the cap cuts\n", i }' >> demo-fix.txt ;;
  worker-gate-prompt.md) printf 'gate\n' >> $(printf '%q' "$order") ;;
  reviewer-prompt-*) printf 'review\n' >> $(printf '%q' "$order") ;;
  reviewer-pre-gate-prompt*) printf 'pre-gate\n' >> $(printf '%q' "$order") ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  # A cap the staged diff is mostly over: 100 lines of a new file, cut back to its head at 1 000 B.
  conf="$d/halved.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=1000/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=1000' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  # The round is not launched: no prompt is rendered for it and no child is started on it. Both halves are asserted,
  # because a prompt the run rendered and did not start would still be a round it paid to compose.
  assert_eq "0" "$(grep -c '^prompt: reviewer-pre-gate-prompt' "$PI_STUB_LOG" || true)" \
    "a diff the cap cut past half launches no round before the gate"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md" ] &&
    fail 'the run composed the prompt of the round it had just skipped'
  # And what decided it is still on disk, so a later reader re-takes the figure from the record.
  scale=$(cat "$p/.pi/issue-loop/items/21/review-pre-gate.scale" 2>/dev/null || true)
  pct=$(printf '%s\n' "$scale" | sed -n 's/.* (\([0-9]*\) %).*/\1/p')
  [ -n "$pct" ] || fail "the skipped round recorded no share of what the cap cut: $scale"
  [ "$pct" -gt 50 ] || fail "the case staged a cut under half ($pct %), so it is not the halved run it claims: $scale"
  [ -f "$p/.pi/issue-loop/items/21/review-pre-gate.cut.md" ] ||
    fail 'the index of what the cap cut was not written beside the scale'

  # The item records the skip and the share beside its other review fields.
  assert_eq "skip" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].status' "$state")" \
    "the item records the round as skipped"
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].note' "$state")" 'its input is halved' \
    "and the reason names the share that decided it"
  # The share is in the step's note and not in `metrics.reviewInput`: that field carries the cut of the round the
  # review budget ran (round 1 cuts the same diff at the same cap), and overwriting it here would say the skipped
  # round was one the budget read.
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].note' "$state")" 'B cut (' \
    "and the reason carries the figure the cap cut, not just its name"
  assert_contains "$(jq -r '.items[0].metrics.reviewInput' "$state")" 'review-1.cut.md' \
    "the field the item keeps for a cut is round 1's, which is the round the budget read"

  # The gate child and the item's first round still run, in that order: the round is advisory by its own contract, so
  # the item's one gate decides it, and the round that reads the same diff for the review budget is untouched.
  assert_eq "gate review" "$(paste -sd' ' "$order")" \
    "the gate child and round 1 run, in that order, on the diff the skipped round never read"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "round 1 is the round the review budget records"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" "and the item closes on its gate"

  # The report names the skip as its own class: not `undecided` (no round ran and did not answer) and not `never
  # reviewed` (which is what an item with no round of the budget would otherwise read as).
  out=$(run_report "$p") || fail 'the report failed'
  assert_contains "$out" "1 pre-gate round skipped" "the report counts the skipped round as its own class"
  assert_contains "$out" "1/1 first rounds passed" "and round 1's verdict is the item's class"
}

# The other half of the same rule (issue #969): a cut under half is a diff a round reads whole enough to judge, so it
# still runs — #963's 5 % cut is the population the rule must keep, and skipping it would drop a round that was going
# to answer. The case stages a real cut (the cap removes bytes, and the scale records the share) and asserts the share
# it staged is under half, so a fixture that drifted past the figure cannot pass as this case.
case_run_aPreGateRoundUnderHalfItsCapStillRuns() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf extra out f pct scale refuse
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round refuses the diff with no blocking finding: the item's record then carries **its** verdict and not round
  # 1's, so `reviewVerdict` is what this case reads the round by.
  refuse="$d/pre-gate-fail.txt"
  printf 'LOOP-BLOCKING: 0\nVERDICT: FAIL\n' > "$refuse"
  extra=$(cat <<EOF
case "\$1" in
  worker-prompt.md) awk 'BEGIN { for (i = 1; i <= 100; i++) printf "line %03d of the diff the cap cuts\n", i }' >> demo-fix.txt ;;
  reviewer-pre-gate-prompt*) cp $(printf '%q' "$refuse") "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The item ends on its gate, so no round of the review budget runs and the pre-gate round's verdict is the one the
  # item keeps.
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  conf="$d/under-half.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=3200/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=3200' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")

  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "a diff the cap cut under half is still read before the gate"
  scale=$(cat "$p/.pi/issue-loop/items/21/review-pre-gate.scale" 2>/dev/null || true)
  pct=$(printf '%s\n' "$scale" | sed -n 's/.* (\([0-9]*\) %).*/\1/p')
  [ -n "$pct" ] || fail "the round was cut and the run recorded no share of it: $scale"
  [ "$pct" -lt 50 ] || fail "the case staged a cut past half ($pct %), so it is not the under-half run it claims: $scale"
  # Its verdict is the one the item records, and no skip is recorded beside it.
  assert_eq "FAIL" "$(jq -r '.items[0].metrics.reviewVerdict' "$f")" \
    "the verdict of the round that read the under-half diff is the one the item keeps"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and it is counted as a round of the review budget"
  assert_eq "ok" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].status' "$f")" \
    "the step the skipped round writes is not written for this one"
  out=$(run_report "$p") || fail 'the report failed'
  assert_not_contains "$out" "pre-gate round" "and the report counts no round skipped"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item still ends on its gate, not on the round"
}


# The round before the gate is advisory by its own words (`prompts/pre-gate-review.md`): what it may do is hand
# findings to the child that runs the gate, and it is not a round of the review budget. An answer that never arrived
# is therefore not a refusal (issue #953): measured on the run of 2026-11-17T10:58Z, two items (#916 and #917) saw
# their reviewer answer the run with a question (`Want me to execute review against diff?`), the byte-identical retry
# asked the same question, and the second cut refused an item whose gate had never been started — 20.4 Mtok and 3
# commits handed to a person. The round is recorded `unanswered` and the gate child runs: the gate supplies the item's
# only verdict, which is what it was going to do anyway.
case_run_aPreGateReviewCutTwiceIsUnansweredAndTheGateDecides() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state interrupted extra gate_prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # An answer that arrives without its closing verdict line, twice: the transport cut it, no reviewer refused it. Only
  # the round before the gate answers that way, so the case measures the round under test rather than a reviewer that
  # never writes a verdict.
  interrupted="$d/interrupted.txt"
  printf 'the round was interrupted before it graded anything\n' > "$interrupted"
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) cp $(printf '%q' "$interrupted") "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The item ends on the gate child's answer, which is the point: the run let the gate supply the verdict the round
  # never reached. The child blocks the item for a reason of its own rather than for a red tally, so the case pays no
  # base-red attribution it is not about.
  printf 'LOOP-VERDICT: blocked\nLOOP-ROOT-CAUSE: the gate child could not settle the evidence pointer\nLOOP-GATE: tests=1 failures=0 (fixture)\n' \
    > "$d/gate-report.txt"
  export PI_STUB_REPORT_GATE="$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "a round cut on its way to the file is asked once more"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "and the diff it never answered is gated: the gate child is started"
  gate_prompt="$p/.pi/issue-loop/items/21/worker-gate-prompt.md"
  [ -f "$gate_prompt" ] || fail "the run started no gate child: no prompt at $gate_prompt"
  assert_contains "$(cat "$gate_prompt")" "the round before the gate never answered" \
    "and the gate child is told the round handed nothing forward, not that it found nothing"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "the item is recorded blocked"
  assert_eq "child-blocked" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "on the gate child's own answer, not on the round that answered nothing"
  assert_eq "unanswered" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "the round that never answered is recorded as unanswered"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "and the round the run paid for is counted"
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")] | .[0].note' "$state")" "unanswered" \
    "and the step names the round as unanswered on the item"
  assert_not_contains "$(jq -r '.items[0].note' "$state")" "cut short twice" \
    "no reason says a reviewer refused a change nobody read"
  # The round after the gate is not asked: the gate child's own block ended the item, which is the arm a block has
  # always taken.
  assert_eq "0" "$(grep -c '^prompt: reviewer-prompt-1' "$PI_STUB_LOG" || true)" \
    "no review round after the gate was started on a blocked item"
  # The change the change child left is committed before the round reads it, and the gate child measured that tree.
  assert_contains "$(git -C "$p" ls-tree -r --name-only "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)")" \
    "demo-fix.txt" "the change the round never read is on the branch, and the gate child measured it"
}

case_run_aPreGateReviewEndedAtItsBoundNamesIt() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round before the gate ended at the reviewer's turn bound: its transcript carries the bound, the key it is
  # recorded in and the count that reached it, and the reason the item carries quotes that line. `one of its spend
  # bounds` named neither, so a person reading the item could not tell the turn bound from the context bound even
  # though the transcript beside them said which one fired (issue #829).
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) printf '%s\\n' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "a round the run's own bound ended is cut, not blocked"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // "null"' "$state")" \
    "and the class a bound leaves on the item, before the gate as much as after it (the run's item #898)"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "with the key the bound is recorded in, read from the line the reason quotes"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its record carries the cut, not a refusal no reviewer made"
  assert_contains "$(jq -r '.items[0].note' "$state")" "turn bound of 3 turns" \
    "the reason on the item names the bound that ended the round and the figure it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_REVIEWER" \
    "and the key that bound is recorded in, so the two bounds are not offered in place of the one that fired"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the pre-gate reviewer" \
    "and the round it names is the one before the gate"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-retry.md" ] ||
    fail "a round a bound ended was retried as if the transport had cut it"
  # …and the round was restarted in this run before it was given up on (issue #918), so the stub's bound line is
  # written for every pre-gate prompt: a second bound is what makes the item's cut, and the restart is the round's
  # own fact rather than the item's.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-restart.md" ] ||
    fail "the round before the gate was not restarted after the bound ended it"
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" "the round before the gate · LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "and the record names the round the bound ended, beside the file it had written"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-restart.md")" "{{REVIEW_RESTART}}" \
    "the restart's own section is substituted into its prompt, not left as a placeholder"
  assert_eq "0" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "no gate child is started on a diff nobody read"
  assert_eq "0" "$(grep -c '^prompt: reviewer-prompt-1' "$PI_STUB_LOG" || true)" \
    "and the round after the gate is not asked either"
}

case_run_aRoundCutTwiceKeepsBothReadingsFindings() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state bound_line extra findings note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round before the gate is ended at the reviewer's turn bound, restarted, and ended at the same bound again —
  # so the item is cut with no answer to read. #918's restart handed the first reading's findings to the restart in
  # its **prompt** and wrote none of them down, so the run bought two readings of a change nobody will read again
  # (issue #987): 8 of the 12 restarts the archive paid for after #918 were ended at a bound a second time, and
  # #892's round had 90 % of its diff cut before the bound ended it either way.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt-restart*)
    printf '%s\\n' 'BLOCKING: the restart names finding B' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt*)
    printf '%s\\n' 'BLOCKING: the first reading names finding A' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "BLOCKING: the first reading names finding A" \
    "the file quotes what the first reading wrote, which the run had already paid for"
  assert_contains "$(cat "$findings")" "BLOCKING: the restart names finding B" \
    "and what the restart wrote beside it, so one reading is not offered in place of the other"
  assert_contains "$(cat "$findings")" "pre-gate-review.md" \
    "and the report the first reading's whole stands in, so the quote is checkable"
  assert_contains "$(cat "$findings")" "pre-gate-review-restart.md" "and the restart's own report"
  note=$(jq -r '.items[0].note' "$state")
  assert_contains "$note" "review-findings.md" "the item's own note names the file, so the caller learns it exists"
  assert_contains "$out" "review-findings.md" \
    "and the report's resume line carries that note, the one line a caller gets about a cut item"
}

# The reading a restart replaced is not the round's first attempt: a round whose answer was cut on its way to the
# file is asked again (`<round>-retry.md`), and it is that retry the restart stands in place of. A predicate that
# reads the replaced reading off the restart's own name reaches back past the retry to the empty attempt before it,
# so the file quotes a reading that wrote nothing and the findings the run paid a session for are in no record the
# item keeps (issue #1045).
case_run_aRestartQuotesTheRetriedReadingItReplaced() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state findings bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Three asks for one answer: the first is cut on its way to the file, the retry is ended at the reviewer's turn
  # bound, and the restart is ended at the same bound again — so the item is cut and the reading the restart replaced
  # is the retry's, the only one of the three that wrote a finding.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt-restart*)
    printf '%s\\n' 'BLOCKING: the restart names finding C' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt-retry*)
    printf '%s\\n' 'NOTE: the retried reading names finding B' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt*)
    printf '%s\\n' 'Scenario 1 PASS, 2 PASS, and the answer was cut on its way to the file' > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "NOTE: the retried reading names finding B" \
    "the first section quotes the reading the restart replaced, which is the retry and not the empty attempt before it"
  assert_contains "$(cat "$findings")" "pre-gate-review-retry.md" "and names that reading's own report, so the quote is checkable"
  assert_contains "$(cat "$findings")" "BLOCKING: the restart names finding C" "and the restart's own reading stands beside it"
  assert_not_contains "$(cat "$findings")" "wrote no" \
    "and the file names no reading that wrote nothing, because the reading it replaced wrote a finding"
}

# A restart is asked again in its own turn: its answer is cut on its way to the file, so the run asks once more
# (`<round>-restart-retry.md`) and that retry is ended at a bound. The reading the retry replaced is the restart's,
# not the round's first answer — a name-derived reading reaches back past the restart to a reading the retry was
# never handed (issue #1045).
case_run_aRetriedRestartQuotesTheReadingItRetried() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state findings bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Round 1 is ended at the turn bound, the restart's answer is cut on its way to the file, the one retry of that
  # restart is ended at the same bound again — the round's second bound is the item's cut, and the two readings are
  # the restart's and the retry's.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-prompt-1.md)
    printf '%s\\n' 'BLOCKING: the round names finding A' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-restart.md)
    printf '%s\\n' 'NOTE: the restart opened with finding B' > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-restart-retry.md)
    printf '%s\\n' 'BLOCKING: the retried restart names finding C' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "NOTE: the restart opened with finding B" \
    "the first section quotes the reading the retry replaced, which is the restart's own report"
  assert_contains "$(cat "$findings")" "reviewer-report-1-restart.md" "and names that reading's report, so the quote is checkable"
  assert_contains "$(cat "$findings")" "BLOCKING: the retried restart names finding C" "and the retry's own reading stands beside it"
  assert_not_contains "$(cat "$findings")" "the round names finding A" \
    "and the round's first answer — a reading the retry was never handed — is not quoted in its place"
}

case_run_mergesAFinishedAttemptAndClosesTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # a previous attempt that finished: one archived change, the red-on-HEAD XML beside the green gate XML —
  # exactly what the two branches #176 was measured on carried
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "adopting a finished attempt is an explicit non-error"
  assert_contains "$out" "adopted: branch $branch" "the run names the branch it merged"
  [ "$(git -C "$p" rev-parse main)" != "$base" ] || fail "the base did not move onto the merged branch"
  # The branch the run merged is removed once the run merged it — the work is in the base, and the branch
  # itself was a leftover — so the commits it carried are what the base is asked about.
  [ -z "$(git -C "$p" branch --list "$branch")" ] || fail "the run left the branch it merged behind: $branch"
  for c in $(jq -r '.items[0].merged.commits' "$(state_file "$p")" | tr ',' ' '); do
    git -C "$p" merge-base --is-ancestor "$c" main || fail "the finished attempt's commit $c is not on the base"
  done
  [ -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the archived change did not travel with the merge"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded as done"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "with the closed verdict"
  assert_eq "$branch" "$(jq -r '.items[0].merged.branch' "$(state_file "$p")")" "the branch it merged is recorded"
  assert_contains "$(jq -r '.items[0].merged.evidence' "$(state_file "$p")")" "TEST-adopted.xml" \
    "and the verification record it was checked for"
  assert_eq "0" "$(jq -r '.excluded | length' "$(state_file "$p")")" "the adopted item is no longer a decision"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "and it is not queued as work either"
  assert_contains "$out" "merged finished attempts: #21" "the report names the merge"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "issue close 21" "the item is closed on the tracker"
  assert_contains "$log" "status/fixed-by" "with the fixed-by label"
  assert_not_contains "$log" "agent/needs-decision" "and no decision is left on it"
}








# A run's success path commits the item's work on the item's own branch and then closes the item; the only
# merge in the loop was the adoption of a *previous* attempt, which needs the item to be visited again, so a
# closed item's fix stayed on `fix/issue-N-…` while the tracker read `status/fixed-by` — measured 2026-10-20 on
# #201, whose two commits a person fast-forwarded onto `main` by hand 35 minutes later (issue #229). The run
# merges the branch it committed before it closes the item.
case_run_mergesItsCommittedBranchBeforeClosing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p runlog branch commits c log
  d=$(scratch); p=$(new_project)
  runlog="$d/run.txt"
  run_one_item "$p" "$d" --review on >"$runlog" 2>&1 || fail "the run itself failed: $(cat "$runlog")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the reviewed item is closed"
  # The branch the run committed on is gone once the run merged it: the work is in the base, and the branch
  # itself was the run's own leftover. The commits it carried are what the record keeps.
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -z "$branch" ] || fail "the run left the branch of the item it closed behind: $branch"
  commits=$(jq -r '.items[0].merged.commits' "$(state_file "$p")")
  [ -n "$commits" ] && [ "$commits" != "null" ] || fail "the run recorded no merged commits"
  last=$(printf '%s' "$commits" | awk -F, '{print $NF}')
  git -C "$p" merge-base --is-ancestor "$last" main ||
    fail "the item was closed with its fix on the branch it merged, which the base does not have"
  [ -f "$p/demo-fix.txt" ] || fail "the fix the run committed did not reach the base"
  assert_eq "$(git -C "$p" rev-parse "$last")" "$(git -C "$p" rev-parse main)" \
    "the base is the merge of the branch, not a second commit of its own"
  # The closure's own account of the merge, which is what a reader has left once the run's state is replaced by
  # the next run's: the branch it merged, the commits it carried, and the closure's evidence naming both.
  recorded=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  case "$recorded" in
    fix/issue-21-*) ;;
    *) fail "the run did not record the branch it merged: $recorded" ;;
  esac
  for c in ${commits//,/ }; do
    git -C "$p" merge-base --is-ancestor "$c" main || fail "the recorded commit $c is not on the base"
  done
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "and the base the run recorded is the merge, so the next item builds on it"
  # The landing's own commit, which is what the pipeline it caused is scored for (issue #709): the record carries the
  # commit the merge made — the base the run advanced to — and this tree's tracker fixture answers no run of it, so
  # the landing is recorded unscored rather than as one that did not redden `main`.
  assert_eq "$(git -C "$p" rev-parse main)" "$(jq -r '.items[0].merged.sha' "$(state_file "$p")")" \
    "the record carries the commit the landing made"
  assert_eq "null" "$(jq -r '.items[0].landedReddenedMain' "$(state_file "$p")")" \
    "and its score is unscored, because no run of that commit is answered for here"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "merged $recorded (commits $commits) onto the base" \
    "the closure's evidence names the merge, so the tracker's fixed-by claim carries what backs it"
}

# The base a run hands each item is the run's own variable, and a merge advances it (issue #252).
# `merge_committed_branch` declared `base` in its own `local` list, so `loop_state set-base` moved the state file
# while the run kept the commit it read once at its start: every later item was handed the run-start commit as
# `BASE=`, and its review diff carried every change the run had already merged. Measured 2026-10-22: by item #116
# the round-1 diff was 441 KB and named ten archived changes of items that had closed hours before, and a
# falsification was recorded `skipped` because the tree was compared with a base several merges old. Two items
# closed by merge in one run — the second one's prompt and diff carry nothing of the first.
case_run_theBaseAdvancesWithEveryMerge() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p run_log first_merge prompt diff run_start
  d=$(scratch); p=$(new_project)
  run_start=$(git -C "$p" rev-parse main)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
'
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the first item closed"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" "the second item closed"
  first_merge=$(jq -r '.items[0].merged.commits' "$(state_file "$p")" | awk -F, '{print $NF}')
  [ -n "$first_merge" ] && [ "$first_merge" != "null" ] || fail "the first item's merge commit was not recorded"
  [ "$first_merge" != "$run_start" ] || fail "the first item's merge is the run's start — nothing advanced"
  prompt=$(cat "$p/.pi/issue-loop/items/22/worker-prompt.md")
  assert_contains "$prompt" "$first_merge" \
    "the second item is handed the first item's merge as its base, not the run-start commit"
  diff=$(cat "$p/.pi/issue-loop/items/22/review-1.diff")
  assert_contains "$diff" "item2-fix.txt" "the round-1 diff is the second item's own change"
  assert_not_contains "$diff" "item1-fix.txt" \
    "and it carries nothing the first item landed, which the base already has"
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "the state's base and the run's own agree"
}

# A kept worktree carries the test results a build wrote, and a child the round cap ended leaves the half-written
# state of its own gate behind (issue #253: item #116's killed Gradle left
# `auto/build/test-results/testDebugUnitTest/binary/in-progress-results-generic.bin`, and the next gate failed with
# `java.io.EOFException` on infrastructure instead of on a case). Before the run read the gate's own tally directory
# it read the gate's evidence out of the tree after a worker, so a directory an earlier item wrote was counted as the
# next item's gate — and the refusal it owes could not fire against it. The first item here leaves a green tally in
# the gate's directory; the second writes a change and claims a gate, but no tally of its own.
case_run_staleTestResultsAreNotThisChildsGate() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p run_log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence"
    printf "archived\n" > "$change/proposal.md"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
    if [ "$n" -eq 1 ]; then
      mkdir -p app/build/test-results/loop-gate
      printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
      cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    fi
'
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the first item closes on the gate its own worker ran"
  assert_eq "blocked" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "the second item is not closed on a test result its own gate never wrote"
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" \
    "the block names the gate result it could not find"
  assert_contains "$(cat "$run_log")" "app/build/test-results" \
    "and the run names the stale results it removed before that child"
}

# The merge is only taken on a verification that is green: a branch whose archived change carries no passing
# verification record — a blocked attempt carries only the red-on-HEAD XML — keeps its refusal, its escalation
# and the person who owns the decision, and nothing is merged (issue #176).
case_run_doesNotMergeAnAttemptWithoutAGreenVerification() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="2" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "the refusal is an explicit non-error"
  assert_not_contains "$out" "adopted:" "nothing is merged without a green verification record"
  assert_contains "$out" "carries no green verification record" "the refusal names what it looked for"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the change was merged although its verification is not green"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "no item was recorded as merged"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$(state_file "$p")")" \
    "the branch is still the owner's decision"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$(state_file "$p")")" "$branch" \
    "the recorded verdict names the branch"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the previous attempt's work is escalated, not thrown away"
  assert_contains "$log" "$branch" "and the escalation names the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# An adoption's refusal is the adoption's own result, not the owner's question (#794). A branch the pre-screen
# excluded is decided by what it carries, and its refusal has two kinds: one about the branch's own evidence —
# no archived change of its own, no green verification, a reviewer's refusal — which is the owner's, and one
# about the merge's inputs — the tree it lands in, the base it replays onto, the replay itself — which is the
# loop's, because the next run finds the first clean once the dirt is gone. `adopt_finished_exclusions` printed
# both and discarded both (`adopt_finished_attempt "$issue" "$branch" >&2 || true`), so the tracker kept only
# the pre-screen's reading of the same branch and the item was escalated. Measured 2026-11-06 on #760: excluded
# at 06:28Z for a branch `branch-state` read `adoptable` the whole time, whose adoption had failed on a project
# tree that was not clean — 12 h after the owner had answered the item's only real question, and one of the ten
# decision slots of that run.
# The same rule at the pre-screen's adoption (issue #862). `adopt-item` merged a previous attempt's finished branch
# onto the base only over a tree `git status` found clean, and the tree it lands in is the project's own — the one a
# person edits while a run is open. The run has read that tree once already: its pre-flight refuses one that is not
# clean (#798), and no child of this run exists before the pre-screen, so a difference the adoption meets there is
# one this run can tie to nothing of its own. It is recorded and merged over, exactly as it decides nothing anywhere
# else — the item's work finished, was verified and was reviewed, and it is not dropped for a path its own attempt
# never wrote (issue #862's count: 5 of the 145 archived states carry `unmergeable`).
case_run_anAdoptionLandsOverADifferenceItCannotPlace() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/gh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base tip log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # a previous attempt that finished: one archived change of its own, the red-on-HEAD XML beside the green gate
  # XML — every input `adopt-item` decides on, so only the tree can refuse this branch
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)
  tip=$(git -C "$p" rev-parse "$branch")
  # The tree the merge lands in is dirtied while the run is *live*: a tree that is already dirty when the run starts
  # is refused by the start-time pre-flight, before any adoption (#798). The dirt arrives with the run's first tracker
  # read — the one the decision cap makes, before the pre-screen — which is the window a person's edit occupies, and
  # it is a difference no process of this run wrote.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *"issue list"*) printf "work nobody committed\\n" > "%s" ;; esac\nexec %s "$@"\n' \
    "$p/uncommitted.txt" "$LOOP_ISSUE_FIXTURES/gh" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  export PATH="$d/bin:$PATH"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "an adoption that lands is an explicit non-error"
  assert_contains "$out" "adopted: branch $branch" "the branch the previous attempt finished is adopted"
  # The landing's own reading travels on the console, and names the paths the difference carries: a record that names
  # none is a sentence the owner cannot act on (#285).
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the adoption records the difference it merged over"
  assert_contains "$out" "uncommitted.txt" "and names the path it read"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the previous attempt's commit"
  [ -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the change the previous attempt archived did not reach the base"
  [ "$base" != "$tip" ] || fail "this case's two commits are the same, so it cannot tell a merge from no merge"
  # the item the adoption finished is closed, and its record carries what the landing merged over
  assert_eq "closed" "$(jq -r '.items | map(select(.issue == 21)) | last | .verdict' "$(state_file "$p")")" \
    "the item the adoption finished is closed"
  assert_contains "$(jq -r '.items | map(select(.issue == 21)) | last | .note' "$(state_file "$p")")" "uncommitted.txt" \
    "and its record carries the difference the landing merged over"
  assert_eq "$branch" "$(jq -r '.items | map(select(.issue == 21)) | last | .merged.branch' "$(state_file "$p")")" \
    "and the closure names the branch it merged, so the fixed-by claim carries what backs it"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "1" "$(printf '%s\n' "$log" | grep -c 'issue close' || true)" \
    "the item is closed on the tracker, because the base carries its fix"
  assert_eq "?? uncommitted.txt" "$(git -C "$p" status --porcelain -- uncommitted.txt)" \
    "the person's file is still theirs, and in no commit of the merge"
  assert_contains "$out" "decisions the owner owes: none" \
    "the report names no decision the owner owes for an adoption that landed"

  # …and the same difference, placed by the run's own rule, refuses the adoption: the run that asked for the tree to be
  # judged (`--strict-outside-write yes`) is not handed a landing over a difference it did not take, and the refusal is
  # recorded beside the exclusion with its mechanism instead of being escalated as a question only its owner can answer
  # (issues #794, #862).
  local p2 d2 base2 tip2 out2
  p2=$(new_project); d2=$(scratch)
  git -C "$p2" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch again"
  mkdir -p "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p2/adopted-fix.txt"
  git -C "$p2" add -A >/dev/null 2>&1
  git -C "$p2" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt again"
  git -C "$p2" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base2=$(git -C "$p2" rev-parse main)
  tip2=$(git -C "$p2" rev-parse "$branch")
  [ "$base2" != "$tip2" ] || fail "the second attempt's branch is empty, so it cannot tell a merge from no merge"
  mkdir -p "$d2/bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *"issue list"*) printf "work nobody committed\\n" > "%s" ;; esac\nexec %s "$@"\n' \
    "$p2/uncommitted.txt" "$LOOP_ISSUE_FIXTURES/gh" > "$d2/bin/gh"
  chmod +x "$d2/bin/gh"
  export PATH="$d2/bin:$PATH"
  : > "$GH_STUB_RECORD"
  out2=$(run_loop "$p2" --items 1 --minutes 90 --review on --strict-outside-write yes 2>&1)
  assert_not_contains "$out2" "adopted: branch $branch" \
    "a run that asked the tree to be judged does not adopt over a difference it placed"
  assert_eq "$base2" "$(git -C "$p2" rev-parse main)" "and the base did not move"
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$(state_file "$p2")")" \
    "the refusal is recorded beside the exclusion as the mechanism that stopped it"
  assert_contains "$out2" "excluded: #21 needs-decision (unmergeable)" \
    "the report prints the mechanism beside the exclusion"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and nothing is closed on it"
}

# The kept worktree is deliberate (the next run inherits its warm checkout) and refusing a previous run's
# leftovers is the right rule — but the refusal has to name the item the leftovers belong to, be recorded
# and be reported, and it has to be reached before the run pays for anything else (issue #173): a refusal
# that ends a run with an exit code and no item is the "nothing processed and no reason" outcome the report
# exists to prevent, on the path where it is most likely — a killed or crashed run.
case_run_dirtyKeptWorktreeIsARecordedRefusal() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log head_before
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  assert_eq "fix/issue-21-" "$(cut -c1-13 "$p/.pi/worktrees/loop/.pi/loop-branch")" \
    "the kept worktree's branch marker names the item it is on"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  head_before=$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a kept worktree that is not clean refuses the run"
  assert_not_contains "$out" "pre-screen:" "the refusal is reached before the pre-screen is paid for"
  assert_contains "$out" "leftover.txt" "it names the files it will not carry"
  assert_contains "$out" "#21" "and the item the leftovers belong to"
  assert_contains "$out" "agent-issue-loop — " "the run's report is printed"
  assert_eq "21" "$(jq -r '.items[0].issue' "$(state_file "$p")")" "the refusal is recorded as an item"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "and it is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "not clean" "with the refusal as its reason"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "the kept worktree is not clean" \
    "and the refusal is the run's own stop reason, so the report names it instead of a killed process"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "leftover.txt" \
    "and the stop reason names the files the refusal printed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the leftovers are escalated to a person"
  assert_contains "$log" "fix/issue-21-" "with the branch as evidence"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  [ -f "$p/.pi/worktrees/loop/leftover.txt" ] || fail "the leftovers were discarded without --reset-worktree"
  assert_eq "$head_before" "$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)" "and nothing was committed"
}

# `--reset-worktree` is the start-time repair the refusal names: it says what it discards before discarding
# it, it takes neither the commits on the previous branches nor the tracker with it, and it is never
# implied — without the flag the leftovers stay and the run refuses (issue #173).
case_run_resetWorktreeDiscardsWhatItNames() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "0" "$status" "the run starts once the leftovers are discarded"
  assert_contains "$out" "reset-worktree" "the repair names itself"
  assert_contains "$out" "leftover.txt" "and names what it discards before discarding it"
  [ ! -f "$p/.pi/worktrees/loop/leftover.txt" ] || fail "the named leftover survived --reset-worktree"
  assert_eq "" "$(git -C "$p/.pi/worktrees/loop" status --porcelain)" "the kept worktree is clean again"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, not to the leftovers"
  # The repair discards what it names and nothing else: the work the previous run did is in the base, and the
  # base still carries it (the run removed that run's branch, because the run merged it).
  git -C "$p" ls-tree -r --name-only main | grep -q 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' ||
    fail "the repair discarded the work the previous run did"
}

# A kept worktree whose only dirt is the module on another pin is not work: nothing inside the module was written,
# and placing the pin the base records loses nothing. The run repairs it and goes on where it used to refuse — and
# `--reset-worktree`, the only repair the refusal named, ran the same update that had already failed (measured 2026-10-28).
case_run_placesTheModuleAndGoesOnWhenTheOnlyDirtIsThePin() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt out status
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  # The module left on the base's other pin: the dirt neither `reset --hard` nor `clean -fd` reaches (issue #310),
  # and the state `create` itself used to leave on a bumped base when the placement could not fetch the pin.
  submodule_in_worktree "$wt" "$SUB_FIRST"
  assert_eq " M app/src/main/cpp/libosmscout" "$(git -C "$wt" status --porcelain)" \
    "the fixture leaves the module's pin as the tree's only dirt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "the run is not refused on dirt that is no item's work: $out"
  assert_contains "$out" "only the module on another pin" "the repair says what it found"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, as a clean start does"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the tree is clean after the repair"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "and the module is on the pin the base records"
  return 0
}

# A pin no clone this host can read is refused before the pre-screen is paid for, not after the queue is built: the
# run used to spend its whole start-up and then stop under no item, naming no pin and no repair (the second half of
# the measurement above).
case_run_aPinNoCloneHoldsIsRefusedBeforeThePrescreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out status bogus
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  bogus=1234567890123456789012345678901234567890
  git -C "$p" update-index --cacheinfo 160000,"$bogus",app/src/main/cpp/libosmscout >/dev/null 2>&1 ||
    fail "could not record the pin"
  git -C "$p" commit -qm 'a pin no clone holds' >/dev/null 2>&1 || fail "could not commit the pin"
  : > "${PI_STUB_LOG:-/dev/null}"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a base pinning a commit no clone holds refuses the run"
  assert_not_contains "$out" "pre-screen:" "the refusal is reached before the pre-screen is paid for"
  assert_contains "$out" "1234567890" "the refusal names the pin"
  assert_contains "$out" "push origin" "and the repair that publishes it"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "submodule pin" \
    "the stop reason records it"
  assert_eq "" "$(cat "${PI_STUB_LOG:-/dev/null}" 2>/dev/null || true)" "no agent process was started"
  return 0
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

# The repair has to repair the dirt its own refusal names, and a submodule left on a commit the superproject does not
# record is dirt neither of its two verbs reaches: the index inside the module already matches its `HEAD`, so
# `reset --hard` has nothing to undo, and the module's path is tracked, so `clean -fd` leaves it alone. Measured
# 2026-10-25 in the kept worktree at #309: `git reset -q --hard && git clean -qfd` still printed the module path as
# modified, while `git submodule update --init --checkout <path>` made the status empty and left the module on the
# pin the base records (issue #310).
case_run_resetWorktreeSyncsTheSubmoduleTheResetCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_FIRST"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the submodule on another commit"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_contains "$out" "app/src/main/cpp/libosmscout" "the repair names the submodule it found dirty"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the repair leaves a tree the next start accepts"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "on the commit the superproject records"
  assert_eq "0" "$status" "so the run starts instead of refusing the same tree again"
  assert_contains "$out" "nothing eligible" "and it then answers to the backlog, not to the submodule"
}

# The repair is a claim about a tree, and a claim it cannot make is withdrawn in the run's own words: a module that
# carries a file of its own is dirt `reset --hard`, `clean -fd` and the checkout all leave in place, so the run names it
# and refuses to start rather than printing the "clean again" line the next start would contradict (issue #310).
case_run_resetWorktreeNamesTheDirtItCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_SECOND"
  # A file the module itself carries: the superproject reports the module as modified, and none of the repair's verbs
  # removes it.
  printf 'a build artefact inside the module\n' > "$wt/app/src/main/cpp/libosmscout/leftover.txt"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the module dirty"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "5" "$status" "the repair refuses a tree it cannot make clean"
  assert_contains "$out" "cannot discard" "and says so in its own words"
  assert_contains "$out" "app/src/main/cpp/libosmscout" "naming what is left"
  assert_not_contains "$out" "is clean again" "never announcing a clean tree"
  assert_not_contains "$out" "pre-screen:" "and nothing is started"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "still not clean after --reset-worktree" \
    "the refusal is the run's stop reason, not only a line on the console"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "app/src/main/cpp/libosmscout" \
    "and the reason names the dirt the refusal printed, so the record outlives the console"
  [ -f "$wt/app/src/main/cpp/libosmscout/leftover.txt" ] || fail "the refusal discarded what it said it could not"
}

# A start the worktree refuses mid-run is not the candidate's failure, and the work it names can be work this run
# itself has already recorded (measured 2026-11-10). `start-item` refuses a dirty tree ("one writer per tree"), and
# the run's catch-all arm ended the whole run on it: the item whose branch the marker names was already recorded by
# this run — blocked, with its own reason and its own escalation — so what the refusal protected (a record of the
# work) was in place, and the run discarded nothing and started nothing. Measured 2026-10-23 (#284): 166 minutes into
# an 8 h budget, 7 eligible items unworked; and 2026-11-10T08:19:24Z: #807 recorded at 11:27:56Z and the run stopped
# 262 of its 480 minutes later over that item's leftovers. Five of the ten runs the archive ended on this refusal had
# leftovers belonging to an item they had recorded themselves — 1 699 minutes unspent — which is why the rule is not
# "a dirty tree ends the run" but "work nothing records may not be discarded".
case_run_aRecordedItemsLeftoversAreKeptAndTheStartGoesOn() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out f reason log tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The dirt is staged where an item's own commit cannot take it: the stub installs a `pre-commit` hook that refuses
  # both of `end-item`'s commits, so #21 ends with its work still in the tree, as #807's did.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'h=$(git rev-parse --git-path hooks); mkdir -p "$h"; printf "#!/bin/sh\nexit 1\n" > "$h/pre-commit"; chmod +x "$h/pre-commit"'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1)
  f=$(state_file "$p")
  tree="$p/.pi/worktrees/loop"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  # The item whose work the tree holds is recorded once, by its own arm, with its own reason and its own escalation.
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21)] | length' "$f")" \
    "the item whose work the tree holds is recorded once, not once per account of it"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and it is blocked, which is what its own arm decided"
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel' "$f")" \
    "with the escalation its arm wrote, so the discard is not a silent one"
  # …and the work it left is written down **before** it is discarded (issue #308): the record is the whole reason the
  # dirt is discardable at all.
  [ -f "$patch" ] || fail "the work of an item this run recorded was discarded without a record: $out"
  assert_contains "$(cat "$patch")" "demo-fix.txt" "the patch carries the work the tree held"
  assert_contains "$out" "after this run recorded it" "the run says which item's work it discards, and why it may"
  assert_contains "$out" "keeping the work #21 left after this run recorded it:" \
    "the run writes that work down before it discards it, and names where"
  # The start that was refused is retried, so the item after the recorded one is worked rather than lost.
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the recorded one starts, so one item's leftovers no longer end its run: $out"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "both items are recorded, the recorded one's leftovers notwithstanding"
  assert_not_contains "$out" "the item could not be started" \
    "so no start refusal ended the run for a tree whose work is recorded"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'issue close' <<<"$log" || true)" "nothing is closed on a tree no commit could take"
}

# The dirt a run ended *itself* is not the dirt the mid-run refusal protects (issue #664). `keep_leftovers` writes
# what a cap-ended child left to the item's patch, the item is recorded blocked, and the tree stayed dirty — so the
# run's next start met the leftovers of the item the run had just ended and stopped the whole run on them, with the
# work it had just recorded beside them. Measured 2026-10-26: #310 was ended at its cap at 08:08:45Z, its patch was
# written at 08:08:38Z, the start of #309 was refused at 08:09:04Z, and the run stopped having spent 166 of its 400
# minutes — 234 minutes and the one queued item unspent. The branch marker names the item, the patch is the record,
# so nothing the refusal protects is in the tree any more: the run discards it and starts its next item.
case_run_theStartAfterTheRunsOwnEndedChildIsNotRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason f tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first item's child writes, then outlasts the 2 s cap, so the run ends it and its work is what the tree
  # carries when the second item's start is refused. The second item's child works and ends by itself, which is
  # the start the run lost.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' '
    if [ "$n" -eq 1 ]; then
      printf "half-applied\n" > half-applied.txt
      sleep 30
    else
      printf "the second item works\n" > second-item.txt
    fi'
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch still carries the dirt the run discarded"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the cap-ended one starts, so one item's cap no longer ends its run: $out"
  assert_contains "$out" "the work #21 left" "the run says which item's work it discards, and where the record is"
  [ ! -f "$tree/half-applied.txt" ] || fail "the recorded dirt was not discarded, so the next start is refused"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "and the run leaves a tree the next start accepts"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
}

# The retry a discard allows is a start of its own, so it can be refused for something else entirely — and that
# refusal is the one a reader needs. Found in this change's first review round (#664, round 2): `start-item`'s line
# was printed and then dropped, so a retry refused for its branch was reported as "the worktree is not clean — the
# leftovers are #21's … : " with an empty list of files, on a tree the run had just cleaned itself, and the item's
# record said the same. The reason recorded is the retry's, and the record the discard relied on is not replaced.
case_run_aRetriedStartStopsWithItsOwnReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first child writes dirt, then a finished-looking attempt of the *second* item on that item's own branch, and
  # then outlasts the cap. The second item's first start is refused for the dirt; the discard clears it; the retry is
  # refused for the branch the first child made — a reason the dirt arm must not speak for.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' "
    if [ \"\$n\" -eq 1 ]; then
      printf 'half-applied\n' > half-applied.txt
      current=\$(git rev-parse --abbrev-ref HEAD)
      git switch -q -c fix/issue-22-a-bug
      mkdir -p openspec/changes/archive/2026-01-01-fix-a-bug
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-a-bug/proposal.md
      git add openspec/changes/archive/2026-01-01-fix-a-bug
      git -c user.name=case -c user.email=case@example.invalid commit -q -m 'fix: a bug (#22)'
      git switch -q \"\$current\"
      sleep 30
    fi"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" \
    "the record the discard relied on is still the one the cap left, not a header over a tree that was discarded"
  assert_contains "$reason" "carries commits the base does not" \
    "the stop reason is the refusal the retry answered with: $reason"
  assert_not_contains "$reason" "the worktree is not clean" \
    "and not the dirt it was retried over, which the run itself removed: $reason"
  assert_not_contains "$reason" "the leftovers are #21's" "so it does not speak for another item's tree either: $reason"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the second item never started, so its refusal is not recorded as work: $out"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "the tree the run discarded is the one it leaves behind"
}

case_run_aSkipClearsTheInProgressMark() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the fixture condition no longer holds\nLOOP-RED-TEST: none — no case can fail on HEAD')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--remove-label agent/in-progress" \
    "a skipped item does not keep the in-progress mark"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and the verdict's own status is applied"
  # The hold must be readable from the item (#192): a state a reader cannot account for is the defect.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "the skip posts exactly one comment, naming why the item is held"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD" || true)" "the fixture condition no longer holds" \
    "and the comment carries the worker's own root cause"
}

# A `stale` skip is the one verdict that says nothing is left to do, and it carries no measurement and no review:
# the run parked it as a bare hold, and the pre-screen then reports the item as held — neither work nor a
# decision — for good (issue #682, measured on #147, 2026-10-27T17:11:06Z). A stale claim leaves one two-way
# choice, so the item must carry it and the decision label that makes it visible to the queue.
case_run_staleSkipAsksItsQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_contains "$log" "--add-label agent/needs-decision" \
    "a stale skip leaves a decision, not a bare hold nobody can answer"
  assert_contains "$log" "status/on-hold" "with the state that holds it"
  assert_eq "1" "$(grep -c 'issue comment' "$d/gh.log" || true)" "exactly one comment carries the reason and the question"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "the cited guard is already in the tree" \
    "the comment names the worker's own root cause"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "**The decision:**" \
    "and states the choice a person answers"
  assert_not_contains "$log" "issue close" "nothing is closed: a stale skip carries no measurement to close on"
}

# The worker's own question is the one the item carries: a stale skip that states its fork must not get the run's
# fallback sentence beside it, exactly as a block with a reviewer decision does not (issues #194, #225).
case_run_staleSkipKeepsTheWorkersQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD\nLOOP-DECISION: retire #21, or re-diagnose it against the newer guard | recommended: retire it')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_contains "$(cat "$d/gh.log")" "recommended: retire it" "the comment carries the worker's question"
  assert_not_contains "$(cat "$d/gh.log")" "retire the item as stale, or re-diagnose it —" \
    "and not the run's own question beside it"
}

# The report's `skipped:` line prints the item's note, and the skip arm wrote the constant `skipped by the worker`
# into that note on every skip it took — so the one account a caller gets named no reason, while the child's own
# sentence travelled in the same record's rootCause (issue #854). Measured on the run of 2026-11-11T11:37:08Z,
# whose report read `#838 too-wide (skipped by the worker)` and `#844 stale (skipped by the worker)` over two
# children that had written a paragraph each — #838's as `LOOP-ROOT-CAUSE`, which is the field this case reads, and
# #844's inside `LOOP-DECISION` prose, which no field of the record holds — so 441 s and 5.2 Mtok of that run had to
# be re-opened by hand to answer `decide #838` and `decide #844`.
case_run_aSkipPrintsTheReasonTheChildGave() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out reason
  # the shape the report printed with no reason at all
  reason="one item of 35 tasks, a new Gradle module and 20 case names would have to land together"
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-ROOT-CAUSE: %s\nLOOP-RED-TEST: none — nothing was reached' "$reason")" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_eq "$reason" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "the note is the child's own sentence, not the constant the skip arm wrote"
  assert_contains "$out" "skipped: #21 too-wide ($reason)" "the report's skipped line prints it"
  assert_not_contains "$out" "skipped by the worker" \
    "and not the constant beside the same record's root cause"

  # the shape this change leaves alone: a child that gave no reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-RED-TEST: none — nothing was reached')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped by the worker" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "a child that gives no reason leaves the note the base wrote"
  assert_contains "$out" "skipped: #21 too-wide (skipped by the worker)" \
    "so the line names the constant rather than an empty parenthesis"
}

# The state is the only thing a person can open after a run was killed, and it named neither the item nor the
# change in flight: `state.sh start` — the one writer of `.current` — had no call site in `run.sh`, so every
# phase step recorded `issue: 0` and a state kept from a killed run carried `{"phase":"A"}` and nothing else.
# Measured 2026-10-22: the run started at 18:46 was killed at 19:19 while #249's round-2 reviewer was answering,
# and the kept `runs/2026-10-22T16:46:21Z.json` says `current: {"phase":"A"}` — the item was recoverable only
# from the worktree's branch marker, a file the state does not point at (issue #263). The case reads the state
# *while the child is blocked*, which is the state a killed run leaves behind, and again once the item ended.
case_run_stateNamesTheItemInProgress() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p sf fifo pid i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  sf=$(state_file "$p")
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started, so there is no item in flight to read the state about"
  fi
  # The case holds the fifo's writer side, so releasing a child never blocks and never leaves a writer behind.
  exec 8<> "$fifo"
  assert_eq "21" "$(jq -r '.current.issue' "$sf" 2>/dev/null)" \
    "the state names the item while it is being worked"
  assert_eq "A" "$(jq -r '.current.phase' "$sf" 2>/dev/null)" "and the phase the run last recorded"
  assert_contains "$(run_state "$p" show 2>&1 | head -1)" "#21" \
    "the live view the run's own header names reads the same mark"
  printf 'go\n' >&8; exec 8>&-
  wait "$pid" || fail "the run itself failed"
  assert_eq "null" "$(jq -r '.current' "$sf")" "the mark comes off the state when the item ends"
  assert_eq "21" "$(jq -r '[.steps[].issue] | unique | .[0]' "$sf")" \
    "every step the run recorded names the item it was taken for"
  assert_eq "1" "$(jq -r '[.steps[].issue] | unique | length' "$sf")" \
    "no step is recorded against issue 0"
}

case_run_claimedGateWithoutEvidenceIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the change is archived and complete, but the gate's tally directory holds no XML to look at
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the evidence the change cites\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a gate claim with no evidence is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" "the reason names what the run looked for"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is not closed"
}

# The run's gate column is the item's own gate result (issue #849). A reading that counts every XML under any
# `test-results` path counts the *tree*, not a gate: this repository tracks 24 such files before any item runs — an
# archived change's `evidence/module-test-results/` and the gate-timings fixtures — so `head -20` made the column the
# constant 20 and the arm that refuses a gate claim carrying no evidence (`tools/loop/run.sh`, the no-evidence arm)
# could not fire in this repository at all (measured 2026-11-11 in this change's own worktree: `find . -path
# '*test-results*' -name '*.xml' | wc -l` = 24, of which `git ls-files` counts 24). The tally an item's gate wrote is
# the one directory the profile names for it, `LOOP_GATE_TALLY_DIR`, which the worker's own start clears (issue #253)
# and which the gate clears once more before it writes (issue #848) — so what that directory holds when the item's
# children have ended is this item's gate and nothing else.
#
# An item that ran no gate is the pair this column has to keep apart (the owner's decision recorded on the item at
# 2026-11-11T19:18:12Z): a report that *claims* a gate over a directory holding no XML is blocked by the no-evidence
# arm (`run#claimedGateWithoutEvidenceIsBlocked`), while one that claims no gate at all records the absence as absent —
# an empty field, not `0 xml` — and `tools/loop/report.sh` reads an empty field as the gate result it has to ask for,
# so the item appears on the report's "re-run the gate for #N" line.
case_run_theGateColumnNamesThisItemsGateResult() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p run_log out actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The evidence a checkout of this repository carries before the item ran: an archived change's own directory,
  # tracked, whose path is a `*test-results*` match and which no child of the item wrote.
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-earlier/proposal.md"
  printf '<?xml version="1.0"?>\n<testsuite name="earlier" tests="21" failures="21"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results/TEST-earlier.xml"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
    commit -qm 'the evidence an earlier item archived' >/dev/null 2>&1 ||
    fail "could not commit the evidence an earlier item left"
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    # The first item claims no gate and leaves no tally in that directory: the ungated shape a run records as an
    # absence. The second one leaves its own tally there and claims a gate.
    if [ "$n" -eq 1 ]; then
      printf "LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the claim no longer holds in the tree\nLOOP-RED-TEST: none — nothing was reached\nLOOP-DECISION: retire the item as stale, or re-diagnose it?\n" \
        > "$PI_STUB_REPORT_WORKER"
    else
      # The gated item writes its own report back, because the child prints the file this action just read: an item
      # that answers for itself, with a gate line beside its change.
      printf "LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=1 failures=0 (fixture)\n" \
        > "$PI_STUB_REPORT_WORKER"
      change="openspec/changes/archive/2026-01-01-fix-item$n"
      mkdir -p "$change/evidence"
      printf "archived\n" > "$change/proposal.md"
      printf "the evidence the change cites\n" > "$change/evidence/TEST-demo.xml"
      printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
      mkdir -p app/build/test-results/loop-gate
      printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    fi
  '
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_contains "$(cat "$run_log")" "read — 0 XML in the gate's tally directory" \
    "the column reads the tally directory, so an item that ran no gate reads none"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item that claimed no gate and left no tally is not blocked on a file that stood before it"
  assert_eq "" "$(jq -r '.items[0].metrics.gate // ""' "$(state_file "$p")")" \
    "and its record carries no gate result rather than the count of a file the item never wrote"
  assert_contains "$(cat "$run_log")" "read — 1 XML in the gate's tally directory" \
    "an item whose own gate wrote one tally reads one, over a tree that carries another"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "and that item closes on the tally its own gate wrote"
  assert_contains "$(cat "$d/gh.log")" "app/build/test-results/loop-gate/TEST-demo.xml" \
    "the closure names the tally its own gate wrote as its evidence"
  # The empty field is what the report reads, and since #881 it reads it beside the change the item recorded: an item
  # that claimed no gate and left no tally is `skipped` with no change, so the report asks for no gate of it — the line
  # #21 carried here until #881 named a gate that could not exist (`run#aSkipIsNoGateToRerun` is the arm's own case).
  # The second item's record carries a gate result, so it is not named either (issue #827).
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "the skipped item recorded no change, so no gate of it is asked for (issue #881)"
  assert_not_contains "$actions" "re-run the gate for #22" \
    "and the item whose record carries a gate result is not named"
}

# A gate is asked for only of an item that recorded a change (issue #881). The arm took every item whose record
# carries no gate result, and a `skipped` item is one of those by construction: the skip arm records no `--change`
# (`tools/loop/run.sh`, the `--result skipped` record), while the closed arm carries one and the blocked arm usually
# does — 46 blocked items (90 records) of the 158 states in `.pi/issue-loop/runs/` hold an empty `change` beside an
# empty `gate`. So a
# worker that answered at the eligibility gate — nothing planned, nothing changed, no red test — was handed back a
# gate to re-run, which is work that cannot exist. Measured on the run of 2026-11-13T05:47:11Z: #860
# (`skipped/needs-decision`), #706 (`skipped/too-wide`) and #861 (`skipped/needs-diagnosis`) each carried an empty
# `metrics.gate` and an empty `change` — the arm's own selection takes all three.
# The arm's other half is kept, and is asserted here: an item that recorded a change and no gate result is still
# named, because its gate is owed.
case_run_aSkipIsNoGateToRerun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out actions
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' \
    | run_state "$p" queue >/dev/null
  # #21 and #23 ended before any change existed: the worker answered at the eligibility gate, and that arm records no
  # change — the shape every skip of the measured run carries.
  run_state "$p" done 21 --result skipped --verdict needs-decision \
    --note "the item names a fork the recorded decision does not settle" >/dev/null ||
    fail "the state refused a skipped item"
  run_state "$p" done 23 --result skipped --verdict too-wide \
    --note "the item names two capabilities" >/dev/null ||
    fail "the state refused a second skipped item"
  # #22 reached a change and recorded no gate result: the gate result a caller is owed.
  run_state "$p" done 22 --result blocked --verdict blocked --change fix-demo \
    --note "the gate child left no tally" >/dev/null ||
    fail "the state refused a blocked item that carries a change"
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "an item skipped before any change is asked for no gate — the gate such a line names cannot exist"
  assert_not_contains "$actions" "re-run the gate for #23" \
    "and the second skip is not named either, whichever verdict it carries"
  assert_contains "$actions" "re-run the gate for #22" \
    "while an item that recorded a change and no gate result is still named: $actions"
  assert_contains "$actions" "items/22/worker-report.md" \
    "and the line still hands the caller the transcript to read: $actions"
}

case_run_citedEvidenceMustTravelWithTheChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the gate ran and left its tally in the tally directory, but the change carries no evidence of its own
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "evidence that does not travel with the change is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "carries no evidence" "the reason names the missing half"
}

case_run_needsDecisionIsEscalatedWithTheWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: two mechanisms explain the symptom\nLOOP-RED-TEST: Demo#case was never reached')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip, not a failure"
  assert_eq "needs-decision" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "its verdict asks for a decision"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is marked as awaiting a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the work already done is named in one comment"
  assert_contains "$log" "two mechanisms explain the symptom" "the comment carries the root cause"
  assert_contains "$log" "fix/issue-21-" "and the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

case_run_noGateStillRuns() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf
  d=$(scratch); p=$(new_project)
  # a project with no build system: the phases still run, and the report says the gate was skipped
  conf="$d/loop.conf"
  sed -e 's|^LOOP_GATE_CMD=.*|LOOP_GATE_CMD=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "a project with no gate could not run"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item completed"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "and closed"
  assert_eq "skipped (no gate configured)" "$(jq -r '.items[0].metrics.gate' "$(state_file "$p")")" \
    "the report says the gate was skipped rather than inventing a tally"
}

case_run_dryRunTouchesNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --dry-run --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "a dry run is not a failure"
  assert_contains "$out" "dry run" "the output says what it was"
  assert_contains "$out" "rank 1" "and it reports the queue it would work"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a dry run created the worktree"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "a dry run wrote no label"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "a dry run started no agent process"
  [ -f "$(state_file "$p")" ] || fail "a dry run did not record the run it would make"

  # an existing worktree is neither created nor removed by a dry run
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "could not create the existing worktree"
  run_loop "$p" --dry-run --items 1 --minutes 90 >/dev/null 2>&1 || true
  [ -d "$p/.pi/worktrees/loop" ] || fail "the dry run removed an existing worktree"
}

case_run_reviewRoundsCapAtTwo() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change cites a gate tally no command in its record produced
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "two failed rounds block the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the record names the refusing round as the mechanism that stopped it (issue #280)"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$(state_file "$p")")" "the rounds are counted"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is escalated to a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# The round budget was the literal `2` in the loop, so a project that reviews harder could not raise it and a
# reviewer that asked only for corrections still ended the run's work on the item (#187). The refusal below names the
# line it refuses, because a round is bought by a report that named a finding (issue #1085): the budget is read on a
# refusal that a round would actually follow.
case_run_reviewBudgetIsARecordedValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 3 >/dev/null 2>&1 ||
    fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the run takes the rounds it was budgeted"
  assert_eq "3" "$(jq -r '.run.maxReviewRounds' "$f")" "and records the budget it was given"
  assert_contains "$(run_report "$p")" "review rounds 3" "the report states it beside the other budgets"
}

# The worker prompt is composed once per item and re-sent with **every turn**, so its size is not paid once: the
# 32 580 B a run rendered for every item was about 11.6 k of the 15 649 tok a turn was charged — near a quarter of the
# loop's spend — and nothing recorded the number, so a prompt that grew was paid silently at every turn of every item
# (issue #1082). The bound is a recorded value like the round budget (`run#reviewBudgetIsARecordedValue`): the
# configuration records it, the state and the report carry it, the rendered prompt is read against it, and a project
# that records a lower one gets a line naming both numbers in the run's own text.
case_run_theWorkerPromptFitsItsBudget() {
  # files: tools/loop/prompts/ tools/loop/loop.conf tools/loop/run.sh tools/loop/child.sh tools/loop/state.sh tools/loop/report.sh tools/loop/events.tsv tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p p2 prompt reference heading bound bytes out conf
  d=$(scratch); p=$(new_project)
  # The bound is read out of the configuration and never typed here, so a key that moves is a red case rather than a
  # number this case keeps a second copy of.
  bound=$(sed -n 's/^LOOP_WORKER_PROMPT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/loop.conf" | tail -1)
  [ -n "$bound" ] ||
    fail "loop.conf records no LOOP_WORKER_PROMPT_MAX_BYTES — the size every turn of an item re-sends has no bound to be read against"
  run_one_item "$p" "$d" --review off >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  bytes=$(stat -c %s "$prompt")
  [ "$bytes" -le "$bound" ] ||
    fail "the composed worker prompt is $bytes B, over the recorded bound of $bound B (LOOP_WORKER_PROMPT_MAX_BYTES), and every turn of the item re-sends it"
  # What the prompt does not carry is one file it names, rendered beside it: a turn re-reads the prompt alone, and the
  # long form is consulted once, when the question arises (issue #1082).
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "no reference file was rendered beside the worker prompt"
  assert_contains "$(cat "$prompt")" "$reference" "the prompt names the file that carries what it does not"
  # …and the move is a move: each block the prompt used to carry whole is still stated in the file it names, so no rule
  # the child must obey is stated in neither file.
  local heading
  for heading in '## Where the project' '## What your own shell and tools refuse' '## One call per measurement'; do
    assert_contains "$(cat "$reference")" "$heading" "the file the prompt names states the block: $heading"
  done
  # A prompt over the bound is a line in the round's own text, not a silence: a project that records a bound under
  # the prompt it is about to render gets the measurement and the bound on one line of the run's own output. The
  # lowered configuration is the run's (`LOOP_CONF`), which is the seam the run honours; `state.sh` is handed the
  # tree's own configuration (`export -n LOOP_CONF`, run.sh), so the recorded number is the first run's, asserted below.
  p2=$(new_project)
  conf="$d/lower.conf"
  sed 's/^LOOP_WORKER_PROMPT_MAX_BYTES=.*/LOOP_WORKER_PROMPT_MAX_BYTES=1000/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_WORKER_PROMPT_MAX_BYTES=1000' "$conf" ||
    fail "this case could not lower the bound in loop.conf"
  out=$( export LOOP_CONF="$conf"; run_one_item "$p2" "$d" --review off 2>&1 ) || fail "the run failed"
  assert_contains "$out" "over the recorded bound 1000" \
    "a prompt over the recorded bound is named in the run's own text, with the bound it crossed: $out"
  assert_contains "$out" "LOOP_WORKER_PROMPT_MAX_BYTES" "and the line names the key that records it: $out"
  # …and the bound is a recorded value, not advice: the state of a run names the number it read, and the report
  # prints it beside the other bounds its figures are read with (issue #815).
  assert_eq "$bound" "$(run_state "$p" get run.workerPromptMaxBytes)" \
    "the record names the bound the composed prompt is read against"
  assert_contains "$(run_report "$p")" "worker prompt $bound" \
    "and the report states it beside the other bounds"
}

# Zero rounds is not a cheap review: the item would be blocked on a round that never ran, and the branch would
# carry a `review-failed-round-0` that refuses it for ever (review of #187).
case_run_aZeroRoundBudgetIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 0 2>&1); status=$?
  assert_eq "2" "$status" "a zero round budget is a usage error"
  assert_contains "$out" "run: --max-review-rounds must be a positive integer" "and the run itself says what it wants"
  [ ! -f "$(state_file "$p")" ] || fail "the run wrote state before refusing"
}

# A report whose findings are strictly subtractive needs no new claim, case or assertion — one worker pass can
# answer it — so a corrective refusal at the cap earns exactly one more round, and a second refusal blocks
# (#187). The extension is `LOOP-CORRECTIONS-ONLY: yes` in the reviewer's report, which the prompt asks for.
case_run_aCorrectiveRefusalEarnsOneMoreRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
LOOP-CORRECTIONS-ONLY: yes
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a corrective refusal earns the third round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and a third refusal still blocks the item"
}

# What the round a corrective refusal buys is handed (#245; the decision recorded on the item, option 3). The
# round exists to decide whether the refusing round's findings were answered, and the reading surface that
# answers it is the correction alone — `git diff <the refused round's HEAD>..HEAD` — plus the refusing report,
# not the whole change the earlier rounds already graded (#204's 435 KB / 9 935-line diff at a smaller scale).
# The assertions are the absences that make it so: the round-3 diff carries the correction's hunk and not the
# line it replaced, and the round-3 prompt carries the finding the round exists to decide.
case_run_aCorrectiveRoundIsHandedTheCorrections() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f diff prompt first
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Rounds 1 and 2 refuse, and round 2 states that every finding is subtractive, so the run buys a third round;
  # that round accepts the corrections.
  printf 'BLOCKING: the demo scenario names no case\nLOOP-BLOCKING: 1\nLOOP-CORRECTIONS-ONLY: yes\nLOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections\nVERDICT: FAIL\n' \
    > "$d/reviewer-fail.txt"
  printf 'LOOP-BLOCKING: 0\nVERDICT: PASS\n' > "$d/reviewer-pass.txt"
  # `the first pass` is what round 2 leaves in the file; `the correction` is what round 3 replaces it with. The
  # two correction passes carry the same prompt name (`worker-prompt-round2.md`), so the marker that tells them
  # apart lives in `build/`, which is gitignored and therefore in neither diff. The stubs' paths are expanded
  # here, at write time, and only the runtime's own `$1` and `$PI_STUB_REPORT_REVIEWER` reach the action.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "case \"\$1\" in
  worker-prompt-round2.md)
    if [ -e build/correction-seen ]; then
      printf \"the fix\\nthe first pass\\nthe correction\\n\" > demo-fix.txt
    else
      printf \"the fix\\nthe first pass\\n\" > demo-fix.txt
      mkdir -p build && : > build/correction-seen
    fi
    ;;
esac
case \"\$1\" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp \"$d/reviewer-fail.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
  reviewer-prompt-3.md) cp \"$d/reviewer-pass.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the corrective refusal bought the third round"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the round that answered the findings closes the item"
  # The round before the extension is the whole change, so the difference the next round's diff shows is the
  # extension's alone.
  diff="$p/.pi/issue-loop/items/21/review-2.diff"
  [ -f "$diff" ] || fail "the second round was handed no diff"
  assert_contains "$(cat "$diff")" "the first pass" "the round at the cap reads the change"
  # …and the round the refusal bought is the correction round alone.
  diff="$p/.pi/issue-loop/items/21/review-3.diff"
  [ -f "$diff" ] || fail "the round the corrective refusal bought was handed no diff"
  assert_contains "$(cat "$diff")" "+the correction" "the extra round reads the corrections"
  assert_not_contains "$(cat "$diff")" "+the first pass" \
    "and not the line the corrections replaced, which the refusing round already graded — as context it may sit beside the hunk, as a change it may not"
  # …and what it must decide travels with it: the refusing round's finding, quoted in the prompt.
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-3.md"
  [ -f "$prompt" ] || fail "the extra round's prompt was not rendered"
  assert_contains "$(cat "$prompt")" "the demo scenario names no case" \
    "the prompt carries the finding the round exists to decide"
  assert_contains "$(cat "$prompt")" "reviewer-report-2.md" "and names the report it came from"
  assert_contains "$(cat "$prompt")" "the correction round alone" "and says what the diff is"
  # …and the section's own placeholders are rendered, not literal: `loop_render` substitutes one pair at a time on
  # the accumulated template, so a section carrying `{{DIFF_PATH}}` that is inserted *after* that pair hands the
  # reviewer a file called `{{DIFF_PATH}}` — the defect this assertion exists to catch (item #245's round-1 review).
  assert_contains "$(cat "$prompt")" "review-3.diff" "and names the diff it was handed"
  assert_not_contains "$(cat "$prompt")" "{{" "every placeholder in the correction section is substituted"
  # The earlier rounds are unchanged: the narrowing is the extra round's, not every round's.
  first="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$first" ] || fail "the first round's prompt was not rendered"
  assert_not_contains "$(cat "$first")" "the correction round alone" \
    "a first round is handed the change, not a correction range"
  assert_contains "$(cat "$first")" "review-1.diff" "and it names its own diff"
  assert_not_contains "$(cat "$first")" "{{" "and every placeholder in it is substituted too"
  # …and the round-2 worker the refusal bought (item #800's round-1 review): the prompt is rendered from
  # `prompts/worker.md` a second time, at a site of its own, and `loop_render` substitutes only the pairs it is
  # handed — so a pair that site forgets is a literal `{{SCRATCH_DIR}}` handed to a child that was told to write
  # there rather than in the change root.
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ -f "$rework" ] || fail "the rework worker was started with no prompt"
  assert_not_contains "$(cat "$rework")" "{{" "every placeholder in the round-2 worker's prompt is substituted"
  assert_contains "$(cat "$rework")" "items/21/scratch" \
    "and the scratch directory it may write in is the path the run created, not a literal"
}

# A refusal is a refusal only when something the change depends on is contradicted. A report that grades every
# finding as a note and counts zero blocking findings is a pass whose notes are recorded: the item closes, one
# round was spent, and the notes travel to the item instead of buying a second reviewer process (#205). The
# report also asks for corrections, which is the shape of a refusal: there is none here, so no round is bought.
case_run_aZeroBlockingRefusalClosesWithItsNotes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f notes log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — no scenario is left unexercised and the gate tally is the one the run read
NOTE: the script calls the round budget round_cap while the design names it maxReviewRounds
NOTE: the tasks list cites the design section before the spec it belongs to
LOOP-BLOCKING: 0
LOOP-CORRECTIONS-ONLY: yes
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "a refusal with no blocking finding does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "it closes"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and one review round was spent, though the report asked for corrections"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a second reviewer round ran for a report with no blocking finding"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" "exactly one worker phase (two children) and one reviewer process"
  notes=$(jq -r '.items[0].note' "$f")
  assert_contains "$notes" "round_cap while the design names it maxReviewRounds" "the state records the notes"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "issue comment 21" "the closure comment is posted"
  assert_contains "$log" "the tasks list cites the design section before the spec it belongs to" \
    "and the notes reach the item"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}

# The other half of the same line: a report that counts blocking findings refuses exactly as the loop has always
# refused — the change goes back for a second round, and a second refusal blocks the item (#205).
case_run_aBlockingRefusalStillTakesTheRoundTwoPath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the scenario "the budget is arguments, not a prompt" has no asserting case
BLOCKING: the red case is quoted from a build directory the next run overwrites
LOOP-BLOCKING: 2
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] || fail "no second review round was taken"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "two rounds are taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal blocks the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "nothing is closed"
}

# A second review round is owed by a refusal that **named** something (issue #1085). In the window from 2026-11-24
# the reviewer is 12 sessions and 63.7 Mtok, and 8 of those sessions end at exactly
# `LOOP_CHILD_TURNS_MAX_REVIEWER` turns with no refusal in any of them: the bound ends the reading, not the item, and
# the round that follows a refusal is started whatever that refusal wrote — so an item whose round named no line pays
# a second bound for nothing. What a worker pass can act on is the finding, not the count of findings: every
# `VERDICT: FAIL` report in the archive carries a `BLOCKING:` line, so the count is not where the pointer is, and the
# line is read whether it stands at line start or is wrapped in emphasis (#1042's round 1-restart writes its one
# finding as `**BLOCKING: …**`, and the round after it passed). A round 1 that names a line keeps its round 2
# unchanged; a round 1 that names nothing ends the item as a refusal, and the round nobody owed is written on it.
case_run_aReviewThatNamedNothingTakesNoSecondRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f d2 p2 f2 log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The refusal names the two lines it refuses, so the round it buys is taken exactly as it was (#205).
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named a finding bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the round a named finding pays for is still taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal still blocks the item"
  # The same refusal in the shape the archive holds: the count is stated and no `BLOCKING:` line is. It named nothing,
  # so the round after it has nothing to answer and is not taken — and the item says which round it did not take.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report that counted a finding and named none bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a round that named nothing is the item's last round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "the refusal still blocks the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$f2")" "and still names the refusal as what stopped it"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "named no finding" \
    "the item's own text says the round refused without naming one"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "takes no round after it" \
    "and that the round it would have paid for was not taken"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no rework worker for the round nobody owed"
  # The older shape says the same thing: a report with no count line at all refuses the change (#205) and, naming
  # nothing, buys no round either.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report with no count line bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a report with no count line refuses the item in one round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "and the item is blocked, not closed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "a refusal that named nothing is still escalated to a person"
  # The emphasis a reviewer put around the line is not a fact about the finding, and the archive writes it that way:
  # #1042's round 1-restart states `LOOP-BLOCKING: 1` and writes its finding as `**BLOCKING: the delta's scenario …**`
  # (lines 19 and 118), and the round after it passed; #999's round 2 does the same. Read as "named nothing", the
  # round the first of them paid for would be skipped — the one direction this guard must not fail in — so the line's
  # first word is the vocabulary's whatever markdown wraps it, and the round is taken.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" '**BLOCKING: `specs/ui/spec.md:41` states a clause the change does not carry**
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named its finding in bold bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a finding wrapped in emphasis is still a finding, and still pays for its round"
}

# A report that stops mid-sentence is an answer that never arrived, and the run used to read it as a refusal
# (#224). Item #81's round-2 report ended `… and the post-restore gre` — no `VERDICT:`, no count line, no final
# newline — while its own text recorded all seven delta scenarios PASS and round 1's blocking finding as closed;
# the run took another worker round and recorded the item `blocked`, which is the same record a reviewer that
# refused the change leaves, and the same escalation a reviewer that said nothing leaves. The shape of the
# answer decides it, not its content: a cut answer ends mid-word and lacks the line the prompt asks for last, so
# the round is retried once, the item closes on the answer that arrived, and the cut attempt stays as evidence.
case_run_aCutReportIsRetriedInsteadOfRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The answer as it reached the file: every scenario PASS, the earlier finding closed, then the cut.
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS, 6 PASS, 7 PASS, round 1 closed, and the post-restore gre' \
    > "$d/reviewer-cut.txt"
  printf 'VERDICT: PASS\n' > "$d/reviewer-complete.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Round 1's reviewer is cut on its way to the file, and so is round 2 — the path HEAD takes, where the cut
  # round reads as a refusal and buys a second worker. The one retry after round 1 is the answer that arrives.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-retry.md) cp "$d/reviewer-complete.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The answer that did arrive decides the round.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "an answer cut in transport does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "the item closes on the retried answer"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a retried answer is the same round, not a new one"
  # What the run did about it, in words a person reads without opening the transcript.
  assert_contains "$out" "the round 1 answer was cut short" "the run says why it read no verdict"
  assert_contains "$out" "retrying the round once" "and that it retried instead of escalating"
  # Both answers stay: the cut one is the evidence that the transport lost it, the other decided the round.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1.md" ] || fail "the cut answer was not kept as evidence"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md" ] || fail "the retried answer was not kept"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, the cut reviewer and its one retry"
  # Nothing is escalated: the owner is not asked to decide about work that passed.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for"
  assert_not_contains "$log" "status/on-hold" "and the item is not put on hold"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}

# The retry is one, and it is not an unbounded wait: an answer cut twice is the transport's failure, so the
# round produced no verdict at all and the item must say that. What it must not say is what a reviewer's refusal
# leaves — "the change failed its last review round" — and the branch must carry no review-failure marker, or a
# later run refuses to adopt a change no reviewer ever refused (#224).
case_run_aReportCutTwiceBlocksAsTheTransportsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, and then the answer stop' > "$d/reviewer-cut.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Every reviewer invocation is cut, so the one retry is cut too and there is no third attempt.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer*) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  note=$(jq -r '.items[0].note' "$f")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "an answer cut twice blocks the item"
  assert_contains "$note" "cut short twice" "and the reason is the transport, not a refusal"
  assert_not_contains "$note" "last review round" "the item is not recorded as a change its reviewer refused"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the retry is one, and it is not a second review round"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, one reviewer and its one retry"
  [ ! -f "$p/.pi/issue-loop/items/21/worker-prompt-round2.md" ] ||
    fail "a second worker round was taken for an answer that never arrived"
  [ -z "$(find "$p/.pi/worktrees/loop/openspec/changes" -name 'review-failed-round-*.md' 2>/dev/null)" ] ||
    fail "a review-failure marker was written for a round no reviewer decided"
}

# A closing block a reviewer writes as inline code is a complete answer (#793). Measured 2026-11-06 on item #788:
# both of that item's pre-gate reports ended `` `LOOP-BLOCKING: 3` `` then `` `VERDICT: FAIL` ``, each with its own
# closing backtick and the adapter's newline, and the run read both as cut answers — it recorded the item `blocked`
# and escalated "the round's answer never arrived, so no reviewer refused this change" while the report in hand
# carried three blocking findings. So the closing line is read where it stands, fence or no fence: the answer is
# complete, and the count inside the fence is the count the round is decided by.
case_run_aFencedClosingBlockIsACompleteAnswer() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A refusal that blocks nothing, written the way item #788's round wrote it: the closing block in inline code.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — every task the change claims done names the case that holds it
NOTE: the design cites the guideline section by paragraph rather than by its heading
`LOOP-BLOCKING: 0`
`VERDICT: FAIL`'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_not_contains "$out" "answer was cut short" "a fenced closing block is not an answer the transport cut"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-retry.md" ] ||
    fail "the round was asked again although its answer arrived whole"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the round is read once, as the round it is"
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the count inside the fence is the count that decides it"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "so a fenced refusal with a zero count closes the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "cites the guideline section by paragraph" \
    "and the note beside the fenced block reaches the item"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no retry child"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for about work that passed"
}

# The escalation is what a person reads, so it carries the decision the reviewer already worked out: the
# question, the options and the recommendation (#186). The reason alone ("a decision is needed") is what the
# owner had to reconstruct.
case_run_escalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: FAIL
LOOP-CORRECTIONS-ONLY: no
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "**The decision:**" "the escalation names the decision it asks for"
  assert_contains "$log" "recommended: apply the corrections" "including the reviewer's recommendation"
  # The run's own retry/abandon sentence belongs to the block with no reviewer decision, and the two are
  # mutually exclusive: appending it here would put two questions on one item (issues #225, #194).
  assert_not_contains "$log" "retry the item, or abandon it" "and not the run's own question beside it"
}

# Both sources can answer, and the reviewer's answer is the one that counts (#960): the round read the diff the block
# is about, so its options name what it refused, where the worker's name what the worker found. A reading of "the
# worker's decision is the fallback" as "the worker's decision wins" would pass every other case in this family and
# hand the owner the older question — that is what this case is for, and mutation `29.6` is its red proof.
case_run_aReviewersDecisionOutranksTheWorkers() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 (fixture)
LOOP-DECISION: the workers fork: ship it as it stands, or rework the surface | recommended: rework the surface' \
    'VERDICT: FAIL
LOOP-CORRECTIONS-ONLY: no
LOOP-DECISION: the reviewers fork: apply the corrections, or abandon the item | recommended: apply the corrections'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" 'apply the corrections, or abandon the item' \
    "the escalation quotes the decision the review round worked out"
  assert_not_contains "$log" "the workers fork" \
    "and not the older one the worker wrote before the round read the diff"
  assert_not_contains "$log" "retry the item, or abandon it" "nor the run's own sentence beside two real questions"
}

case_run_mayCloseNoLeavesTheIssueOpen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" --may-close no >/dev/null || fail "the run failed"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label status/fixed-by" "the item keeps its fixed state"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the evidence comment is still posted"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item stays open"
  assert_eq "skipped" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure is recorded as skipped"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the work itself completed"
}

case_run_metricsRecordedPerItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  f="$(state_file "$p")"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "one item was recorded"
  assert_eq "true" "$(jq -r '.items[0].metrics.wallSeconds > 0' "$f")" "a positive wall time"
  assert_eq "0" "$(jq -r '.items[0].metrics.piExit' "$f")" "the child's exit status"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the review rounds"
  assert_eq "true" "$(jq -r '(.items[0].metrics.gate | length) > 0' "$f")" "the gate tally the child reported"
  assert_eq "true" "$(jq -r '.items[0].metrics.closed == "yes"' "$f")" "whether it closed"
  assert_eq "true" "$(jq -r '(.items[0].metrics.rootCause | length) > 0' "$f")" "the root cause"
  assert_eq "true" "$(jq -r '(.items[0].metrics.redTest | length) > 0' "$f")" "the red test"
}

# What a child spent lives in its own event stream — the tools it called, the usage each response reported, the
# largest context it reached — and a print-mode child's stream carries the final text and nothing else, so a
# run could name an item's verdict, change, gate and wall time and not one tool call or token (issue #211).
# `run.sh` keeps the stream beside the item's reports and records the sums with the wall time; the table prints
# them. The fixture is a hand-written event stream: no model, no network, and every number below is asserted.
case_run_childUsageIsRecordedPerItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/worker.md tools/loop/prompts/worker-tail.md tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p f row conf prompts
  d=$(scratch); p=$(new_project)
  # The case is about what an item's children spent, not about the bounds: the run **ends** the item's first worker the
  # moment its own reading reaches the profile's checkpoint and continues it in a child of its own (issue #856), so the
  # fixture below — whose compaction stands at 150 000 — would put a third child in the log whenever the wait's
  # once-a-second reading lands while the worker is alive, and two when the worker ended first. That is the
  # `expected '2', got '3'` of issue #1023: green alone, red under the gate's pool. The case therefore records the two
  # context keys in a profile of its own (`LOOP_CONF` is the self-test's seam for it, `tools/loop/run.sh:90`) exactly as
  # the context-bound cases record the bound they enforce: the checkpoint off (`0`, the documented off of both keys),
  # and the stop at its recorded value, which stays above the fixture's reading.
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_ITEM_CONTEXT_MAX=/d' "$LOOP_CONF" > "$conf" ||
    fail "this case could not copy the profile it runs with"
  printf 'LOOP_ITEM_CONTEXT_WARN=0\nLOOP_ITEM_CONTEXT_MAX=200000\n' >> "$conf"
  export LOOP_CONF="$conf"
  cat > "$d/events.jsonl" <<'JSONL'
{"type":"turn_start"}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"bash","durationMs":1200}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"bash","durationMs":800}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"read","durationMs":10}
{"type":"message_update","usage":{"input":1000,"output":100,"cacheRead":500,"cacheWrite":0,"totalTokens":1600,"cost":{"input":0.01,"output":0.002,"cacheRead":0.0005,"cacheWrite":0,"total":0.0125}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"a"}}
{"type":"message_update","usage":{"input":2000,"output":200,"cacheRead":1000,"cacheWrite":0,"totalTokens":3200,"cost":{"input":0.02,"output":0.004,"cacheRead":0.001,"cacheWrite":0,"total":0.025}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"b"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
{"type":"compaction_end","reason":"threshold","result":{"summary":"the conversation so far","tokensBefore":150000},"aborted":false,"willRetry":false}
JSONL
  # …and the answer itself has to come out of the stream: this child prints no plain text at all, so the item
  # can only close if the adapter read the last assistant message out of `message_end` and printed it. The report is
  # the **gate** report — a gate line and no verdict, which is the shape `tools/loop/prompts/worker.md` now defines for
  # the child that ran the gate (issue #744, review round 1: a fixture whose gate child claimed `closed` never
  # exercised the arm that starts the tail for a real item).
  jq -cn --arg text "$STUB_GATE_REPORT" \
    '{type:"message_end",message:{role:"assistant",content:[{type:"text",text:$text}]}}' >> "$d/events.jsonl"
  # …and the gate's own console, which lives in the child's event stream and not in its answer: that is the file
  # `tail_after_gate` cuts the tail's `{{GATE_OUTPUT}}` from.
  jq -cn '{type:"tool_execution_end",toolCallId:"c5",toolName:"ctx_shell",
           result:{content:[{type:"text",text:"the gate console: the demo case FAILED before the fix"}]}}' \
    >> "$d/events.jsonl"
  # The **tail** child of the same item (issue #744): the gate ends the first child, and this one is a second session,
  # so its stream is its own and starts at the project's baseline instead of carrying the first child's context. Every
  # number below is a sum of the two, or the tail's own — nothing here is the first child's, which is the point.
  cat > "$d/tail-events.jsonl" <<'JSONL'
{"type":"turn_start"}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read","durationMs":20}
{"type":"message_update","usage":{"input":17056,"output":50,"cacheRead":0,"cacheWrite":0,"totalTokens":17106,"cost":{"input":0.17,"output":0.001,"cacheRead":0,"cacheWrite":0,"total":0.171}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"c"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  # The tail's verdict is the item's verdict, so the run reads the archive tail's own answer: the archive the first
  # child left is what this child verifies, and `closed` here is a claim it can make because the tree already holds it.
  # The gate line differs from the first child's on purpose, so the item's recorded gate proves whose report the run
  # read (issue #744, review round 1).
  jq -cn --arg text 'LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 from the first child' \
    '{type:"message_end",message:{role:"assistant",content:[{type:"text",text:$text}]}}' >> "$d/tail-events.jsonl"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  export PI_STUB_EVENTS="$d/events.jsonl" PI_STUB_EVENTS_TAIL="$d/tail-events.jsonl" PI_STUB_REPORT_WORKER=""
  # Two children, so the figures below are the fixture's own and the split's (issue #744): the gate child's stream
  # and the tail child's, summed as one item's spend.
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null || fail "the run failed"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" \
    "the report the adapter printed out of the stream's last assistant message is the one the run read"
  # What the split *is*: the child that ran the gate ends, and a second child — a prompt of its own — is started for
  # the evidence and the archive. The list is the whole assertion: a count is the same fact with the one word a reader
  # needs removed, and `expected '2', got '3'` cannot say *which* child made it three (issue #1023) — where the list
  # names the third one, as `worker-prompt-continuation.md` is named by a run that split its worker at a bound.
  prompts=$(grep '^prompt: ' "$PI_STUB_LOG" | sed -e 's/^prompt: //' | paste -sd' ' -)
  assert_eq "worker-prompt.md worker-tail-prompt.md" "$prompts" \
    "the worker phase is exactly these two children, in that order: the gate child first, then the tail child that is started from its gate line"
  # …and the tail is handed what the split exists to hand it, and nothing it would have to re-derive: the gate line
  # itself, the gate's own output, the change, and the facts the first child established.
  tail_prompt="$p/.pi/issue-loop/items/21/worker-tail-prompt.md"
  [ -f "$tail_prompt" ] || fail "the tail child was started with no prompt"
  assert_contains "$(cat "$tail_prompt")" "LOOP-GATE: tests=1 failures=0 (fixture)" \
    "the tail is handed the gate line the first child reported"
  assert_contains "$(cat "$tail_prompt")" "fix-demo" "and the change it is to archive"
  # …and the extract the prompt names is derived from that same transcript, so the path in the prompt is a file the
  # run wrote rather than one the tail has to go and find.
  assert_contains "$(cat "$tail_prompt")" "worker-tail-report-gate-output.txt" \
    "the prompt names the extract by the path the run wrote it to"
  assert_contains "$(cat "$tail_prompt")" "the fixture has exactly one cause" \
    "and the root cause it names, so the tail re-derives none of it"
  assert_not_contains "$(cat "$tail_prompt")" "{{" "every placeholder in it is substituted"
  gate_output="$p/.pi/issue-loop/items/21/worker-tail-report-gate-output.txt"
  [ -f "$gate_output" ] || fail "no extract of the gate's own output was written for the tail"
  # The extract is the gate child's **tool output**, which is where a gate prints — not its answer, which is the
  # report block. Cut from the wrong file it would carry a `LOOP-GATE:` line and nothing of the gate (issue #744,
  # review round 1: the first version of this case asserted exactly that and could not tell the two apart).
  assert_contains "$(cat "$gate_output")" "the gate console: the demo case FAILED before the fix" \
    "the extract carries what the gate itself printed"
  assert_contains "$(cat "$gate_output")" "LOOP-GATE: tests=1 failures=0 (fixture)" \
    "and the child's closing answer after it, so the gate line is in the file the prompt names"
  assert_eq "2" "$(jq -r '.items[0].metrics.tools.bash' "$f")" "the tool counts are recorded by name"
  assert_eq "2" "$(jq -r '.items[0].metrics.tools.read' "$f")" \
    "every tool the child used has its own count, both children of the item included"
  # The shape the item spent its budget in (issue #757): the calls and the turns are counted, not derived, and
  # both are summed over the item's children exactly as their tokens are.
  assert_eq "5" "$(jq -r '.items[0].metrics.calls' "$f")" \
    "the item's tool calls are counted over both children"
  assert_eq "2" "$(jq -r '.items[0].metrics.turns' "$f")" \
    "beside the turns the ratio is read against"
  # `usage` is the latest cumulative figure of one response, so a turn's spend is its *last* update: summing the
  # two updates of one turn would report 3000 input tokens for a 2000-token response. Across two children the sum
  # is the items's: the gate child's last turn plus the tail child's only turn.
  assert_eq "19056" "$(jq -r '.items[0].metrics.tokens.input' "$f")" \
    "tokens are summed per turn and per child, not per update: 2000 + the tail's 17056"
  assert_eq "250" "$(jq -r '.items[0].metrics.tokens.output' "$f")" "the output tokens of both children"
  assert_eq "1000" "$(jq -r '.items[0].metrics.tokens.cacheRead' "$f")" "and the cache read"
  assert_eq "0.196" "$(jq -r '.items[0].metrics.cost' "$f")" "the cost of the turns"
  # The tail is a **fresh** session: its first turn is charged the project's baseline, not the context the gate child
  # had reached. The item's largest context is a `max` over both children — the gate child's compaction here — so a
  # tail that inherited 150 000 would report it as a turn of its own and raise this figure above the compaction.
  assert_eq "150000" "$(jq -r '.items[0].metrics.context' "$f")" \
    "the largest context is the gate child's compaction, taken as a max over both children and not summed"
  # …and the item's own record names the gate line of the **tail's** report, not the gate child's: that is what
  # proves the run read the second child's answer (issue #744, review round 1 — a run that kept reading
  # `worker-report.md` passed every other assertion in this case).
  assert_contains "$(jq -r '.items[0].metrics.gate' "$f")" "from the first child" \
    "the gate the item records was reported by the tail child"
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "bash=2 ctx_shell=1 read=2" "the row names the tools and their counts"
  assert_contains "$row" "in=19056 out=250 cache=1000" "the tokens the item spent"
  assert_contains "$row" "cost=\$0.196" "and what they cost"
  assert_contains "$row" "| 150000 |" "and the largest context a child reached"

  # An item's spend is the spend of *its* children: the worker's two children and the reviewer append to one file, so
  # the row counts all three rather than the last one to finish.
  local p2 d2
  unset PI_STUB_EVENTS_TAIL
  p2=$(new_project); d2=$(scratch)
  run_one_item "$p2" "$d2" >/dev/null || fail "the reviewed run failed"
  assert_eq "6" "$(jq -r '.items[0].metrics.tools.bash' "$(state_file "$p2")")" \
    "every child of the item is counted, in one number: the gate child, the tail child and the reviewer"
}

# A gate that did not pass is the **tail's** verdict, not the item's own child's (issue #744): the child that ran
# the gate ends at its line, and the tail is the process that reads the result and decides. The outcome block has an
# arm for it, and without that arm the item was recorded with the opposite of what the tail said — "reported success
# but no archived change appears in the run's diff" — dropping the gate's own numbers from the reason a person reads.
case_run_aRedGateIsBlockedByTheTail() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f note out actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The gate child reports its gate line and nothing else; the gate is red. The tree carries the work it did — the
  # change the gate was run against — so the run commits it and the item is blocked rather than closed.
  stub_write "$d" "$STUB_GATE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  # …and the tail is the child that reads the red gate and says so, with the one question a person has to answer.
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_TAIL
  f=$(state_file "$p")
  assert_eq "2" "$(grep -c '^invocation' "$PI_STUB_LOG" || true)" "the gate child and the tail child ran"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "a red gate blocks the item"
  note=$(jq -r '.items[0].note' "$f")
  # The reason quotes the tail's own finding: the gate's numbers are what the next attempt needs, and the arm that
  # would have fired without one names the absence of an archive instead — the opposite of what the tail reported.
  assert_contains "$note" "the item's verdict is blocked" "the reason is the tail's verdict, not the missing archive"
  assert_contains "$note" "tests=1 failures=2" "and carries the gate's own numbers"
  assert_not_contains "$note" "no archived change appears" "and never claims the tail reported success"
  # The tally is the item's own record, not only the sentence a person reads in its reason (issue #813): every arm of
  # the outcome block passes the field the block computed, and a blocked item is the arm the gate most often ends in.
  assert_eq 'tests=1 failures=2 (the gate)' "$(jq -r '.items[0].metrics.gate' "$f")" \
    "the gate tally the tail read, not the emptiness of a field nobody wrote"
  # …and the report reads that field as its predicate, so a recorded tally is a gate the caller is not asked to re-run.
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "no gate is re-run for an item whose record carries its tally"
  # The verdict is the tail's own report, which the run keeps.
  [ -f "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] || fail "the tail child's report was not kept"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-tail-report.md")" "LOOP-VERDICT: blocked" \
    "the tail child is the process that reported the item's verdict"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "nothing is closed"
  assert_contains "$(cat "$d/gh.log")" "agent/needs-decision" "and the item is escalated with the question"
}

# A close over a gate that did not pass is the closing child's judgement, and the run carries it into the record
# (issue #811). Before the field existed the clause lived in the child's prose alone: the item read `result: done`
# with `errors=1` in its tally, nothing said a red was waived, and the report counted it exactly as a green gate. The
# two halves here are the two the fix decides — a waiver closes the item and reaches the record beside the tally, and
# the same red tally without one is blocked **before** the branch is merged and the item closed on the tracker.
case_run_aCloseOverARedGateIsWaivedOrBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d d2 p p2 f f2 out clause suite d3 p3 f3 d4 p4 f4
  clause='the failing class never initialises its SSL context on the mobile flavour, and this diff touches no network path'
  suite='MapManagerSourceSwitchPlanTest#aSwitchThatKeepsTheTargetsBasemapKeepsItRegistered'
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The item's child closes over a red tally — the shape #806, #759 and #799 closed in — and names the clause and the
  # suite it waived it for.
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=2 errors=0 (mobile)\nLOOP-GATE-WAIVED: %s\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$clause" "$suite" > "$d/worker-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the waived close is the item's own verdict"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f")" \
    "the tally the child reported stays the tally, red counts and all"
  assert_eq "$clause" "$(jq -r '.items[0].metrics.gateWaived' "$f")" \
    "and the clause travels from the child's report into the record"
  assert_eq "$suite" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f")" "beside the suite it names"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "a recorded waiver closes the item"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "waived: 1 of 1 closed items ($suite ×1)" \
    "and the report counts it, so a red and a green gate no longer print the same verdict alone"
  # The same red tally with no clause: the item takes the blocked path every other refusal takes, and the tracker is
  # never told it closed.
  p2=$(new_project); d2=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d2"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=2 errors=0 (mobile)\n' \
    > "$d2/worker-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" \
    "a close over a red tally that records no waiver is not a close"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "records no waiver" \
    "and its reason names the line that would have recorded it"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f2")" \
    "the tally is still the record's, so the report orders no re-run of a gate that ran"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and nothing is closed on the tracker"
  # The reverse input, and the one the run has to answer itself (issue #811): a clause written beside a tally that
  # *passed*. `state.sh done` refuses it, and the refusal lands after the tracker was told the item closed, so the run
  # drops both fields and the green close stands — the item has a record, and it records no waiver.
  p3=$(new_project); d3=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d3"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=0 errors=0 (mobile)\nLOOP-GATE-WAIVED: %s\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$clause" "$suite" > "$d3/worker-report.txt"
  out=$(run_loop "$p3" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f3=$(state_file "$p3")
  assert_eq "done" "$(jq -r '.items[0].result' "$f3")" \
    "a clause written beside a passing tally does not fail the write the tracker's close already earned"
  assert_eq 'tests=880 failures=0 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f3")" \
    "the green tally stays the record's"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaived' "$f3")" "and no clause is recorded on a gate that passed"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f3")" "nor a suite beside it"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and the green close closes the item"
  # The other input the closed arm refuses: a suite that names a waiver's clause when there is no clause. It is
  # dropped for the same reason and in the same place, so the green close has a record and records no waiver.
  p4=$(new_project); d4=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d4"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=0 errors=0 (mobile)\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$suite" > "$d4/worker-report.txt"
  out=$(run_loop "$p4" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f4=$(state_file "$p4")
  assert_eq "done" "$(jq -r '.items[0].result' "$f4")" \
    "a suite with no clause to name does not fail the close it has no waiver for"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f4")" "and no suite survives beside an empty clause"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and this close reaches the tracker too"
}

case_run_aRedGateIsAttributedToTheTreeThatFailsIt() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/loop/gate.sh tools/gate-attribute.sh tools/loop/loop.conf tools/tooling.json tools/pi-child-events.sh
  # A red gate is the item's only verdict, and the record it left could not say whether the case it named was the
  # delta's or the base's (issue #853). Three runs, one per answer the field can carry, and the base tree the
  # second one pays for is the only one of the three that is asked to exist.
  local d p f out d2 p2 f2 d3 p3 f3 marker marker2 log tally
  tally='tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s)'
  # The log a red gate writes beside its tallies — the one file `tools/gate-attribute.sh` reads, and the one
  # `tools/loop/gate.sh` now writes. Its failing case is the case every run below is attributed from.
  log='gate: tools/demo-selftest.sh
Demo#fails-at-base| the case failed
FAIL Demo#fails-at-base
gate: tools/demo-selftest.sh — 7s
LOOP-GATE: tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s) — failing: tools/demo-selftest.sh'
  # ── the delta's own red: the item's red test names the case, so no base tree is paid for it ──────────────────
  d=$(scratch); p=$(new_project)
  marker="$d/second-look"
  # The base commit carries the case the log names, so a base tree *could* answer — the run is asserted not to ask.
  # The case records the tree it ran in, because since issue #861 it is run a second time in the item's own worktree:
  # what the assertion below holds is that no *detached* tree was paid for it.
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *fails-at-base) printf "%%s\\n" "$PWD" >> %s; exit 1 ;; esac\ndone\nexit 0\n' \
    "$marker" > "$p/tools/demo-selftest.sh"
  chmod +x "$p/tools/demo-selftest.sh"
  git -C "$p" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#fails-at-base| the case failed' 'FAIL Demo#fails-at-base' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#fails-at-base fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#fails-at-base fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "delta" "$(jq -r '.items[0].metrics.gateAttribution' "$f")" \
    "the case the item's own red test names is the delta's, measured from the gate's log"
  assert_eq "$tally" "$(jq -r '.items[0].metrics.gate' "$f")" "and the tally's own prose is not rewritten by the field"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "a red gate still blocks the item"
  [ -e "$marker" ] || fail "the case the item's own red test names was never run a second time in the item's own worktree"
  assert_contains "$(sed -n '$p' "$marker")" "/.pi/worktrees/loop" \
    "the second look is in the tree the item's work already warmed"
  assert_eq "0" "$(git -C "$p" worktree list | grep -c 'loop-attribute' || true)" \
    "and no base tree was paid for a case the item's own red test already names"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and nothing is closed on the tracker"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "attributed: 1 of 1 items recorded which tree fails the case their gate named (delta ×1)" \
    "so the report counts the answer instead of printing every red gate as the same verdict"
  # ── a case the change did not write, whose rerun fails at the run's base commit: a pre-existing red ───────────
  d2=$(scratch); p2=$(new_project)
  marker2="$d2/base-tree-ran"
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *fails-at-base) : > %s; exit 1 ;; esac\ndone\nexit 0\n' \
    "$marker2" > "$p2/tools/demo-selftest.sh"
  chmod +x "$p2/tools/demo-selftest.sh"
  git -C "$p2" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p2" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#fails-at-base| the case failed' 'FAIL Demo#fails-at-base' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/gate-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "base" "$(jq -r '.items[0].metrics.gateAttribution' "$f2")" \
    "a case that the base commit fails too is recorded as a pre-existing red"
  [ -e "$marker2" ] || fail "the base tree was never asked for the case the record says it fails"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" \
    "and the item blocks as it did before: the answer is readability, not a verdict on a gate that did not pass"
  assert_eq "0" "$(git -C "$p2" worktree list | grep -c 'loop-attribute' || true)" "the base tree is removed again"
  # ── a red gate whose log the run cannot read: unattributable, and the item blocks as it did before ───────────
  d3=$(scratch); p3=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d3"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d3/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d3/gate-report.txt"
  out=$(run_loop "$p3" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f3=$(state_file "$p3")
  assert_eq "unattributable" "$(jq -r '.items[0].metrics.gateAttribution' "$f3")" \
    "a red gate whose log the run cannot read says so rather than failing the item twice"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f3")" "and that item blocks exactly as it did before"
}

# A red gate is attributed by one rerun, and one rerun cannot tell a case the delta broke from a case that flaked once
# (issue #861). The state "passes on both sides, at another time" had no field: the run of 2026-11-11T11:37:08Z recorded
# `worktree#keepsSourcesNotBuildOutput` as #849's single failure, blocked the item on it, and the case passed at HEAD and
# at #849's own gate head. The second look is the item's own worktree — the tree its work already warmed, which a fresh
# detached tree is not — and the two halves here are the two answers it can give.
case_run_aFlakedCaseIsOffTheBlockedPath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/gate-attribute.sh tools/tooling.json tools/pi-child-events.sh
  local d p f out d2 p2 f2 marker marker2 tally
  tally='tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s)'
  # The gate log `tools/gate-attribute.sh` derives the case and the rerun command from: one failing case, which the
  # item's own `LOOP-RED-TEST` line does not name, so the run pays a detached tree at its base for it.
  log='gate: tools/demo-selftest.sh
Demo#aCaseTheChangeWrites| the case failed
FAIL Demo#aCaseTheChangeWrites
gate: tools/demo-selftest.sh — 7s
LOOP-GATE: tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s) — failing: tools/demo-selftest.sh'
  report_open='LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n'
  # ── the case passes on the second look in the item's own worktree: a flake, and the item is not blocked ───────
  d=$(scratch); p=$(new_project)
  marker="$d/second-look"
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *aCaseTheChangeWrites) printf "%%s\\n" "$PWD" >> %s; exit 0 ;; esac\ndone\nexit 0\n' \
    "$marker" > "$p/tools/demo-selftest.sh"
  chmod +x "$p/tools/demo-selftest.sh"
  git -C "$p" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#aCaseTheChangeWrites| the case failed' 'FAIL Demo#aCaseTheChangeWrites' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf "$report_open" "$tally" > "$d/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "flaked" "$(jq -r '.items[0].metrics.gateAttribution' "$f")" \
    "a case that passes when it is run once more in the item's own worktree is recorded as a flake"
  assert_contains "$(sed -n '$p' "$marker")" "/.pi/worktrees/loop" \
    "and the second look is that worktree, not a fresh tree the item's work never warmed"
  assert_eq "$tally" "$(jq -r '.items[0].metrics.gate' "$f")" "the tally's own prose is not rewritten by the field"
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" \
    "so the item is off the blocked path a single base run put it on: the red reproduced nowhere"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaived' "$f")" \
    "and the answer stands in the waiver's place, so no clause is written beside it"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "attributed: 1 of 1 items recorded which tree fails the case their gate named (flaked ×1)" \
    "and the report counts the answer the record carries"
  # ── the same red, whose case fails again on that second look: the delta's, and the item blocks ────────────────
  d2=$(scratch); p2=$(new_project)
  marker2="$d2/second-look"
  # The change's own file is what the item's work put in the warm tree, and the detached base tree has none of it, so
  # one case fails in the tree the gate ran in and passes at the base — the shape a single base run reads as the
  # delta's and the second look tells apart from a flake.
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *aCaseTheChangeWrites) printf "%%s\\n" "$PWD" >> %s; [ -e demo-fix.txt ] && exit 1; exit 0 ;; esac\ndone\nexit 0\n' \
    "$marker2" > "$p2/tools/demo-selftest.sh"
  chmod +x "$p2/tools/demo-selftest.sh"
  git -C "$p2" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p2" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#aCaseTheChangeWrites| the case failed' 'FAIL Demo#aCaseTheChangeWrites' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf "$report_open" "$tally" > "$d2/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/gate-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "delta" "$(jq -r '.items[0].metrics.gateAttribution' "$f2")" \
    "a case that fails again when it is run once more is the delta's"
  assert_contains "$(sed -n '$p' "$marker2")" "/.pi/worktrees/loop" \
    "and that second look was taken in the item's own worktree too"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "so that item takes the blocked path a red gate took before"
  assert_eq "0" "$(git -C "$p2" worktree list | grep -c 'loop-attribute' || true)" "the base tree is removed again"
}

# The round that reads the diff before the gate is a round the run read and paid for, and the item's record says so
# (issue #813). `run.sh` seeded its verdict from the pre-gate *refusal* alone, so an item whose round answered and
# refused nothing, and which then blocked on its gate, recorded `reviewVerdict: "off"` and `reviewRounds: 0` beside the
# round's own spend in `metrics.roles.reviewer` — and `report.sh` printed it as an item whose rounds never ended in a
# verdict, and as never reviewed.
case_run_aBlockedItemRecordsTheRoundThatReadIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_TAIL
  f=$(state_file "$p")
  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the round before the gate is the one this case is about"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked on its gate"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$f")" \
    "the verdict of the round that read the diff, not the off of a round nobody read"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and its count"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "1/1 first rounds passed" \
    "the report counts the round that read the diff as one that passed"
  assert_not_contains "$out" "no round of this run ended in a verdict" \
    "and does not print the item as a round this run read and never decided"
}

# A project whose agent command writes plain text — no event stream at all — must keep working exactly as it
# did: nothing about the run may depend on the stream. The item is worked, recorded and reported, and the three
# new columns say `-` rather than a zero nobody measured.
case_run_plainTextChildStillReports() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf f row
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD="pi --print"|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "a plain-text agent command could not run an item"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item completed"
  [ ! -e "$p/.pi/issue-loop/items/21/events.jsonl" ] || fail "an event file appeared for a child that writes none"
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "| - | - | - | done |" "tools, tokens and context are -, not zero"
}

case_run_commitsWithoutAnAmbientIdentity() {
  # files: tools/issues/tests/fixtures/login.txt tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # A container or a CI runner has no `user.name`/`user.email` anywhere: git then refuses every commit, and
  # the run would block on its own commit (measured 2026-10-18, issue #167). The throwaway repository's local
  # identity is removed as well, so the case is the runner's environment and not the developer's.
  local d p login work author base_before
  d=$(scratch); p=$(new_project)
  git -C "$p" config --unset user.name >/dev/null 2>&1 || true
  git -C "$p" config --unset user.email >/dev/null 2>&1 || true
  printf '[init]\n\tdefaultBranch = main\n' > "$d/nohome.gitconfig"
  mkdir -p "$d/nohome"
  export GIT_CONFIG_GLOBAL="$d/nohome.gitconfig" GIT_CONFIG_SYSTEM=/dev/null HOME="$d/nohome"

  base_before=$(git -C "$p" rev-parse main)
  run_one_item "$p" "$d" >/dev/null || fail "a machine without an ambient git identity could not run an item"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item completed"

  # The two commits carry the run's own identity: the login the gate preflight resolved (the stub `gh` answers
  # it), as that login's noreply address.
  login=$(tr -d '\n' < "$LOOP_ISSUE_FIXTURES/login.txt")
  # The commits are counted from the base the run started on, not from the base branch: the run merges the
  # item's branch before it closes the item and removes that branch, so `main` is the item's own head by the
  # time this is read (#229). The review round's own two commits (#262) sit beside the fix and its archive and
  # carry the same identity, which is why the work commits are counted by their subject and the author check
  # reads every commit the run made, the round's included.
  work=$(git -C "$p" log --format=%s "$base_before..main" 2>/dev/null | grep -c '^fix: ' || true)
  [ "$work" -eq 2 ] || fail "the run did not commit the fix and its archive (fix commits since the run's base: $work)"
  author=$(git -C "$p" log --format='%an <%ae>' "$base_before..main" | sort -u)
  assert_eq "$login <$login@users.noreply.github.com>" "$author" "every commit, the review round's included, is attributed to the run's identity"
}

case_run_emptyQueueIsNotAFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "an empty queue is not a failure"
  assert_contains "$out" "nothing eligible" "the report says so"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created for an empty queue"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"

  out=$(run_loop "$p" --items 0 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "an item budget of zero is not a failure"
  assert_contains "$out" "nothing eligible" "and it says the same thing"
}

case_run_reviewerWriteInvalidatesTheRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> demo-fix.txt ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a reviewer that wrote cannot have been the reviewer"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "working tree changed" "the round is discarded with a reason"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a discarded round"
}

case_run_reviewReadOnlyOffOnlyForDiagnosis() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> demo-fix.txt ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --review-read-only off >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "with the switch off the round is accepted"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "and the item closes"
}

# The reviewer reads the change, not the evidence archive (#204): item #126's round-3 diff was 435 KB and
# 9 935 changed lines, of which 9 364 (94.3 %) were archived gate HTML and XML, against 112 lines of Kotlin.
# So the round's diff excludes the evidence trees by *directory*, which leaves a text file outside one in the
# diff where an extension filter would have dropped it, and the prompt names the exclusion so the reviewer
# reads neither the absence nor a missing artefact.
case_run_reviewDiffExcludesTheEvidenceArchive() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p diff prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The worker leaves a code change, a text note a reviewer must read that is *not* under an evidence tree, and a
  # gate report whose absence from the diff is what this case asserts.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in
  worker*)
    printf "val fixed = 1\n" > Demo.kt
    printf "a note the reviewer has to read\n" > notes-for-the-reviewer.txt
    { i=0; while [ "$i" -lt 300 ]; do printf "<tr><td>gate row %s</td></tr>\n" "$i"; i=$((i+1)); done; } \
      > openspec/changes/archive/2026-01-01-fix-demo/evidence/gate-report.html
    ;;
esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ||
    fail "the run itself failed"
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  [ -f "$diff" ] || fail "the review round was handed no diff"
  # the change is all there — including the file an extension filter would have removed
  assert_contains "$(cat "$diff")" "Demo.kt" "the diff carries the change's code"
  assert_contains "$(cat "$diff")" "val fixed = 1" "with its hunk"
  assert_contains "$(cat "$diff")" "notes-for-the-reviewer.txt" \
    "and a text file outside an evidence tree, which an extension filter would have dropped"
  # …and none of the generated output is
  assert_not_contains "$(cat "$diff")" "gate-report.html" \
    "the generated gate report is not part of the review's reading surface"
  assert_not_contains "$(cat "$diff")" "gate row 0" "nor any of its content"
  # …and the reviewer is pointed at the evidence by path instead
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  assert_contains "$(cat "$prompt")" "$p/.pi/issue-loop/items/21" \
    "the prompt points at the evidence directory the change cites"
  assert_contains "$(cat "$prompt")" "**/evidence/**" "and names the exclusion its diff was built with"
}

# A gate record that names no tree cannot be attributed (issue #819): the run hands the reviewer a diff, and the one
# question item 3 asks — is this a real execution *for this change*? — is answered by comparing two identities. So the
# diff carries the tree it was written from, and the reviewer's contract says where it is and what it is compared with.
# Measured 2026-10-22: a change archived with a gate the corrected tree never ran, and nothing in the tree that could
# say so (`openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` §5.6, whose
# `evidence/gate/` XMLs are stamped 12:23–12:26 against the round-2 runs at 12:42–12:43).
case_run_aReviewDiffNamesTheTreeItWasWrittenFrom() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p diff identity prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # One committed change, so the round is handed a diff at all: the worker's own report is the one the run reads.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in
  worker*)
    printf "val fixed = 1\n" > Demo.kt
    ;;
esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ||
    fail "the run itself failed"
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  [ -f "$diff" ] || fail "the review round was handed no diff"
  identity="$diff.identity"
  [ -f "$identity" ] || fail "the diff under review was handed no tree identity"
  # The head is the commit the diff was written on, which is not the tree's HEAD by the time the run ends: the run's
  # own archive commit follows the write. What must hold is that it names a commit this tree knows, with a digest of
  # the change beside it.
  identity_head=$(sed -n 's/^head=\([0-9a-f][0-9a-f]*\) diff=.*/\1/p' "$identity")
  identity_diff=$(sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' "$identity")
  [ -n "$identity_head" ] && [ -n "$identity_diff" ] || \
    fail "the identity carries a commit and a digest of the change: $(cat "$identity")"
  git -C "$p/.pi/worktrees/loop" cat-file -e "$identity_head^{commit}" 2>/dev/null || \
    fail "the commit it names is one this tree knows: $identity_head"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  assert_contains "$(cat "$prompt")" "review-1.diff.identity" \
    "the reviewer is told where the diff's own tree is recorded"
  assert_contains "$(cat "$prompt")" "LOOP-GATE-TREE:" \
    "and the line in the gate's record it is compared against"
  assert_contains "$(cat "$prompt")" "is not this diff's gated a tree this" \
    "with a mismatch stated to be a gate over a tree the round is not reading"
}

case_run_engineNamesNoProjectFact() {
  # files: tools/check-portability.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local hits sbxdir newpath d p
  hits=$(grep -rn 'pi --print' "$LOOP_ENGINE"/*.sh 2>/dev/null || true)
  [ -z "$hits" ] || fail "a script names the agent command instead of reading it: $hits"
  hits=$(grep -rn 'openspec-apply-change\|build-app\|run-tests\|revert-check\|gradlew\|adb\|emulator\|sbx' \
    "$LOOP_ENGINE"/*.sh "$LOOP_ENGINE/prompts/" 2>/dev/null || true)
  [ -z "$hits" ] || fail "a phase or a prompt names a project fact of its own: $hits"
  assert_contains "$(cat "$LOOP_ENGINE/loop.conf")" "LOOP_AGENT_CMD" "the configuration is where those facts live"
  # the module build directories a kept worktree loses are this project's paths too, so they are recorded
  # there as well — `tools/check-portability.sh` reads the list as a value no engine may name (issue #210)
  assert_contains "$(cat "$LOOP_ENGINE/loop.conf")" "LOOP_WORKTREE_SCRATCH_PATHS" \
    "the build directories the loop removes are recorded, not named by a phase"

  # and the run does not need a sandbox tool: the same run with `sbx` off PATH
  d=$(scratch); p=$(new_project)
  sbxdir=$(command -v sbx 2>/dev/null || true)
  newpath="$PATH"
  if [ -n "$sbxdir" ]; then
    newpath=$(printf '%s' "$PATH" | tr ':' '\n' | grep -vxF "$(dirname "$sbxdir")" | paste -sd: -)
  fi
  PATH="$newpath" run_one_item "$p" "$d" >/dev/null || fail "the run needs something the sandbox would provide"
  return 0
}












# A rotation of a stream the records alone outgrew replaces the oldest turns instead of dropping them (issue #971).
# The `turn_end` record is the unit every spend figure of the loop is counted in — `report.sh`'s turns, calls and
# per-role tokens, `loop-spend.py`'s duplicate reads, the item digests — so a stream that lost one printed a lower
# bound as a measurement: measured on the run started 2026-11-18T22:18:25Z, 9 of 11 streams rotated and dropped
# 70.7 MiB, and no figure of that run could be priced from the stream alone. The fix is one record per turn carrying
# what is counted and not the payload it was counted from, so this case reads the three figures off the rotated
# stream and off the stream the child wrote, and they have to be the same three.
case_run_aRotatedStreamKeepsEveryTurn() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f pristine pturns rturns pcalls rcalls ptokens rtokens
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  # 40 turns of ~2 kB each: the records alone outgrow a 4 096 B bound after the delta pass, which is the pass this
  # case is about, and every turn calls one tool so a lost turn is a lost call as well as a lost turn.
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$i" "$pad" "$pad"
  printf '{"type":"tool_execution_start","toolCallId":"c%s","toolName":"ctx_read"}\n' "$i"
  printf '{"type":"tool_execution_end","toolCallId":"c%s","toolName":"ctx_read","durationMs":5}\n' "$i"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"},{"type":"toolCall","id":"c%s","name":"ctx_read","arguments":{"path":"a"}}]}}\n' "$((i * 1000))" "$pad" "$pad" "$i"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  [ "$(grep -c '"summarised":true' "$f" || true)" -gt 0 ] ||
    fail "the records alone outgrew the bound and the prefix was not summarised"
  pturns=$(jq -s '[.[] | select(.type == "turn_end")] | length' "$pristine")
  rturns=$(jq -s '[.[] | select(.type == "turn_end")] | length' "$f")
  pcalls=$(jq -s '[.[] | select(.type == "turn_end") | (.message.content // []) | map(select(.type == "toolCall")) | length] | add // 0' "$pristine")
  rcalls=$(jq -s '[.[] | select(.type == "turn_end") | (.message.content // []) | map(select(.type == "toolCall")) | length] | add // 0' "$f")
  ptokens=$(jq -s '[.[] | select(.type == "turn_end") | (.message.usage.input // 0)] | add // 0' "$pristine")
  rtokens=$(jq -s '[.[] | select(.type == "turn_end") | (.message.usage.input // 0)] | add // 0' "$f")
  assert_eq "40" "$rturns" "a rotated stream still carries one record per turn"
  assert_eq "$pturns" "$rturns" \
    "the turns read off the rotated stream equal the ones the stream the child wrote carried"
  assert_eq "$pcalls" "$rcalls" "and its calls, the tool call each turn's content names"
  assert_eq "$ptokens" "$rtokens" "and its tokens, so no figure of the item is a lower bound"
  # …and a summarised turn says what it did rather than only that it is short: the names of the tools it called and
  # their count are what a reader prices a turn's shape by, and a record without them answers a turn's existence.
  assert_eq "1" "$(jq -r 'select(.summarised == true) | .tool_calls' "$f" 2>/dev/null | head -n 1)" \
    "a summarised turn keeps the number of tools it called"
  assert_eq "ctx_read" "$(jq -r 'select(.summarised == true) | .tools[0]' "$f" 2>/dev/null | head -n 1)" \
    "and their names"
  return 0
}

# The rotation record states both sides of the pass (issue #971). A record that said only how many bytes it removed
# left the report with a byte figure and the words "lower bound"; with the turns summarised beside the turns kept,
# the same reader can say "1 697 of 2 900 turns summarised" and correct the figure. So the record carries the pair,
# the state carries it to the item's metrics, and the report's truncation line prints it.
case_run_theRotationNamesTheTurnsItSummarised() {
  # files: tools/pi-child-events.sh tools/loop/state.sh tools/loop/report.sh tools/tooling.json
  local d p prompt emitter f record summarised kept line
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
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"}]}}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  record=$(head -n 1 "$f")
  assert_eq "stream_rotation" "$(printf '%s\n' "$record" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  summarised=$(printf '%s\n' "$record" | jq -r '.turns_summarised // "absent"' 2>/dev/null)
  kept=$(printf '%s\n' "$record" | jq -r '.turns_kept // "absent"' 2>/dev/null)
  { [ "$summarised" != "absent" ] && [ "$kept" != "absent" ]; } ||
    fail "the rotation record names no pair: turns_summarised=$summarised turns_kept=$kept"
  [ "$summarised" -gt 0 ] || fail "the rotation summarised no turn: the record says $summarised"
  [ "$kept" -gt 0 ] || fail "the rotation kept no turn: the record says $kept"
  assert_eq "40" "$(( summarised + kept ))" \
    "the two counts are the turns the stream held: every turn is on one side of the pass"
  assert_eq "0" "$(printf '%s\n' "$record" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "and no turn is counted as dropped beside them, the field the older readers still add"
  [ "$(printf '%s\n' "$record" | jq -r '.dropped_bytes // 0' 2>/dev/null)" -gt 0 ] ||
    fail "the record states no bytes beside the pair: $(printf '%s\n' "$record")"
  # The pair reaches the line the run is read by: the state records it beside the spend it qualifies, and the
  # report prints both halves rather than the words "lower bound" a byte figure alone leaves it with.
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$f" >/dev/null
  assert_eq "$summarised" \
    "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.turnsSummarised' "$(state_file "$p")")" \
    "the state carries the turns the rotation summarised beside the spend they are missing from"
  assert_eq "$kept" \
    "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.turnsKept' "$(state_file "$p")")" \
    "and the ones it kept"
  line=$(run_report "$p" | grep '^  truncated:' || true)
  [ -n "$line" ] || fail "the report printed no truncation line"
  assert_contains "$line" "$summarised of 40 turns summarised" \
    "the truncation line prints the turns summarised against the turns the stream held"
  assert_contains "$line" "$kept kept in full" "and the turns it kept"
  return 0
}









# The stop conditions are the run's only self-limits (`state.sh next`: item cap, deadline, empty queue, two
# consecutive blocked items, the remaining-time floor) and `next` names the one that fired on stdout. The run
# used to capture that line and drop it, so the report's counters were the whole account of a run that ended
# for a reason nothing recorded (#184). The assertion is that the three readers agree: the run's own output,
# the state file, and the report printed afterwards.
case_run_stopReasonIsPrintedAndReported() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f run_part stop_line recorded
  d=$(scratch); p=$(new_project)
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # The run's own line, not the report's: the report is printed by the run's end and carries the same text, so
  # a case that grepped the whole output would pass with the run saying nothing at all (mutation 16.2 hid
  # behind exactly that until the two were separated).
  run_part=$(printf '%s\n' "$out" | sed '/\*\*agent-issue-loop/,$d')
  stop_line=$(printf '%s\n' "$run_part" | grep '^stop: ' | head -1 || true)
  [ -n "$stop_line" ] || fail "the run never names the condition that ended it: $run_part"
  recorded=$(jq -r '.run.stop.reason // ""' "$f")
  [ -n "$recorded" ] || fail "the state records no stop reason"
  assert_eq "stop: $recorded" "$stop_line" "the printed line and the recorded reason are one condition"
  out=$(run_report "$p")
  assert_contains "$out" "stop: $recorded" "the report repeats it, so its counters and its end agree"
}

# A base that moved under the run stops it **with a reason**: the alternative is an exit that records nothing, and
# then the report reads "ended without recording a reason" while its counters belong to a run nobody can name
# (#184). Measured 2026-10-20 on a live run whose base advanced while it worked.
case_run_staleBaseStopsTheRunWithItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f base tip reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'git -C "$LOOP_CHILD_ROOT" commit -q --allow-empty -m "advance main"'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1)
  f=$(state_file "$p")
  assert_contains "$out" "base moved" "the refusal is printed"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item that was in flight is recorded"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "the base moved" "and the reason is recorded, so the report can name why the run ended"
  # What the run knows, it names, and what it does not know, it does not assert: both commits are on the record
  # (`check_base` printed both), and the reason adds no claim about *when* the base moved — a run opened from a
  # feature branch was told `main` had advanced "while this run was open" although it had advanced before the
  # run began (issue #301).
  base=$(run_state "$p" get run.base)
  tip=$(git -C "$p" rev-parse main)
  assert_contains "$reason" "${base:0:12}" "the recorded reason names the base the run recorded"
  assert_contains "$reason" "${tip:0:12}" "and the commit the base branch stands at"
  assert_not_contains "$reason" "while this run was open" "it asserts nothing about when the base moved"
  return 0
}

# The pre-screen's decision exclusions reach the tracker through one path (`escalate_prescreen_decisions`), and
# an item that already carries the escalation label is not a new decision: escalating it again posts a second
# identical comment, which is what #110 collected three of (#183).
case_run_awaitingDecisionIsNotEscalatedAgain() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 10 2>&1)
  assert_contains "$out" "nothing eligible" "a backlog awaiting decisions produces no work"
  log=$(cat "$GH_STUB_RECORD")
  for issue in 41 42 43; do
    assert_eq "0" "$(printf '%s\n' "$log" | grep -c "issue comment $issue " || true)" \
      "no second escalation comment is posted on #$issue"
    assert_eq "0" "$(printf '%s\n' "$log" | grep -c "issue edit $issue " || true)" \
      "nor a label write on #$issue, which already carries its decision"
  done
  # #44 is a hold nobody escalated, and a hold is not a decision (#193): it is left alone, so no escalation
  # comment and no label write happens for it either — the case's own point is that nothing is written twice,
  # and a boilerplate escalation written once was the defect rather than the guard.
  assert_eq "0" "$(printf '%s\n' "$log" | grep -c 'issue comment 44 ' || true)" \
    "the bare hold is not escalated (#44)"
  assert_eq "0" "$(printf '%s\n' "$log" | grep -c 'issue edit 44 ' || true)" \
    "and it carries no label write either (#44)"
  assert_eq "held" "$(jq -r '.excluded[] | select(.issue == 44) | .verdict' "$(state_file "$p")")" \
    "the run records it as held, which the report prints"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "and nothing is recorded as worked"
}

# ----------------------------------------------------------------------------- cases: report

# A branch the run committed for an item and merged is done with: the work is in the base, and the branch
# itself is the run's own leftover. Measured 2026-10-22: 43 of the 53 local branches were already merged
# into the base, and nothing removed them — the run creates a branch per item and never took one away.
case_run_aMergedBranchIsRemoved() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p w branch head out report_branches
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed"
  branch=$(git -C "$p" branch --list 'fix/issue-*' --format='%(refname:short)')
  [ -z "$branch" ] || fail "the run left the branch of the item it closed behind: $branch"
  # The run deletes this branch by two paths — the item's own release after its merge (`worktree.sh
  # release-branch`, called from run.sh) and the end-of-run sweep of what landed (`prune-landed --apply`, issue
  # #239) — so the assertion above is downstream of both, and disabling one of them alone leaves it true while
  # the other answers for it (issue #698, mutation 42.2). The run's report is printed *between* the two: it reads
  # git before the sweep runs, so it answers what the merge left behind, and nothing the sweep does can make this
  # second assertion true.
  report_branches=$(printf '%s\n' "$out" | sed -n 's/^branches: //p' | tail -1)
  [ -n "$report_branches" ] || fail "the run printed no report line to read — the line this case reads was reworded"
  assert_not_contains "$report_branches" "fix/issue-" \
    "the branch was removed where the run merged it, not by the end sweep that runs after the report"
  # The work is in the base — the branch is gone, the fix is not.
  git -C "$p" ls-tree -r --name-only main | grep -q 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' ||
    fail "the item's change is not in the base"
  # The worktree was released from the branch, not broken by it: it is on no branch of its own, and the next
  # item still cuts its own branch from the base.
  head=$(git -C "$w" rev-parse --abbrev-ref HEAD 2>/dev/null)
  assert_eq "HEAD" "$head" "the worktree is not on the branch that was removed"
}

# The run's own end is where the branches it made go: an item's branch is released after its merge, and every
# other branch the loop names is a leftover once its patches are in the base. The run asked nobody to run
# `loop-clean` afterwards, so a `loop-*` branch that landed when the next run switched off it, and every branch a
# manual landing left behind, stayed for ever (issue #239). The sweep is the run's, and it keeps what still
# carries work, what a worktree holds, and the branch whose change a reviewer refused.
case_run_theEndSweepsTheLandedBranchesItMade() {
  # files: tools/loop/worktree.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  # A branch whose patch is in the base: it was merged, so it carries nothing.
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the landed branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit the landed branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge the landed branch"
  # A branch that still carries work the base does not have.
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the work branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit the work branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  # A branch whose change a reviewer refused, landed by hand: the verdict is its owner's, so the branch stays.
  git -C "$p" switch -c fix/issue-3-refused >/dev/null 2>&1 || fail "could not create the refused branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence"
  printf 'the reviewer refused this change\n' > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/review-failed-round-1.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the refused one (#3)" >/dev/null 2>&1 || fail "could not commit the refused branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-3-refused >/dev/null 2>&1 || fail "could not merge the refused branch"
  # A landed branch a worktree holds: the tree is in use, so git would refuse the delete and the branch is its
  # HEAD. The sweep keeps it and names why — the refusal the summary counts as checked out.
  git -C "$p" switch -c fix/issue-4-held >/dev/null 2>&1 || fail "could not create the held branch"
  printf 'the held fix\n' > "$p/held.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the held one (#4)" >/dev/null 2>&1 || fail "could not commit the held branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-4-held >/dev/null 2>&1 || fail "could not merge the held branch"
  git -C "$p" worktree add "$(scratch)/held" fix/issue-4-held >/dev/null 2>&1 ||
    fail "could not add the worktree that holds the landed branch"
  # The read-only run is what `--apply` means: it names and deletes nothing, the held branch included.
  out=$(run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove fix/issue-1-landed" "the read-only sweep names the landed branch"
  assert_contains "$out" "kept fix/issue-4-held — checked out" "the read-only sweep keeps the tree's branch"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null ||
    fail "the read-only sweep removed a branch"

  out=$(run_one_item "$p" "$(scratch)" 2>&1) || fail "the run failed: $out"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null 2>&1 &&
    fail "the landed branch survived the run's own end"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-4-held >/dev/null ||
    fail "the landed branch a worktree holds was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-2-work >/dev/null ||
    fail "the branch that carries work was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-3-refused >/dev/null ||
    fail "the branch whose change a reviewer refused was removed"
  assert_contains "$out" "removed fix/issue-1-landed" "the landed branch is named as removed"
  assert_contains "$out" "kept fix/issue-2-work" "the branch that carries work is kept"
  assert_contains "$out" "kept fix/issue-3-refused" "the branch whose reviewer refused is kept"
  assert_contains "$out" "kept fix/issue-4-held — checked out" "the branch a worktree holds is kept and named"
  assert_contains "$out" "landed branch(es) removed" "the run's end says what it swept"
  [ -z "$(git -C "$p" branch --list 'loop-*' --format='%(refname:short)')" ] ||
    fail "the run's own branch is a leftover once its work is in the base: $(git -C "$p" branch --list 'loop-*' --format='%(refname:short)') — output: $out"
}

# A head branch the loop published is in no local namespace, so every sweep missed it: `prune-landed` enumerated
# `git branch --list`, and the loop's only push publishes and never deletes (issue #763). The ref sweep gains a
# remote arm beside its local one, and that arm's destructive half owes the one reading a shared remote takes: a
# ref that is the head of an open pull request is somebody's review, and deleting it closes their pull request.
case_run_theRemoteSweepKeepsAnOpenPullRequest() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p origin out refs slug fetched_tip
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
  # Two published heads whose patches are in the base, neither of them a local branch any more: the residue the
  # loop's own path leaves — it publishes, the work is adopted on the base, and the local copy goes.
  for slug in landed open; do
    git -C "$p" switch -c "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not create the $slug branch"
    printf 'the %s fix\n' "$slug" > "$p/$slug.txt"
    git -C "$p" add -A >/dev/null 2>&1
    git -C "$p" commit -qm "fix: the $slug one (#1)" >/dev/null 2>&1 || fail "could not commit the $slug branch"
    git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
    git -C "$p" merge --ff-only "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not merge the $slug branch"
    git -C "$p" push -q origin main "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not publish the $slug branch"
    git -C "$p" branch -D "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not drop the local copy of the $slug branch"
  done
  # `fix/issue-1-open` is the head of an open pull request, read through the forge seam the loop already uses.
  mkdir -p "$d/gh" || fail "could not make the forge fixture directory"
  printf '[{"number":7,"headRefName":"fix/issue-1-open","state":"OPEN"}]\n' > "$d/gh/prs.json" ||
    fail "could not write the pull-request fixture"
  sweep_remote_heads() { git -C "$origin" for-each-ref --format='%(refname:short)' 'refs/heads/fix/*' | sort | paste -sd' ' -; }

  # A person's sweep stays a dry run: it names both refs, keeps the pull request's, and deletes nothing.
  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove origin/fix/issue-1-landed" "the read-only sweep names the landed head"
  assert_contains "$out" "kept origin/fix/issue-1-open — the head of an open pull request" \
    "the read-only sweep keeps the ref somebody's pull request is"
  assert_eq "fix/issue-1-landed fix/issue-1-open" "$(sweep_remote_heads)" "the read-only sweep deleted a remote ref"

  # A forge that cannot be read is not a forge with no pull requests: an unattended `--apply` deletes nothing.
  out=$(GH_STUB_DIR="$d/gh" GH_STUB_READ_FAIL="pr list" run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the sweep failed on an unreadable forge: $out"
  assert_contains "$out" "kept origin/fix/issue-1-landed — the open pull requests could not be read" \
    "an unreadable forge keeps every remote ref and names why"
  assert_eq "fix/issue-1-landed fix/issue-1-open" "$(sweep_remote_heads)" "a ref was deleted on a forge nobody could read"

  # `--apply` deletes the landed head and keeps the pull request's.
  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed origin/fix/issue-1-landed" "the landed head is named as removed"
  assert_eq "fix/issue-1-open" "$(sweep_remote_heads)" "the sweep removed the head of somebody's open pull request"

  # A head somebody advanced on the remote after this clone's last fetch. The candidates are resolved on the remote,
  # not in this clone's cache of it, so the tip judged is the published one: the base carries the patches of the tip
  # this clone last fetched and none of the commits added since, so the ref carries work the base does not have and
  # stays. Read from the cache, it would be judged landed at the stale tip and deleted with the commits it gained
  # since — unattended, on a shared remote, against the requirement that only a ref the base carries goes.
  git -C "$p" switch -c fix/issue-1-advanced >/dev/null 2>&1 || fail "could not create the advanced branch"
  printf 'the advanced fix\n' > "$p/advanced.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the advanced one (#1)" >/dev/null 2>&1 || fail "could not commit the advanced branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-1-advanced >/dev/null 2>&1 || fail "could not merge the advanced branch"
  git -C "$p" push -q origin main "fix/issue-1-advanced" >/dev/null 2>&1 || fail "could not publish the advanced branch"
  fetched_tip=$(git -C "$p" rev-parse "refs/remotes/origin/fix/issue-1-advanced") ||
    fail "could not read the fetched tip of the advanced branch"
  # Somebody's later commit, published on the same head, after that fetch.
  git -C "$p" switch fix/issue-1-advanced >/dev/null 2>&1 || fail "could not check out the advanced branch"
  printf 'a newer tip\n' > "$p/newer.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a newer tip (#1)" >/dev/null 2>&1 || fail "could not commit the newer tip"
  git -C "$p" push -q origin "fix/issue-1-advanced" >/dev/null 2>&1 || fail "could not advance the published head"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" branch -D fix/issue-1-advanced >/dev/null 2>&1 || fail "could not drop the local copy of the advanced branch"
  git -C "$p" update-ref "refs/remotes/origin/fix/issue-1-advanced" "$fetched_tip" ||
    fail "could not put the cache back to the tip last fetched"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed 2>&1) || fail "the sweep failed on an advanced head: $out"
  assert_contains "$out" "kept origin/fix/issue-1-advanced — carries work the base does not have" \
    "the sweep judged a remotely advanced head at the tip this clone last fetched"
  assert_contains "$out" "kept origin/fix/issue-1-open — the head of an open pull request" \
    "the sweep lost the pull request's head beside an advanced one"
  assert_eq "fix/issue-1-advanced fix/issue-1-open" "$(sweep_remote_heads)" \
    "the read-only sweep deleted a remote ref beside an advanced head"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the apply sweep failed on an advanced head: $out"
  assert_contains "$out" "kept origin/fix/issue-1-advanced — carries work the base does not have" \
    "the sweep removed a head the remote had advanced"
  assert_eq "fix/issue-1-advanced fix/issue-1-open" "$(sweep_remote_heads)" \
    "the sweep deleted a head the remote had advanced"
}

# The base the sweep compared against was the pin the run started on — a frozen `run.base` from the run state — so
# a branch landed during or after the run read as work the base does not have, and the sweep that exists to remove
# it kept it (issue #763). The base is the fetched `origin/<base branch>`.
case_run_theSweepComparesAgainstTheFetchedBase() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p out
  d=$(scratch); p=$(new_project)
  git init -q --bare "$d/origin.git" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$d/origin.git" >/dev/null 2>&1 || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the base"
  # The run records the pin it started on.
  init_state "$p" 1 90
  # A branch that lands on the base after that pin.
  git -C "$p" switch -c fix/issue-2-later >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the later fix\n' > "$p/later.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: landed after the run began (#2)" >/dev/null 2>&1 || fail "could not commit the branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-2-later >/dev/null 2>&1 || fail "could not merge the branch"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the advanced base"
  mkdir -p "$d/gh" || fail "could not make the forge fixture directory"
  printf '[]\n' > "$d/gh/prs.json" || fail "could not write the pull-request fixture"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed fix/issue-2-later" "a branch the run's own pin predates is swept"
  assert_not_contains "$out" "carries work the base does not have" \
    "the sweep does not compare against the pin the run started on"
}



# The report's branch list is a flat list of names, and a name says nothing: the reader cannot tell the
# leftovers from the work. The report asks the same question the action list asks — what does this branch
# carry — and answers it twice: a branch that carries work is an action, a branch that carries nothing is
# named as removable.
case_report_landedBranchesAreNamedAsRemovable() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge"
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  init_state "$p" 1 90

  out=$(run_report "$p" 2>&1) || fail "the report failed"
  assert_contains "$out" "landed, removable:" "the report tells the leftovers from the work"
  assert_contains "$out" "fix/issue-1-landed" "the landed branch is named as removable"
  assert_contains "$out" "land fix/issue-2-work" "the branch that carries work is an action"
  assert_not_contains "$out" "land fix/issue-1-landed" "and the landed branch is not an action"
}

# A run's report of what it did is the run's product, and a branch it made is part of it.
case_report_headerAndTableShape() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out rows
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "budget 1 items / 90 min" "the header repeats the budget actually used"
  assert_contains "$out" "base $(git -C "$p" rev-parse HEAD | cut -c1-12)" "the header names the base commit"
  assert_contains "$out" "review on" "the header repeats the flags"
  rows=$(printf '%s' "$out" | grep -c '^| #21 |' || true)
  assert_eq "$(jq -r '.items | length' "$(state_file "$p")")" "$rows" "one table row per recorded item"
  assert_contains "$out" "the fixture has exactly one cause" "the row carries the root cause"
  assert_contains "$out" "branches:" "the report lists the branches"
}

case_report_yieldIsCountedFromState() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rows
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-decision >/dev/null
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "closed 0 · mis-diagnosed 0 · skipped 1 · blocked 1" "the yield is counted from the state file"
  rows=$(printf '%s' "$out" | grep -c '^| #2' || true)
  assert_eq "2" "$rows" "every recorded item has a row"
  assert_contains "$out" "#21 needs-decision" "a skip is reported with its verdict"
}

# A falsified item is closed, but not by a change: the run measured that the item's premise does not hold. It is
# counted and listed apart from the closures, so a run that only falsified does not read as a run that
# delivered — and it is not asked for a gate it never had (openspec change
# `falsified-items-close-in-the-loop`).
case_report_misdiagnosedIsCountedApart() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result falsified --verdict falsified \
    --root-cause "the acquire await the item blames" --red-test "12-17 ms, probe reverted" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "closed 0 · mis-diagnosed 1 · skipped 0 · blocked 0" \
    "a falsified item is counted apart from a closure and from a skip"
  assert_contains "$out" "mis-diagnosed: #21 the acquire await the item blames" \
    "and listed with what it falsified"
  assert_not_contains "$out" "re-run the gate for #21" \
    "a falsified item is not asked for a gate it never had"
}

# The decision list is what the run *wrote*, not the verdict a worker chose (issue #177): a skip whose
# verdict means a decision ends on `agent/needs-decision` while the state records `needs-diagnosis`, and
# the run that fills the cap has to show the cap coming in its own report.
decisions_line() { printf '%s\n' "$1" | sed -n 's/^decisions the owner owes: //p'; }
reshape_line() { printf '%s\n' "$1" | sed -n 's/^reshape requests: //p'; }

# A hold is not a decision, and it is not silence either (issue #1067). The round of 2026-11-24 worked #1064 and
# #1021, each ended at the context ceiling, wrote `status/on-hold` + `agent/needs-shaping` and merged nothing — and
# its owner-facing line read `decisions the owner owes: #908 · #905 · #903`, because that line is built from the
# decision label a hold never writes. So the holds are named on a line of their own, beside the decisions and shaped
# like them, and the line is a request: no decision label is written, no verdict changes and no count moves. Its
# title names no profile value — the word for a hold is one (`tools/tooling.json`'s roles), and a format string is a
# leak — which is why it says "reshape requests" (owner decision C, #1067).
case_report_aReshapeHoldIsNamedBesideTheDecisions() {
  # files: tools/loop/prescreen.sh tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  # #21 is the shape the item was filed for: a skip whose verdict is a shaping one, carrying no decision label.
  # #22 is the same item met by a later run, which the pre-screen excluded as `held` with the shaping label in its
  # evidence. #23 is an item a person parked by hand — a bare hold with no request in it — and #24 is an escalation,
  # whose label the decisions line already names.
  printf '[{"issue":22,"class":"improvement","verdict":"held","reason":"the item is on hold with no recorded decision (status/on-hold)","evidence":"status/on-hold + agent/needs-shaping"},{"issue":23,"class":"improvement","verdict":"held","reason":"the item is on hold with no recorded decision (status/on-hold)","evidence":"status/on-hold"}]' |
    run_state "$p" queue >/dev/null || fail "the pre-screen's exclusions were refused"
  run_state "$p" done 21 --result skipped --verdict too-wide >/dev/null || fail "the held skip was refused"
  run_state "$p" done 24 --result skipped --verdict needs-diagnosis \
    --decision-label agent/needs-decision >/dev/null || fail "the escalation was refused"
  out=$(run_report "$p") || fail "the report failed"
  assert_eq "#21 · #22" "$(reshape_line "$out")" \
    "the report names the item a bound held for reshaping and the hold a later pre-screen excluded, and neither the parked item nor the escalation"
  assert_eq "#24" "$(decisions_line "$out")" \
    "while the decisions line is the one it was: a hold asks no question and spends no slot of the cap"
}

case_report_escalatedSkipNamesTheLabelWritten() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line log named escalated
  d=$(scratch); p=$(new_project)
  # Two candidates, one budget slot: the queue never empties, so the run's own second pre-screen pass —
  # which would re-exclude the worked item on its branch — cannot supply the report's list by accident.
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: two mechanisms explain the symptom
LOOP-RED-TEST: Demo#case was never reached' 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the verdict the worker chose is not the decision label"
  assert_contains "$log" "agent/needs-decision" "the escalation wrote the decision label on #21"
  line=$(decisions_line "$out")
  assert_eq "#21" "$line" "the report names the item the run escalated, not the verdict it chose"
  # …and the two agree by construction: one item awaiting a decision in the report, one item escalated in
  # the tracker. On HEAD the report said `none` while the label had just been written.
  named=$(printf '%s' "$line" | tr ' ' '\n' | grep -c '^#' || true)
  escalated=$(printf '%s' "$log" | grep -c 'agent/needs-decision' || true)
  assert_eq "$escalated" "$named" "the report names as many decisions as the run escalated"
}

case_report_failedReviewEscalationIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # Two failed review rounds end the item blocked — its verdict is `blocked`, and the label written is the
  # decision label (the state verdict names neither). The rounds are bought by the finding the report names.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change leaves its own spec scenario unexercised
LOOP-BLOCKING: 1
VERDICT: FAIL'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the recorded verdict is blocked"
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" "the run escalated the item"
  assert_eq "#21" "$(decisions_line "$out")" "the report names the blocked item as a decision owed"
}

case_report_aVerdictAloneIsNoEscalation() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  run_state "$p" done 22 --result skipped --verdict needs-diagnosis --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  line=$(decisions_line "$out")
  assert_eq "#22" "$line" "only the item whose escalation recorded the label is listed"
  assert_not_contains "$line" "#21" "a verdict alone names no decision"
}

# `--state` reports on a state the next run replaced, so what a finished run attempted, spent and recorded as
# its end is still readable afterwards; without it the report is the run in place, as before (issue #207).
case_report_archivedStateIsReported() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p archived out
  p=$(new_project)
  init_state "$p" 4 480
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-diagnosis --decision-label agent/needs-decision >/dev/null
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  archived="$(dirname "$(state_file "$p")")/runs/$(run_state "$p" get run.startedAt).json"

  # the later run that used to destroy the record of the one above
  init_state "$p" 1 30
  out=$(run_report "$p" --state "$archived") || fail "report --state failed"
  assert_contains "$out" "budget 4 items / 480 min" "the archived run's own budget is reported"
  assert_contains "$out" "closed 0 · mis-diagnosed 0 · skipped 1 · blocked 0" "the archived run's counters are reported"
  assert_contains "$out" "stop: queue empty" "the archived run's stop reason is reported"
  assert_contains "$out" "| #21 |" "the archived run's item is tabled"
  assert_contains "$out" "#21 needs-diagnosis" "the archived run's skip is reported"

  out=$(run_report "$p") || fail "the default report failed"
  assert_contains "$out" "budget 1 items / 30 min" "without --state the report is still the run in place"

  # a relative name is relative to the project, and `--json` reports the same file
  out=$(run_report "$p" --state ".pi/issue-loop/runs/$(basename "$archived")") || fail "report --state with a relative name failed"
  assert_contains "$out" "budget 4 items / 480 min" "a relative --state is resolved against the project"
  out=$(run_report "$p" --json --state "$archived") || fail "report --json --state failed"
  assert_contains "$out" '"budgetLeft":3' "--json reports the state --state named"
}

# The budget left subtracts one run's spend from that same run's budget. A state whose window closed without a
# recorded stop cannot describe the tree it is read in — the measured case was a later 30-minute run that had
# re-initialised the file, reported as `budget left -421 min` about a 480-minute run (issue #207) — so the line
# names whose numbers these are instead of printing an impossible one.
case_report_impossibleBudgetNamesAnotherRun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf started deadline started_at deadline_at out
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 2 30
  # the run's window closed 423 minutes ago and it recorded no stop: what the clock says now is not its spend
  started=$(( $(date +%s) - 27120 ))
  deadline=$(( started + 1800 ))
  started_at=$(date -u -d "@$started" +%Y-%m-%dT%H:%M:%SZ)
  deadline_at=$(date -u -d "@$deadline" +%Y-%m-%dT%H:%M:%SZ)
  jq --argjson started "$started" --argjson deadline "$deadline" \
     --arg startedAt "$started_at" --arg deadlineAt "$deadline_at" \
     '.run.startedEpoch = $started | .run.deadlineEpoch = $deadline
      | .run.startedAt = $startedAt | .run.deadlineAt = $deadlineAt | del(.run.stop)' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not write the stale state"

  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "budget left unknown: these numbers belong to another run — its window closed at $deadline_at and it recorded no stop" \
    "an impossible budget names the run its numbers belong to"
  assert_not_contains "$out" "budget left -" "no negative budget is printed"

  # The guard is the missing stop, not the closed window: the same run, having recorded that it ended 25 minutes
  # into its window, reports its own numbers however long ago that was.
  jq --arg at "$(date -u -d "@$((started + 1500))" +%Y-%m-%dT%H:%M:%SZ)" '.run.stop = {reason: "queue empty", at: $at}' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not record the stop"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "budget left 2 items / 5 min" "a run that recorded its end reports its own numbers"
}

# A run that was killed cannot record why it ended, so the report has to tell it apart from a run that is
# going: no budget left is printed for it — the clock since its start is not its spend any more — and its
# stop line names the process that is not running (measured 2026-10-22: the run killed at 19:19 left a
# state that read `not stopped — the run is still going` with 217 minutes of budget left).
case_report_aKilledRunIsNotALiveRun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out dead
  p=$(new_project); sf=$(state_file "$p")
  dead=999999999
  init_state "$p" 2 90
  # the state names the process that wrote it, and that process is not running any more
  jq --argjson pid "$dead" '.run.ownerPid = $pid' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf" ||
    fail "could not write the state"

  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_not_contains "$out" "the run is still going" "a killed run is not a run that is going"
  assert_contains "$out" "is gone" "the report names the state whose process is not running"
  assert_contains "$out" "$dead" "and names the process"
  assert_not_contains "$out" "budget left 2 items" "a killed run prints no budget left"

  # A run that recorded its end is that run's own report, however long ago it ended.
  run_state "$p" stop "queue empty" >/dev/null || fail "the stop could not be recorded"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "stop: queue empty" "a run that recorded its end reports its own end"
  assert_not_contains "$out" "is gone" "and is not called a run that is gone"
}

# The report's tail, read from its `actions the caller owes:` heading to its end: the tail is what a caller
# acts on, so a case about the tail has to look at the tail and not at a line that happens to echo it.
actions_block() { printf '%s\n' "$1" | sed -n '/^actions the caller owes:/,$p'; }

# One cell of a table row, by the column's 1-based index in the row's own cells. A row starts and ends with `|`,
# so `awk -F'|'`'s field `n+1` is cell `n`. A case that asserts "the mechanism column" has to read that column:
# a substring taken from the whole row also matches a neighbour that happens to print the same word, which is how
# the round-1 assertion for `-` matched the reason column instead of the stop column (issue #280, review round 1).
table_cell() { printf '%s' "$1" | awk -F'|' -v n="$2" '{c=$(n+1); gsub(/^[ ]+|[ ]+$/,"",c); print c}'; }

# The table has to answer the run's own questions on its own (#208): how did each item end — the verdict and,
# when the result is not a closure, the item's own recorded reason — and what did it cost, read from the wall
# time `done --wall` already recorded. Both facts were in the state and printed nowhere. The spend columns
# (`tools`, `tokens`, `context`, #211) are appended after the wall time, and this case keeps the shape of the
# row honest: the earlier columns stay where they were.
case_report_wallTimeAndReasonInTheTable() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out header row_done row_blocked row_muted
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 754 \
    --gate "tests=1 failures=0" --root-cause "the fixture has exactly one cause" >/dev/null
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason refused \
    --note "two mechanisms explain the symptom" --decision-label agent/needs-decision >/dev/null
  run_state "$p" done 23 --result blocked --verdict blocked \
    --note "no mechanism caused this one" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  header=$(printf '%s\n' "$out" | grep '^| issue |' || true)
  assert_contains "$header" "| wall |" "the table has a column for the item's wall time"
  assert_contains "$header" "| reason |" "and one for the reason a non-done result carries"
  assert_contains "$header" "| stop |" "and one for the mechanism a block stopped on (issue #280)"
  row_done=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_blocked=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  row_muted=$(printf '%s\n' "$out" | grep '^| #23 |' || true)
  [ -n "$row_done" ] || fail "no table row for #21"
  assert_contains "$row_done" "12m34s" "754 s is printed as the item's wall time"
  assert_contains "$row_done" "| done |" "and the row still says how the item ended"
  assert_contains "$row_blocked" "two mechanisms explain the symptom" "the blocked item's own reason is printed"
  assert_contains "$row_blocked" "| blocked |" "beside its outcome"
  # The mechanism is a column of its own, so the spend beside it is totalled by mechanism without reading the
  # note: a closure has none, a block names the one that stopped it, and a block neither mechanism caused has
  # none. Each of the three is read from column 15 itself — the round-1 assertion for the closure's `-` matched
  # the *reason* column, which prints `-` for every closure, so the stop column was never read (issue #280,
  # review round 1).
  assert_eq "refused" "$(table_cell "$row_blocked" 15)" \
    "the mechanism that stopped the block is in a column of its own"
  assert_eq "-" "$(table_cell "$row_done" 15)" "while a closure's stop column prints -"
  assert_eq "-" "$(table_cell "$row_muted" 15)" \
    "and a block no mechanism caused prints - there too"
  assert_eq "blocked" "$(table_cell "$row_muted" 13)" "that row is still a block"
  assert_eq "no mechanism caused this one" "$(table_cell "$row_muted" 14)" \
    "whose reason is its own note, so - in the stop column is not a row without a reason"
  # Nineteen columns, so twenty separators: the wall, the reason and the three spend columns were added, then
  # the block's mechanism, then the band an item's spend is read against (issue #662), then the shape it spent it
  # in (#757), then the reads it repeated (#814), then the ending of the round the run cut (#923), and nothing was
  # dropped. The row keeps its shape with the new column, and the block neither mechanism caused has the same shape
  # as the others.
  assert_eq "20" "$(printf '%s' "$row_done" | grep -o '|' | wc -l | tr -d ' ')" \
    "the row keeps its nineteen columns"
  assert_eq "20" "$(printf '%s' "$row_blocked" | grep -o '|' | wc -l | tr -d ' ')" \
    "the blocked row has the same shape"
  assert_eq "20" "$(printf '%s' "$row_muted" | grep -o '|' | wc -l | tr -d ' ')" \
    "and so does a block no mechanism caused"
}

# A provider that does not report usage leaves zeros in the stream, and a zero printed as a figure reads as a
# measurement nobody made: the row says `-` where nothing was reported. The event stream in this case is a
# complete turn whose usage is zero, which is what a non-reporting provider leaves behind (issue #211).
case_report_zeroUsagePrintsDashNotZero() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p row
  d=$(scratch); p=$(new_project)
  cat > "$d/zero.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"totalTokens":0,"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"total":0}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"a"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/zero.jsonl" >/dev/null
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "| 42s | - | - | - | done |" \
    "a turn whose usage is zero prints -, never a zero that reads as a measurement"
  assert_not_contains "$row" "=0" "no zero is printed as a count"
  assert_not_contains "$row" "in=0" "nor as a token figure"
  # An item recorded with no event file at all says the same, because absence and a zeroed stream are one
  # answer: nothing was measured.
  init_state "$p" 2 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 >/dev/null
  row=$(run_report "$p" | grep '^| #22 |' || true)
  assert_contains "$row" "| 42s | - | - | - | done |" "an item with no event stream prints the same three dashes"
}

# The tail is what the caller acts on (#208): an owed decision with the question the run wrote, and every
# branch that carries a patch the base does not have, named with the item that owns it. `none` may not stand
# in for a branch that carries work.
case_report_actionsNameDecisionAndBranch() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block
  p=$(new_project)
  init_state "$p" 2 90
  # A branch of the run's own shape, one commit ahead of the state's base — the work a finished attempt
  # left behind and the caller has to land or drop.
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not create the attempt branch"
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked \
    --note "two mechanisms explain the symptom" --decision-label agent/needs-decision >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 100 --change fix-demo \
    --gate "tests=1 failures=0" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_contains "$block" "decide #21" "the escalated item is an action of its own"
  assert_contains "$block" "two mechanisms explain the symptom" "carrying the question the run wrote beside it"
  assert_contains "$block" "land fix/issue-21-two-mechanisms" "the branch that carries unmerged work is named"
  assert_contains "$block" "1 commit(s)" "with what it carries"
  assert_contains "$block" "item #21" "and the item that owns it"
  assert_not_contains "$block" "none — no decision" "a branch carrying a commit is never hidden behind none"
}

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

# The reader's first question is how much of what kind awaits them (#973): the run of 2026-11-18T22:18:25Z printed 19
# numbered rows for 11 items and no line said 9 of them were landings. The header counts the rows the list itself
# prints — the same reading, not a second classification — and the rows keep their order and their text.
case_report_theActionListLeadsWithItsCounts() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block header decide land resume worktree
  p=$(project_with_every_action_class)
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  header=$(printf '%s\n' "$block" | sed -n '1p')
  decide=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. decide ' || true)
  land=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. land ' || true)
  resume=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. resume ' || true)
  worktree=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. keep or remove the worktree ' || true)
  assert_eq "1" "$decide" "the state's one escalation is a decide row"
  assert_eq "1" "$land" "the branch ahead of the base is a land row"
  assert_eq "1" "$resume" "the item a bound cut is a resume row"
  assert_eq "$decide" "$(printf '%s\n' "$header" | sed -n 's/.*decide \([0-9][0-9]*\).*/\1/p')" \
    "the header's decide figure is the number of decide rows the list prints"
  assert_eq "$land" "$(printf '%s\n' "$header" | sed -n 's/.*land \([0-9][0-9]*\).*/\1/p')" \
    "and its land figure is the number of land rows"
  assert_eq "$resume" "$(printf '%s\n' "$header" | sed -n 's/.*resume \([0-9][0-9]*\).*/\1/p')" \
    "and its resume figure is the number of resume rows"
  assert_eq "$worktree" "$(printf '%s\n' "$header" | sed -n 's/.*worktree \([0-9][0-9]*\).*/\1/p')" \
    "and its worktree figure is the number of worktree rows"
  assert_contains "$header" "#21" "the counts name the first issue of the class beside their figure"
  assert_contains "$(printf '%s\n' "$block" | sed -n '2p')" ". decide #21" \
    "and the list below the header is unchanged, row for row, with its first row first"
}

# `--actions` is the list on its own (#973): a caller who has read the report once wants the list again after acting
# on part of it, and the flag is a flag on the call rather than a second report — the block it prints is the block
# the default output carries, line for line.
case_report_theFullActionListIsPrintedOnRequest() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out expected
  p=$(project_with_every_action_class)
  expected=$(actions_block "$(run_report "$p")" | sed -n '2,$p')
  out=$(run_report "$p" --actions) || fail "the report failed with --actions"
  assert_contains "$out" "decide #21" "the numbered list is what the flag prints"
  assert_not_contains "$out" "actions the caller owes" "and no counts line, which belongs to the default output"
  assert_not_contains "$out" "agent-issue-loop" "nor the report's header"
  assert_not_contains "$out" "source: the state file" "nor the table below it"
  assert_eq "$expected" "$out" "and the list it prints is the one the default report carries, line for line"
}

# The action list is read from what a branch carries, and a branch whose every patch the base carries carries
# nothing to land: naming it sends a person to delete a leftover that needs no decision at all (#228).
case_report_landedBranchIsNoAction() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block branch base
  p=$(new_project)
  init_state "$p" 1 90
  branch=$(landed_branch "$p" 21 landed)
  base=$(git -C "$p" rev-parse main)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_not_contains "$block" "land $branch" "a branch whose patches are in the base is not an action"
  assert_contains "$block" "none — no decision" "the action list says none, because there is nothing to land"
}

# An item a merge refused is the one block whose work is finished and whose landing is a command (issue #863): the
# run recorded `stopReason: unmergeable` and its refusal beside it, and the report printed the item's `decide` line
# — the refusal quoted verbatim — so the caller was handed a decision and neither the branch, nor what it carries,
# nor the command that lands it, nor the paths the refusal named. Measured on the run of 2026-11-11T20:36:10Z,
# action 1 for #859: 5 commits on `fix/issue-859-the-answer-s-shape-has-a-second-home-and`, a green gate and a
# `PASS` review, and no line a person could run.
case_report_anUnmergeableItemNamesItsLanding() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block line21 line22 line23
  p=$(new_project)
  init_state "$p" 3 90
  # A branch of the run's own shape, one commit ahead of the state's base, whose merge the tree refused over a
  # dirty tree — the shape #859's own note carries, the refusal naming each path it saw.
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not create the attempt branch"
  # A branch that carries nothing the base does not already have, because the only count a caller may read is one
  # that was measured: a `0` here would read as work nobody owes.
  git -C "$p" branch fix/issue-23-already-on-the-base HEAD~1 >/dev/null 2>&1 ||
    fail "could not create the branch the base already carries"
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-21-two-mechanisms could not be merged onto the base, so the item is not closed on a fix the tree does not have — the project tree is not clean — refusing to merge fix/issue-21-two-mechanisms onto the base:\n M demo.txt\n?? docs/left-behind.md" \
    --decision-label agent/needs-decision >/dev/null
  # The other shape the record carries: the refusal named a branch the tree no longer holds, so there is no count
  # to print and a zero would read as work nobody owes.
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-22-gone could not be merged onto the base, so the item is not closed on a fix the tree does not have — there is no branch fix/issue-22-gone to merge" \
    --decision-label agent/needs-decision >/dev/null
  # The third record: its branch is in this tree and carries nothing the base does not have, and its refusal named
  # no path — the counting arm's zero and the path clause's absence in one line.
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-23-already-on-the-base could not be merged onto the base, so the item is not closed on a fix the tree does not have" \
    --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  line21=$(printf '%s\n' "$block" | grep 'land fix/issue-21-two-mechanisms' || true)
  line22=$(printf '%s\n' "$block" | grep 'land fix/issue-22-gone' || true)
  line23=$(printf '%s\n' "$block" | grep 'land fix/issue-23-already-on-the-base' || true)
  [ -n "$line21" ] || fail "no landing line for the item a merge refused: $block"
  assert_contains "$line21" "1 commit(s) the base does not have" "the refused landing names what its branch carries"
  assert_contains "$line21" "git -C $p merge --ff-only fix/issue-21-two-mechanisms" \
    "and the one command that lands it"
  assert_contains "$line21" " M demo.txt" "the paths the refusal named are printed"
  assert_contains "$line21" "?? docs/left-behind.md" "every one of them, not the first"
  assert_contains "$line21" "git -C $p status --porcelain" "beside the command that lists them now"
  assert_contains "$line21" "item #21" "and the item the branch belongs to"
  assert_eq "1" "$(printf '%s\n' "$block" | grep -c 'land fix/issue-21-two-mechanisms')" \
    "the item is one line, not a second land line beside the branch arm"
  [ -n "$line22" ] || fail "the refusal that named a branch the tree no longer holds is no action of its own"
  assert_contains "$line22" "git -C $p merge --ff-only fix/issue-22-gone" \
    "a branch the tree no longer holds is still named with the command a caller tries"
  assert_contains "$line22" "the branch is not in this tree" "and says so, rather than printing a count of zero"
  assert_not_contains "$line22" "0 commit(s)" "a count nobody measured is not printed as one"
  assert_not_contains "$line22" "status --porcelain" \
    "a refusal that named no path owes no path listing"
  assert_contains "$block" "decide #21" \
    "the escalation the run wrote is the question beside the repair, not a second landing"
  [ -n "$line23" ] || fail "a branch the base already carries is a landing line too: $block"
  assert_contains "$line23" "nothing — the base already carries its patches" \
    "the branch that carries nothing says so"
  assert_contains "$line23" "git -C $p merge --ff-only fix/issue-23-already-on-the-base" \
    "and still names the command a caller tries"
  assert_not_contains "$line23" "status --porcelain" "a refusal that named no path owes no path listing"
  assert_contains "$block" "re-derived from the note" \
    "a state that records no refusal says its landing is re-derived from the note, and not read from a record"
}

# The refused landing is the record the run wrote, not the note it quoted (issue #883). The note is prose the writer
# composed — `run.sh` builds it from the refusal it caught — so a report that reads the branch and the paths back out
# of it prints a landing from a second reading of text, and the run of 2026-11-20T06:12:41Z showed what that costs:
# item #692 recorded `mergeRefused.branch` while its note had been rewritten once, and the landing the report printed
# named a branch the run had not asked to merge. So the state records both halves at the refusal
# (`state.sh done --merge-refused-branch/--merge-refused-path`) and this case gives the note a branch and a path to
# disagree with: what prints is the record.
case_report_theRefusedLandingIsReadFromTheRecord() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block line31
  p=$(new_project)
  init_state "$p" 2 90
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-31-the-branch-the-run-asked-for >/dev/null 2>&1 ||
    fail "could not create the attempt branch"
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --merge-refused-branch fix/issue-31-the-branch-the-run-asked-for \
    --merge-refused-path " M demo.txt" --merge-refused-path "?? docs/left-behind.md" \
    --note "the branch fix/issue-31-a-note-the-run-did-not-take could not be merged onto the base, so the item is not closed on a fix the tree does not have — the project tree is not clean — refusing to merge fix/issue-31-a-note-the-run-did-not-take onto the base:\n?? docs/from-the-note.md" \
    --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  line31=$(printf '%s\n' "$block" | grep 'land fix/issue-31' || true)
  [ -n "$line31" ] || fail "no landing line for the item a merge refused: $block"
  assert_contains "$line31" "git -C $p merge --ff-only fix/issue-31-the-branch-the-run-asked-for" \
    "the branch is the one the record carries, not the one the note happens to name"
  assert_contains "$line31" "1 commit(s) the base does not have" "and what that branch carries"
  assert_contains "$line31" " M demo.txt" "the path the record carries is printed"
  assert_contains "$line31" "?? docs/left-behind.md" "every path the record carries, not the first"
  assert_not_contains "$line31" "a-note-the-run-did-not-take" \
    "the note's branch is not the run's record, and is not printed as if it were"
  assert_not_contains "$line31" "from-the-note" "nor is the note's path"
  assert_not_contains "$line31" "re-derived from the note" \
    "a landing read from the record is no derivation, and the line does not say it is"
  assert_eq "1" "$(printf '%s\n' "$block" | grep -c 'land fix/issue-31')" "the refused item is one line"
  # The two halves are one fact, and the mechanism is what makes them a refusal: a path with no branch names nothing
  # a caller can land, and neither half belongs to an item whose landing was never refused.
  if run_state "$p" done 32 --result blocked --verdict blocked --stop-reason unmergeable \
    --merge-refused-path " M demo.txt" >/dev/null 2>&1; then
    fail "a path recorded with no branch names a refusal nothing identifies"
  fi
  if run_state "$p" done 32 --result done --verdict closed \
    --merge-refused-branch fix/issue-31-the-branch-the-run-asked-for >/dev/null 2>&1; then
    fail "a refusal is recorded beside the mechanism that names it, not on an item whose landing was taken"
  fi
}

# The report's figures come from the state and the record is a second reading of them (#907, D3): the state stays
# the authority, so `--from-events` prints *beside* the figures and never instead of them — and the source line says
# which of the two is which, because a reader who had to guess whether a number came from the record or from the
# state would be reading a report about two documents at once.
case_report_theRecordAndTheStateAgree() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1},{"issue":42,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed >/dev/null
  run_state "$p" done 42 --result done --verdict closed >/dev/null
  # The reader asks a record for the fields it names, not for the whole row `events.tsv` declares: a fixture that
  # carried every field of `run-start` would prove the writer's completeness, which `run#` owns.
  rec="$p/.pi/issue-loop/run-events.jsonl"
  printf '{"kind":"run-start","items":2,"minutes":90}\n{"kind":"item-result","issue":41,"result":"done"}\n{"kind":"item-result","issue":42,"result":"done"}\n' > "$rec"
  out=$(run_report "$p" --from-events) || fail "the report failed"
  assert_contains "$out" "source: the state file is the authority" \
    "the report says which reading its figures came from, with the flag given or not"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c '^record:' || true)" \
    "an agreeing record adds no line — the claim is that a healthy run prints none"
  assert_contains "$out" "closed 2 " "the state's own count is still printed as the figure it always was"
}

# A difference is named, not summarised (#907, D4): a totals-only line sends a reader through the item table to find
# which item went missing, so each figure gets its own line carrying both numbers, and the item the record lacks is
# named by number. The report exits 0 — the difference is a fact about the record, not a refusal of the report.
case_report_aDifferenceIsNamedBesideTheFigures() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out lines rec
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1},{"issue":42,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed >/dev/null
  run_state "$p" done 42 --result done --verdict closed >/dev/null
  rec="$p/.pi/issue-loop/run-events.jsonl"
  printf '{"kind":"run-start","items":2,"minutes":90}\n{"kind":"item-result","issue":41,"result":"done"}\n' > "$rec"
  out=$(run_report "$p" --from-events) || fail "the report failed on a record that disagrees"
  lines=$(printf '%s\n' "$out" | grep '^record:' || true)
  assert_contains "$lines" "record: closed 1 · the state says 2 — the record lacks #42" \
    "the difference names both numbers and the item the record lacks"
  assert_eq "1" "$(printf '%s\n' "$lines" | grep -c . || true)" \
    "one difference is one line: the figures that agree print nothing"
  assert_contains "$out" "closed 2 " "the figure below the line is still the state's, not the record's"
}

# An absent record is said to be absent (#907, spec: never counted as agreement): a report that stayed silent about a
# record it could not read would be claiming agreement it never checked, and silence is exactly what an agreeing
# record prints — so the two states would be indistinguishable.
case_report_aRunWhoseRecordIsAbsentSaysSo() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":43,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 43 --result done --verdict closed >/dev/null
  rec="$p/.pi/issue-loop/run-events.jsonl"
  rm -f "$rec" "$rec.1"
  out=$(run_report "$p" --from-events) || fail "the report failed on a run with no record"
  assert_contains "$out" "record: absent" "the report says the record is absent"
  assert_contains "$out" "$rec" "and names the path it looked at, so the reader can look at it too"
  assert_not_contains "$out" "the state says" "no figure is cross-checked, so no difference is claimed either"
  assert_contains "$out" "closed 1 " "the state's figures are printed all the same — the record is never the authority"
}

# An action list is empty only when the state and git say so — and it says it, rather than leaving the
# question unanswered by omission.
case_report_emptyRunSaysNone() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block lines
  p=$(new_project)
  init_state "$p" 1 90
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_contains "$block" "actions the caller owes:" "the action list is printed even when it is empty"
  assert_contains "$block" "none — no decision" "and says none, with what that covers"
  lines=$(printf '%s\n' "$block" | grep -c . || true)
  assert_eq "2" "$lines" "the heading and the one word, not an omitted section"
}

# A run's spend has a band it can be read against (issue #662): the report printed an item's tokens, its largest
# context and a run-level total, and held no bound against any of them, so an item that cost twice what it used to
# read exactly like a healthy one — over the archive the per-item median doubled from 9.51 M to 18.30 M tokens in
# three days and no report said a word. `LOOP_ITEM_TOKENS_WARN` records the band, an item above it carries how far
# above it is in a column of its own, and the run-level line names the items. It is a **warning, never a stop**:
# a bound that ended an item would trade a measurement for a refusal and would fire hardest on the items that were
# hardest to land, so both items here keep the outcome their work earned.
case_report_anItemOverTheTokenBoundIsFlagged() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out row_over row_under
  d=$(scratch); p=$(new_project)
  # The band is a recorded value, so the case measures against one of its own rather than following the project's.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_ITEM_TOKENS_WARN=.*/LOOP_ITEM_TOKENS_WARN=1000000/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # 2 500 000 tokens = input 100 000 + output 200 000 + cacheRead 2 200 000, which is 2.5x the bound.
  cat > "$d/over.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":100000,"output":200000,"cacheRead":2200000,"cacheWrite":0,"cost":{"total":0}}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  # 230 000 tokens, well below the bound.
  cat > "$d/under.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":10000,"output":20000,"cacheRead":200000,"cacheWrite":0,"cost":{"total":0}}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/over.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/under.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "over the item token bound (1000000 tokens): #21 2.5x" \
    "the run names the item above the bound and how far above it is"
  assert_not_contains "$(printf '%s\n' "$out" | grep '^over the item token bound' || true)" "#22" \
    "and the item below it is not named"
  row_over=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_under=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  [ -n "$row_over" ] || fail "no table row for #21"
  assert_eq "2.5x" "$(table_cell "$row_over" 16)" \
    "the row above the bound says how far above it is, in a column of its own"
  assert_eq "-" "$(table_cell "$row_under" 16)" "and a row below it prints -, not a zero"
  assert_contains "$out" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0" \
    "the bound is a warning: both items keep the outcome their work earned"
  # A project that records no band flags nothing, and the line says the flag is off rather than `none` — which
  # would read as a measurement nobody made, the rule the spend columns already follow for an unreported figure.
  sed -e 's/^LOOP_ITEM_TOKENS_WARN=.*/LOOP_ITEM_TOKENS_WARN=0/' "$conf" > "$d/off.conf"
  export LOOP_CONF="$d/off.conf"
  out=$(run_report "$p") || fail "the report failed with the bound off"
  assert_contains "$out" "over the item token bound: off" "a bound of 0 is off, and the report says so"
  row_over=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  assert_eq "-" "$(table_cell "$row_over" 16)" "and no row is flagged by a bound that is off"
}

# The bound's rate is a figure the report names (issue #809): the run of 2026-11-06 21:19Z ended 2 of its 11 items at
# `LOOP_ITEM_CONTEXT_MAX` — 18 % of what it attempted, 36 Mtok spent with nothing landed — and every report printed
# those two items as one more `cut` and the rate on no line, so a run that hits the bound five times as often as the
# archive read exactly like a healthy one. The line is the run's rate beside the archive's and the items the bound
# ended named with what each kept. It counts the **result** and not one mechanism field (measured 2026-11-10): `cut`
# exists for exactly one reason — a bound the run enforces ended a phase of the item — while `stopReason: bound` is kept
# off a round a review bound ended, so a run whose cuts were all review rounds printed `0 of N` with its items being
# thrown away (2026-11-10, two of the day's three runs). The denominator is every item, and the archive is read the
# same way, over the `blocked` + `bound` pair a record written before `cut` existed carries beside the `cut` ones.
case_report_theBoundRateIsNamed() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p q out line
  d=$(scratch); p=$(new_project)
  init_state "$p" 12 90
  printf '[{"issue":21,"class":"improvement","verdict":"eligible","rank":1},{"issue":22,"class":"improvement","verdict":"eligible","rank":2},{"issue":23,"class":"improvement","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  # Three items the bound ended: #21 kept a patch carrying three files, #22 kept none, and #23 lost a review round to
  # its own reading bound — the shape whose record names no mechanism (a spec requirement keeps `stopReason` off a
  # round the run ended), which the line counted as no hit until 2026-11-10 while the item was in fact thrown away.
  for i in 1 2 3 4 5 6 7; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/seven.jsonl"
  for i in 1 2 3 4 5; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/five.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/three-turns.jsonl"
  printf -- '--- /dev/null\n+++ b/a.txt\n@@ -0,0 +1 @@\n+x\n--- /dev/null\n+++ b/b.txt\n@@ -0,0 +1 @@\n+y\n--- /dev/null\n+++ b/c.txt\n@@ -0,0 +1 @@\n+z\n' > "$d/three.patch"
  run_state "$p" done 21 --result cut --stop-reason bound --wall 42 --events "$d/seven.jsonl" \
    --leftover "$d/three.patch" >/dev/null
  run_state "$p" done 22 --result cut --stop-reason bound --wall 42 --events "$d/five.jsonl" >/dev/null
  run_state "$p" done 23 --result cut --wall 42 --events "$d/three-turns.jsonl" \
    --review-verdict cut-short >/dev/null
  for i in 31 32 33 34 35 36 37 38 39; do
    run_state "$p" done "$i" --result done --verdict closed --wall 10 >/dev/null
  done
  # The archive: one finished run of 20 items — 3 ended at the bound, 14 recorded a mechanism and none, 3 written
  # before the field existed — and one older run of 5 items that carries no mechanism at all.
  mkdir -p "$p/.pi/issue-loop/runs" || fail "could not create the runs directory"
  jq -nc '{run:{items:20}, items: ([range(1;4) | {issue:(100 + .), stopReason:"bound"}]
                                 + [range(4;18) | {issue:(100 + .), stopReason:null}]
                                 + [range(18;21) | {issue:(100 + .)}])}' \
    > "$p/.pi/issue-loop/runs/2026-11-01T00:00:00Z.json" || fail "could not write the archive's first run"
  jq -nc '{run:{items:5}, items: [range(1;6) | {issue:(200 + .)}]}' \
    > "$p/.pi/issue-loop/runs/2026-11-02T00:00:00Z.json" || fail "could not write the archive's second run"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "bound: 3 of 12 items (25.0 %)" \
    "the run's rate, over the items it attempted, counts every item a bound ended"
  assert_contains "$out" "archive: 3 of 25 items a bound ended (12.0 %)" \
    "beside the archive's, over every archived record and not only the ones that name a mechanism"
  line=$(printf '%s\n' "$out" | grep '^bound: [0-9]' || true)
  assert_contains "$line" "#21 7 turns, 3 files" "the item the bound ended is named with what it kept"
  assert_contains "$line" "#22 5 turns" "and one that kept no patch is named with its turns alone"
  assert_contains "$line" "#23 3 turns" \
    "and a round the run ended is a hit too, though its record names no mechanism"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$(state_file "$p")")" \
    "the record still keeps stopReason off a round the run ended — the line reads the result, not a second field"
  assert_not_contains "$line" "#31" "an item that closed is not named"
  # A run that hit the bound on nothing prints the zero it measured, and an archive with no finished run prints `-`:
  # a rate over nothing is not a measurement, and `0 %` would read as one.
  q=$(new_project); init_state "$q" 3 90
  for i in 41 42 43; do run_state "$q" done "$i" --result done --verdict closed >/dev/null; done
  out=$(run_report "$q") || fail "the report failed for a run with no bound hit"
  line=$(printf '%s\n' "$out" | grep '^bound: [0-9]' || true)
  assert_contains "$line" "bound: 0 of 3 items (0.0 %)" "a run the bound ended nothing in prints the rate it measured"
  assert_contains "$line" "archive: -" "and an archive with no finished run prints -, not a rate over nothing"
}

# The share of a run's items whose guideline route resolves (issue #1113). #1080 landed the resolution as the gate's C6
# and #1081 landed the line it reads, and neither printed a figure: C6's counts went into the round's own log, which no
# record reads back, so a run that routed every item and a run that routed none printed the same report. The counted
# set is the items whose record names a change carrying a route line — the population #974's 55 % baseline counts — so
# an item that could never resolve one is outside the denominator rather than read as a miss.
case_report_theRouteShareIsPrinted() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 3 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/the-route-resolves" "$p/openspec/changes/the-route-does-not"
  printf '# Backlog\n\n## §7e The run reports what it did\n\nthe text of 7e\n' > "$p/guidelines/Backlog.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §7e\n' > "$p/openspec/changes/the-route-resolves/proposal.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §99\n' > "$p/openspec/changes/the-route-does-not/proposal.md"
  run_state "$p" done 21 --result done --verdict closed --change the-route-resolves >/dev/null ||
    fail "the item that routes was refused"
  run_state "$p" done 22 --result done --verdict closed --change the-route-does-not >/dev/null ||
    fail "the item whose route does not resolve was refused"
  # The third item names no change at all: it is in neither side of the figure, because nothing it recorded could have
  # resolved a route.
  run_state "$p" done 23 --result done --verdict closed >/dev/null || fail "the item naming no change was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 1 of 2 item(s)" \
    "the numerator is the item whose route resolves and the denominator the two items whose change carries a route"
  assert_contains "$line" "(50.0 %)" "the share of those two is printed beside them"
  assert_contains "$line" "archive: -" "and an archive with no finished run prints -, not a rate over nothing"
}

# The denominator's other half (issue #1113): a change that carries no `LOOP-ROUTE:` line is not a resolution missed, so
# it is outside the count rather than in the numerator's shadow. Counting it as a miss would print a figure that falls
# as the tree heals, which is the one direction the line exists to expose.
case_report_anItemWithNoRouteIsOutsideTheCount() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p q out line
  p=$(new_project)
  init_state "$p" 1 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/no-route-here"
  printf '# Backlog\n\n## §7e The run reports what it did\n' > "$p/guidelines/Backlog.md"
  printf -- '- Related: nothing was routed here\n' > "$p/openspec/changes/no-route-here/proposal.md"
  run_state "$p" done 31 --result done --verdict closed --change no-route-here >/dev/null ||
    fail "the item naming a change with no route line was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 0 of 0 item(s)" "a change carrying no route line is outside the denominator"
  assert_contains "$line" "(-)" "and a share over nothing prints -, not the zero it would read as"

  # A project that names no guideline directory owes no route: the line says why it counts nothing instead of printing
  # a rate, the way C6's own note does.
  q=$(new_project)
  init_state "$q" 1 90
  run_state "$q" done 32 --result done --verdict closed --change anything >/dev/null || fail "the item was refused"
  out=$(run_report "$q") || fail "the report failed for a project with no guideline directory"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "no guideline directory at guidelines" "the absent directory is named beside the dash"
  assert_not_contains "$line" "of 0 item(s)" "and nothing is counted over a directory the tree does not hold"
}

# A landed change is counted from the directory the landing moved it to (issue #1113): the record keeps the change's
# name as the item was started — under the archive's own spelling once it lands — and a reader that looked only for a
# live directory would lose every item that closed to the archive.
case_report_theRouteShareNamesItsDenominator() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 1 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/archive/2026-01-01-the-landed-change"
  printf '# Backlog\n\n## §7a Running one item\n\nthe text of 7a\n' > "$p/guidelines/Backlog.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §7a\n' \
    > "$p/openspec/changes/archive/2026-01-01-the-landed-change/proposal.md"
  run_state "$p" done 41 --result done --verdict closed --change 2026-01-01-the-landed-change >/dev/null ||
    fail "the item whose change is archived was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 1 of 1 item(s)" "the change the landing archived is counted from its archived copy"
  assert_contains "$line" "(100.0 %)" "and its route, which the document carries, resolves"
}

# The class an archived record ended by is derived on read, and what the derivation cannot decide is printed as its
# own figure (issue #922). 119 of the archive's 179 blocked records name no mechanism — they predate `done
# --stop-reason` — and the analysis pass printed that absence as one class, `unclassified 119`: a dash read as a zero.
# 21 of those 119 are `bound`, decided by the `LOOP-TIMEOUT` sentence their own note quotes, and a record whose note
# names no bound is undecidable — it is in neither the decided classes nor the count of records, because summing it
# into either side invents a class or answers a measurement nobody made. The population is what a class belongs to: a
# closed item is recorded with no class by design.
case_report_theArchivesClassesAreDerivedNotInvented() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p q out line
  p=$(new_project)
  init_state "$p" 2 90
  mkdir -p "$p/.pi/issue-loop/runs" || fail "could not create the runs directory"
  jq -nc '{run:{items:5}, items:[
      {issue:101, result:"blocked", verdict:"blocked", stopReason:"refused"},
      {issue:102, result:"blocked", verdict:"blocked",
       note:"LOOP-TIMEOUT: the child reached the recorded turn bound of 60 turns (LOOP_CHILD_TURNS_MAX for the worker role) after 60 turn(s) — the run ended it and everything it started"},
      {issue:103, result:"blocked", verdict:"blocked", note:"the worker exited 1 after the gate refused"},
      {issue:104, result:"cut", metrics:{reviewVerdict:"cut-short"},
       note:"LOOP-TIMEOUT: the child reached the recorded turn bound of 110 turns (LOOP_CHILD_TURNS_MAX_REVIEWER) after 110 turn(s)"},
      {issue:105, result:"done", verdict:"closed"}
    ]}' > "$p/.pi/issue-loop/runs/2026-11-01T00:00:00Z.json" || fail "could not write the archived run"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^archive classes: ' || true)
  assert_contains "$line" "bound 1" "a record whose note quotes the turn bound is decided, not left unclassified"
  assert_contains "$line" "refused 1" "and a record that recorded its own mechanism keeps it"
  assert_contains "$line" "of 4 blocked or cut record(s): 2 decided, 1 undecidable, 1 ended by a review round, not by the item" \
    "what the derivation decided and what it could not are counted apart, over the records a class belongs to"
  assert_not_contains "$line" "unclassified" "an absence is printed as undecidable, never as a class of its own"
  assert_not_contains "$line" "#105" "a closed record carries no class and is not counted on either side"

  q=$(new_project); init_state "$q" 1 30
  out=$(run_report "$q") || fail "the report failed for a project with no archive"
  line=$(printf '%s\n' "$out" | grep '^archive classes: ' || true)
  assert_contains "$line" "archive classes: -" "a project with no archived run prints -, not a class nobody measured"
}


# Every cost in this loop is turns times context, so the shape a session spent its budget in is a number of its own
# (issue #757): the archive reads 36 825 tool calls in 33 183 turns, 1.11 per turn, at 78 k tokens per turn and 97 %
# cache read — a chain of single-call turns, each re-reading the whole conversation. The state now records the two
# counts it is derived from (`metrics.calls`, `metrics.turns`), the table prints the item's ratio, and the trend
# prints the run's ratio beside the items below `LOOP_ITEM_CALLS_PER_TURN_MIN` — the shape read against a recorded
# floor, the way the token band reads an item's spend against a ceiling. A **warning, never a stop**.
case_report_anItemBelowTheCallsPerTurnFloorIsNamed() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf f out trend calls_line row_batched row_chained row_empty
  d=$(scratch); p=$(new_project)
  # The floor is a recorded value, so the case measures against one of its own rather than following the project's.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_ITEM_CALLS_PER_TURN_MIN=.*/LOOP_ITEM_CALLS_PER_TURN_MIN=2/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # #21 batches: six calls in two turns, 3.0 per turn. #22 is a chain: two calls in four turns, 0.5 per turn.
  cat > "$d/batched.jsonl" <<'JSONL'
{"type":"tool_execution_end","toolCallId":"c1","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"bash"}
{"type":"turn_end"}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"bash"}
{"type":"tool_execution_end","toolCallId":"c6","toolName":"bash"}
{"type":"turn_end"}
JSONL
  cat > "$d/chained.jsonl" <<'JSONL'
{"type":"tool_execution_end","toolCallId":"d1","toolName":"read"}
{"type":"turn_end"}
{"type":"turn_end"}
{"type":"tool_execution_end","toolCallId":"d2","toolName":"read"}
{"type":"turn_end"}
{"type":"turn_end"}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/batched.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/chained.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "6" "$(jq -r '.items[] | select(.issue == 21) | .metrics.calls' "$f")" \
    "the item's tool calls are counted from its event stream"
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.turns' "$f")" \
    "and so are its turns, so the ratio is derived from two recorded numbers"
  out=$(run_report "$p") || fail "the report failed"
  # 8 calls in 6 turns is 1.3333…, printed at the two decimals the ratio is read at.
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "calls:  1.33 calls per turn (8 calls / 6 turns)" \
    "the trend prints the run's calls per turn, with the two counts it is derived from"
  calls_line=$(printf '%s\n' "$trend" | grep '^  calls:' || true)
  assert_contains "$calls_line" "below the recorded floor of 2 per turn: #22 0.5" \
    "and names the item below the recorded floor, with its own ratio"
  assert_not_contains "$calls_line" "#21" "while the item above the floor is not named"
  row_batched=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_chained=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  [ -n "$row_batched" ] || fail "no table row for #21"
  assert_eq "3" "$(table_cell "$row_batched" 17)" "the row carries the item's own calls per turn"
  assert_eq "0.5" "$(table_cell "$row_chained" 17)" "in a column appended after the token band"
  assert_contains "$out" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0" \
    "the floor is a warning: both items keep the outcome their work earned"
  # A project that records no floor flags nothing, and the line says the floor is off rather than printing
  # `none` — which would read as a measurement nobody made, the rule every spend column keeps. The negative half
  # is half the assertion: a floor that is off names no item, exactly as the token band's own case reads both.
  sed -e 's/^LOOP_ITEM_CALLS_PER_TURN_MIN=.*/LOOP_ITEM_CALLS_PER_TURN_MIN=0/' "$conf" > "$d/off.conf"
  export LOOP_CONF="$d/off.conf"
  out=$(run_report "$p") || fail "the report failed with the floor off"
  assert_contains "$out" "floor off — LOOP_ITEM_CALLS_PER_TURN_MIN records 0, so no item is flagged" \
    "a floor of 0 is off, and the trend says so"
  calls_line=$(printf '%s\n' "$out" | grep '^  calls:' || true)
  assert_not_contains "$calls_line" "#22" "and a floor that is off names no item"
  # A state that recorded no turn prints `-` with its reason, never a zero that reads as a measurement. The run is
  # stopped before the state is replaced: `init` keeps the state it replaces, and a run that ended without recording
  # why is a banner every replacement prints — noise the assertions below would be read through.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked >/dev/null
  out=$(run_report "$p") || fail "the report failed for a state with no event stream"
  assert_contains "$out" "calls:  - · no item recorded a turn" \
    "an item that reported no turn prints a dash and the reason, not a zero"
  row_empty=$(printf '%s\n' "$out" | grep '^| #31 |' || true)
  [ -n "$row_empty" ] || fail "no table row for #31"
  assert_eq "-" "$(table_cell "$row_empty" 17)" "the column says the same for that item"
  # A state written before this figure existed records tokens for its items and no counts at all, and the dash it
  # prints says so rather than naming a run of items that answered without a tool — the distinction the review
  # rate's dash already makes between "nobody measured" and "this state predates the field". `metrics.tokens` is
  # what such a state holds instead, so the case writes it: the point is the state's shape, not the stream's.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed --events "$d/batched.jsonl" >/dev/null
  f=$(state_file "$p")
  jq 'del(.stateDigest)
      | (.items[0].metrics.turns, .items[0].metrics.calls) = null
      | .items[0].metrics.tokens = {input: 1000, output: 100, cacheRead: 500, cacheWrite: 0}' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$out" "calls:  - · this state records no calls or turns — it was written before the report read them" \
    "a state that predates the two counts says so, instead of naming a run of items that answered without a tool"
}

# The prompt has told a child since #246 that a path it already read is cited rather than opened again, and #685 capped
# what a repeat is handed over — but no figure counted the repeats, so a child that follows the rule and one that
# ignores it read the same in every report (issue #814). The state now records the count and the characters of the
# repeats' own results (`metrics.dupReads`, `metrics.dupChars`) beside the file reads they are a share of
# (`metrics.reads`), read from the same stream `done` already opens: a read is a call of `ctx_read`/`read` (the pair
# the offline `tools/loop-spend.py` counts), its path the `arguments` of the `toolCall` block, its size the characters
# of the matching `tool_execution_end` result — and a repeat is a path the **session** had already read, because a
# reviewer reading what the worker read is a new conversation and not a second read of a fact the item holds. The row
# carries `repeat/total` in a column appended after the calls-per-turn one, and the trend names the worst item, the
# characters in the repeat results and the rate. A **warning, never a stop**: nothing in the run reads the figure.
#
# What those characters are is the question #831 asks: since #685 the rule replaces a repeat with one line, so the
# stream's figure is either material the child never saw or material it did, and one number cannot say which. So the
# rule writes what it withheld beside the stream (issue #831), the state reads that record into `metrics.withheld`
# (`{reads, chars}`), and the trend prints both halves — the characters in the repeat results and how many of those the
# rule withheld. The record is the sibling of the stream, where `tools/pi-child-events.sh` names it, so the two are the
# same item's by construction.
case_report_anItemRecordsItsRepeatReads() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend reads_line row_repeats row_twice row_none
  d=$(scratch); p=$(new_project)
  # One directory per item, because the rule's record is read from beside the item's own stream: two items in one
  # directory would share one record, and each would be read as having withheld the other's characters.
  mkdir -p "$d/i21" "$d/i22" "$d/i23"
  # #21 reads `a` three times and `b` once in one session, and `a` once more in a second session; #22 reads `a` twice
  # in one session; #23 opens no file at all. The result texts are the sizes the case asserts: 10, 5, 20, 30, 40 and
  # 10, 40 — so #21's repeats hold 50 characters and #22's 40. The records are in the order a real child writes
  # them — `tool_execution_start`, then the `tool_execution_end` that carries the result, then the `turn_end` that names
  # the call — and `c4`'s path is left out of its `start` and named only in its `turn_end`, which is the shape a harness
  # that reports the call only with the turn leaves (the fallback the state reads beside `args`).
  cat > "$d/i21/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"tool_execution_start","toolCallId":"c1","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c2","toolName":"ctx_read","args":{"path":"b"}}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"abcde"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c2","name":"ctx_read","arguments":{"path":"b"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c3","toolName":"ctx_read","args":{"path":"a","offset":100}}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"01234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c3","name":"ctx_read","arguments":{"path":"a","offset":100}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c4","toolName":"read","args":{}}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read","isError":false,"result":{"content":[{"type":"text","text":"abcdefghijklmnopqrstuvwxyz0123"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c4","name":"read","arguments":{"file_path":"a"}}]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"tool_execution_start","toolCallId":"c5","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789012345678901234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c5","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
JSONL
  cat > "$d/i22/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"tool_execution_start","toolCallId":"d1","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"d1","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"d1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"d2","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"d2","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789012345678901234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"d2","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
JSONL
  cat > "$d/i23/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/23/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"content":[{"type":"toolCall","id":"e1","name":"bash","arguments":{"command":"true"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"e1","toolName":"bash","isError":false}
JSONL
  # What the rule wrote beside each stream (issue #831): #21 replaced two repeats of 20 and 30 characters with a
  # 10-character line each and #22 one of 40, so each withheld 30 — 60 of the 90 characters the three repeat results
  # hold. #23's directory holds no record at all, which is the `null` the state keeps apart from a zero.
  printf 'LOOP-TOOL-RESULT-REPEAT: ctx_read chars=20 kept=10\nLOOP-TOOL-RESULT-REPEAT: ctx_read chars=30 kept=10\n' \
    > "$d/i21/tool-result-trims.log"
  printf 'LOOP-TOOL-RESULT-REPEAT: ctx_read chars=40 kept=10\n' > "$d/i22/tool-result-trims.log"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/i21/events.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/i22/events.jsonl" >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 42 --events "$d/i23/events.jsonl" >/dev/null
  f=$(state_file "$p")
  # The count and its two companions are recorded, not derived at print time: a report that summed the stream itself
  # would have to find it again, and the state is the file every reader already opens.
  assert_eq "5" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reads' "$f")" \
    "the item's file reads are counted from its event stream, read and ctx_read alike"
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.dupReads' "$f")" \
    "and a path the session already read is counted as a repeat — the third read of a and the fourth, not the first"
  assert_eq "50" "$(jq -r '.items[] | select(.issue == 21) | .metrics.dupChars' "$f")" \
    "the characters in the repeat results: their own results, not the first read's"
  # The withheld half (issue #831): what the rule's own record says it did not hand the child, read from the file the
  # adapter names beside the stream. Without it the raw volume above is a claim about a context nobody measured.
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.withheld.reads' "$f")" \
    "the record beside the stream is read, and its two repeat lines are counted"
  assert_eq "30" "$(jq -r '.items[] | select(.issue == 21) | .metrics.withheld.chars' "$f")" \
    "with the characters withheld: each repeat's own size less the one line that replaced it"
  assert_eq "30" "$(jq -r '.items[] | select(.issue == 22) | .metrics.withheld.chars' "$f")" \
    "and the same for the item that repeated a path once"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .metrics.withheld' "$f")" \
    "an item whose directory holds no record of a repeat records nothing, never a zero"
  # The reviewer's read of `a` is a new conversation, so it is a read and not a repeat: an item total would have
  # counted it, and told the trend the worker's rule had been broken a third time.
  assert_eq "5" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reads' "$f")" \
    "the second session's read of a is counted as a read, so it is in the total the repeats are a share of"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .metrics.dupReads' "$f")" \
    "an item whose stream opened no file records nothing, never a zero"
  out=$(run_report "$p") || fail "the report failed"
  row_repeats=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_twice=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  row_none=$(printf '%s\n' "$out" | grep '^| #23 |' || true)
  [ -n "$row_repeats" ] || fail "no table row for #21"
  assert_eq "2/5" "$(table_cell "$row_repeats" 18)" "the row carries the item's repeats out of its file reads"
  assert_eq "1/2" "$(table_cell "$row_twice" 18)" "in a column appended after the calls per turn"
  assert_eq "-" "$(table_cell "$row_none" 18)" "and an item that opened no file prints -, not a zero"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  reads_line=$(printf '%s\n' "$trend" | grep '^  reads:' || true)
  [ -n "$reads_line" ] || fail "the trend printed no repeat-reads line"
  # The two figures in one clause (issue #866): the withheld volume is a share of the repeat results it sits beside,
  # because three clauses apart a reader took the second for waste and could not see whether the rule agreed with it.
  assert_contains "$reads_line" \
    "3 of 7 file reads were a second read of a path the session already had (43 %) · 90 chars in the repeat results · 60 chars withheld by the repeat rule (66.7 % of the repeat results) · worst #21 2 of 5" \
    "the trend prints the run's repeats with the two counts they came from, the characters in the repeat results, the characters the rule withheld as a share of those characters (the item's ledger counts across its children, so the share reads how much of the volume the rule agreed with and is no bound on it) and the worst item"
  # …and the raw volume is never called re-injected again: it is either withheld or handed over, and the line says which.
  assert_not_contains "$reads_line" "re-injected" \
    "the trend does not label the repeat results' characters as re-injected, which the rule may have replaced"
  # The share's denominator is the run's own repeat volume, and a state can hold repeats whose results were empty: the
  # clause then says why it carries no share rather than dividing by zero, which would fail the whole report.
  cp "$f" "$f.bak"
  jq '(.items[].metrics.dupChars) = 0' "$f.bak" > "$f"
  out=$(run_report "$p") || fail "the report failed for a state whose repeat results hold no characters"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "60 chars withheld by the repeat rule · the repeat results hold no characters, so the withheld volume is no share of them · worst #21 2 of 5" \
    "a repeat volume of no characters prints its reason instead of a share of it"
  cp "$f.bak" "$f" && rm -f "$f.bak"
  # …and the share is no bound on itself: the withheld volume is the item ledger's and `dupChars` counts a repeat
  # within one session alone, so a path the worker read and the gate child read again is withheld and is no repeat
  # result — a withheld volume larger than the repeat results it is a share of prints the share it is, and a clamp to
  # 100 %, which reads like the sane thing to print, would say the rule withheld no more than the repeats it met
  # (issue #866's requirement; issue #858 is why the ledger spans the children). The fixture states it as a
  # number: #21's repeats are set to 25 characters and #22's to 20, so 45 repeat results sit against the 60 the
  # rule withheld and the share reads 133.3 %.
  cp "$f" "$f.above" && jq '(.items[] | select(.issue == 21) | .metrics.dupChars) = 25
    | (.items[] | select(.issue == 22) | .metrics.dupChars) = 20' "$f.above" > "$f"
  out=$(run_report "$p") || fail "the report failed for a share that reads above 100 %"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "3 of 7 file reads were a second read of a path the session already had (43 %) · 45 chars in the repeat results · 60 chars withheld by the repeat rule (133.3 % of the repeat results) · worst #21 2 of 5" \
    "a withheld volume larger than the repeat results it is a share of prints the share it is, not one cut at 100 %"
  cp "$f.above" "$f" && rm -f "$f.above"
  # A state written by the run that counted the repeats and before this one holds the count and not the withheld
  # volume: the dash and its reason, never a zero the run did not measure.
  jq 'del(.items[].metrics.withheld)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the withheld figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "90 chars in the repeat results · the withheld share of the repeat rule is unrecorded — this state predates the figure · worst #21 2 of 5" \
    "a state that predates the withheld figure prints the dash and its reason rather than a zero"
  # Two states that print a dash and its reason instead of a zero — the rule every spend figure keeps. `del` removes
  # the three keys, which is the shape a state written before this figure has; the second state is of this era and
  # simply met a run whose items opened no file.
  jq 'del(.items[].metrics.reads, .items[].metrics.dupReads, .items[].metrics.dupChars)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "- · this state records no repeat reads — it was written before the report counted them" \
    "a state that predates the three figures says so, instead of naming no repeats"
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/i23/events.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run that opened no file"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" "- · no item recorded a file read" \
    "and a run of items that answered without opening a file prints the other dash"
}

# A repeat the rule counted was a number nobody recorded (issue #925): the rule writes a line per second read of a path
# one child was handed, and the stream cannot say it — the stream holds the tool's answer, not the read the rule answered
# — so `state.sh` reads the record beside the item's stream into `metrics.repeatReads` and `report.sh` prints it beside
# the session's own repeat count, never as the same figure: `dupReads` counts a repeat a *session* had, this counts one a
# *child* was handed. The three states a figure can be in are kept apart as everywhere else in the report: a count, a
# zero a record that was read gives, and the dash of a state written before the field existed.
case_report_theRuleRecordsTheSecondReadsItCounted() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/pi-trim-result.mjs tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  # One directory per item, because the rule's record is read from beside the item's own stream.
  mkdir -p "$d/i31" "$d/i32" "$d/i33"
  for i in 31 32 33; do
    cat > "$d/i$i/events.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/PLACEHOLDER/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"content":[]},"toolResults":[]}
JSONL
    sed -i "s|PLACEHOLDER|$i|" "$d/i$i/events.jsonl"
  done
  # #31 was handed two paths a second time — one served under `measure` and one withheld, which is why the record line
  # carries the arm — and #32's record is the repeat of an unchanged path alone, so it counted no second read. #33's
  # directory holds no record, which is the null the figure keeps apart from a zero.
  printf 'LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=4 arm=measure\nLOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=6 arm=refuse\nLOOP-TOOL-RESULT-REPEAT: ctx_read chars=90 kept=40\n' \
    > "$d/i31/tool-result-trims.log"
  printf 'LOOP-TOOL-RESULT-REPEAT: read chars=90 kept=40\n' > "$d/i32/tool-result-trims.log"
  init_state "$p" 3 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2},{"issue":33,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 42 --events "$d/i31/events.jsonl" >/dev/null
  run_state "$p" done 32 --result done --verdict closed --wall 42 --events "$d/i32/events.jsonl" >/dev/null
  run_state "$p" done 33 --result done --verdict closed --wall 42 --events "$d/i33/events.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 31) | .metrics.repeatReads' "$f")" \
    "the second reads the rule counted are recorded per item, read from the record beside its stream"
  assert_eq "0" "$(jq -r '.items[] | select(.issue == 32) | .metrics.repeatReads' "$f")" \
    "a record that was read and holds no second read says 0, which is a measurement"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 33) | .metrics.repeatReads' "$f")" \
    "and an item whose directory holds no record records nothing, never a zero"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "2 second reads counted by the repeat-read rule" \
    "the trend prints the count the rule kept, beside the session's own repeat figure and not as one"
  # A state written before the figure existed holds the key not at all: the dash and its reason, never a zero.
  jq 'del(.items[].metrics.repeatReads)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "the repeat-read count is unrecorded — this state predates the figure" \
    "a state that predates the count says so rather than naming a run that counted none"
  return 0
}

# The cost reader summed the turns and the sessions a rotated stream still holds, and nothing said the rest was
# dropped (issue #841): in the run started 2026-11-09T21:42:41Z nine of fifteen item streams carried a
# `stream_rotation` record — 1 697 dropped turns against the 1 372 the state recorded, 72 255 266 B in their
# `dropped_bytes` — so `metrics.turns`, `metrics.tokens`, `metrics.phases`, `metrics.roles` and `metrics.afterGate`
# were lower bounds printed as measurements, and the report printed them beside the two figures a reader would
# compare them with. So the record of the rotation joins the item's metrics and the trend names the items whose
# figures are short, with the figure each dropped. A **warning, never a stop**: nothing reads the field to end a
# child.
case_report_aTruncatedStreamSaysSo() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trunc_line
  d=$(scratch); p=$(new_project)
  # #21's stream is the shape a rotation leaves: the record as its first line, then the turns that survived it. The
  # figures are `items/833/events.jsonl`'s own — 277 turns dropped for 8 804 864 B. #22's stream was never rotated, so
  # the line must not name it, and its `metrics.streamRotation` is `null` rather than absent. #23's stream was rotated
  # by the delta pass alone — bytes dropped, no turn — so it is no lower bound and its bytes are still part of what
  # the bound removed. #24's stream carries **two** records, which the adapter does not write and a reader may still
  # meet (a stream appended to by a rotation that did not replace the first): the turn count is the greatest record's
  # and the bytes are the records' sum, so a reader that summed the count would say 32 turns and one that took the
  # greatest byte figure would lose the other record's 400 000.
  cat > "$d/rotated.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":16662,"dropped_bytes":8804864,"dropped_turn_ends":277,"at":"2026-11-09T22:10:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/whole.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":200,"output":20,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/deltas.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":900,"dropped_bytes":100000,"dropped_turn_ends":0,"at":"2026-11-09T22:20:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/23/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":300,"output":30,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/twice.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":400,"dropped_bytes":400000,"dropped_turn_ends":12,"at":"2026-11-09T22:30:00Z"}
{"type":"stream_rotation","dropped_lines":120,"dropped_bytes":100000,"dropped_turn_ends":20,"at":"2026-11-09T22:40:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/24/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":400,"output":40,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/rotated.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/whole.jsonl" >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 42 --events "$d/deltas.jsonl" >/dev/null
  run_state "$p" done 24 --result done --verdict closed --wall 42 --events "$d/twice.jsonl" >/dev/null
  f=$(state_file "$p")
  # The record's two figures are in the item's metrics, as numbers: the case cannot pass on two nulls, which is the
  # shape a report that read the stream again at print time would leave it in.
  assert_eq "277" "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "the turns a rotation dropped are recorded beside the spend they are missing from"
  assert_eq "8804864" "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.droppedBytes' "$f")" \
    "and the bytes that rotation removed, as the stream's own record states them"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .metrics.streamRotation' "$f")" \
    "an item whose stream was never rotated records none, never a zero"
  assert_eq "0" "$(jq -r '.items[] | select(.issue == 23) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "a rotation that removed only deltas records no turn, and still records its bytes"
  assert_eq "100000" "$(jq -r '.items[] | select(.issue == 23) | .metrics.streamRotation.droppedBytes' "$f")"
  assert_eq "20" "$(jq -r '.items[] | select(.issue == 24) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "two records: the turn count is the greatest record's, a cumulative figure and never a sum"
  assert_eq "500000" "$(jq -r '.items[] | select(.issue == 24) | .metrics.streamRotation.droppedBytes' "$f")" \
    "while the bytes are the records' sum, each record stating its own rotation's removals"
  out=$(run_report "$p") || fail "the report failed"
  trunc_line=$(printf '%s\n' "$out" | grep '^  truncated:' || true)
  [ -n "$trunc_line" ] || fail "the trend printed no line saying a figure is a lower bound (issue #841)"
  assert_contains "$trunc_line" "2 of 4 items are a lower bound" \
    "the line counts the items whose figures are short against the items of the run"
  assert_contains "$trunc_line" "297 turns dropped and 9 MiB removed by the 3 rotated streams" \
    "prints the turns of the items that lost one and the bytes of every rotated stream: #23 is in the bytes and in no turn, and #24's two records are one record's turns and both records' bytes"
  assert_contains "$trunc_line" "#21 277 · #24 20" \
    "and names the items with the figure each dropped, the shape the calls and reads lines print"
  assert_not_contains "$trunc_line" "#22" "while an item whose stream was never rotated is not named"
  assert_not_contains "$trunc_line" "#23" "nor one whose rotation took no turn, its bytes still being counted"
  # A state written before the field existed holds spend and no rotation at all, and the dash it prints says so
  # rather than reading as a run whose streams were never rotated — the distinction the repeat-reads line makes.
  jq 'del(.items[].metrics.streamRotation)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the field existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "- · this state records no stream rotation — it was written before the report counted one" \
    "a state that predates the field says so, instead of reading as a run of streams nobody rotated"
  # …and a state of this era whose one rotation took no turn: the bytes are printed, no item is called a lower
  # bound, and the line does not read as a run whose streams were never rotated.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/deltas.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run whose one rotation took no turn"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "no figure of this run is a lower bound — 0.1 MiB removed by the 1 rotated stream, no turn dropped · #51" \
    "a rotation that took no turn prints its bytes and says no figure is short"
  # …and a state of this era whose items met no rotation prints the other dash.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/whole.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run whose streams were never rotated"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "- · no item had its stream rotated" \
    "and a run whose streams all stayed inside their bound prints the reason, not a zero"
}

# The report totalled a run's spend and never said which phase spent it (issue #759): a run that paid two thirds
# of its clock inside the configured gate command and a run that paid it reading printed the same shapes, which is
# the defect `LOOP_ITEM_TOKENS_WARN` was added to cure one level down (#662) — the number was printed beside nothing
# it could be judged against. The three figures the trend now carries are read from what the item's own stream
# records: the children's `turn_end` durations (the model time), the `tool_execution_end` durations of the calls that
# ran the gate and of every other tool, the tokens of each session split by the role its prompt names, and the share
# of them spent from the turn that first ran a gate. The stream below is one item: a worker that reads, runs the
# gate and answers, a reviewer that reads once and a tail that answers — 7 500 ms of model time, 5 000 ms in the
# gate, 300 ms in the one read, 6 + 1 + 1 Mtok by role and 5 of the worker's 6 Mtok after its first gate.
case_report_theSpendIsSplitByPhaseRoleAndGate() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line roles_line gate_line
  d=$(scratch); p=$(new_project)
  cat > "$d/split.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","durationMs":300,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":2000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":3000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s3"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-tail-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/split.jsonl" >/dev/null
  f=$(state_file "$p")
  # The split is recorded where the money is spent — in the item's own stream, at the moment its record is written —
  # so the report derives the three lines from the state and never from a stream it would have to find again.
  assert_eq "7500" "$(jq -r '.items[0].metrics.phases.modelMs' "$f")" \
    "the model time is the sum of the children's own turn durations"
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the gate time is the durations of the calls that ran the gate, not of every tool"
  assert_eq "300" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" "and every other tool is the third bucket"
  assert_eq "6000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" \
    "the tokens are split by the role each session's prompt names"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" "the reviewer's own session is told apart"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.tail' "$f")" \
    "and so is the tail's, which a role read from the word 'reviewer' alone would fold into the worker's"
  assert_eq "5000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "the share after the first gate counts the turns from the gate on, in the sessions that ran one"
  assert_eq "6000000" "$(jq -r '.items[0].metrics.afterGate.total' "$f")" \
    "against those sessions' own tokens, not against every session of the item"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "model 7.5 s · gate 5 s · other 0.3 s · 12.8 s over 1 item" \
    "the trend splits the run's clock by the phase that spent it, and totals it"
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker 6 Mtok · reviewer 1 Mtok · tail 1 Mtok · 8 Mtok over 1 item" \
    "and its tokens by the role that spent them, with the figure each one is a share of"
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no after-the-gate line"
  assert_contains "$gate_line" "83 % — 5 of 6 Mtok, from the first gate of 1 session" \
    "and the share of the item's tokens spent after its first gate, with the two numbers it is a share of"
}

# One reviewer figure held two reviewers (issue #864): a session is keyed by the prompt file it was handed, and the
# role map matched the word `reviewer` alone, so `reviewer-pre-gate-prompt.md` — the round that reads the diff before
# the gate — was charged to `reviewer`. Measured on the run of 2026-11-11T20:36:10Z, item #859: `roles: {worker:
# 4132852, reviewer: 5576103, tail: 131490}`, so review read as 56.7 % of the run's 9 840 445 tokens, more than the
# worker that wrote the change, with two reviewers inside the one figure — and the split that says whether the
# pre-gate round earned its price was the one the record could not answer. `tools/loop-spend.py` already charges the
# two apart (its `byRole` read `reviewer-pre-gate` 12 sessions / 17 557 461 tokens beside `reviewer` 13 / 71 202 907
# over the same window), so the engine measured the distinction and the frozen state lost it. The stream below is one
# item: a worker, a reviewer and the round before the gate, 1 + 2 + 4 Mtok.
case_report_thePreGateRoundIsChargedToItsOwnRole() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/pre-gate.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s3"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-pre-gate-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":4000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --events "$d/pre-gate.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "4000000" "$(jq -r '.items[0].metrics.roles["reviewer-pre-gate"]' "$f")" \
    "the round before the gate is a bucket of its own, not part of the reviewer's"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" \
    "and the reviewer's figure holds only its own session's tokens"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "nor does it reach the worker's"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker 1 Mtok · reviewer 2 Mtok · reviewer-pre-gate 4 Mtok · 7 Mtok over 1 item" \
    "and the trend names the phase that spent the money beside the reviewer it used to be folded into"
}

# A command that names the gate's path is not a call that runs it (issue #830). The split above is taken at the first
# turn whose call runs the gate, and the engine read every word of a command as a possible program: `sed -n '1,60p'
# tools/loop/gate.sh` and `git show HEAD:tools/loop/gate.sh` run `sed` and `git` and only read the gate, and
# `gate.sh --plan` — the call the worker's own Phase D asks for first, before it runs anything — runs no step at all.
# Measured over the five items the item was filed from (`.pi/issue-loop/items/{719,738,808,810,819}/events.jsonl`,
# 2026-11-10): every session the record splits at was split at one of those three shapes, so the 67 % the report
# printed was the item's own derivation read as its tail. This case pins both arms: a mention and a plan are no
# gate, and an invocation behind the `cd … &&` and `timeout <n>` prefixes a child writes is still one.
case_report_aCallThatNamesTheGateIsNotAGateRun() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend gate_line
  d=$(scratch); p=$(new_project)
  cat > "$d/mention.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_shell","arguments":{"command":"sed -n '1,60p' tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_shell","durationMs":400,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh --plan --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":600,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  cat > "$d/invoked.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"g1","name":"ctx_shell","arguments":{"command":"cd /w && timeout 300 bash ./tools/loop/gate.sh --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"g1","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/mention.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.afterGate' "$f")" \
    "a session whose only gate.sh words read the file and ask for a plan ran no gate, so there is no turn to split at"
  assert_eq "3000" "$(jq -r '.items[0].metrics.phases.modelMs' "$f")" "the turns' own durations are still the model time"
  assert_eq "0" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "a read of the gate and a plan are no gate time, though both are the path the engine matches"
  assert_eq "1000" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" "and they are the other tools they are"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no after-the-gate line"
  assert_contains "$gate_line" "- · no item of this run ran a gate in its stream" \
    "the run whose only gate.sh words were a read and a plan prints the dash, not a share over the whole item"
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/invoked.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the call that starts the gate behind a cd and a timeout is the gate, so its duration is the gate time"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "and the split is still taken at the turn that ran it, from that turn on"
  out=$(run_report "$p") || fail "the report failed for the state that ran a gate"
  gate_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  after the first gate:' || true)
  assert_contains "$gate_line" "75 % — 3 of 4 Mtok, from the first gate of 1 session" \
    "the share is over the session that ran the gate, with both numbers it is a share of"
}

# A check the gate would run is the gate's time, whoever started it (issue #857). The bucket counted only the call that
# ran the gate program, so a child that ran the loop's own suites by hand paid the gate's work as ordinary tool time:
# measured on item #849's streaming record (`.pi/issue-loop/items/849/events.jsonl`), one `./tools/loop/gate.sh` at
# 823 s and four check calls a child ran by hand for 674 s — `loop-selftest.sh --group run` twice (304 s and 310 s),
# one 21 s case and one 39 s mutation run — the four of them standing **before** the gate's own call, so a bucket
# that took only the gate's call held its 823 s and left those 674 s as ordinary tool time. The map the profile
# declares (`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`, `LOOP_GATE_COMPILED_CMD`) already names those checks. This
# case pins both halves: a check the map names is the gate's bucket wherever it stands in the item, and the part of
# that bucket no whole run paid is the figure the record now names, counted and priced (issue #937: a programme run
# whole — no `--case`, no `--tests` — is the gate's work, so the record counts the narrowed calls alone).
case_report_aCheckTheGateWouldRunIsTheGateTime() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/loop/tests/ tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line
  d=$(scratch); p=$(new_project)
  # The shape item #849's stream has: a case the worker iterates on, the gate, the loop's whole suite run by hand —
  # chained behind a `date -u`, as the recipes in the prompts write it — a call that is no check, and the gate's own
  # plan: 394 s of the item's clock in gate work, of which the 2 s no whole run paid is the figure the record names
  # (issue #937: a suite run whole is the gate's work under another name, so it is the bucket's and not the child's).
  cat > "$d/repeat.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_shell","arguments":{"command":"bash tools/loop/tests/loop-selftest.sh --case report#aCheckTheGateWouldRunIsTheGateTime"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_shell","durationMs":2000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c3","name":"ctx_shell","arguments":{"command":"date -u +%Y-%m-%dT%H:%M:%SZ && bash tools/loop/tests/loop-mutations-selftest.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"ctx_shell","durationMs":387000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c4","name":"ctx_shell","arguments":{"command":"git status --porcelain"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"ctx_shell","durationMs":300,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c5","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh --plan --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"ctx_shell","durationMs":600,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 400 --events "$d/repeat.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "394000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the case the child iterated on, the gate, and the suite it chained behind a 'date' are the gate bucket, whoever started them"
  assert_eq "900" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" \
    "and the call that is no check, and the plan, are the other tools they are"
  assert_eq '{"calls":1,"ms":2000}' "$(jq -c '.items[0].metrics.gateRepeat' "$f")" \
    "the one case the child narrowed to is the part of the gate no whole run paid, and the suite it ran whole is the bucket's, not the child's (issue #937)"
  assert_eq "5000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "the split after the first gate is still taken at the gate: 5 of the item's 6 Mtok stand from the gate on, not from the suite the child ran before it"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "gate 394 s · other 0.9 s" \
    "the trend's gate bucket holds what the checks the gate would run cost the item, wherever a child ran them"
  assert_contains "$phases_line" "2 s of that gate was 1 check a child ran itself" \
    "and it names the narrowed checks of the bucket, not the whole suite the child ran by hand (issue #937)"
  # An item whose child ran the gate and no check by hand records nothing there: the field is `null`, never the zero a
  # run of none would read as, and the line carries no clause about a check the child did not run.
  cat > "$d/once.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"g1","name":"ctx_shell","arguments":{"command":"cd /w && timeout 300 bash ./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"g1","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 40 --events "$d/once.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" "the gate's own run is still the gate time"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateRepeat' "$f")" \
    "an item whose child ran no check by hand records none, not a count of zero"
  out=$(run_report "$p") || fail "the report failed for the state that repeated nothing"
  phases_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  phases:' || true)
  assert_not_contains "$phases_line" "a child ran itself" \
    "and the phases line adds no clause about a check the item did not run"
}

# A figure nobody measured prints `-` with its reason, never a zero that reads as a measurement — the rule the
# spend columns keep (`report#zeroUsagePrintsDashNotZero`), applied to the three figures above: a stream that
# records no duration and no usage measures none of them, and a state written before the split existed says so
# rather than naming a run whose phases all cost nothing.
case_report_aStreamWithoutDurationsPrintsDash() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line roles_line gate_line
  d=$(scratch); p=$(new_project)
  # A stream of the shape a provider or a harness that reports nothing leaves: turns and calls, no duration, no
  # usage, no gate.
  cat > "$d/bare.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/31/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","isError":false}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 42 --events "$d/bare.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.phases' "$f")" "a stream that reports no duration records no phase figure"
  assert_eq "null" "$(jq -r '.items[0].metrics.roles' "$f")" "and no role figure either"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  assert_contains "$phases_line" "- · no item recorded a phase duration" \
    "the trend prints a dash and its reason, not three zeros"
  assert_not_contains "$phases_line" "0 s" "a phase nobody measured is not printed as a zero"
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "- · no item recorded a session role" "and the same for the role split"
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  assert_contains "$gate_line" "- · no item of this run ran a gate in its stream" \
    "and for the share a gate nobody ran has no position to split at"
  assert_not_contains "$gate_line" "%" "no percentage is invented over a zero"
  # A state written before the split was recorded holds the tokens and no phase figure, and says so rather than
  # naming a run whose phases each cost nothing — the distinction the calls line already makes.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  cat > "$d/used.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/41/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  run_state "$p" done 41 --result done --verdict closed --events "$d/used.jsonl" >/dev/null
  f=$(state_file "$p")
  jq 'del(.stateDigest) | (.items[] | .metrics.phases) = null | (.items[] | .metrics.roles) = null
      | (.items[] | .metrics.afterGate) = null' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the split existed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "phases: - · this state records no phase durations — it was written before the report read them" \
    "a state that predates the split says so, instead of naming a run whose phases cost nothing"
  assert_contains "$trend" "after the first gate: - · this state records no gate share — it was written before the report read one" \
    "and the same for the share after the gate"
}

# A role's tally said how many tokens it spent and never which model answered (issue #823). The answering model is
# already on the wire — every assistant message in the stream carries `model`, and `responseModel` when the provider
# reports a concrete one — so the `turn_end` that carries the usage carries the model too, and the state's per-role
# tally names it beside the role's total. The reviewer's configured model is the case the item names: a run that
# prices a role apart can only be read back from the item's own record, and `metrics.roles.reviewer` still holds the
# reviewer's total unchanged.
case_report_aRolesTokensRecordTheModelThatAnswered() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/models.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":61,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 61 --result done --verdict closed --wall 42 --events "$d/models.jsonl" >/dev/null
  f=$(state_file "$p")
  # The model lives beside the role's own total, in the state: which model a role's tokens were charged to is a fact
  # of the item's own record, never of the configuration a reader opens afterwards.
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.reviewer["minimax-m3.1-flash"]' "$f")" \
    "the reviewer's tokens are recorded under the model that answered them"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.worker["mimo-v2.6-flash"]' "$f")" \
    "and the worker's under its own"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" \
    "the role's own total is unchanged beside the model it was split by"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · reviewer (minimax-m3.1-flash) 1 Mtok · 2 Mtok over 1 item" \
    "and the trend reads role (model) tokens, with the totals it is over"
}

# A model switch mid-session is a fact and not a rounding error (issue #823): a role that answered on two models is
# two tallies, each charged the tokens it produced, rather than one row priced at whichever model came first.
case_report_aSessionThatSwitchedModelRecordsBothTallies() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/switch.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/71/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":71,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 71 --result done --verdict closed --wall 42 --events "$d/switch.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.worker["mimo-v2.6-flash"]' "$f")" \
    "the first model keeps the tokens of the turns it answered"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roleModels.worker["minimax-m3.1-flash"]' "$f")" \
    "and the second its own, rather than one row merging the switch away"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "and the role's total is the sum of both"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · worker (minimax-m3.1-flash) 2 Mtok" \
    "the trend prints two rows for the one role, because the switch is a fact"
}

# A state that records no model is not a state that recorded one and lost it (issue #823): a stream whose turns name
# none — an older harness, a fixture — and a state written before the field existed both keep the role totals and name
# no model, rather than printing a row with an empty parenthetical or a zero nobody measured.
case_report_aStateWithoutAModelKeepsItsRoleTotals() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/nomodel.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/81/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":81,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 81 --result done --verdict closed --wall 42 --events "$d/nomodel.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.roleModels' "$f")" \
    "a stream that names no model records none, never an empty tally"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "and the role's own total is untouched"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker 1 Mtok over 1 item" "the trend keeps the role total it always printed"
  assert_not_contains "$roles_line" "(" "and invents no model to name"
  # …and a state written before the field existed — the shape `del` gives a state of this era — reads the same way, so
  # an archived run reported after the change still prints its role totals and names no model.
  jq 'del(.stateDigest) | del(.items[].metrics.roleModels)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the model was recorded"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$(printf '%s\n' "$trend" | grep '^  roles:' || true)" "worker 1 Mtok over 1 item" \
    "a state that predates the field keeps its role totals"
}

# A role left on a model the stream did not name — the default command, an older harness — needs no label, but its
# tokens are still its tokens (issue #823): the rows the line prints add up to the total it is over, so the part of a
# role's spend no model explained prints as the role alone rather than vanishing from a line that still counts it.
case_report_aRoleWhoseTurnNamedNoModelKeepsItsRow() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/mixed.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/91/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/91/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":91,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 91 --result done --verdict closed --wall 42 --events "$d/mixed.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.roleModels.reviewer' "$f")" \
    "the reviewer's turns named no model, so the role records none"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" "and its tokens are still its tokens"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · reviewer 3 Mtok · 4 Mtok over 1 item" \
    "the modelled tally names its model, the unmodelled one keeps the role's row, and the rows are the total"
}

# A turn the record cannot place under a role was in the item's tokens and in none of the buckets (issue #832): the
# role split is folded from the sessions, and a `session` record opens a child's stream only where the stream still
# carries it — a rotation takes the head, and a harness can write the record late. Measured on the run of
# 2026-11-07T19:53:44Z (`.pi/issue-loop/runs/2026-11-07T19:53:44Z.json`; the totals read with `jq` and kept in
# `evidence/measure-run-totals.log`): its 13 items recorded 73 220 472 tokens against 55 676 163 under a role —
# 17 544 309, 24 %, that the trend printed inside no bucket and never named. So the
# turns no session record reaches are a bucket of their own, and the buckets the line prints are the total it is over.
case_report_aTurnNoSessionRecordReachesIsItsOwnBucket() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/orphan.jsonl" <<'JSONL'
 {"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/101/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
 {"type":"message_update","usage":{"input":91420,"output":145964,"cacheRead":0,"cacheWrite":0}}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":101,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 101 --result done --verdict closed --wall 42 --events "$d/orphan.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roles.unattributed' "$f")" \
    "the turns no session record reaches are a bucket of their own"
  assert_eq "1237384" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "beside the role the session names"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roleModels.unattributed["mimo-v2.6-flash"]' "$f")" \
    "and the model those turns named is keyed as the bucket, never under the worker the roles reading used to give them"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.tokens.cacheRead' "$f")" \
    "and the two buckets are the tokens the item already counted"
  # …and a turn the stream ends **inside** — the last `message_update` of a child the run ended at a bound, whose
  # `turn_end` never arrives — is a turn too (issue #832): the reader that fills the buckets counts it, so the
  # buckets still add up to the total. Measured on item 819 of the run this change cites: 200 800 tokens of that
  # item's 6 489 672 stood in no bucket that way before this line existed.
  assert_eq "237384" "$(jq -r '.items[0].metrics.tokens.input + .items[0].metrics.tokens.output' "$f")" \
    "the partial turn's usage is counted in the item's total"
  assert_eq "$(jq -r '[.items[0].metrics.tokens | .input + .output + .cacheRead + .cacheWrite] | add' "$f")" \
    "$(jq -r '[.items[0].metrics.roles | to_entries[] | .value] | add' "$f")" \
    "so the buckets the split holds are exactly the tokens the item's total holds"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "3.2 Mtok over 1 item" \
    "the trend prints every bucket the record holds, and the rows the line prints are the total it is over"
}

# The phase line printed three buckets and a total that covered a third of the run it was read against, and nothing
# said so (issue #832): measured on the run of 2026-11-07T19:53:44Z, the three phase counters held 7 586 s of a
# 24 104 s window — nothing in the block said the figures are measures of different things, or where the difference
# goes. The state records both halves — `metrics.phases` and the item's own `wallSeconds` — so the line prints the
# clock the three buckets are a share of, and names what lies outside both a turn and a tool.
case_report_thePhaseLineNamesTheClockItIsAShareOf() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line
  d=$(scratch); p=$(new_project)
  cat > "$d/phased.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/102/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","durationMs":300,"isError":false}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":102,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 102 --result done --verdict closed --wall 42 --events "$d/phased.jsonl" >/dev/null
  f=$(state_file "$p")
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "model 1 s · other 0.3 s · 1.3 s over 1 item, 3 % of the 42 s of item wall — 40.7 s of it in neither a turn nor a tool" \
    "the phase line names the item clock the three buckets are a share of, and what they leave out"
  # …and an item whose record holds no wall has no denominator: the line says so rather than printing the total as if
  # it were the clock it was read against.
  jq 'del(.stateDigest) | del(.items[].metrics.wallSeconds)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for an item that recorded no wall"
  phases_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  phases:' || true)
  assert_contains "$phases_line" "1.3 s over 1 item — no item wall recorded to read it against" \
    "an item that recorded no wall leaves the line with no denominator, and says so"
}

# The two figures the trend block did not state (issue #883): how much of the item clock the **gate** was, and how
# much of the run's window no item's wall covers. Both were read by hand out of `items/*/` — the phase line says
# where the spend went and never what share of the wall the gate is, and the window is the one clock that neither
# the walls nor the holds are a share of. Measured on the run of 2026-11-13T05:47:11Z: the gate 4 568 s of #853's
# 5 709 s wall (80 %), 60.4 % for #865, 58.8 % for #864, and 45 173 s of window against 22 925 s of walls — 22 247 s
# (49.3 %) outside items. Every input is a recorded number (`.items[].metrics.phases.gateMs`, `.metrics.wallSeconds`,
# `.run.startedEpoch` and `.run.stop.at`), so the two rows are readings and never a second clock.
case_report_theTrendBlockNamesTheGateShareAndTheOutsideWindow() {
  # files: tools/loop/gate.sh tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend gate_line outside_line start stop
  d=$(scratch); p=$(new_project)
  # Two items, each a turn and one gate call: 1 s of model time and 8 s of gate over a 12.5 s wall, and 2 s and
  # 6.7 s over the same wall. The share the line totals is then 58.8 % — a figure that only the tenths places can
  # tell apart from #864's 58.8 % — and the two per-item shares are 64 % and 53.6 %.
  cat > "$d/gate101.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/101/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"bash","arguments":{"command":"./tools/loop/gate.sh --group quick"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c1","toolName":"bash","durationMs":8000,"isError":false}
JSONL
  cat > "$d/gate102.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s2"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/102/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":2000,"content":[{"type":"toolCall","id":"c2","name":"bash","arguments":{"command":"./tools/loop/gate.sh --group quick"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c2","toolName":"bash","durationMs":6700,"isError":false}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":101,"class":"bug","verdict":"eligible","rank":1},{"issue":102,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 101 --result done --verdict closed --wall 12.5 --events "$d/gate101.jsonl" >/dev/null
  run_state "$p" done 102 --result done --verdict closed --wall 12.5 --events "$d/gate102.jsonl" >/dev/null
  # The window is the start and the stop the state records: a run of 300 s between them, dated here rather than
  # slept, so the figure the report prints is arithmetic over two recorded instants.
  f=$(state_file "$p")
  start=1700000000; stop=$((start + 300))
  jq --argjson s "$start" --arg at "$(date -u -d "@$stop" '+%Y-%m-%dT%H:%M:%SZ')" \
    '.run.startedEpoch = $s | .run.stop = {reason: "deadline", at: $at} | del(.stateDigest)' "$f" > "$f.w" && mv "$f.w" "$f"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  gate_line=$(printf '%s\n' "$trend" | grep '^  gate share:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no gate-share line: $trend"
  assert_contains "$gate_line" \
    "58.8 % — 14.7 s of the 25 s of item wall over 2 items · worst #101 64 % · #102 53.6 %" \
    "the gate share names the gate bucket as a share of the item wall, and the worst two items behind the total"
  outside_line=$(printf '%s\n' "$trend" | grep '^  outside items:' || true)
  [ -n "$outside_line" ] || fail "the trend printed no outside-items line: $trend"
  assert_contains "$outside_line" \
    "91.7 % — 275 s of the 300 s window outside every item wall (25 s over 2 items)" \
    "the window the run recorded, minus the walls its items recorded, as the time no item covers"
  assert_not_contains "$outside_line" "recorded wait" "a run that waited in no hold names no wait"
  # A run whose items spent nothing in a gate is a share of zero that nobody measured: the row says which, rather
  # than printing `0 %` as if a gate had run for no time, and a run whose record carries no stop has no window.
  jq '(.items[].metrics.phases.gateMs) = 0 | del(.run.stop) | del(.stateDigest)' "$f" > "$f.n" && mv "$f.n" "$f"
  out=$(run_report "$p") || fail "the report failed for a run whose gate cost nothing"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "gate share: - · no item of this run spent time in a gate" \
    "a gate nobody spent time in prints a dash with its reason, not a share of zero"
  assert_contains "$trend" "outside items: - · this state records no run window" \
    "a record with no stop has no window, and says so rather than dating itself from the moment the report ran"
  # A state written before the phase buckets existed holds no gate time to read: the row is the dash the whole
  # block prints for the same state, because a reader must be able to tell `not recorded` from `no gate ran`.
  jq --argjson s "$start" --arg at "$(date -u -d "@$stop" '+%Y-%m-%dT%H:%M:%SZ')" \
    '.run.startedEpoch = $s | .run.stop = {reason: "deadline", at: $at} | del(.items[].metrics.phases) | del(.stateDigest)' "$f" > "$f.o" &&
    mv "$f.o" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the phases existed"
  assert_contains "$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")" \
    "gate share: - · this state records no phase durations — it was written before the report read them" \
    "a state whose items record no phases says the figure was never recorded, not that no gate ran"
}

# Whether the loop is getting more often right is not a question one run's rows answer: a run that cost what the
# last one cost prints the same shapes as one that is improving, so the figures the state records per item are
# totalled here (issue #247). The pass rate is counted from the round's **verdict**, not from `reviewRounds`:
# `run.sh:1680` sets the count before the reviewer runs, so an item whose round 1 refused and then blocked records
# `1` exactly as one whose round 1 passed — measured on the tree's own state, #16 and #197 are blocked that way
# against `VERDICT: FAIL` reports, and #51 carries the same count for a round 1 that was cut at the turn bound, with
# no `VERDICT:` line at all (review rounds 1 and 2, blocking). The state therefore records the verdict
# (`done --review-verdict`), and the buckets are told apart: a round 1 that passed, a round 1 that refused and whose
# round 2 passed, a round that ended without a verdict, and an item no round ran for.
case_report_trendFiguresFromState() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5},{"issue":26,"class":"bug","verdict":"eligible","rank":6},{"issue":27,"class":"bug","verdict":"eligible","rank":7},{"issue":28,"class":"bug","verdict":"eligible","rank":8}]' |
    run_state "$p" queue >/dev/null
  # Two round-1 passes, one item that passed on round 2, two round 1s that were REFUSED (one of them the last
  # round it got), one round that ended without a verdict, one item with review off and one never reviewed.
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 200 --rounds 1 --review-verdict NOTES >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 403 --rounds 2 --review-verdict PASS >/dev/null
  run_state "$p" done 24 --result blocked --verdict blocked --wall 900 --rounds 1 --review-verdict FAIL >/dev/null
  run_state "$p" done 25 --result blocked --verdict blocked --wall 1644 --rounds 1 --review-verdict round2-ended >/dev/null
  run_state "$p" done 26 --result blocked --verdict blocked --rounds 1 --review-verdict cut-short >/dev/null
  run_state "$p" done 27 --result done --verdict closed --rounds 0 --review-verdict off >/dev/null
  run_state "$p" done 28 --result blocked --verdict blocked --rounds 0 >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 2/5 first rounds passed · 1 undecided · 2 never reviewed" \
    "the rate counts the verdicts a round ended on: two passes of five decided rounds, one round without a verdict, two items no round ran for"
  assert_not_contains "$trend" "5/5" \
    "a round 1 that refused and then blocked, and a round that was cut, are not passes — the count-based numerator prints 5/5"
  assert_contains "$trend" "wall:   median 403 s (min 41, max 1644) · 5 items" \
    "the wall figures are the recorded walls, with the count printed beside them"
  assert_not_contains "$trend" "0/0" "the rate is never printed as a zero over a zero"
  # A state with an even number of walls takes the mean of the two middle values: 150.5 s prints as 151 s, because
  # the state records fractional seconds and a report that repeated them would imply a precision the loop has not.
  init_state "$p" 2 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 100.25 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 32 --result done --verdict closed --wall 200.75 --rounds 1 --review-verdict PASS >/dev/null
  out=$(run_report "$p") || fail "the report failed for the even count"
  assert_contains "$out" "wall:   median 151 s (min 100, max 201) · 2 items" \
    "an even count takes the mean of the two middle walls, rounded to whole seconds"
}

# A round whose input the run's own cap cut decided on part of what it should have read, and until #936 the rate
# printed it the same as a round that read all of it: `LOOP_REVIEW_INPUT_MAX_BYTES` cut 59 % of #899's and 53 % of
# #878's input in the run of 2026-11-15T19:32:41Z, the figures reached the item's record (#924,
# `metrics.reviewInput`) and the report's per-item line, and the run's best-looking figure — `5/5 first rounds
# passed` — covered rounds handed the head of their part. The count belongs beside the rate because the two are one
# claim: six of that run's eleven items had a round cut, so `5/5` was a rate over five items of eleven and the line
# could not say so.
case_report_aCutRoundIsCountedBesideTheRate() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  # Three round-1 passes, two of them on a round whose input the cap cut — the scale the tooling writes, quoted on
  # two items. The third read every byte and is not counted.
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS \
    --review-input '1 of 1 parts over the 32000 B cap · 46649 of 78560 B cut (59 %) · review-1.cut.md' >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 52 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 63 --rounds 1 --review-verdict PASS \
    --review-input '1 of 2 parts over the 32000 B cap · 46276 of 87437 B cut (53 %) · review-1.cut.md' >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 3/3 first rounds passed (2 truncated)" \
    "the rate names how many of the run's rounds were handed a part the cap cut, printed beside the verdicts the rate counts"
  assert_contains "$trend" "(2 truncated) · 0 undecided · 0 never reviewed" \
    "and the buckets beside it are the ones the line printed before"
  # A run whose parts were all under the cap prints the line it always printed: the count is the record's, and a
  # round the bound never touched records none.
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run no cap cut"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 1/1 first rounds passed · 0 undecided · 0 never reviewed" \
    "a run no cap cut prints its rate with no truncation count beside it"
  assert_not_contains "$trend" "first rounds passed (" \
    "and names no cut at all, because a zero there would be a measurement nobody made"
}

# A figure nobody measured prints `-` with its reason, never a zero that reads as a measurement — the rule the
# spend columns keep (`report#zeroUsagePrintsDashNotZero`), applied twice: a run whose item was blocked before a
# review round ran and recorded no wall time, and a state written before the state recorded the round's verdict,
# whose round count alone cannot tell a pass from a refusal.
case_report_noRoundOrWallPrintsDashNotZero() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  # #22 is a state written before the verdict was recorded: a round ran, and nothing says how it ended.
  run_state "$p" done 22 --result blocked --verdict blocked --rounds 1 >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: - · this state records no review verdict" \
    "a state whose items carry no verdict prints a dash and the reason, not a rate over a count that cannot tell a pass from a refusal"
  assert_contains "$trend" "wall:   - · no item recorded a wall time" "no wall and no median: the same"
  assert_not_contains "$trend" "median 0" "a median nobody measured is not printed as a zero"
  assert_not_contains "$trend" "0/0" "nor is a rate"
  # The same figures once the verdicts are recorded — a fresh state, because a second account of one item joins
  # its note and never rewrites its metrics (#284): no round ended in a verdict, and the buckets the report does
  # hold are named rather than folded into a zero.
  init_state "$p" 2 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked --review-verdict off >/dev/null
  run_state "$p" done 32 --result blocked --verdict blocked --rounds 1 --review-verdict deadline >/dev/null
  out=$(run_report "$p") || fail "the report failed with a verdict recorded"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: - · no round of this run ended in a verdict · 1 undecided · 1 never reviewed" \
    "a round the run's clock ended is undecided, named apart from the item no round ran for"
  assert_not_contains "$trend" "0/0" "and still no zero over a zero"
}

# The third figure the item asks for — the landings that reddened `main` — is the number the state now holds:
# each landing records the commit its merge made and the score of the push run that commit caused, read once by the
# state's writer (issue #709, which is the item `run-report-trend-figures` deferred it to). The report still reads
# the state and never the tracker — a `gh` on PATH that logs and fails is never called, which is the rule issue
# #247 set and this line keeps.
case_report_landingsAreTheStoredNumber() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local p d sf out landings red green absent
  p=$(new_project); d=$(scratch)
  red="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  green="b1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  absent="c1c2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$red" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --wall 42 --rounds 1 \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$green" >/dev/null ||
    fail "the second landing was refused"
  run_state "$p" done 23 --result done --verdict closed --wall 43 --rounds 1 \
    --merged-branch fix/issue-23-c --merged-commits 3333333 --merged-sha "$absent" >/dev/null ||
    fail "the third landing was refused"
  # #24 is a landing a state written before the commit was kept records: a branch, its commits and no commit.
  run_state "$p" done 24 --result done --verdict closed --wall 44 --rounds 1 \
    --merged-branch fix/issue-24-d --merged-commits 4444444 >/dev/null || fail "the fourth landing was refused"
  ( cd "$p" && GH_STUB_DIR="$(scenario landed)" bash "$LOOP_ENGINE/state.sh" score-landings >/dev/null 2>&1 ) ||
    fail "the score failed"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" "the first landing is scored red"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .landedReddenedMain' "$sf")" \
    "the third has no run to read, so it stays unscored"
  # Every `gh` invocation from here on lands in the record file, so a report that read the tracker leaves a trace.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexit 1\n' "$d/gh-calls.log" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  export PATH="$d/bin:$PATH"
  out=$(run_report "$p") || fail "the report failed with a gh on PATH"
  landings=$(printf '%s\n' "$out" | sed -n '/^  landings:/p')
  [ -n "$landings" ] || fail "the report printed no landings line"
  assert_contains "$landings" "1 of 2 reddened main" \
    "the number is the score the state stores: one of the two landings a run has read reddened the base"
  assert_contains "$landings" "1 unscored" "a landing whose run nobody has read is named apart, not counted green"
  assert_contains "$landings" "1 records no commit" "and so is a landing recorded before the commit was kept"
  assert_not_contains "$landings" "gh issue list" "the line points at no tracker read"
  assert_not_contains "$landings" "#21" "it invents no id it never read"
  [ ! -e "$d/gh-calls.log" ] || fail "the report called the tracker: $(cat "$d/gh-calls.log")"
}


# The run's verdict read per epic as well as per item (issue #920): the line groups the run's own items by the parent
# the screen recorded and gives the three figures a person asks an epic for — how many of its children closed, what
# they spent and what they cost in clock. `n` is the run's children of that epic and not the epic's own count, because
# the report reads the state and git and never the tracker, and a figure no child reported prints `-` with its reason
# rather than the zero a sum of nothing would read as (the rule every unreported figure in this report keeps).
case_report_theRunGroupsItsItemsByEpic() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p p2 d f out line bare
  p=$(new_project); p2=$(new_project); d=$(scratch)
  # Two children that each spent 2.5 Mtok: the epic's figure is their sum, which is the number a reader had to take
  # by hand out of six rows before this line existed.
  cat > "$d/spend.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":2500000,"output":0,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","parent":906,"verdict":"eligible","rank":1},{"issue":22,"class":"bug","parent":906,"verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","parent":907,"verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null || fail "the queue was refused"
  f=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --wall 1500 --events "$d/spend.jsonl" >/dev/null ||
    fail "the first child was not recorded"
  run_state "$p" done 22 --result blocked --verdict blocked --wall 31 --stop-reason refused --events "$d/spend.jsonl" >/dev/null ||
    fail "the second child was not recorded"
  run_state "$p" done 23 --result skipped --verdict skipped --wall 20 >/dev/null ||
    fail "the item in no epic was not recorded"
  run_state "$p" done 24 --result skipped --verdict skipped >/dev/null ||
    fail "the other epic's child was not recorded"
  assert_eq "906" "$(jq -r '.items[] | select(.issue == 21) | .parent' "$f")" "the record carries the epic"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | sed -n '/^by epic:/p')
  [ -n "$line" ] || fail "the report printed no epic line"
  assert_contains "$line" "epic #906: 1 of 2 children closed" \
    "the epic's children the run worked are counted with how many it closed"
  assert_contains "$line" "5 Mtok" "their spend is summed, in the unit every other token figure is printed in"
  assert_contains "$line" "25 m 31 s" "and their wall, in the clock the run's own bounds are read in"
  assert_contains "$line" "epic #907: 0 of 1 child closed · - tokens (no child reported them) · - wall (no child recorded one)" \
    "a figure no child reported is a dash with its reason, never a zero, and an epic of one child is not 'children'"
  assert_contains "$line" "1 item(s) in no epic" "an item outside every epic is named, so the groups and the table agree"
  case "$line" in
    *"epic #906"*"epic #907"*) ;;
    *) fail "the epics are printed in one order, the one the record's own ids give: $line" ;;
  esac
  assert_not_contains "$line" "#23" "an item in no epic is counted, not grouped"
  # A run whose items belong to no epic says so rather than printing an empty line: the state a run of top-level
  # items writes carries `parent: null` on every record, which is not an epic of its own.
  init_state "$p2" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p2" queue >/dev/null ||
    fail "the second project's queue was refused"
  run_state "$p2" done 31 --result done --verdict closed --wall 42 >/dev/null || fail "the top-level item was not recorded"
  bare=$(run_report "$p2" | sed -n '/^by epic:/p')
  assert_contains "$bare" "by epic: none — no item of this run recorded an epic" \
    "a run of items in no epic prints none, not a group of nulls"
}

# ----------------------------------------------------------------------------- cases: the leftovers




# ------------------------------------------------------------- cases: the change an item names (`agent-issue-loop`)










# A worker handed a change verifies it and applies it; it creates no second change directory for the item.
case_run_aTierBItemWritesNoSecondChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p w prompt package
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  package="$p/.pi/issue-loop/items/31/work-package.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "ITEM_CHANGE" "the worker is told where it finds the change it was handed"
  assert_contains "$(cat "$prompt")" "do not write a second" "and forbidden to plan a second one"
  assert_contains "$(cat "$package")" "change: add-prepared-change" "the package names the change"
  assert_eq "add-prepared-change archive" \
    "$(find "$w/openspec/changes" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | tr '\n' ' ' | sed 's/ $//')" \
    "the prepared change is the only change the item wrote (the archive is the worker's own)"
  assert_eq "openspec/changes/add-prepared-change" \
    "$(run_state "$p" get '.changeCopies["31"].source')" "the run recorded the copy it made"
}

# A fork the change's declaration does not settle is a decision naming that fork and the change's line — never a
# re-derived option list, which is how a recorded `2` comes to mean a different option.
case_run_aForkTheChangeDoesNotAnswerIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt report
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  report='LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-decision
LOOP-CHANGE: add-prepared-change
LOOP-ROOT-CAUSE: the prepared change is the plan and it leaves one fork open
LOOP-RED-TEST: none — nothing was changed
LOOP-GATE: not run — the tree is unchanged
LOOP-DECISION: the bound the change leaves open at design.md:5 — options in order: (1) ship it as the change words it, (2) leave the row out'
  stub_per_item_worker "$d" "$report" 'VERDICT: PASS' ':'
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  assert_contains "$(cat "$prompt")" "naming the fork and the change's line" "the prompt names where the question goes"
  [ -f "$d/gh.log" ] || fail "nothing was written on the tracker"
  assert_contains "$(cat "$d/gh.log")" "needs-decision" "the item is escalated as a decision"
  assert_contains "$(cat "$d/gh.log")" "design.md:5" "and the question names the change's line"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 31) | select(.verdict == "needs-decision")] | length' "$(state_file "$p")")" \
    "the run recorded the decision verdict"
}

# A change whose premise moved is a diagnosis naming the path that moved, and never a replacement plan.
case_run_aChangeWhosePremiseMovedIsNotRePlanned() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt report
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  report='LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-CHANGE: add-prepared-change
LOOP-ROOT-CAUSE: the change cites a start-item whose shape moved
LOOP-RED-TEST: none — nothing was changed
LOOP-GATE: not run — the tree is unchanged
LOOP-DECISION: the change cites tools/loop/worktree.sh:216, which no longer shows the start-item it claimed — options in order: (1) re-shape the change, (2) retire the item'
  stub_per_item_worker "$d" "$report" 'VERDICT: PASS' ':'
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  assert_contains "$(cat "$prompt")" "needs-diagnosis" "the prompt says what a moved claim becomes"
  assert_contains "$(cat "$prompt")" "naming the path that moved" "and that it names the path"
  assert_contains "$(cat "$d/gh.log")" "tools/loop/worktree.sh:216" "the escalation names the path that moved"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 31) | select(.verdict == "needs-diagnosis")] | length' "$(state_file "$p")")" \
    "the run recorded the diagnosis verdict"
}





# ------------------------------------------------------------------- cases: the processes a suite leaves





# A run ended by a signal ends the child it started (issue #213). The child is put in a process group of its own
# so the wall-clock cap can end it *and its descendants* (#203), which means the run's own traps — the path a
# person's `kill` takes mid-item — used to end the run and leave the child working. The stub child blocks on a
# fifo, which is a child in the middle of its phase, and both the run and the child must be gone afterwards.
case_run_interruptedRunEndsTheChildItStarted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status child alive
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  export LOOP_CONF="$conf"
  stub_success "$d"
  # The child names the process the run started for it: the stub `pi`, which is this action's parent.
  printf 'printf "%%s\\n" "$PPID" > %s\n' "'$d/child.pid'" >> "$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started, so there is no child to end"
  fi
  # The case holds the fifo's writer side, so releasing a child never blocks and never leaves a writer behind.
  exec 8<> "$fifo"
  child=""
  for i in $(seq 1 100); do [ -f "$d/child.pid" ] && { child=$(cat "$d/child.pid"); break; }; sleep 0.1; done
  if [ -z "$child" ]; then
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the child never named the process the run started"
  fi
  kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
  wait "$pid"; status=$?
  assert_eq "143" "$status" "a run ended by TERM reports the signal it took"
  # The signal went to the whole group, so the subshell this case waited for is gone while the run's own trap is still
  # finishing — and the record this case reads is the trap's last work. The lock is released after the run's stop and
  # the item's record are written, so a lock that is gone is the run's end having happened, not a sleep long enough.
  for i in $(seq 1 100); do [ -d "$p/.pi/issue-loop/lock" ] || break; sleep 0.1; done
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "SIGTERM" \
    "the run records the signal that ended it as its own stop, not only the item it was working (issue #755)"
  # The child is checked while it is still blocked on the fifo: releasing it first would end it here, and a child
  # this case ended is no evidence about the run.
  for i in $(seq 1 50); do kill -0 "$child" 2>/dev/null || break; sleep 0.1; done
  alive=0
  kill -0 "$child" 2>/dev/null && alive=1
  if [ "$alive" -eq 1 ]; then
    # Still blocked on the fifo: release it so it can leave on its own, then make sure it is gone. Writing to the
    # fifo is what a reader there makes safe — with the reader gone this case would take SIGPIPE instead.
    printf 'go\n' >&8 2>/dev/null || true
    kill -9 "$child" 2>/dev/null
  fi
  exec 8>&-
  [ "$alive" -eq 0 ] || fail "the run ended but the child it started (pid $child) is still running — an interrupted run must end its child"
}

# HUP is the signal a terminal or a harness sends when it goes away, and it was the signal the run did not trap
# (issue #755): the shell died with no trap run at all, so the item kept `agent/in-progress` — the one label no script
# clears, because `state.sh`'s `unlock` releases the lock and nothing else — and the next pre-screen excluded the item
# as one another change already held. A trapped HUP takes the path TERM takes, and the run's own end is recorded on it:
# `run.stop` is the reason a report read after this process is gone prints, and 50 of the 105 runs this repository has
# archived record no stop, 18 of them having worked items (measured 2026-11-07).
case_run_aHupEndedRunRecordsItsStopAndUnpicksItsItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker-gate.md tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner child i alive deadline sigign line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The child names the process the run started for it: the stub `pi`, which is this action's parent.
  printf 'printf "%%s\\n" "$PPID" > %s\n' "'$d/child.pid'" >> "$d/worker-action.sh"
  block="$d/wait.fifo"; mkfifo "$block"
  # The run is started inside a subshell that exits with the run's status instead of dying of the same signal, so the
  # case's own shell is left with no job killed by a signal — its notice of one is a locale's word on the suite's
  # output. The signal goes to the run's own pid, which the state it writes names (`run.ownerPid`), so the case also
  # reads the field the pre-screen's stale-mark repair would read.
  #
  # How long the wait after the signal allows is not measured here (issue #949): the staging this case pays is a
  # duration this host already stretched while it carried the pool, and #928's ten-times-that deadline ran out at
  # 102 s with nothing recorded. The ceiling is the pool's width instead, which is `stop_wait_deadline`'s.
  #
  # The signal's disposition is a stage of its own (issue #978), and the one the gate did not pay: its steps are
  # started detached with `nohup` (`tools/loop/prompts/worker-gate.md`), so `SIGHUP` is ignored on entry and the run's
  # own trap cannot be installed in it — the HUP case then waited out its 4800 ticks on a run no signal could end, in
  # the whole `--from-git` leg, while a focused run of the same tree passed. `run_loop_resetting_hup` puts the
  # disposition back before `run.sh` starts, and the assertion below fails at once if it ever stops doing so instead of
  # spending the wait.
  ( export PI_STUB_WAIT="$block"
    run_loop_resetting_hup "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  # Held read-write before anything can end the child, so the release below never waits for a reader that is already
  # gone (issue #259 — `labels#trapRemovesInProgressOnSignal` explains the hang that shape cured).
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p"); owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  child=""
  for i in $(seq 1 100); do [ -f "$d/child.pid" ] && { child=$(cat "$d/child.pid"); break; }; sleep 0.1; done
  [ -n "$child" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the child never named the process the run started"; }
  # The item has not answered, so the HUP is the only thing that can end the run (issue #860): a case that signals a
  # run which already finished its item measures the gap between two reads and not the HUP path, which is the
  # `expected '129', got '0'` the loop's gate recorded in a 16-case pool. `run.ownerPid` is written after the traps
  # are installed (`tools/loop/run.sh:843-846`, `:853-854`) and the child writes its pid inside its own action, before
  # it blocks on the fifo (`tools/loop/tests/fixtures/pi:106`, `:114-118`), so both facts read here are stages.
  assert_eq "" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the item has not answered when the HUP is sent"
  # …and so is the disposition `run_loop_resetting_hup` staged (issue #978): a run whose shell inherited `SIGHUP`
  # ignored cannot trap it and would outlive the signal, which is a fact this case names here rather than at its
  # deadline. Linux's `/proc` is the only reader of a process's signal mask, so a host without it skips the assertion
  # instead of guessing.
  if [ -r "/proc/$owner/status" ]; then
    sigign=""
    while IFS= read -r line; do
      case "$line" in SigIgn:*) sigign="${line#SigIgn:}"; sigign="${sigign//[[:space:]]/}" ;; esac
    done < "/proc/$owner/status"
    case "${sigign: -1}" in
      1|3|5|7|9|b|d|f) fail "the run's shell (pid $owner) ignores SIGHUP, so the trap this case sends its signal to cannot be installed in it (issue #978)" ;;
    esac
  fi
  kill -HUP "$owner"
  # The case's own clock, not the suite's (issue #860), under a ceiling that is the pool's width and no duration this
  # host measured (issues #928, #949): a run that does not take the signal leaves this case waiting on a child nothing
  # releases, and the suite answers that only at `LOOP_CASE_MAX_SECONDS` times the pool's width — up to four hours in
  # the pool the race was measured in. The deadline is `stop_wait_deadline`: 30 s for every case the pool starts
  # beside this one, a thirtieth of the slot the suite gives this case, and independent of how slow this host was
  # while the case staged. The wait itself ends on the state the run writes: what this case asserts is that the run
  # recorded its stop and its item's result, so the wait is spent on those and not on a tick count read as a machine's
  # slowness. A run that outlives the deadline is named with what this case read, then released and ended, so nothing
  # of it holds the case's stream when the case answers.
  deadline=$(stop_wait_deadline)
  if ! wait_for_run_stop "$f" "$first" "$deadline"; then
    status="${WAIT_PID_STATUS:-124}"
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "a run that took HUP did not end inside $deadline ticks (30 s for each of the ${LOOP_SELFTEST_WORKERS:-1} case(s) the pool starts beside this one; status $status) — its stop was '${WAIT_STOP_SEEN:-}' and its item '${WAIT_ITEM_SEEN:-}'"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "a run ended by HUP reports the signal it took"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$f")" "SIGHUP" \
    "the run records the signal that ended it as its own stop"
  assert_eq "1" "$(grep -c 'remove-label agent/in-progress' "$GH_STUB_RECORD" || true)" \
    "the interrupted item's in-progress label is removed exactly once"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the interrupted item is recorded blocked"
  # The child is checked while it is still blocked on the fifo, the way `run#interruptedRunEndsTheChildItStarted` does:
  # a trap that leaked the child would pass every assertion above.
  for i in $(seq 1 50); do kill -0 "$child" 2>/dev/null || break; sleep 0.1; done
  alive=0
  kill -0 "$child" 2>/dev/null && alive=1
  if [ "$alive" -eq 1 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    kill -9 "$child" 2>/dev/null
  fi
  exec 8>&-
  [ "$alive" -eq 0 ] || fail "the run HUP ended but the child it started (pid $child) is still running — the trap must end it"
  [ ! -d "$p/.pi/issue-loop/lock" ] || fail "the lock was left behind by the run HUP ended"
}

# The measured red of issue #860, staged on purpose: the signal the case sends reaches no process, so the run goes on
# and a case that waits on it with no clock of its own waits for the suite's bound (minutes times the pool's width).
# A case that bounds its own wait answers here, naming what it read, and leaves nothing holding its stream.
case_run_aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner gone ended stop_seen item_seen
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/wait.fifo"; mkfifo "$block"
  ( export PI_STUB_WAIT="$block"
    run_loop "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p")
  owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  # A pid no signal can reach: the process is started and reaped first, so the HUP below is the signal the run never
  # takes — the outcome the case's own wait has to answer instead of the suite's bound.
  ( exit 0 ) & gone=$!
  wait "$gone" 2>/dev/null
  kill -HUP "$gone" 2>/dev/null || true
  wait_for_pid_end "$first" 30 || true
  status="${WAIT_PID_STATUS:-}"
  # What the run recorded is read *before* anything this case does to it, so the failure below names the state the
  # bound was taken on and not the state the case's own cleanup wrote.
  stop_seen=$(jq -r '.run.stop.reason? // ""' "$f" 2>/dev/null)
  item_seen=$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)
  if [ "$status" != 124 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "the case's own wait answered '$status' for a run the HUP never reached (pid $first, stop '$stop_seen', item '$item_seen') — expected the bound's 124 inside its own ticks"
  fi
  assert_eq "124" "$status" "a run the HUP never reached outlives the case's own ticks"
  # Nothing ended the run while the case waited, which is what makes this the run that never took the signal rather
  # than one that took it and ended: the record the HUP case reads is still empty.
  assert_eq "" "$stop_seen" "the run the case waited on took no signal"
  # …and the case ends what it held: the child is released, the run is told to end, and its own wait reaps it — so no
  # process of it is left holding the case's stream when the case answers. The signal is sent here and the end waited
  # for under the same clock the case's own wait uses (issue #949): the `TERM`→`KILL` grace inside `loop_end_pid` is
  # 2 s, and a host carrying a sixteen-case pool spends longer than that ending the child it started and writing the
  # item, so a run killed at that grace records no stop and no result — measured 2026-11-17, 14 of 16 concurrent runs
  # of this case failed on the empty item below. The bounded kill stays as the last resort for a run that ignores the
  # signal altogether.
  printf 'go\n' >&8 2>/dev/null || true
  kill -s TERM "$owner" 2>/dev/null || true
  ended=0
  if wait_for_run_stop "$f" "$first" "$(stop_wait_deadline)"; then
    ended=1
  else
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 100 && ended=1
  fi
  exec 8>&-
  [ "$ended" -eq 1 ] || { kill -9 "$first" 2>/dev/null; fail "the run did not end after its child was released and it was told to"; }
  # …and it ended through its own trap, which is the path that ends the child it started (`run.sh`'s `on_exit`), so the
  # process the case waited on is not the only one that ended.
  assert_eq "blocked" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the run recorded the item its signal interrupted"
}

# The wait a signalled run's case is answered with is decided by the state that run writes, under a ceiling that is
# the pool's width (issues #928, #949). The ceiling it replaces was a fixed 30 s — a statement about the *run*, thirty
# times the 1 s grace its trap gives its child, spent as one about the machine — and #928 replaced it with ten times
# the staging the case itself measured, which a loaded host had already stretched and which then ran out anyway: 1 020
# ticks allowed, the stop and the item still empty (`.pi/issue-loop/base-red.log:1029`). Held still here, in four
# parts: the ceiling, which is 30 s for every case the pool starts beside this one, is no function of any duration
# this host measured, and stays inside the case's own bound; a run that recorded its stop and its item's result and
# ended, answered with the status it took as soon as the state carries them; a run that ended without recording them,
# answered with what it did record so the caller's own assertion names the hole instead of this wait's deadline; and a
# run that wrote both and stood, which is the reading the loaded host gave — reported as "recorded and did not end"
# after the tail grace, which is the one thing no tick count could tell from a trap that never ran.
case_run_theStopWaitIsDecidedByTheStateTheRunWrites() {
  # files: tools/loop/tests/loop-cases.sh
  local d f pid status started elapsed slot
  d=$(scratch); f="$d/run.json"
  # The ceiling: the figure a quiet host needs, one per case the pool starts beside this one, and no argument through
  # which a duration this host measured could reach it (issue #949). The 16-slot figure is what #928's 120 s cap made
  # impossible, and that capped figure is the one that ran out.
  assert_eq "300" "$( unset LOOP_SELFTEST_WORKERS; stop_wait_deadline )" \
    "a case outside a pool keeps the 30 s a quiet host needs"
  assert_eq "300" "$( export LOOP_SELFTEST_WORKERS=0; stop_wait_deadline )" \
    "…and so does a pool reported as zero, which is a suite that cannot answer the question"
  assert_eq "1200" "$( export LOOP_SELFTEST_WORKERS=4; stop_wait_deadline )" \
    "a pool of four allows 30 s per slot, in the ticks the wait sleeps in"
  assert_eq "4800" "$( export LOOP_SELFTEST_WORKERS=16; stop_wait_deadline )" \
    "a pool of sixteen allows sixteen of them — the 120 s cap #928 priced is gone, because it is the figure that ran out"
  # …and the ceiling stays inside the slot the suite gives the case, which is why it may scale and need no cap: the
  # suite bounds one case at `LOOP_CASE_MAX_SECONDS` (default 900) seconds per pool slot.
  slot=$(loop_conf_value LOOP_CASE_MAX_SECONDS)
  case "$slot" in ''|*[!0-9]*|0) slot=900 ;; esac
  [ $(( $(stop_wait_deadline) / 10 )) -lt "$(( slot * ${LOOP_SELFTEST_WORKERS:-1} ))" ] \
    || fail "the wait's ceiling is $(($(stop_wait_deadline) / 10)) s, which is not inside the $((slot * ${LOOP_SELFTEST_WORKERS:-1})) s slot the suite gives a case in a pool of ${LOOP_SELFTEST_WORKERS:-1}"

  # A run that records both facts and ends: the wait answers as soon as it has read them, with the status the run took,
  # so the assertions the caller makes read a state that is complete because the run wrote it and not because the
  # deadline arrived.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 0.3; exit 129 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 300; then
    fail "a run that recorded its stop and its item's result and ended did not answer the wait (status $WAIT_PID_STATUS)"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "the wait answers with the status the run ended with"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and names the stop it read off the state"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…and the item's result it read beside it"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that was already ending held the wait ${elapsed} ms — the state decides it, not the deadline"

  # A run that ended without recording either fact: the wait answers with what it read at once, so the caller's own
  # assertion names the hole and the case does not spend its deadline on a process that is gone.
  printf '{}\n' > "$f"
  ( exit 7 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 1200; then
    fail "a run that ended without recording its stop was waited on to the deadline (status $WAIT_PID_STATUS) — the caller's assertion names that hole, not this wait"
  fi
  assert_eq "7" "$WAIT_PID_STATUS" "the wait answers with the status a run that recorded nothing ended with"
  assert_eq "" "$WAIT_STOP_SEEN" "and names the empty state it read rather than a stop the run did not record"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that had already ended held the wait ${elapsed} ms of its deadline"

  # The reading the loaded host gave: the run recorded its stop and its item's result and was still standing. The wait
  # must answer 124 — nothing was left for it to wait for but the run's end — with the state it read, which is what
  # tells this apart from a trap that never wrote anything.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 30; exit 129 ) &
  pid=$!; started=$(now_ms)
  if wait_for_run_stop "$f" "$pid" 20; then
    kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
    fail "a run that recorded its stop and stood was reported as ended"
  fi
  assert_eq "124" "$WAIT_PID_STATUS" "a run still standing after the tail grace is the deadline's"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and the state the deadline names holds the stop the run did record"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…beside the item's result, so 'recorded and did not end' is the reading it gives"
  elapsed=$(( $(now_ms) - started ))
  kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  [ "$elapsed" -lt 10000 ] || fail "a run that had recorded everything it asserts held the wait ${elapsed} ms — the tail grace is what it spends, not the deadline"
}








# ------------------------------------------------------- cases: the driver's own Java core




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



# One value of the profile the engine under test carries. A case that asked the gate with a profile of its own
# could not catch a wrong pattern, and the mutation harness points `LOOP_ENGINE` at a mutated copy of the engine.
profile_value() { # <key>
  ( . "$LOOP_ENGINE/loop.conf"; eval "printf '%s' \"\${$1:-}\"" )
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



















# ------------------------------------------------------- cases: one suite per repository






# ------------------------------------------------------- cases: the pool of cases (issue #260)









# ── one call answers a tree question (issue #687) ────────────────────────────────────────────────────────────────
# 9 338 of the archive's 16 987 `ctx_shell` calls (55 %) carry a search or read verb, at a p50 of 52 per item, and they
# chain: `grep -> grep` 1 017x in 132 items, `grep -> read` 508x, `grep -> sed` 385x (`python3 tools/loop-spend.py`).
# Neither half of the cure is prose — the tool a question needs is `tools/look.sh` for the whole tree at once, and the
# policy that sends a child there is `tools/pi-shell-refusal.mjs`, loaded by the adapter every child is started
# through. These cases are the two halves' own rules: that one call covers the worktree and the submodule and stays
# inside the bound, and that a shell tree search is refused while a range read and a stream filter are not.








# --------------------------------------------------------------------------- the gate log's attribution (issue #689)
# Reading a red gate log is what an item keeps paying for after its first gate call (#682 47+30 of 186 shell calls,
# #50 24+25 of 234), so the failing case's mechanical facts come from one command over a log the script does not own.
# Every case below builds its log as a fixture: no gate log from a real run is copied into the repository, and the
# shape is the one `tools/loop/gate.sh` writes and the suites themselves print.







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


















# The child's bound was a clock and nothing else (issue #686): over this project's archive the 35 items at ≥250 turns
# held 878 of 1 982 Mtok — 44 % of everything the archive spent — and every one of them was ended only after 45 min,
# or not at all. The bound is the recorded per-role `LOOP_CHILD_TURNS_MAX_<ROLE>` (here the worker's), counted from the
# turns that child added to the item's own event stream (`items/<n>/events.jsonl`, one `turn_end` per turn) where the
# wall clock is already enforced. This case does not wait
# for the bound: the child appends a fixture stream of three turns and then blocks, and the recorded value is 3, so a
# tree that reads neither the key nor the stream leaves the run waiting until the case's own bound ends it. The item
# is recorded `cut`, not `blocked` (issue #790): the bound is the run's own and ends a phase, not the item.
case_run_childPastItsTurnBoundIsCut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the worker's own turn one: a
  # case that shortened both would pass on a tree that ended the child for time and never counted a turn.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" || fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not shorten the worker's turn bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own stream, in the shape the adapter keeps: one `turn_end` line per turn, appended to the item's
  # event file the run exported. The stub prints `PI_STUB_EVENTS` only after it has been released, so a stream that
  # has to exist *while* the child runs is written by its action — the same file, the same lines.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: without the turn bound the run is still waiting on it long
  # after the case's own bound, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life, so a child that is released never blocks and never
  # finds a writer behind it. 60 s is the case's own margin on a host that need not be free (issue #308).
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:3" "the run's header names the worker's turn bound it enforces"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the turn bound ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_WORKER for the worker role)" \
    "the transcript says which bound ended the child, in the child's own words"
  assert_contains "$(cat "$report")" "after 3 turn(s)" "and the count it reached, read from the child's own stream"
  assert_not_contains "$(cat "$report")" "the child exceeded" \
    "the wall clock took no part in it — the recorded one still had 45 min to run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "cut" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "and its verdict is the cut too, which is what the run's own report counts"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "turn bound of 3 turns" \
    "and the reason on the item carries the count, not only the exit status"
  # …and the cut says *why* it is no question (issues #786, #790): the mechanism is `bound`, so `next` never reads it
  # as a refusal, no decision label is written for it, and the record itself says what became of the attempt.
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "the cut records the run's own bound as its mechanism"
  # A worker of the item's own ended at the turn bound its role records is the item's size rather than a phase left
  # mid-flight (issue #1039): the note says the item is held, and the hold is the shaping verdict's, not a retry-or-
  # abandon question — so the next run does not start it from the base and spend the same bound again.
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "held as too-wide" \
    "and says the item is held for a person to reshape, not left for the next run"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for an item the run's own bound ended"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label agent/needs-shaping" \
    "the shaping label is written in place of a decision, because the finding is the item's size"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "and the one comment is the hold's own statement, not the retry-or-abandon question"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
  # The report reads the item off its result alone (issue #790): it is on the run's own bound line and not in the
  # block tally, so no later reader needs the mechanism's vocabulary to tell work from a refusal.
  out=$(run_report "$p")
  assert_contains "$out" "blocked 0 · cut 1" "the report counts the item as a cut and not as a block"
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "and names it on the line the run's own bound owns"
  return 0
}

# The checks a child runs by hand are the gate's own work, and nothing bounded them (issue #882): `LOOP_GATE_RUNS_MAX`
# refuses a second full run through `tools/loop/gate.sh`, while the same work started outside it was priced only after
# the child had ended, as `metrics.gateRepeat` (issue #857) — 226 such calls held 1.3 h of the 3.1 h gate bucket of the
# run started 2026-11-13T05:47:11Z. The bound is the recorded `LOOP_CHILD_CHECKS_MAX`, counted while the child runs from
# the lines its stream gains, by the rule the report already classifies with: a call that **runs** one of the programs
# the gate's own checks start, less the gate's own run. The child here appends four `turn_end` lines and then blocks —
# two that name the gate's file and run nothing, two that start programs the gate's map names — with the recorded value
# at 2. A tree that counts nothing waits on that child for ever; a tree that counts every call names more than the two
# checks it counted in the line it writes.
case_run_childPastItsCheckBoundIsCut() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/pi tools/loop/tests/loop-mutations.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock and the worker's turn bound keep their recorded defaults, so the only bound this case can reach is
  # the check one: a case that shortened them too would pass on a tree that ended the child for time or for turns.
  sed -e 's/^LOOP_CHILD_CHECKS_MAX=.*/LOOP_CHILD_CHECKS_MAX=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small check bound"
  grep -qx 'LOOP_CHILD_CHECKS_MAX=2' "$conf" ||
    fail "this case could not shorten the child's check bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The calls, in the shape the adapter keeps them: a `toolCall` block inside the turn it was made in, with the command
  # it ran. `sed -n 1,60p tools/loop/gate.sh` and `git show HEAD:tools/loop/gate.sh` read the gate's file and start
  # nothing; the two after them run a program the gate's own map names, each narrowed to one case — the suite run by
  # hand spends no check of this bound (issue #937), so a tree that counted it would read three where these two stand.
  fixture="$d/events.jsonl"
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"m1","name":"bash","arguments":{"command":"sed -n 1,60p tools/loop/gate.sh"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"m2","name":"bash","arguments":{"command":"git show HEAD:tools/loop/gate.sh"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case run#childStartsInTheProjectRoot"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c2","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach"}}]}}' \
    > "$fixture"
  action="$d/check-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: without the check bound the run is still waiting on it long
  # after the case's own bound, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life, so a child that is released never blocks and never finds
  # a writer behind it. 60 s is the case's own margin on a host that need not be free (issue #308).
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had run 2 checks past a recorded bound of 2"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-checks-max=2" "the run's header names the check bound it enforces"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the check bound ended"
  assert_contains "$(cat "$report")" "check bound of 2 checks (LOOP_CHILD_CHECKS_MAX)" \
    "the transcript names the bound that ended it"
  assert_contains "$(cat "$report")" "after 2 check(s)" \
    "and counts the two checks the child ran, not the two calls that only read the gate's file"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the bound that ended it is kept beside the result"
  return 0
}

# A programme the gate's map names, run **whole**, is the gate's own work and not one of the child's checks (issue
# #937). The run started 2026-11-18T22:18:25Z ended 4 of its 11 items at `LOOP_CHILD_CHECKS_MAX=40` — #964 after 64
# checks, #902 after 53, #900 on check 40 — while the children ran 253 checks themselves, 1.9 h of the run's 9.6 h of
# item wall, and the item gate that followed each of the four passed on the tree the bound had left
# (`items/{964,900,902,894}/cut-gate.log`): the bound cut finished work, and what it priced at a focused case's price
# was the suite the gate runs again right after the child. `child_check_calls` counts the calls that **run** a
# programme the map lists, less the gate's own run; this case pins the other half of that rule — a call narrowed to a
# case is a check, and a call that narrows nothing runs the gate's work.
case_run_aChildCheckSkipsTheGatesOwnSuite() {
  # files: tools/loop/ tools/loop/loop.conf
  local d f got
  d=$(scratch)
  f="$d/events.jsonl"
  # The forms a child writes: the suite its delta owes, the mutation check it runs after a fix, the build's own test
  # task, and one of them chained behind a `date` as the prompts' recipes write it. None of the four narrows the
  # programme, so every one of them is the gate's work under another name.
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --from-git main"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s2","name":"bash","arguments":{"command":"bash tools/loop/tests/loop-mutations.sh --check"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s3","name":"bash","arguments":{"command":"./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s4","name":"bash","arguments":{"command":"date -u +%Y-%m-%dT%H:%M:%SZ && bash tools/loop/tests/loop-selftest.sh --from-git main"}}]}}' \
    > "$f"
  got=$(child_check_calls "$f" 0)
  assert_eq "0 4" "$got" \
    "a child that ran the gate's whole suite by hand spends no check of the bound (issue #937): it read '$got'"
  # …and the second reading over the same lines, so the case is about the rule and not about one pass over the file.
  got=$(child_check_calls "$f" 4)
  assert_eq "0 4" "$got" "and a stream whose lines were already read adds none of them again: it read '$got'"
  return 0
}

# The half the exclusion must not take with it (issue #937): a call narrowed to one case is the focused iteration
# `guidelines/BuildGate.md` §2a hands a child, it is what the check bound exists to price, and it is still counted.
# A rule that excluded every call to a programme the map lists would read zero here, and the end-at-the-bound arm
# keeps its own case (`run#childPastItsCheckBoundIsCut`).
case_run_aFocusedCaseIsStillAChildCheck() {
  # files: tools/loop/ tools/loop/loop.conf
  local d f got
  d=$(scratch)
  f="$d/events.jsonl"
  # The two shapes §2a hands a child: one case of the loop's suite (`--case`), and one Gradle test class
  # (`--tests`). Both narrow the programme, so both stay checks.
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"f1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case run#childStartsInTheProjectRoot"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"f2","name":"bash","arguments":{"command":"./gradlew test --tests net.example.Foo"}}]}}' \
    > "$f"
  got=$(child_check_calls "$f" 0)
  assert_eq "2 2" "$got" \
    "a child's focused cases are still the checks its bound counts (issue #937): it read '$got'"
  return 0
}

# A rotated stream must keep counting (issue #802): the adapter drops the oldest half of the lines and records how
# many turns went with them, and a turn bound that read only the lines still present would fall back to zero every
# time the writer rotated — the child that had already spent its turns would run on. The stream here holds one
# `turn_end` line and a record that says two were dropped: a bound of three is reached, and on the tree before the
# fix the run waits on a child that has taken one turn for ever.
case_run_aRotatedStreamStillCountsTheTurnsItDropped() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not shorten the worker's turn bound"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  printf '%s\n' '{"type":"stream_rotation","dropped_lines":12,"dropped_bytes":1200,"dropped_turn_ends":2,"at":"2026-01-01T00:00:00Z"}' > "$fixture"
  printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"}}' >> "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting on a child whose stream records 2 dropped turns and holds 1, past a bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the turn bound ended"
  assert_contains "$(cat "$report")" "after 3 turn(s)" \
    "the count the bound reached includes the turns the rotated stream no longer holds"
  assert_contains "$(cat "$report")" "turn bound of 3 turns" "and the transcript names the bound it reached"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the bound that ended it is kept beside the result"
  return 0
}

# The recorded `0` is the switch (issue #686): a project whose children should be bounded by their clock alone — or
# one whose agent writes no event stream at all — records that role's key as `0`, as the memory floor's `0` disables
# the floor and the token warning's `0` records no band. The child here takes three turns and then outlives the
# two-second wall clock this case records, so which bound ended it is readable in the transcript: the clock's, never
# a turn bound that is off.
case_run_theRecordedZeroKeepsTheTurnBoundOff() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=0/' "$conf" > "$conf.zero" || fail "could not record the turn bound off"
  mv "$conf.zero" "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=0' "$conf" || fail "this case could not record the worker's turn bound off in loop.conf"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The same fixture stream the bound-on case appends, written by the child's action so the run can see it while the
  # child still runs: with the bound off it must change nothing about how the child ends.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
sleep 5
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:0" "the run's header says the worker's turn bound is off"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the wall clock ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "with the bound off, the recorded wall clock is the one that ends the child"
  assert_not_contains "$(cat "$report")" "turn bound" "and no turn bound is named in its transcript"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "the item is recorded cut: the clock that ended it is the run's bound, not a finding about the item"
  return 0
}

# The turn bound was the **item's**, one pot every child of the item spent from, so it decided which phase was
# discarded and the last phase inherited the remainder (issue #784): measured 2026-11-05, #780 spent 80/34/42/41
# turns on its worker, its round before the gate, its gate and its tail and ended the round-1 reviewer at 53 of the
# same 250, and #767 gave its round-2 worker three. Each child is bounded by its own role's key now, and the item's
# old pot is not read at all — this case records one small enough to end the reviewer before its first turn and
# asserts the reviewer instead reaches its own bound of eight turns while the worker keeps the twenty its role
# records. A tree that still reads the item's pot ends the reviewer at the item's bound and says so.
#
# It is also where the header is read against the keys, all six of them (issue #842): the rework round has a key of its
# own and the header listed five roles, so a run could be ended at a bound its own header never printed. The whole
# `child-turns-max=` string is asserted, which is why this case fails when a role is dropped from that loop as well as
# when a figure moves.
case_run_eachChildIsBoundedByItsOwnRolesTurns() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo worker_fixture reviewer_fixture extra action pid i status out state reviewer_report worker_report shipped
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  # The keys are appended rather than edited in place: a tree that does not know them yet must still read the item
  # pot below, which is the only bound it has, and the case then fails on the reviewer's transcript instead of on a
  # `sed` that found no line to rewrite.
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=20\n'
    printf 'LOOP_CHILD_TURNS_MAX_REVIEWER=8\n'
    printf 'LOOP_ITEM_TURNS_MAX=10\n'
  } >> "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=8' "$conf" || fail "this case could not record the reviewer's turn bound"
  # The worker takes ten turns — the whole of the item pot this case records — and returns; the reviewer takes its
  # eight and then waits, so the run has to end it at its own bound rather than before it can start.
  worker_fixture="$d/worker-events.jsonl"
  for i in $(seq 1 10); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$worker_fixture"
  reviewer_fixture="$d/reviewer-events.jsonl"
  for i in $(seq 1 8); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$reviewer_fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turns.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  worker-prompt.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$worker_fixture" >> "\$ev"
    ;;
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$reviewer_fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
 esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 8 turns past a recorded bound of 8"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the role's turn bound ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:20" "the header names the worker's own bound"
  assert_contains "$out" ",reviewer:8," "and the reviewer's beside it"
  # Every role the header can name, in the order `agent-roles=` uses, as one string: the rework round's own key is the
  # sixth role and its 150 is one of the two of the six that is not a p95 — the reviewer's 81 is a median since issue
  # #1085 (issue #842) — so a key recorded there and a header printing five roles is the disagreement this assertion
  # exists to catch.
  assert_contains "$out" \
    'child-turns-max=worker:20,worker-gate:100,worker-tail:65,worker-rework:150,reviewer:8,reviewer-pre-gate:110' \
    "and every role's figure in that order, the rework round's 150 among the six the project records (issue #842)"
  # …and the six figures a run reads out of the **shipped** configuration, this case's copy standing at its own 20 and
  # 8 above: "the other five unchanged" was otherwise a reading rather than an assertion (issue #842, the correction
  # round), so the shipped file's own numbers are quoted here in the order the header prints them.
  shipped=$(for key in WORKER WORKER_GATE WORKER_TAIL WORKER_REWORK REVIEWER REVIEWER_PRE_GATE; do
    sed -n "s/^LOOP_CHILD_TURNS_MAX_${key}=//p" "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | head -1
  done | paste -sd, -)
  assert_eq "200,100,65,150,81,110" "$shipped" \
    "the six turn bounds the shipped loop.conf records: worker, worker-gate, worker-tail, worker-rework, reviewer, reviewer-pre-gate"
  worker_report="$p/.pi/issue-loop/items/21/worker-report.md"
  reviewer_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$worker_report" ] || fail "the worker kept no transcript"
  [ -f "$reviewer_report" ] || fail "the round the turn bound ended kept no transcript"
  assert_not_contains "$(cat "$worker_report")" "LOOP-TIMEOUT" \
    "the ten turns the worker spent are its own bound's business, not the item's"
  assert_contains "$(cat "$reviewer_report")" \
    "the child reached the recorded turn bound of 8 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role)" \
    "and the reviewer is ended by its own bound, not by the pot the worker had already spent"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its round is recorded as cut, not as a refusal no reviewer made"
  # …and the round the bound ended is restarted once in this run (issue #918), so the stub ends every reviewer
  # prompt at the same bound: a second bound is what makes the item's cut, and the restart is the round's own fact.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-restart.md" ] ||
    fail "the round the bound ended was not restarted in this run"
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" "round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=8" \
    "and the record names the round the bound ended, the figure it reached and the file it had written"
  return 0
}

# A role whose key is `0` runs unbounded (issue #784), and the item's total is still counted and reported: the bound
# is the phase's, so switching one phase's off must not switch another's on, and the item's total is what the
# report's `calls:` line reads (`metrics.calls`, `metrics.turns`) and what `LOOP_ITEM_TOKENS_WARN` bands — a
# warning's business, not a stop's. This case records the worker's key as `0` beside an item pot of one turn, which
# the tree before this change reads and this one does not: the child takes its three turns, the item closes, and the
# state and the report carry the total of three.
case_run_aRoleWithNoRecordedTurnBoundRunsUnbounded() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status state report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=0\n'
    printf 'LOOP_ITEM_TURNS_MAX=1\n'
  } >> "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=0' "$conf" || fail "this case could not record the worker's turn bound off"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  # The worker's own action, appended to the stub's own: the tree the stub leaves is what the item's verdict is read
  # from, so a case that *replaced* the stub's action would block the item for a tree nothing had changed. Only the
  # worker appends turns — the item's tail child is a role of its own and pays none.
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  worker-prompt.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child no bound ends is not a failed run"
  assert_contains "$out" "child-turns-max=worker:0" "the run's header says the worker's bound is off"
  state=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of its child"
  assert_not_contains "$(cat "$report")" "turn bound" "no turn bound ended the child"
  assert_eq "3" "$(jq -r '.items[0].metrics.turns' "$state")" \
    "the item's total is still counted over its children"
  assert_eq "0" "$(jq -r '.items[0].metrics.calls' "$state")" "beside the calls it was made of"
  assert_contains "$out" "0 calls per turn (0 calls / 3 turns)" "and the report names the total it read"
  return 0
}
# A turn is not a unit of cost (issue #760): every turn re-reads the whole conversation, so the same turn count
# costs 40 k or 240 k depending on how far the context has grown, and the turn bound above therefore fires at a
# price it cannot see. Over this project's 300 recorded items (`.pi/issue-loop/run.json` and `runs/*.json`,
# 2026-11-05, `jq -r '.items[]?.metrics.context'` over both and one `sort -n | awk`): the largest context per item
# is p50 107 669, p75 143 124, p90 174 984, p95 191 815, maximum 244 764 — a child at 200 000 pays 1.86x the
# archive's median turn for every turn it still takes. The bound is the recorded `LOOP_ITEM_CONTEXT_MAX`, read from
# the usage records the child's own stream carries, in the same whole second as the wall clock. This case does not
# wait for it: the child appends a fixture stream whose context grows past the recorded value and then blocks, so a
# tree that reads neither the key nor the stream leaves the run waiting until the case's own bound ends it.
case_run_childPastItsContextBoundIsCut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the context one. Both values
  # are written into the copied profile rather than shortened from it, exactly as the turn bound's own case records
  # its `3`: the recorded policy is `loop.conf`'s, and the case asserts the engine enforces what the profile says.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own stream, in the shape the adapter keeps: one usage record per streamed update and one `turn_end`
  # per turn, with one turn carrying the usage on its own `turn_end` so both shapes the bound reads are exercised.
  # The context grows 120 000 → 155 000 → 210 000, so the checkpoint and the bound are both crossed while the child
  # still runs.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":120000,"output":10,"cacheRead":0,"cacheWrite":0}}
{"type":"message_update","usage":{"input":135000,"output":10,"cacheRead":20000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
JSON
  action="$d/context-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
# …and work in the tree, because a child that left nothing leaves a patch with no hunk in it and nothing to continue
printf 'the work the bound ended\n' > demo-fix.txt
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: without the context bound the run is still waiting on it
  # long after the case's own bound, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life, so a child that is released never blocks and never
  # finds a writer behind it. 60 s is the case's own margin on a host that need not be free (issue #308).
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child whose context had grown to 210 000 tokens past a recorded bound of 200 000"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "item-context-max=200000" "the run's header names the context bound it enforces"
  assert_contains "$out" "LOOP-CONTEXT:" "and the checkpoint the run can take for free is taken once"
  assert_contains "$out" "LOOP_ITEM_CONTEXT_WARN records 90000" "naming the recorded checkpoint, not a number of its own"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the context bound ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded context bound of 200000 tokens" \
    "the transcript says which bound ended the child, in the child's own words"
  assert_contains "$(cat "$report")" "at 210000 tokens" "and the reading it reached, from the child's own stream"
  assert_not_contains "$(cat "$report")" "the child exceeded" \
    "the wall clock took no part in it — the recorded one still had 45 min to run"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "two children the context ceiling ended are the item's shape: it is skipped, not blocked, and not left as a cut the\n    next run re-enters at full size (issue #956)"
  assert_eq "too-wide" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "with the shaping verdict the profile names, which is what the run's own report counts"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$(state_file "$p")")" \
    "and no bound rides beside it: the ceiling measured the item's size, not a phase the next run resumes"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "context bound of 200000 tokens" \
    "while the reason on the item carries the reading, not only the exit status"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
  # …and the item was **continued** by the run that cut it before it was left (issue #851): the patch the first child's
  # work was kept in is applied by the same run, onto the same branch, and one more child reads it. That child is held
  # on the same fifo and its own stream crosses the same ceiling, so it is ended there too — and the ceiling is what the
  # last three assertions are about: exactly one continuation, and the item stops on its shape instead of becoming a
  # loop that never ends it (issue #956).
  log=$(cat "$PI_STUB_LOG")
  # …and the case holds the merged rule: the chain is bounded by `LOOP_ITEM_CONTINUATIONS_MAX` (issue #1022) and a
  # continuation ended at a ceiling **stops** it (issue #956), because the ceiling has already measured the item's
  # shape. A third child would spend the item's per-turn cost to learn what the first two said, so exactly one
  # continuation runs here — its stream crosses the same ceiling on its own, which is what makes the second reading
  # the item's size rather than another cut for the next run.
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "the chain stops on a continuation the ceiling ended, so no third child starts: $out"
  assert_eq "2" "$(grep -cE '^prompt: worker-(prompt|prompt-continuation)\.md$' <<<"$log" || true)" \
    "and the item is two children, which is the shape it was measured in"
  [ -f "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md" ] ||
    fail "the run started a continuation without rendering its prompt"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-continuation-report.md")" \
    "the recorded context bound of 200000 tokens" \
    "the continuation is bounded the same way, and its own transcript says which bound ended it"
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$(state_file "$p")")" \
    "the work the cut child left was applied in the run that cut it, not handed to the next one as a patch: $out"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "does not fit one child's context" \
    "and the note says what a second ceiling is a reading of, so a reader is not told the next run is the one that resumes it"
  return 0
}

# The other half of the same rule (issue #851): the continuation is not a bookkeeping line, it is a child that reads the
# work the bound ended and whose answer decides the item. The run of 2026-11-11T11:37:08Z cut #847 at 200 174 tokens and
# #839 at 200 869, kept 1 010 460 B and 1 323 610 B of their work in their own patches, closed neither, and stopped 435
# min before its deadline with both patches in hand — and the next run applied neither (2 of 2, the base had moved). A
# child that is continued in the run that cut it is a phase of that run; the same patch one run later is a coin toss.
case_run_aContextCutWorkerIsContinuedByItsOwnRun() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # The first worker leaves real work in the tree and its own stream crosses the bound while the case holds it; the
  # continuation is released by the case and answers with a report **of its own**, which is what makes the assertion
  # about the item's result a claim about whose answer was read. No third child can follow: there is no fixture for it,
  # and the ceiling the case above pins would have to be gone first.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the tree the bound left holds the change, and what it still owes is a diagnosis only a person can make' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the fix the bound ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    # What the continuation starts on: the work the killed child left, put back onto the branch's HEAD by the run, and
    # nothing committed — the two facts a continuation that only re-ran the first prompt could not show.
    { git rev-parse HEAD; git status --porcelain -uall; } > "$d/continuation-tree.txt" 2>&1
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run cut the worker at the context bound and started no continuation from the work it kept: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that continued the item is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "exactly one continuation child is started for the item: $out"
  assert_contains "$out" "continuing #21 from the work its ended worker left" \
    "and the run says on its own output that it continued the item rather than handing it forward"
  [ -f "$d/continuation-tree.txt" ] || fail "the continuation never ran its own action"
  assert_contains "$(cat "$d/continuation-tree.txt")" "demo-fix.txt" \
    "the continuation starts on the work the cut child left, applied by the run that cut it"
  assert_contains "$(cat "$d/continuation-tree.txt")" "openspec/changes/archive/2026-01-01-fix-demo/proposal.md" \
    "and on the change it had archived, not on a tree the run reset and forgot to reapply"
  f=$(state_file "$p")
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "the resume is recorded as applied, which is what the item's note is read from"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-continuation")] | length' "$f")" \
    "the state carries the continuation as its own step, so a reader tells it from a rework"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the bound that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "so the item is not recorded as the cut the first child reached"
  assert_contains "$(jq -r '.items[0].note' "$f")" "continued the item in the run that cut it" \
    "and its note says the same, so the record and the report agree about who resumed the phase"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a skipped item"
  return 0
}

# A continuation the same ceiling ended is the item's shape and not a second cut (issue #956). The run of
# 2026-11-17T10:58Z → 16:25Z continued four items from a killed run's kept patch (#917, #950, #894, #911) and paid
# 78.7 Mtok of its 120.3 Mtok for none of them: each of the four reached a reading of 142 576–143 943 against the
# recorded 143 124, the guards recorded `blocked` with `bound` beside it, and the next run picked the same item up at
# full size. Two children the ceiling ended have measured the item's *size*, not a phase's progress, so the run stops
# it on the shaping verdict `too-wide` — a hold, not a question — and names the ceiling and the phases that child
# listed, which is what a person reshapes the item from.
case_run_aContinuationEndedOnTheSameCeilingStopsTooWide() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo first_fixture second_fixture action pid i status out f log note report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=143124\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # The first worker stops at the checkpoint (150 000, above the recorded 143 124 and below the 200 000 stop) and
  # leaves work, which is what starts the continuation; the continuation then crosses the stop itself (210 000).
  # That is the shape the item is about: one item, measured twice at the reading a child may hold.
  first_fixture="$d/first.jsonl"
  cat > "$first_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  second_fixture="$d/second.jsonl"
  cat > "$second_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":210000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  report="$p/.pi/issue-loop/items/21/worker-continuation-report.md"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$first_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    ;;
  worker-prompt-continuation.md)
    # The phases this child lists, written where a child's own words land (its stdout is the report) and before the
    # crossing that ends it, so what the item's reason names is what that child said.
    printf 'sections 2.2-2.6, 3.x and 4.x do not fit one child\047s context bound\n' >> "$report"
    cat "$second_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'the work the second child left\n' > demo-fix-second.txt
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run cut the worker at the checkpoint and started no continuation from the work it kept: $(cat "$d/out")"
  }
  # The continuation is held on the fifo rather than released: the crossing it wrote is what the run's wait reads, so
  # the ceiling ends it and the item is decided by the run instead of by a report that child would print next.
  for i in $(seq 1 600); do
    [ -n "$(jq -r '.items[0].result // ""' "$(state_file "$p")" 2>/dev/null)" ] && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  f=$(state_file "$p")
  assert_eq "0" "$status" "the run that stopped the item on its own shape is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "2" "$(grep -c '^prompt: ' <<<"$log" || true)" \
    "the item is two children and no third: $out"
  assert_contains "$(cat "$report")" \
    "the child reached the recorded context bound of 200000 tokens (LOOP_ITEM_CONTEXT_MAX) at 210000 tokens" \
    "the continuation's own transcript names the ceiling it reached"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is skipped on its shape, not left as another cut for the next run: $out"
  assert_eq "too-wide" "$(jq -r '.items[0].verdict' "$f")" \
    "with the shaping verdict the profile names, which is the word a person reshapes the item from"
  note=$(jq -r '.items[0].note // ""' "$f")
  assert_contains "$note" "does not fit one child" "the reason says what the second ceiling measured"
  assert_contains "$note" "sections 2.2-2.6, 3.x and 4.x do not fit one child's context bound" \
    "and carries the phases the child itself listed"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "no bound rides beside it, because the verdict is the item's shape and not the clock's cut"
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-shaping" "the item is marked for the shaping inbox"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and held, which is the label a shaping verdict writes"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "while no decision label is written: a hold is not a question"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a held item"
  return 0
}

# The checkpoint the profile records is not only a line (issue #856): the item's first worker is ended there, below
# the stop, and the run continues it exactly as it continues a worker the stop ended (issue #851) — one child, the
# kept work applied onto the branch's HEAD, and a step name that says which reading ended the first session. The
# item's run of 2026-11-11T11:37:08Z cut #847 at 200 174 tokens after 142 turns and #839 at 200 869 after 125 —
# 44.1 % of its 75 442 305 tokens — and both had crossed the recorded 143 124 well before that. This case holds the
# worker below the stop and above the checkpoint, so the split is the only reason the run can continue it.
case_run_aWorkerAtItsCheckpointIsContinuedBeforeTheBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 150 000 is above the recorded checkpoint (90 000) and below the stop (200 000), so the split is the only bound
  # this child can reach: a tree that does not take the checkpoint leaves the run waiting on the stub until the
  # case's own margin ends it, which is what makes this case red on the tree before the fix.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    { git rev-parse HEAD; git status --porcelain -uall; } > "$d/continuation-tree.txt" 2>&1
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run left the worker to the stop and started no continuation at the checkpoint: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is named on the run's own output when it is reached"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT:' <<<"$out" || true)" "and named once, as the checkpoint's own record"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the split"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker the checkpoint ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded context checkpoint of 90000 tokens (LOOP_ITEM_CONTEXT_WARN) at 150000 tokens" \
    "the transcript names the checkpoint and the reading it reached, in the child's own words"
  assert_not_contains "$(cat "$report")" "recorded context bound of" \
    "and names the checkpoint rather than the stop the child never reached"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "exactly one continuation child is started from the work the checkpoint ended: $out"
  [ -f "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md" ] ||
    fail "the run started a checkpoint continuation without rendering its prompt"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  [ -f "$d/continuation-tree.txt" ] || fail "the continuation never ran its own action"
  assert_contains "$(cat "$d/continuation-tree.txt")" "demo-fix.txt" \
    "the continuation starts on the work the split child left, applied by the run that split it"
  f=$(state_file "$p")
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "the kept work was applied in the run that took the checkpoint, not handed to the next run"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "the state carries the checkpoint continuation as its own step, so a reader tells it from a stop's continuation"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-continuation")] | length' "$f")" \
    "and not as the worker-continuation a stop ends"
  assert_contains "$(jq -r '.items[0].note' "$f")" "reached its context checkpoint" \
    "the item's note names the checkpoint the run reached, not the stop it never did"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the checkpoint that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "so the item is not recorded as a cut the worker did not reach"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a skipped item"
  return 0
}

# A continuation is a **new session** on the same tree: not one path the process before it read is in its context, and
# the item's own ledger — the file the adapter writes beside the item's stream, one line per path its children were
# handed — is the only record of them (issue #1084). The skeleton named the tree, the patch and what is still owed, and
# nothing named that file, the report the first process wrote or the notes it left in the scratch directory, so the
# second process re-read what the first one had walked and paid for every path of it again. The path this case asserts
# is the one the adapter exported to the first child (`LOOP_TOOL_RESULT_LEDGER`) and not a spelling typed here, so a
# ledger renamed in the adapter is a red case rather than a prompt naming a file nothing writes.
case_run_theContinuationIsToldWhatItsFirstWorkerRead() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out prompt ledger
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 150 000 is above the recorded checkpoint and below the stop, so the split is the only bound this child can reach
  # and the continuation is the one the run starts from the work it kept.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
# The first child reads nothing and records the ledger the adapter exported to it: that path is the fact the
# continuation's prompt has to name, and this case reads it from the child and not from a spelling of its own.
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf '%s\n' "\${LOOP_TOOL_RESULT_LEDGER:-}" > "$d/first-ledger.txt"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run started no continuation at the checkpoint, so no prompt named anything: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt-continuation.md"
  [ -f "$prompt" ] || fail "the run started a continuation without rendering its prompt"
  ledger=$(cat "$d/first-ledger.txt" 2>/dev/null)
  [ -n "$ledger" ] || fail "the adapter handed the first child no ledger, so this case cannot say what the continuation was owed"
  assert_contains "$ledger" "/items/21/tool-result-ledger.tsv" \
    "the ledger the adapter names for the first child is the item's own, beside its stream"
  assert_contains "$(cat "$prompt")" "$ledger" \
    "the continuation is told the ledger of what the first process read, so it starts from that instead of reading the tree again"
  assert_contains "$(cat "$prompt")" "$p/.pi/issue-loop/items/21/worker-report.md" \
    "and is told where that process's own report stands, which is the half the ledger cannot carry"
  assert_not_contains "$(cat "$prompt")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  return 0
}

# The checkpoint is the split's own reading, not the p75 it was drawn at (issue #1003). A split pays the session's
# baseline a second time and saves only the turns after the crossing, so the reading most items reach is not the
# reading that saves the most: drawn at the p75, the one item in four that reaches it has already paid the expensive
# window before the split, and the split saves only what comes after it. This case pins 90 000 and holds the child at
# 95 000 — between the recorded checkpoint and the old p75 of 143 124 — which is the reading a p75 checkpoint let run
# on to the stop having saved nothing.
case_run_theCheckpointIsTheSplitsOwnReading() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The recorded profile is the one the run reads — no copy carries a shortened value here — because the number this
  # case is about is the one `loop.conf` records, and a case that wrote its own would pin the engine to a reading
  # nobody measured.
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$LOOP_CONF" \
    || fail "loop.conf records no 90000 checkpoint: the split is not drawn where the baseline it pays is outweighed"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$LOOP_CONF" \
    || fail "loop.conf records no 200000 stop beside the checkpoint"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":95000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run left a 95 000-token worker to the stop: the checkpoint it records is not below the window it splits"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is named for a worker between it and the old p75"
  assert_contains "$out" "LOOP_ITEM_CONTEXT_WARN records 90000" "and names the value the profile records, not a number of its own"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker the checkpoint ended"
  assert_contains "$(cat "$report")" "the recorded context checkpoint of 90000 tokens (LOOP_ITEM_CONTEXT_WARN) at 95000 tokens" \
    "the transcript names the reading the checkpoint ended it at"
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the continuation is recorded as the checkpoint's own step"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the checkpoint that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "with exactly one continuation child started from the work it left"
  return 0
}

# …and the other half of #1022's extension, reversed by the measurement of 2026-11-24 (issue #1074): the checkpoint
# bounds the item's **worker**, and the continuation the split hands it to runs on to the stop. A continuation is a fresh session, so it
# pays the baseline again and re-reads the documents the first worker spent its window on — a checkpoint applied to it
# ends it on the reading the split exists to carry over. Measured on the first four items after
# `LOOP_TOOL_RESULT_AGE_TURNS=0`: every worker crossed 90 000 by a few hundred tokens (90 188, 90 147, 90 532, 91 140)
# and each continuation crossed the same value about two minutes later on its own re-reading, so #956 wrote `too-wide`
# for three items whose work was still uncommitted in the tree. The case holds the continuation's own stream above the
# checkpoint and below the stop: a phase test that splits it ends the item at 90 000 as `too-wide`, and the assertions
# below read the item taking its continuation's answer instead.
case_run_aContinuationRunsToTheStop() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$LOOP_CONF" \
    || fail "loop.conf records no 90000 checkpoint: the case's two readings are drawn either side of it"
  # Both children report the same reading: the worker's crossing is the split, and the continuation's is the one this
  # case is about — above the checkpoint and far below the stop of 200 000.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":95000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the continuation read the work the split left, and what the item owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the worker that crossed the checkpoint was not split: no continuation child was started"
  }
  # …and the reading is taken in a whole second of its own: the continuation is held here for two, so the wait has
  # read its crossing before this case releases it.
  sleep 2
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose continuation crossed the checkpoint is not a failed run: $out"
  report="$p/.pi/issue-loop/items/21/worker-continuation-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the continuation the split started"
  assert_not_contains "$(cat "$report")" "the recorded context checkpoint" \
    "the continuation is ended by no checkpoint: it runs on to the stop"
  f=$(state_file "$p")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps its continuation's answer: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and its verdict, which only that report carries — not the too-wide a second checkpoint would write"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the run took the split once: the checkpoint is the worker's"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "with exactly one continuation child started from the work it left"
  return 0
}

# …and the half the ceiling needs (issue #856): a worker that stays below the recorded checkpoint keeps its one
# session. Without this case the split could be made unconditional at every reading and the case above would still
# pass, which is the shape a mutation on the comparison would find.
case_run_aWorkerBelowItsCheckpointIsNotSplit() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: the worker answered below the checkpoint, and what the tree owes is a diagnosis
LOOP-RED-TEST: none — nothing was changed' 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 60 000 is below the recorded checkpoint, and the child is held for three seconds rather than answering at once,
  # so the run takes its whole-second reading and has the 60 000 in hand while the child still runs — a split at any
  # reading would end it here.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":60000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    sleep 3
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1
  status=$?
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose worker stayed below the checkpoint is not a failed run: $out"
  assert_not_contains "$out" "LOOP-CONTEXT:" "no checkpoint line is printed below the recorded 90000"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker that ended by itself"
  assert_not_contains "$(cat "$report")" "LOOP-TIMEOUT" "the child below the checkpoint is ended by nothing but its own answer"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation child is started for a worker that never reached the checkpoint"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the state carries no checkpoint continuation"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps the worker's own answer: $out"
  return 0
}

# …and the split is taken only from a child that has something to continue from (issue #856): a worker that reaches
# the checkpoint having written nothing is not ended there, because the continuation is the kept patch applied onto
# the branch's HEAD and an empty patch is no continuation — ending it would cut the item at 90 000, below the
# recorded stop of 200 000, which is the bound #836 refused to lower. The case holds the child past its crossing, so
# a tree that splits on the reading alone ends it and the assertions read that as the cut it is.
case_run_aWorkerAtTheCheckpointWithNoWorkRunsOn() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: the worker read the item and wrote nothing, and what the tree owes is a diagnosis
LOOP-RED-TEST: none — nothing was changed' 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md) cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}" ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do
    grep -q 'LOOP-CONTEXT:' "$d/out" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose worker left nothing at the checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint was read while the child ran, so the split was a decision and not a missed reading"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT:' <<<"$out" || true)" "and named once"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker that reached the checkpoint with nothing to continue"
  assert_not_contains "$(cat "$report")" "LOOP-TIMEOUT" \
    "a child with nothing to continue is not ended at the checkpoint, so the recorded stop below it still stands"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation child is started from an empty patch"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the state carries no checkpoint continuation"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps the worker's own answer rather than a cut at the checkpoint: $out"
  return 0
}

# A child's bound is decided by a reading of that child's own lines (issue #1010). Every child of an item appends to
# one stream, and the adapter rotates that stream when it passes `LOOP_CHILD_EVENTS_MAX_BYTES` — so the line count a
# child is seeded with can name no line of the file a moment later. Item #1004's gate child was ended 28 s in on
# 201 443 tokens the round before it had read, while its own turns never passed 23 580, and the run's own record of
# that item (`runs/2026-11-21T19:40:37Z.json`, `.items[].metrics.streamRotation.droppedBytes=8230492`) shows the stream
# rotated under the gate child: `child_context`'s reset then read the whole surviving stream as this child's own.
# Staged here: the round before the gate reports 201 443 — past the item's bound, under its own role's 250 000 — the
# gate child's own reading is 150 000, up to the checkpoint and below the stop, and the stream shrinks to its records
# exactly as the rotation leaves it. The gate child must run to its own end, and the run must name 150 000, which is
# the number a tree that re-reads the earlier session cannot print: it ends the child on 201 443 instead.
case_run_aSecondChildIsNotEndedByAnEarlierSession() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf action out f gate_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=143124\nLOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=250000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # …and the round this case stages is the pre-gate one, whose role key is its own and inherits the item's when absent:
  # without this its 201 443 is ended by the item's 200 000 before the gate child is ever started.
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=250000' "$conf" ||
    fail "the round before the gate needs its own stop above the 201443 it reads"
  # The reviewer's own stop has to stand above the item's, or the round this case stages would be ended by its own
  # reading and would never reach the gate child: that arm is the reading role's 250 000, not this case's choice.
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER=250000' "$conf" ||
    fail "this case stages a round above the item's bound, so the reviewer's own stop must stand above it"
  export LOOP_CONF="$conf"
  # The change the gate child is started on: the fixture's worker leaves it, and the change child stops at the diff, so
  # the round before the gate is the child that reads it (`STUB_CHANGE_REPORT`).
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
case "\$1" in
  worker-prompt.md)
    printf '%s\n' '{"type":"session","id":"fixture-worker"}' >> "\$ev"
    printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":19000,"output":10,"cacheRead":1000,"cacheWrite":0}}' >> "\$ev"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    # …held past the run's first whole-second reading, so what bounds this child is read while it still runs.
    sleep 3
    ;;
  reviewer-pre-gate-prompt.md)
    # …the round that reads the diff: its own reading is past the item's bound and under its own role's stop, and the
    # deltas beside it are what a rotation drops first.
    printf '%s\n' '{"type":"session","id":"fixture-pre-gate"}' >> "\$ev"
    printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    # …a third delta, so the rotation below leaves the stream shorter than the count the gate child is seeded with.
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    sleep 3
    ;;
  worker-gate-prompt.md)
    # …and the stream the gate child starts on is rotated to its records, as the adapter leaves it once the stream has
    # passed its byte bound: the records stay, the deltas go, and the count this child was seeded with no longer names
    # a line of this file. One `mv` writes it, so the wait sees the stream whole or sees it shrunk — never half a file,
    # which would make the reading a fact about the fixture's own timing.
    { grep -vE '"type": ?"message_update"' "\$ev"
      printf '%s\n' '{"type":"session","id":"fixture-gate"}'
      printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":140000,"output":10,"cacheRead":10000,"cacheWrite":0}}'
    } > "\$ev.rotated" && mv "\$ev.rotated" "\$ev"
    # …and held past that reading too, so the bound is taken while this child still runs.
    sleep 3
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  gate_report="$p/.pi/issue-loop/items/21/worker-gate-report.md"
  [ -f "$gate_report" ] || fail "the gate child left no transcript: $out"
  assert_contains "$(cat "$gate_report")" "LOOP-GATE:" \
    "the second child ran to its own end and printed the gate line: $(cat "$gate_report")"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT: the child.s context reached 150000 tokens' <<<"$out" || true)" \
    "the run names the second child's own reading, the 150000 its own lines carry: $(grep -E '^(LOOP-|prompt:)' <<<"$out" | tail -30)"
  assert_eq "0" "$(grep -c '^LOOP-TIMEOUT:' <<<"$out" || true)" \
    "and no child was ended at a bound: $(grep '^LOOP-TIMEOUT:' <<<"$out" || true)"
  # The arm beside it (issue #851's rule, which this fix must not weaken): a child's own reading *is* what bounds it,
  # so the 201 443 of the round before the gate is still named — as that round's reading, never as the gate child's.
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT: the child.s context reached 201443 tokens' <<<"$out" || true)" \
    "the round before the gate is still read at its own 201443, under its role's 250000 stop"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.items[] | select(.result == "cut")] | length' "$f")" \
    "and the item is not written off as cut: $(jq -r '.items[0].note' "$f")"
  return 0
}

# …and the arm that leaves the item alone (issue #851): a cut whose kept work does not apply is still `cut`, with the
# non-apply recorded and no continuation started. The applier's own answer decides it, exactly as it does for a later
# run (#754), so a worker the bound ended before it wrote anything — the patch is then the header `keep_leftovers`
# always writes and no hunk at all — costs the item its continuation and not its record.
case_run_aCutWhosePatchDoesNotApplyIsLeftCut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # The worker crosses the bound without writing anything: what `keep_leftovers` writes is the patch's preamble and no
  # hunk, which neither `git apply` nor `--3way` takes (measured on items/16, exit 128, "no valid patches in input").
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md) cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}" ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child whose context had passed the recorded bound"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a cut whose kept work does not apply is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation is started from a patch the applier does not take: $out"
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item stays cut, which is the phase the next run resumes"
  assert_eq "no-apply" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "and the applier's answer is recorded, not swallowed"
  assert_contains "$(jq -r '.items[0].note' "$f")" "does not apply onto the branch's HEAD" \
    "the item's note says why it was not continued"
  assert_eq "null" "$(jq -r '.items[0].cutGate // "null"' "$f")" \
    "a patch that carries no file leaves no tree to measure, so the run records no gate result for it (issue #885)"
  assert_contains "$out" "the work its ended worker left does not apply onto the branch's HEAD" \
    "and so does the run's own output, so a reader of the console is not left with a silent cut"
  return 0
}

# A cut that keeps work is gated before the item ends (issue #885). The run of 2026-11-13T05:47:11Z cut #862 at
# 200 297 tokens and #875 at 205 503 — 38.0 Mtok with no verdict — kept both patches and recorded no gate result for
# either, so the caller owed two resume actions and nothing measured about the work that exists; the recorded precedent
# for a patch applied one run later is that it fails on a base that has moved (2 of 2). The gate therefore runs on the
# tree the cut left, **before** the item ends, and the item still ends `cut`: a gate result is recorded beside the cut
# and is not a verdict, so incomplete work is not manufactured into `blocked`. This case reaches the #851 ceiling — the
# worker is cut at the context bound and its one continuation is cut the same way — and holds the run's own gate as a
# stub, which is what makes the two facts it asserts measurable: the gate ran in the change root the child wrote to,
# and the item's record carries its result beside the cut.
case_run_aCutRunsItsGateOnTheKeptWork() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log gate
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  # The continuation is ended at the **turn** bound and not at the ceiling, because the two readings have different
  # consequences since issue #956: a second child the ceiling ended is the item's shape (`too-wide`, no third child),
  # while a bound that measures the phase's progress leaves the item `cut` with the work it kept. This case is about
  # the second, so the turn bound is recorded low and the child reports turns without growing its context.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_CHILD_TURNS_MAX_WORKER=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\nLOOP_CHILD_TURNS_MAX_WORKER=3\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not record the turn bound the continuation is ended at"
  # The run's own gate, as the stub the profile names: it records the tree it was started in and the work that tree
  # holds, and it is the only thing in this case that can say the gate was run at all — the item ends `cut` whether it
  # ran or not, which is exactly the shape the change is about.
  gate="$d/cut-gate.sh"
  cat > "$gate" <<'GATE'
#!/usr/bin/env bash
{ printf 'cut-gate cwd=%s\n' "$PWD"; git status --porcelain -uall; } > "$CUT_GATE_MARK"
exit "${CUT_GATE_STATUS:-0}"
GATE
  chmod +x "$gate" || fail "this case could not write the gate stub"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  turn_fixture="$d/turns.jsonl"
  cat > "$turn_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  # The worker crosses the ceiling (the bound that cuts it), and the one continuation is held in the tree and reports
  # turns under the ceiling, so the run ends it on the turn bound (#790) and the item is `cut` with the work it kept —
  # the shape this case reads. Neither child is released by the case.
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'the work the bound ended\n' > demo-fix.txt
    ;;
  worker-prompt-continuation.md)
    cat "$turn_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'and the work the continuation added\n' > demo-fix-2.txt
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  export CUT_GATE_MARK="$d/cut-gate-mark.txt"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  # The case's own margin: two children ended at the bound and one gate started between them, on a host that need not be
  # free (issue #308).
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on an item whose two children had both crossed the recorded bound"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a cut gated on its kept work is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "the item is continued once — the worker the ceiling cut, and the continuation the turn bound ended: $out"
  assert_eq "2" "$(grep -cE '^prompt: worker-(prompt|prompt-continuation)\.md$' <<<"$log" || true)" \
    "and no third child starts, because the chain stops on the bound that ended its second session"
  [ -f "$CUT_GATE_MARK" ] || fail "the run recorded no gate on the work its cut kept: $out"
  assert_contains "$(cat "$CUT_GATE_MARK")" "demo-fix.txt" \
    "the gate ran on the tree the cut child left, not on the base"
  assert_contains "$(cat "$CUT_GATE_MARK")" "demo-fix-2.txt" \
    "and on the work the continuation added beside it, because that is the tree the item ends on"
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item is still cut — a gate result is not a verdict"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$f")" "and still names the bound that ended it"
  assert_eq "passed" "$(jq -r '.items[0].cutGate.result // ""' "$f")" \
    "with the gate's result recorded beside the cut, where the next run reads it: $out"
  assert_contains "$(jq -r '.items[0].cutGate.log // ""' "$f")" "cut-gate.log" \
    "and the log that result was read from, inside the item's own directory"
  [ -f "$p/.pi/issue-loop/items/21/cut-gate.log" ] || fail "the gate's log was recorded but not kept beside the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "the gate ran on the work it kept and passed" \
    "the item's note says so, which is the line the caller's resume action carries"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "a cut closes nothing"
  return 0
}

# A reading phase is bounded by what that phase may read, not by the item's one number (measured 2026-11-10). Over the
# day's three runs 19 items were attempted and 9 recorded `cut`, 8 of them at a largest context of 199 178–211 475
# against the recorded 200 000, while the six that closed read 114 522, 116 750, 155 145, 174 700, 191 637 and 192 886
# — the stop sat inside the population that finishes — and every one of the eight belonged to a role whose work **is**
# reading the item. A role therefore reads its own key first (`LOOP_ITEM_CONTEXT_MAX_<ROLE>`, the shape its turn bound
# already has) and the item's where it records none. This case records the item's key below the reviewer's reading and
# leaves the reviewer's shipped key above it: the round must answer, where the tree before this change ended it at the
# item's number and recorded the cut.
case_run_eachRoleIsBoundedByItsOwnContext() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf action out status state reviewer_report over over_fifo over_pid i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  # The item's key is recorded low enough that both children cross it. It is written rather than shortened from the
  # copy — the recorded policy is `loop.conf`'s and the case asserts the engine enforces what the profile says — and
  # the reviewer's own key is left at the shipped value, which neither child reaches.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' "$conf" > "$conf.item" || fail "could not record the item's context bound"
  printf 'LOOP_ITEM_CONTEXT_MAX=160000\n' >> "$conf.item"
  mv "$conf.item" "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=160000' "$conf" || fail "this case could not record the item's context bound"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER=250000' "$conf" ||
    fail "the shipped loop.conf records no reviewer context bound for this case to leave alone"
  export LOOP_CONF="$conf"
  # The worker reads 150 000 — under the item's key — and returns; the reviewer reads 200 000, over the item's key and
  # under its own, and answers.
  printf '{"type":"message_update","usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/worker.jsonl"
  printf '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/reviewer.jsonl"
  action="$d/context.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/reviewer.jsonl" >> "\$ev"
    ;;
  worker*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/worker.jsonl" >> "\$ev"
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer read past the item's key is not a failed run"
  assert_contains "$out" \
    'item-context-bounds=worker:160000,worker-gate:160000,worker-tail:160000,worker-rework:250000,reviewer:250000,reviewer-pre-gate:160000' \
    "the header names every role's own context bound, so the bound a run enforces is the bound it prints"
  reviewer_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$reviewer_report" ] || fail "the round left no transcript; the run said: $out"
  assert_not_contains "$(cat "$reviewer_report")" "LOOP-TIMEOUT" \
    "the reviewer read 200 000 against its own 250 000, so the item's 160 000 does not end it"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "and the item keeps the outcome the round it answered earned"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "the round answered rather than being cut, which is what the item's record says it was"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "and no mechanism is recorded for an item no bound ended"
  # …and the other side of the same rule: a reviewer that reads past its **own** key is ended, and the transcript
  # names the key that fired rather than the item's — the one field a person reads to know which bound ended the round.
  printf '{"type":"message_update","usage":{"input":260000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/reviewer-over.jsonl"
  action="$d/context-over.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/reviewer-over.jsonl" >> "\$ev"
    read -r _ < "$d/over.fifo" || true
    ;;
  worker*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/worker.jsonl" >> "\$ev"
    ;;
esac
EOF
  over=$(new_project); over_fifo="$d/over.fifo"; mkfifo "$over_fifo"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( run_loop "$over" --items 1 --minutes 90 --review on > "$d/over-out" 2>&1 ) &
  over_pid=$!
  set +m
  wait_for_stub_child "$over_fifo.ready" || true
  exec 9<> "$over_fifo"
  for i in $(seq 1 600); do kill -0 "$over_pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$over_pid" 2>/dev/null; then
    kill -TERM -"$over_pid" 2>/dev/null || kill -TERM "$over_pid" 2>/dev/null
    printf 'go\n' >&9 2>/dev/null || true
    wait "$over_pid" 2>/dev/null
    exec 9>&-
    fail "the run was still waiting 60 s on a reviewer that had read past its own recorded bound of 250 000"
  fi
  wait "$over_pid" 2>/dev/null
  exec 9>&-
  reviewer_report="$over/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$reviewer_report" ] || fail "the round the reviewer's own bound ended kept no transcript"
  assert_contains "$(cat "$reviewer_report")" \
    "the child reached the recorded context bound of 250000 tokens (LOOP_ITEM_CONTEXT_MAX_REVIEWER) at 260000 tokens" \
    "the bound that ended the round is named by its own key, not by the item's number"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$over")")" \
    "and the item is recorded cut, as every phase the run's own bound ends is"
  return 0
}

# The recorded `0` is the switch here too (issue #760): a project whose children should be bounded by their turns
# and their clock alone records `LOOP_ITEM_CONTEXT_MAX=0`, as the turn bound's `0` disables that one and the token
# warning's `0` records no band. The child here grows its context past the bound the other case records and then
# outlives the two-second wall clock this case records, so which bound ended it is readable in the transcript: the
# clock's, never a context bound that is off.
case_run_theRecordedZeroKeepsTheContextBoundOff() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$conf" > "$conf.zero" ||
    fail "could not record the context bound off"
  printf 'LOOP_ITEM_CONTEXT_MAX=0\nLOOP_ITEM_CONTEXT_WARN=0\n' >> "$conf.zero"
  mv "$conf.zero" "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=0' "$conf" || fail "this case could not record the context bound off in loop.conf"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The same fixture stream the bound-on case appends, written by the child's action so the run can see it while the
  # child still runs: with the bound off it must change nothing about how the child ends.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
JSON
  action="$d/context-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
sleep 5
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "item-context-max=0" "the run's header says the context bound is off"
  assert_not_contains "$out" "LOOP-CONTEXT:" "and the checkpoint is off with it"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the wall clock ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "with the bound off, the recorded wall clock is the one that ends the child"
  assert_not_contains "$(cat "$report")" "context bound" "and no context bound is named in its transcript"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded cut, as before"
  return 0
}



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

# An undeclared kind is not a typo the run prints past: the record would be missing an observation while the run
# reported success, which is the whole defect this change is about, so the writer stops the run (exit 3, design D4)
# and names the kind it was handed.
case_run_anUndeclaredKindStopsTheRun() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" no-such-kind issue=7 ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "an undeclared kind stops the run"
  assert_contains "$out" "no-such-kind" "the refusal names the kind: $out"
  [ ! -s "$rec" ] || fail "a refused kind still wrote a line into the record"
}

# The other half of the same rule: a kind the vocabulary declares, handed without a field it declares, is not
# recordable either — a row whose field is missing renders `%s` for a value nobody handed.
case_run_aDeclaredKindMissingAFieldStopsTheRun() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" pause reason=quota ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "a declared kind missing a field stops the run"
  assert_contains "$out" "pause" "the refusal names the kind: $out"
  assert_contains "$out" "seconds" "and the field that was not handed: $out"
  [ ! -s "$rec" ] || fail "a refused field still wrote a line into the record"
}

# Three events past a 50-byte bound: the third emit finds the file already past it, keeps the older events and opens
# the new file with the event that says the record it now holds is a lower bound.
case_run_aFullRecordRotatesAndSaysSo() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=one seconds=1 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=two seconds=2 ) >/dev/null
  [ ! -e "$rec.1" ] || fail "the record rotated before it passed its bound"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=three seconds=3 ) >/dev/null
  [ -s "$rec.1" ] || fail "the record passed its bound of 50 bytes and was not rotated"
  assert_eq "record-rotated" "$(head -1 "$rec" | jq -r .kind)" \
    "the new file opens with the event that says it is not the run's first fact"
  assert_contains "$(head -1 "$rec")" '"bound":50' "the rotation names the bound it fired at"
}

# The events the rotation replaced are kept, not dropped: a reader that finds `<file>.1` reads what the new file no
# longer holds, and the newest fact is in the new file and in neither of the older places.
case_run_theRotationKeepsTheOlderFile() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec kept
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=one seconds=1 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=two seconds=2 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=three seconds=3 ) >/dev/null
  kept=$(cat "$rec.1")
  assert_contains "$kept" '"reason":"one"' "the file the rotation kept holds the first event"
  assert_contains "$kept" '"reason":"two"' "and the one before the rotation"
  assert_not_contains "$kept" '"reason":"three"' "the event that caused the rotation is in the new file: $kept"
  assert_contains "$(cat "$rec")" '"reason":"three"' "and the new file holds it"
}

# The bound is a recorded value and not a constant buried in the writer: `loop.conf` carries it, and the writer's own
# fallback — what a caller that records nothing gets — is the same number, so the two cannot drift into "the bound the
# project set" and "the bound the writer used".
case_run_theBoundIsARecordedValue() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv
  local conf default
  conf=$(sed -n 's/^LOOP_RUN_EVENTS_MAX_BYTES=\([0-9][0-9]*\).*/\1/p' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$conf" ] || fail "loop.conf records no LOOP_RUN_EVENTS_MAX_BYTES"
  default=$(sed -n 's/^LOOP_EVENT_DEFAULT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/lib.sh" | head -1)
  assert_eq "$conf" "$default" \
    "an unset key falls back to the default the writer names, and that default is the recorded one"
}

# No event carries a position (guidelines/Logging.md §2): an item and a phase are what a fact is about, and a value
# that looks like a coordinate pair is refused at the call site, so the rule holds for a caller the vocabulary cannot
# check ahead of time.
case_run_anEventNamesAnIssueAndAPhaseNeverAPosition() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && bash "$p/.pi/emit.sh" progress phase=item elapsed=37s what="item #894 selected" ) >/dev/null
  assert_contains "$(tail -1 "$rec")" '"phase":"item"' "the phase is what the event names"
  ( cd "$p" && bash "$p/.pi/emit.sh" item-result issue=894 result=closed detail=landed wall=42 rounds=1 ) >/dev/null
  assert_contains "$(tail -1 "$rec")" '"issue":894' "and an item fact names the issue, as a number"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" item-result issue=894 result=closed detail="52.5200,13.4050" wall=42 rounds=1 ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "a value shaped like a position is refused"
  assert_contains "$out" "position" "and the refusal says which rule it broke: $out"
}


# The header is a fact, so it is printed once and recorded once, from one call (issue #894, D3). A run that printed
# its flags and recorded something else is the defect the change is about, so the case compares the line a reader
# greps against the record the report counts: the same `items`, the same bound, and the path of the file it wrote.
case_run_aFactPrintedOnceIsRecordedOnce() {
  # files: tools/loop/lib.sh tools/loop/run.sh tools/loop/events.tsv tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec recorded
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  out=$(run_loop "$p" --items 0 --minutes 0 --review off --dry-run 2>&1) || fail "the run failed: $out"
  rec="$p/.pi/issue-loop/run-events.jsonl"
  [ -s "$rec" ] || fail "the run printed its header and wrote no record at $rec"
  assert_eq "1" "$(jq -s '[.[] | select(.kind == "run-start")] | length' "$rec")" \
    "the header is one event and not a line per flag"
  assert_contains "$out" "items=0 " "the line a reader greps still carries its flags: $out"
  assert_contains "$out" "record=$rec" "and it names the record it wrote: $out"
  assert_eq "0" "$(jq -r 'select(.kind == "run-start") | .items' "$rec" | head -1)" \
    "the record's items is the number the line printed"
  recorded=$(sed -n 's/^LOOP_RUN_EVENTS_MAX_BYTES=\([0-9][0-9]*\).*/\1/p' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  assert_eq "$recorded" "$(jq -r 'select(.kind == "run-start") | .record_max' "$rec" | head -1)" \
    "and the bound it names is the recorded one"
}

# The other half of the rule (the change `the-print-sites-are-converted`, D2): a site that prints a run fact renders
# its line from the values it recorded, so the line a reader reads is the record's own text and no second composition
# sits beside it. The case takes every kind the run wrote, renders the vocabulary's format with the values the record
# carries, and asks the run's own output for that line exactly once — a line the record would not reproduce is a site
# that composes its text twice.
case_run_aConvertedSiteRendersFromItsRecord() {
  # files: tools/loop/lib.sh tools/loop/run.sh tools/loop/events.tsv tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec kind line n compared=0
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  out=$(run_loop "$p" --items 0 --minutes 0 --review off --dry-run 2>&1) || fail "the run failed: $out"
  rec="$p/.pi/issue-loop/run-events.jsonl"
  [ -s "$rec" ] || fail "the run wrote no record at $rec"
  for kind in $(jq -r '.kind' "$rec" | sort -u); do
    line=$(recorded_line "$rec" "$kind") || fail "the record holds $kind and the vocabulary declares no such kind"
    [ -n "$line" ] || continue
    compared=$((compared + 1))
    n=$(printf '%s\n' "$out" | grep -cxF -- "$line" || true)
    assert_eq "1" "$n" "the $kind line is the record's own text and is printed once: '$line' in: $out"
  done
  [ "$compared" -ge 3 ] || fail "the run recorded $compared kinds with a line — too few to show that a site renders from its record"
  # …and the record is where the header's numbers came from, not a copy written beside the line: the printed header's
  # `items` is the event's field, and the two cannot drift without this case being red.
  assert_contains "$out" "items=0 " "the header's items is printed: $out"
  assert_eq "0" "$(jq -r 'select(.kind == "run-start") | .items' "$rec" | head -1)" \
    "…and it is the number the record carries"
}

# A reason the run did not write is free text — a quote, a comma, a newline — and it reaches the record whole and the
# line unescaped (the change `the-print-sites-are-converted`, case `run#aFreeTextReasonSurvivesTheRoundTrip`): the
# record is JSON lines and the escape is JSON's, so the reader of the printed line sees the text and the reader of the
# record reads it back.
case_run_aFreeTextReasonSurvivesTheRoundTrip() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status reason
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  reason=$(printf 'the quota ran out — "hold on", said the child\nand the run ended')
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" run-end reason="$reason" ) 2>&1 ) || status=$?
  assert_eq "0" "$status" "a reason carrying a quote and a newline is recorded: $out"
  assert_eq "1" "$(jq -s 'length' "$rec")" "the record holds one line for the one fact"
  assert_eq "$reason" "$(jq -rs '.[0].reason' "$rec")" "and the reason reads back whole from the record"
  assert_contains "$(cat "$rec")" '\nand the run ended' "the record carries the newline escaped, as JSON needs it"
  assert_eq "$(printf 'stop: %s\n' "$reason")" "$out" "the printed line is the text the record carries, unescaped"
  assert_not_contains "$out" '\nand the run ended' "and no escape reaches the printed line: $out"
}



# The chain the checkpoint draws has a cap, and the cap is the run's to read (issue #1022).
# `LOOP_ITEM_CONTINUATIONS_MAX` is how many times one item's session chain may be continued: a continuation that
# reaches the checkpoint is the same item spending the same per-turn cost, so a run that bounded only the first
# worker left every item's context in the band it reached before the checkpoint existed. `0` is the ceiling this
# project ran before #851 — the checkpoint ends the worker and nothing is continued — and it is the arm that tells
# a tree reading the key from one carrying a constant, because a run that always continues once starts a child
# here where none may be started.
case_run_aChainOfZeroContinuationsEndsAtTheCheckpoint() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_ITEM_CONTINUATIONS_MAX=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\nLOOP_ITEM_CONTINUATIONS_MAX=0\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTINUATIONS_MAX=0' "$conf" || fail "this case could not record a chain of no continuations"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    printf 'a continuation this run was not allowed to start\n' >> "$d/continuation-ran.txt"
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  # The child is held until the case has seen the checkpoint on the run's own output: the split is what this case is
  # about, and a run that never reaches it would otherwise pass by ending the child on its wall clock.
  for i in $(seq 1 600); do
    grep -q '^LOOP-CONTEXT:' "$d/out" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose chain may not be continued still ends cleanly: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is still named on the run's own output"
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || true)" \
    "no continuation child is started when the recorded chain allows none: $out"
  [ ! -f "$d/continuation-ran.txt" ] || fail "the continuation child ran although the chain allows none"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and no continuation step is recorded"
  assert_contains "$(jq -r '.items[0].note' "$f")" "reached the recorded context checkpoint" \
    "the item's note names the checkpoint the run reached, and then stopped continuing it"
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

