#!/usr/bin/env bash
# The cases of group `usage`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'usage#bareValueFlagAtTheEndOfArgvIsAUsageError'
  printf '%s\n' 'usage#bareValueFlagDoesNotSwallowTheNextFlag'
  printf '%s\n' 'usage#bareValueFlagInASingleShotHarnessIsAUsageError'
  printf '%s\n' 'usage#noUnguardedValueFlagRemains'
}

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
case_usage_noUnguardedValueFlagRemains() {
  # files: *
  local offenders n
  offenders=$(grep -rnF -e 'shift 2 ;;' -e '${2:-}' "$LOOP_PROJECT_ROOT/tools" --include='*.sh' 2>/dev/null |
    grep -vE -- '-cases\.sh:|/tests/cases/' |
    grep -E ':[[:space:]]*--[a-z0-9-]+\)' |
    grep -v 'need_value' | grep -v 'needs a value' | grep -v '\$# -ge 2' || true)
  n=$(printf '%s' "$offenders" | grep -c . || true)
  [ "$n" -eq 0 ] ||
    fail "$n value flags still consume their value before checking it: $(printf '%s\n' "$offenders" | head -3 | cut -d: -f1,2 | tr '\n' ' ')"
  return 0
}
