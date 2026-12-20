#!/usr/bin/env bash
# The cases of group `land`: what the close arm does with the forge's three answers (issues #1498, #1499). Sourced by
# `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the dispatch arms stay in `tools/loop/tests/loop-case-index.sh`
# because an arm names a function that only exists once this file is sourced.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source (issue #1122),
# so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'land#aPendingCheckIsNotTheItemsBlock'
  printf '%s\n' 'land#aRequestOpenItemIsNotWorkedAgain'
  printf '%s\n' 'land#anUnpublishedLandingIsNamed'
  printf '%s\n' 'land#aPublishedLandingIsCounted'
}

case_land_aRequestOpenItemIsNotWorkedAgain() {
  # files: tools/loop/close-arm.sh tools/loop/prescreen.sh tools/loop/state.sh tools/loop/state-item.sh tools/loop/state-queue.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  # An item whose change request is waiting on its required check keeps its in-progress mark and its branch,
  # records `landed: request-open` with the request's number, and the pre-screen offers that request to the
  # boundary instead of offering the item to a child again (issue #1485).
  local d p out log
  d=$(scratch); p=$(new_project)
  log="$d/closure.log"
  mkdir -p "$d/fake-engine"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\\n" "$*" >> "$FAKE_LOG"'
    printf '%s\n' 'exit 0'
  } > "$d/fake-engine/worktree.sh"
  chmod +x "$d/fake-engine/worktree.sh"
  cat > "$d/closure-probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; log="$3"; fake="$4"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
source "$here/lib.sh" 2>/dev/null || true
source "$here/close-arm.sh"
loop_labels() { printf 'labels %s\n' "$*" >> "$log"; return 0; }
loop_state() { printf 'state %s\n' "$*" >> "$log"; return 0; }
loop_emit() { :; }
child_usage_json() { printf '{}'; }
score_landings() { :; }
issue=41; change=fix-a-thing; item_dir="$root/item"; worktree="$root/item"; gate_xmls=""
merged_branch=""; merged_commits=""; merged_sha=""
root_cause="cause"; gate_field=""; worker_exit=0; review_rounds=1
review_verdict=""; review_input_cut_scale=""; review_restart_line=""; route_divergence=""
red_test="case"; events_file="$root/events.jsonl"; wall="1.0"
gate_waived=""; gate_waived_suite=""; gate_attribution=""
green_cut_note=""; review_notes_text=""
may_close=yes; closure="no"
landing_state=request-open; landing_request=9077; landing_check="Build debug APK (all ABIs)"
close_write_closure >/dev/null
printf 'closure=%s\n' "$closure" >> "$log"
landing_write_decides=""; landing_write_note=""; landing_write_paths=""
# close_merge leaves the branch alone when the request waits on its check.
landing_difference() { :; }
forge_merge_landing() { forge_merge_pending_check="Build debug APK (all ABIs)"; forge_landing="request-open"; return 2; }
LOOP_DIR="$fake"
close_merge 41 fix/issue-41-a 9077 >/dev/null 2>&1 || true
printf 'landing=%s request=%s\n' "${landing_state:-}" "${landing_request:-}" >> "$log"
EOS
  : > "$log"
  ( cd "$p" && FAKE_LOG="$log" bash "$d/closure-probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$log" "$d/fake-engine" ) >/dev/null 2>&1 ||
    fail "the close-arm probe could not run"
  assert_eq "0" "$(grep -c '^labels ' "$log" || true)" \
    "a waiting request keeps the item's in-progress mark — the closure writes no label transition"
  assert_contains "$(cat "$log")" "--landing-state request-open --landing-request 9077" \
    "the record carries landed: request-open with the request's number"
  assert_eq "0" "$(grep -c 'release-branch' "$log" || true)" \
    "the branch is kept for the forge to land when the check finishes"
  assert_contains "$(cat "$log")" "landing=request-open request=9077" \
    "the close arm names the request as the item's pending landing"

  init_state "$p" 3 90
  run_state "$p" done 21 --result done --verdict closed --change fix-a-thing \
    --landing-state request-open --landing-request 9077 --landing-check "Build debug APK (all ABIs)" >/dev/null ||
    fail "could not record the request-open item"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "the pre-screen failed"
  assert_eq "request-open" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "the pre-screen offers the waiting request instead of queueing the item for a child"
  assert_eq "9077" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .request')" \
    "and names the request's number"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "another eligible item is still offered to a child"
  assert_eq "22" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "the waiting item is not in the queue again"
  assert_eq "9077" "$(jq -r '.excluded[] | select(.issue == 21) | .request // ""' "$(state_file "$p")")" \
    "the exclusion carries the request number to the boundary"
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

