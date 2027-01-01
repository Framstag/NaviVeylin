#!/usr/bin/env bash
# The cases of group `child`: what `tools/loop/child.sh` answers — the bound a child is given and the key that
# bound was read from (issue #1826).
#
# Sourced by `tools/loop/tests/loop-selftest.sh` through `LOOP_CASE_FILES` (the profile names it), and read for its
# own `loop_shell_cases` immediately after it is sourced (issue #1122), so a row here is a row of the suite and never
# a second declaration of it.
#
# The group is named after the engine's own file: `child.sh` is the child's supervision, and a bound it reads is a
# bound a case can read too.
loop_shell_cases() {
  printf '%s\n' 'child#AGrowingGateLogIsProgress'
  printf '%s\n' 'child#TheItemGateDoesNotRaiseTheChildCap'
  printf '%s\n' 'child#ASleepDoesNotRefreshTheStallClock'
}

# The engine's own reader, asked with a profile of the case's own: the child's supervision is the engine's top-level
# file, so it is sourced into a subshell of its own and the case reads one function of it. The profile is sourced
# first, exactly as `loop_resolve` sources it in a run, so the numbers the reader sees are the profile's own.
child_cap_read() { # <profile> <role> → the seconds that role's child may run
  (
    cd "$LOOP_PROJECT_ROOT" || exit 1
    export LOOP_CONF="$1" LOOP_CONF_PATH="$1"
    # shellcheck source=tools/loop/loop.conf
    source "$1" >/dev/null 2>&1
    here="$LOOP_PROJECT_ROOT/tools/loop"
    # shellcheck source=tools/loop/child.sh
    source "$here/child.sh" >/dev/null 2>&1
    child_cap "$2"
  )
}

# The key the same reader read that bound from: the bound a cut is attributed to.
child_cap_key_read() { # <profile> <role> → the key that role's bound was read from
  (
    cd "$LOOP_PROJECT_ROOT" || exit 1
    export LOOP_CONF="$1" LOOP_CONF_PATH="$1"
    # shellcheck source=tools/loop/loop.conf
    source "$1" >/dev/null 2>&1
    here="$LOOP_PROJECT_ROOT/tools/loop"
    # shellcheck source=tools/loop/child.sh
    source "$here/child.sh" >/dev/null 2>&1
    child_cap_key "$2"
  )
}

case_child_AGrowingGateLogIsProgress() {
  # files: tools/loop/child.sh tools/loop/lib.sh
  # The reading that lets the wait bound sit at the worker's own 1800 s again (issue #1876). A child whose phase is to
  # wait for its own gate polls exactly like a worker that is asleep — `sleep 600; tail gate.log` — and touches no file
  # of the tree while it does. What tells them apart is the gate itself: a running gate writes a step line every few
  # seconds, so its log grows and the signature moves. Read here rather than driven through a live child, because the
  # claim is about the reading and a case that slept would be a case about the clock.
  local d wt log
  core_ensure
  d=$(scratch)
  wt="$d/tree"; log="$d/items/7"
  mkdir -p "$wt" "$log" || fail "could not make the case's directories"
  git -C "$wt" init -q 2>/dev/null || fail "could not make the case's worktree"
  printf 'a\n' > "$wt/a.txt"
  git -C "$wt" add -A >/dev/null 2>&1
  git -C "$wt" -c user.email=t@example.invalid -c user.name=t commit -qm first >/dev/null 2>&1 ||
    fail "could not commit in the case's worktree"

  local first second third
  first=$(child_progress_sig "$wt" HEAD "$log")
  second=$(child_progress_sig "$wt" HEAD "$log")
  assert_eq "$first" "$second" "a child that touches nothing keeps one signature"

  # The gate starts writing: the third reading is the second one's own value plus what the log gained.
  printf 'gate: step one — 4s\ngate: step two — 3s\n' > "$log/gate.log"
  third=$(child_progress_sig "$wt" HEAD "$log")
  [ "$third" != "$second" ] || fail "a running gate left the signature unmoved, so a waiting child reads as stalled"
  assert_eq "$(printf '%s' "$third" | awk -F: '{print $3}')" "44" "and the reading is the gate log's own size"
  printf 'gate: step three — 2s\n' >> "$log/gate.log"
  [ "$(child_progress_sig "$wt" HEAD "$log")" != "$third" ] || fail "a gate that wrote again did not move the signature"
}
case_child_TheItemGateDoesNotRaiseTheChildCap() {
  # files: tools/loop/child.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/loop.conf tools/loop/core/Bounds.java tools/loop/tests/loop-selftest.sh tools/tooling.json
  local d conf floor gate cap own key
  core_ensure
  # The two numbers the profile records: the floor one phase is bounded by, and what one item's gate owes. They
  # measure different things, and the defect (issue #1826) was that the larger of the two was the bound every
  # child was given.
  floor=$(sed -n 's/^LOOP_CHILD_MAX_SECONDS=//p' "$LOOP_CONF" | tail -1)
  gate=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF" | tail -1)
  case "$floor" in ''|*[!0-9]*) fail "the profile records no usable LOOP_CHILD_MAX_SECONDS: $floor" ;; esac
  case "$gate" in ''|*[!0-9]*) fail "the profile records no usable LOOP_ITEM_GATE_SECONDS: $gate" ;; esac
  assert_eq "2700" "$floor" "the floor one phase is bounded by is the recorded 45 minutes"
  assert_eq "7200" "$gate" "and what one item's gate owes is the recorded 2 hours"
  # The defect, in the numbers it was measured in: with these two recorded, every child ran 2 h 40 min, the
  # 45-minute bound never fired, and a worker that polled its own gate in ten-minute sleeps was cut at the item
  # ceiling — measured 2026-12-29 on #1790 (epic #1789), with #1551 and #1795 the same way: 438 cuts against 68
  # closures, and no landing.
  cap=$(child_cap_read "$LOOP_CONF" worker)
  assert_eq "$floor" "$cap" \
    "the item's gate does not raise the bound a phase is given: the worker is bounded by the floor the profile records"
  # …and a role that genuinely needs longer says so through its own key, so the gate phase keeps what an item's
  # gate owes while every other child keeps the floor.
  own=$(child_cap_read "$LOOP_CONF" worker-gate)
  assert_eq "$gate" "$own" "the gate phase's own key gives that role what an item's gate owes"
  key=$(child_cap_key_read "$LOOP_CONF" worker-gate)
  assert_eq "LOOP_CHILD_MAX_SECONDS_WORKER_GATE" "$key" "and the transcript names the key that role's bound was read from"
  key=$(child_cap_key_read "$LOOP_CONF" worker)
  assert_eq "LOOP_CHILD_MAX_SECONDS" "$key" "while every other child is bounded by the floor's own key"
  # The same rule, read from a profile of the case's own: a role that records a longer key of its own gets that
  # value, and a role that records none keeps the floor — the per-role indirection, and not a global maximum.
  d=$(scratch)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=2700/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the profile this case reads"
  printf 'LOOP_CHILD_MAX_SECONDS_WORKER=5400\n' >> "$conf" ||
    fail "could not record the role's own key in the profile"
  grep -qx 'LOOP_CHILD_MAX_SECONDS_WORKER=5400' "$conf" ||
    fail "the profile carries no key of the role's own"
  own=$(child_cap_read "$conf" worker)
  assert_eq "5400" "$own" "a role that records its own longer key is given that key's value"
  key=$(child_cap_key_read "$conf" worker)
  assert_eq "LOOP_CHILD_MAX_SECONDS_WORKER" "$key" "and the bound it was read from is named"
  own=$(child_cap_read "$conf" reviewer)
  assert_eq "2700" "$own" "a role that records no key of its own keeps the floor"
}

