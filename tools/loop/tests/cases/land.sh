#!/usr/bin/env bash
# The cases of group `land`: what the close arm does with the forge's three answers (issues #1498, #1499). Sourced by
# `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the dispatch arms stay in `tools/loop/tests/loop-case-index.sh`
# because an arm names a function that only exists once this file is sourced.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source (issue #1122),
# so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'land#aPendingCheckIsNotTheItemsBlock'
}

case_land_aPendingCheckIsNotTheItemsBlock() {
  # files: tools/loop/close-arm.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv
  # A required check that is still running is not the item's block (issues #1498, #1499). The forge refuses a merge while
  # one is pending exactly as it refuses a conflicting base, and the arm read both as `merge-refused`: on 2026-12-18 four
  # items ended blocked with their work finished and a request open, and `#1468` — merged by hand minutes later — read
  # `BLOCKED` with every loop check green and only `Build debug APK (all ABIs)` still running. The arm answers the pending
  # state as its own outcome (2) and names the check, so the caller records the request instead of the item's verdict.
  local d bin out rc asked
  d=$(scratch); bin="$d/bin"; mkdir -p "$bin"
  # The forge, as the arm reads it: a request whose merge state is BLOCKED by one still-running check.
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'case "$*" in'
    printf '%s\n' '  *mergeStateStatus*) printf "BLOCKED\\n" ;;'
    printf '%s\n' '  *statusCheckRollup*) printf "Build debug APK (all ABIs)\\n" ;;'
    printf '%s\n' '  *"pr merge"*) printf "merged\\n" >> "$GH_MERGE_LOG" ;;'
    printf '%s\n' '  *) printf "{}\\n" ;;'
    printf '%s\n' 'esac'
  } > "$bin/gh"
  chmod +x "$bin/gh"
  : > "$d/merge.log"
  out=$(GH_MERGE_LOG="$d/merge.log" PATH="$bin:$PATH" bash -c '
    set -u
    here="$1"
    LOOP_DIR="$here"
    LOOP_PROJECT_ROOT="$2"
    source "$here/lib.sh" 2>/dev/null || true
    loop_conf_value() { sed -n "s/^$1=//p" "$here/loop.conf" | head -1; }
    loop_now_ms() { date +%s000; }
    loop_emit() { :; }
    source "$here/close-arm.sh"
    forge_merge_pending 41; printf "pending=%s check=%s\n" "$?" "${forge_pending_check:-}"
    forge_merge_asked 41 --squash; printf "asked=%s\n" "$?"
  ' _ "$LOOP_PROJECT_ROOT/tools/loop" "$LOOP_PROJECT_ROOT" 2>&1) || fail "the arm could not be read: $out"
  assert_contains "$out" "pending=0 check=Build debug APK (all ABIs)" \
    "a request whose merge state is BLOCKED by a running check is read as pending, and the check is named"
  assert_contains "$out" "asked=2" "and the ask answers the pending state as its own outcome, not as a refusal"
  assert_eq "" "$(cat "$d/merge.log")" "so no merge is asked of the forge while that check is running"
}