case_land_anUnpublishedLandingIsNamed() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A landing whose commit the base's remote-tracking branch never received is named as unpublished instead of
  # counted as a landing (issue #1464), and a closure whose record carries no landing commit is left as a record
  # with no commit — no unpublished figure and no failure (recorded decision, 2026-12-18).
  local p sf out line unpublished
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null || fail "the queue was refused"
  # A commit on the local base branch that origin/main never received: the state a reset drops silently.
  printf 'the unpublished landing\n' > "$p/landing.txt"
  git -C "$p" add landing.txt >/dev/null 2>&1
  git -C "$p" commit -qm 'fix: the unpublished landing (#21)' >/dev/null 2>&1 ||
    fail "could not commit the unpublished landing"
  unpublished=$(git -C "$p" rev-parse HEAD)
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 \
    --merged-branch fix/issue-21-unpublished --merged-commits 1111111 --merged-sha "$unpublished" >/dev/null ||
    fail "the unpublished landing was refused"
  # The second closure records a branch and its commits but no landing commit: the record cannot be judged.
  run_state "$p" done 22 --result done --verdict closed --wall 42 --rounds 1 \
    --merged-branch fix/issue-22-no-commit --merged-commits 2222222 >/dev/null ||
    fail "the closure with no commit was refused"
  sf=$(state_file "$p")
  # The publication score the report already holds: false is what the old line counted as a landing.
  jq '(.items[] | select(.issue == 21) | .landedReddenedMain) = false' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not record the publication score"
  out=$(run_report "$p" 2>&1) || fail "the report failed on a state with an unpublished landing"
  line=$(printf '%s\n' "$out" | sed -n '/^  landings:/p')
  [ -n "$line" ] || fail "the report printed no landings line"
  assert_contains "$line" "1 unpublished" \
    "a landing the remote never received is named as unpublished"
  assert_contains "$line" "fix/issue-21-unpublished" "the unpublished landing's branch is named"
  assert_contains "$line" "${unpublished:0:9}" "and the commit the remote lacks is named"
  assert_contains "$line" "1 records no commit" \
    "a closure whose record carries no landing commit stays a record with no commit"
  assert_not_contains "$line" "2 unpublished" \
    "and an absent merged.sha is no unpublished figure"
  assert_not_contains "$line" "reddened main" \
    "the unpublished landing is not counted as a landing in the figure"
}

case_land_aPublishedLandingIsCounted() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A landing commit that origin/main carries is counted as a landing and is not named unpublished (issue #1464).
  local p sf out line published
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' |
    run_state "$p" queue >/dev/null || fail "the queue was refused"
  published=$(git -C "$p" rev-parse HEAD)
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 \
    --merged-branch fix/issue-21-published --merged-commits 1111111 --merged-sha "$published" >/dev/null ||
    fail "the published landing was refused"
  sf=$(state_file "$p")
  jq '(.items[] | select(.issue == 21) | .landedReddenedMain) = false' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not record the publication score"
  out=$(run_report "$p" 2>&1) || fail "the report failed on a state with a published landing"
  line=$(printf '%s\n' "$out" | sed -n '/^  landings:/p')
  [ -n "$line" ] || fail "the report printed no landings line"
  assert_contains "$line" "0 of 1 reddened main" \
    "a landing commit the remote's base branch carries stays counted as a landing"
  assert_not_contains "$line" "unpublished" \
    "and it is not named unpublished"
}