# The stall clock, read through the engine's own reader: the guard's clock and the case's clock are one function, so
# the case proves the guard's arithmetic and not a copy of it.
child_stall_idle_read() { # <profile> <now> <stream mtime> <last progress> → the seconds the child has produced nothing
  (
    cd "$LOOP_PROJECT_ROOT" || exit 1
    export LOOP_CONF="$1" LOOP_CONF_PATH="$1"
    # shellcheck source=tools/loop/loop.conf
    source "$1" >/dev/null 2>&1
    here="$LOOP_PROJECT_ROOT/tools/loop"
    # shellcheck source=tools/loop/child.sh
    source "$here/child.sh" >/dev/null 2>&1
    child_stall_idle "$2" "$3" "$4"
  )
}

case_child_ASleepDoesNotRefreshTheStallClock() {
  # files: tools/loop/child.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/loop.conf tools/loop/core/Bounds.java tools/loop/tests/loop-selftest.sh tools/tooling.json
  local cap idle now
  core_ensure
  # The bound the profile records for the stall clock: the case reads the tree's own number, not one it chose
  # (issue #1844).
  cap=$(sed -n 's/^LOOP_CHILD_STALL_MAX_SECONDS=//p' "$LOOP_CONF" | tail -1)
  case "$cap" in ''|*[!0-9]*) fail "the profile records no usable LOOP_CHILD_STALL_MAX_SECONDS: $cap" ;; esac
  [ "$cap" -gt 0 ] || fail "the profile records no stall bound at all: $cap"
  now=$(( 100000 + cap ))
  # The measured shape: a worker's poll is `sleep 600; tail …` — one call every ten minutes, each writing the stream
  # inside the recorded window (measured 2026-12-30 on #1790, whose event stream ends on that call repeated, and who was
  # cut at the wall-clock cap instead of by the guard meant to end a poller in minutes). The stream was written just now,
  # so the clock that reads only the stream's mtime says the child is working.
  idle=$(child_stall_idle_read "$LOOP_CONF" "$now" "$now" "$(( now - cap ))")
  assert_eq "$cap" "$idle" \
    "a sleep-shaped call does not refresh the stall clock: a child that changed nothing for the whole bound is idle for it"
  # …and the same reading with the tree moving: a call that changes the worktree is progress, and the child keeps
  # running past the bound.
  idle=$(child_stall_idle_read "$LOOP_CONF" "$now" "$now" "$now")
  assert_eq "0" "$idle" \
    "a child whose calls change the worktree keeps running past the bound: the progress clock is the later one"
  # The guard reads this reader and not a copy of it: a reader the guard does not call would leave the invariant
  # unproved by the very case that names it.
  assert_contains "$(cat "$LOOP_PROJECT_ROOT/tools/loop/child.sh")" 'child_stall_idle "$now"' \
    "the guard reads the stall clock through the reader the case reads"
}
