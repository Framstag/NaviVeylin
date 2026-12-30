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
  printf '%s\n' 'child#TheItemGateDoesNotRaiseTheChildCap'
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
