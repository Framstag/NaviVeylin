#!/usr/bin/env bash
# The cases of group `child`, the child's own bounds (issue #1826): what one child may run is the recorded
# wall-clock floor plus any key its own role records, never what the item's gate owes.
#
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the declared set is this file's own row
# list, and the dispatch arms stay in `tools/loop/tests/loop-case-index.sh`.
loop_shell_cases() {
  printf '%s\n' 'child#TheItemGateDoesNotRaiseTheChildCap'
}

case_child_TheItemGateDoesNotRaiseTheChildCap() {
  # files: tools/loop/child.sh tools/loop/loop.conf tools/loop/core/ tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh
  local d p conf probe out base role
  d=$(scratch); p=$(new_project); core_ensure
  # The two settings this item measured together: a 45-minute child floor under a two-hour gate (issue #1826).
  # The role's own key is recorded beside them and is the only thing that may raise a child of that role.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=2700/' \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=7200/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the floor and gate in loop.conf"
  printf 'LOOP_CHILD_MAX_SECONDS_WORKER_GATE=3600\n' >> "$conf"
  probe="$d/probe.sh"
  # The reader is called in its own shell, the way `block#*` stages its probe: `child.sh` sources the engine's
  # profile-aware helpers, so the probe resolves the profile and asks the one function the fix owns.
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$LOOP_ENGINE/child.sh"
loop_resolve
printf 'base=%s role=%s\n' "$(child_cap)" "$(child_cap worker-gate)"
PROBE
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$probe" 2>&1 ) || fail "the cap probe failed: $out"
  base=$(printf '%s\n' "$out" | sed -n 's/^base=\([0-9][0-9]*\) role=.*/\1/p')
  role=$(printf '%s\n' "$out" | sed -n 's/^base=[0-9][0-9]* role=\([0-9][0-9]*\)$/\1/p')
  assert_eq "2700" "$base" \
    "the item gate's 7200 s does not raise the child cap above LOOP_CHILD_MAX_SECONDS"
  assert_eq "3600" "$role" \
    "a role whose own key raises its cap still receives that role's value"
}
