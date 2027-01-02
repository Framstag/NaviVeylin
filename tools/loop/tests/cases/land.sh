#!/usr/bin/env bash
# The cases of group `land`: what the close arm does with the forge's three answers (issues #1498, #1499). Sourced by
# `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the dispatch arms stay in `tools/loop/tests/loop-case-index.sh`
# because an arm names a function that only exists once this file is sourced.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source (issue #1122),
# so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'land#aPendingCheckIsNotTheItemsBlock'
  printf '%s\n' 'land#aDirtyLandingTreeIsNotAHandBack'
  printf '%s\n' 'land#aRequestOpenItemIsNotWorkedAgain'
  printf '%s\n' 'land#anUnpublishedLandingIsNamed'
  printf '%s\n' 'land#aPublishedLandingIsCounted'
  printf '%s\n' 'land#aReplayRefusalSetsTheBranchAside'
  printf '%s\n' 'land#aRequestRecordedOpenIsAskedAgain'
  printf '%s\n' 'land#aMergedRequestClosesItsItem'
  printf '%s\n' 'leftovers#aCleanRequestIsLanded'
  printf '%s\n' 'leftovers#aCleanStartTakesItsOwnLeftoverDirtBack'
  printf '%s\n' 'leftovers#anAdoptionTheBaseDidNotTakeRefusesTheClosure'
  printf '%s\n' 'land#aSettledItemIsClosedInsteadOfWorkedAgain'
  printf '%s\n' 'land#aReplayRefusalLeavesNoConflictMarkerBehind'
  printf '%s\n' 'land#aReplayThatWouldAdvanceTheBaseIsRefused'
  printf '%s\n' 'land#aWipCommitIsNeverAdopted'
}

case_leftovers_aCleanRequestIsLanded() {
  # files: tools/loop/close-arm.sh tools/loop/leftovers.sh tools/loop/evidence.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/run.sh tools/loop/shared.tsv tools/tooling.json
  # The boundary hands the owner's own requests the forge can take now and the ones it has not judged yet to the close
  # arm's landing (issues #1491, #1553). Request #1550 read CLEAN at 14:14 and was still unmerged at 15:06, across
  # three boundary passes, because `rebase_conflicting_requests` acted on `CONFLICTING` alone and both landing paths
  # are local. #1553 landed the CLEAN ones, but a request the forge had not judged yet read `UNKNOWN` and the CLEAN-only
  # filter dropped it, so it never reached the arm's own mergeability wait (`forge_merge_ready`). The arm hands each
  # request it is given to the close arm's own landing and closes the item with the merge commit as its evidence; a
  # request another author opened, one the forge calls `CONFLICTING`, one already merged and one the forge reads
  # `MERGEABLE` — a request whose head the run has not published — are left exactly as they stand.
  local d p log out
  d=$(scratch); p=$(new_project); log="$d/boundary.log"; : > "$log"
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; log="$3"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
may_close=""
source "$here/lib.sh" 2>/dev/null || true
source "$here/close-arm.sh"
loop_labels() { printf 'labels %s\n' "$*" >> "$log"; return 0; }
loop_state() { printf 'state %s\n' "$*" >> "$log"; return 0; }
loop_note() { printf 'note %s\n' "$*" >> "$log"; }
loop_emit() { :; }
# The forge, as the pass reads it: one request the forge calls clean, one it still holds on a required check, one the
# base has moved under, one somebody else opened, one this arm has already landed, one the forge has not judged yet,
# and one it calls conflicting.
gh() {
  case "$*" in
    "api user --jq .login") printf 'Framstag\n' ;;
    "pr list "*)
      printf '%s\n' '[{"number":9077,"state":"OPEN","mergeStateStatus":"CLEAN","mergeable":"MERGEABLE","headRefName":"fix/issue-42-the-clean-one","author":{"login":"Framstag"}},' \
        '{"number":9078,"state":"OPEN","mergeStateStatus":"BLOCKED","mergeable":"MERGEABLE","headRefName":"fix/issue-43-a-check-still-running","author":{"login":"Framstag"}},' \
        '{"number":9079,"state":"OPEN","mergeStateStatus":"CLEAN","mergeable":"MERGEABLE","headRefName":"fix/issue-44-somebody-elses","author":{"login":"someone"}},' \
        '{"number":9080,"state":"OPEN","mergeStateStatus":"BEHIND","mergeable":"MERGEABLE","headRefName":"fix/issue-45-behind-the-base","author":{"login":"Framstag"}},' \
        '{"number":9081,"state":"MERGED","mergeStateStatus":"CLEAN","mergeable":"MERGEABLE","headRefName":"fix/issue-46-already-landed","author":{"login":"Framstag"}},' \
        '{"number":9082,"state":"OPEN","mergeStateStatus":"UNKNOWN","mergeable":"UNKNOWN","headRefName":"fix/issue-47-not-yet-judged","author":{"login":"Framstag"}},' \
        '{"number":9083,"state":"OPEN","mergeStateStatus":"DIRTY","mergeable":"CONFLICTING","headRefName":"fix/issue-48-conflicting","author":{"login":"Framstag"}}]' ;;
    *) return 1 ;;
  esac
}
# The close arm's landing, as the boundary hands the request to it: this case owns what the pass decides and which
# request it decides it about, and the merge mechanics have their own cases (`land#aPendingCheckIsNotTheItemsBlock`).
forge_merge_landing() {
  printf 'landing %s %s %s\n' "$1" "$2" "${3:-}" >> "$log"
  merged_branch="$3"; merged_sha="1111222233334444555566667777888899990000"; merged_commits="abc1234"
  return 0
}
land_clean_requests
EOS
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$log" 2>&1) || fail "the boundary pass could not run: $out"
  assert_eq "landing 42 9077 fix/issue-42-the-clean-one" "$(grep '^landing ' "$log" | head -1)" \
    "the request the forge calls clean is handed to the landing, with the item its branch names"
  assert_eq "2" "$(grep -c '^landing ' "$log" || true)" \
    "and the request the forge has not judged yet is handed too: a request the forge reads MERGEABLE is left, its head not published"
  assert_contains "$(cat "$log")" "landing 47 9082 fix/issue-47-not-yet-judged" \
    "the request the forge has not judged yet reaches the landing, so the arm's mergeability wait can read it again"
  assert_not_contains "$(cat "$log")" "9078" "a request the forge reads MERGEABLE is left as it stands"
  assert_not_contains "$(cat "$log")" "9080" "and so is the one whose branch is behind the base"
  assert_not_contains "$(cat "$log")" "9079" "another author's request is left as it stands"
  assert_not_contains "$(cat "$log")" "9083" "a request the forge calls conflicting is left to the rebase pass"
  assert_not_contains "$(cat "$log")" "9081" "a request this arm has already landed is not landed a second time"
  assert_contains "$(cat "$log")" "--landed 1111222233334444555566667777888899990000" \
    "the item is closed on the commit the forge's merge made"
  assert_contains "$(cat "$log")" "--evidence request #9077 merged as 1111222233334444555566667777888899990000 on fix/issue-42-the-clean-one" \
    "and the closure's evidence is that merge commit"
  assert_contains "$(cat "$log")" "step A --name landing-clean" \
    "the run's own record names the landing the boundary made"
}

case_land_aMergedRequestClosesItsItem() {
  # files: tools/loop/close-arm.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/run.sh
  # A request the forge merged outside the loop leaves its item open (issue #1551): nothing reads a MERGED request
  # back against the item its branch names, so completed work stays eligible. The boundary pass closes the item on
  # the forge's merge commit, but only when the request reads MERGED, is the owner's own, names an open item, and
  # its merge commit is an ancestor of the base; a merely open request, another author's request, a merged request
  # whose branch names no item and a merged request whose commit the base lacks are left as they stand.
  local d p log out merge_sha stray_sha origin
  d=$(scratch); p=$(new_project); log="$d/boundary.log"; : > "$log"
  origin=$(git -C "$p" remote get-url origin) || fail "the project has no origin remote"
  git clone -q "$origin" "$d/forge" >/dev/null 2>&1 || fail "could not clone the origin remote"
  printf 'merged outside the loop\n' > "$d/forge/merged-outside.txt"
  git -C "$d/forge" add merged-outside.txt >/dev/null 2>&1
  git -C "$d/forge" -c user.name=t -c user.email=t@t commit -qm 'fix: merged outside the loop (#42)' >/dev/null 2>&1 \
    || fail "could not make the forge's merge commit"
  merge_sha=$(git -C "$d/forge" rev-parse HEAD)
  git -C "$d/forge" push -q origin main >/dev/null 2>&1 || fail "could not push the forge's merge commit"
  git -C "$d/forge" checkout -q -b stray main~1 >/dev/null 2>&1 || fail "could not make the stray branch"
  printf 'not on the base\n' > "$d/forge/stray.txt"
  git -C "$d/forge" add stray.txt >/dev/null 2>&1
  git -C "$d/forge" -c user.name=t -c user.email=t@t commit -qm 'stray commit' >/dev/null 2>&1 \
    || fail "could not make the stray commit"
  stray_sha=$(git -C "$d/forge" rev-parse HEAD)
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; log="$3"; merge="$4"; stray="$5"
may_close=""
source "$here/lib.sh" 2>/dev/null || true
source "$here/close-arm.sh"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
loop_labels() { printf 'labels %s\n' "$*" >> "$log"; return 0; }
loop_state() { printf 'state %s\n' "$*" >> "$log"; return 0; }
loop_note() { printf 'note %s\n' "$*" >> "$log"; }
loop_emit() { :; }
gh() {
  case "$*" in
    "api user --jq .login") printf 'Framstag\n' ;;
    "pr list --state merged"*)
      printf '%s\n' "[{\"number\":9077,\"state\":\"MERGED\",\"headRefName\":\"fix/issue-42-the-merged-one\",\"author\":{\"login\":\"Framstag\"},\"mergeCommit\":{\"oid\":\"$merge\"}}," \
        "{\"number\":9078,\"state\":\"MERGED\",\"headRefName\":\"fix/issue-43-not-on-base\",\"author\":{\"login\":\"Framstag\"},\"mergeCommit\":{\"oid\":\"$stray\"}}," \
        "{\"number\":9079,\"state\":\"OPEN\",\"headRefName\":\"fix/issue-44-only-open\",\"author\":{\"login\":\"Framstag\"},\"mergeCommit\":{\"oid\":\"$merge\"}}," \
        "{\"number\":9080,\"state\":\"MERGED\",\"headRefName\":\"fix/issue-45-somebody-else\",\"author\":{\"login\":\"someone\"},\"mergeCommit\":{\"oid\":\"$merge\"}}," \
        "{\"number\":9081,\"state\":\"MERGED\",\"headRefName\":\"merged-without-an-item\",\"author\":{\"login\":\"Framstag\"},\"mergeCommit\":{\"oid\":\"$merge\"}}]" ;;
    "pr list "*) printf '[]\n' ;;
    "issue view "*) printf 'OPEN\n' ;;
    *) return 1 ;;
  esac
}
land_clean_requests
EOS
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$log" "$merge_sha" "$stray_sha" 2>&1) || fail "the boundary pass could not run: $out"
  assert_eq "1" "$(grep -c '^labels ' "$log" || true)" \
    "only the open item whose own merged request has an ancestor merge commit is closed"
  assert_contains "$(cat "$log")" "--landed $merge_sha" \
    "the item is closed on the forge's merge commit"
  assert_contains "$(cat "$log")" "--evidence request #9077 merged as $merge_sha on fix/issue-42-the-merged-one" \
    "and the closure's evidence names the merge commit"
  assert_contains "$(cat "$log")" "step A --name landing-merged" \
    "the run's own record names the merged landing the boundary closed"
  assert_eq "$merge_sha" "$(git -C "$p" rev-parse main)" \
    "the base advances to the forge's merge so the base carries the closure's commit"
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

case_land_aDirtyLandingTreeIsNotAHandBack() {
  # files: tools/loop/close-arm.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv
  # A landing that refuses over the project tree's own dirt is not a question for the owner (issues #1576, #1574).
  # Measured 2026-12-20 three times in one evening — #1511, #1491 and #1496 — each with its branch published and its
  # own request open, and each recorded `blocked unmergeable` with a decision label, because `close_merge` had one
  # answer for every refusal `worktree.sh landing-difference` made. The item keeps its work as a cut with the class
  # and the refusal's text; the next pass takes the landing once the tree is clean. A refusal the forge makes, and
  # any other, is still a block.
  local d out
  d=$(scratch); mkdir -p "$d/loop"
  cp "$LOOP_PROJECT_ROOT/tools/loop/lib.sh" "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" \
     "$LOOP_PROJECT_ROOT/tools/loop/events.tsv" "$LOOP_PROJECT_ROOT/tools/loop/close-arm.sh" "$d/loop/" \
    || fail "could not copy the close arm into the probe"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'case "${DIRT_MODE:-dirty}" in'
    printf '%s\n' '  dirty) printf "loop-refuse: the project tree is not clean — refusing to merge onto the base:\n M openspec/specs/x/spec.md\n" ; exit 1 ;;'
    printf '%s\n' '  *) printf "loop-refuse: the forge will not take it\n" ; exit 1 ;;'
    printf '%s\n' 'esac'
  } > "$d/loop/worktree.sh"
  out=$(bash -c '
    set -u
    here="$1"
    LOOP_DIR="$here"
    LOOP_PROJECT_ROOT="$2"
    source "$here/lib.sh" 2>/dev/null || true
    loop_conf_value() { sed -n "s/^$1=//p" "$here/loop.conf" | head -1; }
    loop_now_ms() { date +%s000; }
    loop_emit() { :; }
    loop_state() { :; }
    relay() { :; }
    step_classify() { outcome="blocked"; stop_reason="$1"; blocked_reason="classified"; }
    source "$here/close-arm.sh"
    landing_write_decides=""; landing_write_note=""; landing_write_paths=""
    outcome="done"; stop_reason=""; blocked_reason=""
    DIRT_MODE=dirty close_merge 41 fix/issue-41-a 9077
    printf "dirty outcome=%s class=%s reason=%s\n" "$outcome" "${stop_reason:-none}" "${blocked_reason#the landing refused over}"
    outcome="done"; stop_reason=""; blocked_reason=""
    DIRT_MODE=forge close_merge 41 fix/issue-41-a 9077
    printf "forge outcome=%s class=%s\n" "$outcome" "${stop_reason:-none}"
  ' _ "$d/loop" "$LOOP_PROJECT_ROOT" 2>&1) || fail "the arm could not be read: $out"
  assert_contains "$out" "dirty outcome=cut class=unmergeable" \
    "a landing refused over the tree's own dirt leaves the item work, not a decision"
  assert_contains "$out" "reason= the project tree's own dirt" \
    "and the refusal's own text is kept beside it"
  assert_contains "$out" "forge outcome=blocked class=unmergeable" \
    "a refusal the forge itself makes is still the item's block"
}

case_land_aReplayRefusalSetsTheBranchAside() {
  # files: tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/shared.tsv tools/loop/state.sh tools/loop/state-item.sh tools/loop/state-queue.sh tools/loop/worktree.sh tools/loop/layout.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/
  # A branch whose commits do not replay onto the base is set aside as a leftover (issue #1540). `adopt-item` refuses
  # the replay, and the refusal arm left the branch under its `fix/issue-` name, so every later start offered it again,
  # replayed the same conflicting commits and escalated the item again. The refusal sets the branch aside under
  # `loop/leftover/`, which the pre-screen's `fix/issue-` lookup no longer finds, and records the replay beside the
  # exclusion.
  local p branch out leftover
  p=$(new_project)
  branch="fix/issue-21-a-conflicting-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the conflicting attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-conflicting/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-conflicting/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-conflicting/evidence/TEST-conflicting-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-conflicting/evidence/TEST-conflicting.xml"
  printf 'the previous attempt\n' > "$p/conflict.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the conflicting attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  printf 'the base moved under it\n' > "$p/conflict.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the base moved on" >/dev/null 2>&1 ||
    fail "could not commit on the base"
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not — a previous attempt work is on it","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the pre-screen exclusion was refused"

  out=$(cd "$p" && bash -c '
    set -u
    here="$1"; LOOP_DIR="$1"
    source "$here/lib.sh" 2>/dev/null || true
    loop_resolve
    source "$here/leftovers.sh"
    dry_run=0
    decision_agent=needs-decision
    strict_outside_write=no
    adopt_finished_exclusions
  ' _ "$LOOP_ENGINE" 2>&1)

  assert_eq "absent" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "the branch that could not replay is no longer offered as a prior attempt: $out"
  leftover=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/*')
  assert_contains "$leftover" "loop/leftover/issue-21-a-conflicting-attempt-" \
    "its commits are kept under a leftover name"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .adoptionRefusal // ""' "$(state_file "$p")")" "replaying" \
    "and the refusal records the replay that stopped it: $out"
}
case_leftovers_anAdoptionTheBaseDidNotTakeRefusesTheClosure() {
  # files: tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # The adoption arm merges a previous attempt and then writes "a previous attempt finished this item and was merged".
  # The words are a claim about the tree, so the tree is asked first (issue #1670): measured 2026-12-24, #1635 and #1494
  # were each closed on that sentence while `git merge-base --is-ancestor` said the base carried none of the branch's
  # commits, and the pass that retires a settled request closed their requests behind them — an item taken out of every
  # queue on evidence that was never true. A base that does not carry the branch refuses the closure, and the item keeps
  # its work and its request.
  local d p branch out status
  d=$(scratch); p=$(new_project)
  branch="fix/issue-21-a-finished-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the attempt's branch"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not — a previous attempt work is on it","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the pre-screen exclusion was refused"
  # The engine beside the one being tested, with `adopt-item` the shape this case exists for: a merge reported while the
  # base stays where it is.
  mkdir -p "$d/fake-engine"
  cp "$LOOP_ENGINE"/lib.sh "$LOOP_ENGINE"/evidence.sh "$LOOP_ENGINE"/leftovers.sh "$LOOP_ENGINE"/loop.conf \
    "$LOOP_ENGINE"/shared.tsv "$LOOP_ENGINE"/events.tsv "$LOOP_ENGINE"/layout.tsv "$d/fake-engine/" 2>/dev/null || true
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'case "$1" in'
    printf '%s\n' '  adopt-item) printf "adopted: branch %s · commits 55d37ab · change 2026-01-01-fix-a-previous-attempt · evidence checked: yes\n" "$3" ;;'
    printf '%s\n' 'esac'
    printf '%s\n' 'exit 0'
  } > "$d/fake-engine/worktree.sh"
  chmod +x "$d/fake-engine/worktree.sh"
  out=$(cd "$p" && bash -c '
    set -u
    here="$1"
    source "$here/lib.sh" 2>/dev/null || true
    loop_resolve >/dev/null 2>&1 || true
    source "$here/leftovers.sh"
    dry_run=0; may_close=yes; strict_outside_write=no; decision_agent=needs-decision
    relay() { printf "relay %s\n" "$*"; }
    loop_labels() { printf "closure %s\n" "$*"; }
    loop_emit() { printf "emit %s\n" "$*"; }
    adopt_finished_attempt 21 fix/issue-21-a-finished-attempt
  ' _ "$d/fake-engine" 2>&1); status=$?

  assert_eq "5" "$status" "an adoption the base did not take is a refusal: $out"
  assert_contains "$out" "does not carry the branch's commits" "and the refusal names what the base lacks"
  assert_contains "$out" "fix/issue-21-a-finished-attempt" "naming the branch it would have closed"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c '^closure ' || true)" \
    "the item is not closed on a claim the tree contradicts"
  assert_eq "" "$(jq -r '.items[]? | select(.issue == 21) | .result // ""' "$(state_file "$p")" | tr -d '\n')" \
    "and the run records no finished item"
  assert_contains "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/**')" "$branch" \
    "the branch stays: its work is not in the base and nothing is released"
}
case_land_aReplayRefusalLeavesNoConflictMarkerBehind() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/state.sh
  # A divergent attempt is refused before anything is written (issue #1788), so a tree that meets the refusal
  # carries no marker a replay could have left and the difference the run is allowed to merge over is left alone.
  # The conflict this case used to provoke (issue #1672) cannot arise once no replay is taken.
  local p branch out status base_before
  p=$(new_project)
  branch="fix/issue-21-a-marked-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-marked/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-marked/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-marked/evidence/TEST-marked.xml"
  printf 'the previous attempt\n' > "$p/contested.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  printf 'the base moved under it\n' > "$p/contested.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the base moved on" >/dev/null 2>&1 ||
    fail "could not commit on the base"
  base_before=$(git -C "$p" rev-parse main)
  init_state "$p" 1 90
  # A difference the run is allowed to merge over: the refusal writes nothing, so it must not touch it.
  printf 'a difference of the run\n' > "$p/allowed.txt"
  out=$(cd "$p" && bash "$LOOP_ENGINE/worktree.sh" adopt-item 21 "$branch" \
    --outside-write-decides no \
    --outside-write-note "read before the pre-screen: this run's pre-flight found the project tree clean" 2>&1); status=$?
  assert_eq "5" "$status" "a divergent attempt is refused before writing: $out"
  assert_eq "$base_before" "$(git -C "$p" rev-parse main)" "the refusal does not advance the base"
  assert_eq "the base moved under it" "$(cat "$p/contested.txt")" \
    "the working file stays at the base content"
  assert_eq "" "$(grep -rlE '^(<<<<<<<|>>>>>>>) ' "$p" --include='*.txt' 2>/dev/null)" \
    "no marked file is left in the tree"
  assert_eq "a difference of the run" "$(cat "$p/allowed.txt")" \
    "and the difference the run is allowed to merge over is left alone"
  assert_contains "$out" "replaying $branch onto the base" "naming the replay it refuses"
}
case_land_aReplayThatWouldAdvanceTheBaseIsRefused() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/state.sh
  # An adoption that would replay a divergent branch onto the base advances the base past origin/<base>, and the
  # run's own base-ahead pre-flight then refuses every later run (issue #1788). The replay is refused before
  # writing, so the base stays where the remote's tracking ref stands and the refusal names the replay.
  local p branch out status base_before ahead
  p=$(new_project)
  branch="fix/issue-21-a-replay"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the replay attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-replay/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-replay/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-replay/evidence/TEST-replay.xml"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  printf 'the base moved on\n' > "$p/base-moved.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the base moved on" >/dev/null 2>&1 ||
    fail "could not commit on the base"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the base"
  base_before=$(git -C "$p" rev-parse main)
  init_state "$p" 1 90
  out=$(cd "$p" && bash "$LOOP_ENGINE/worktree.sh" adopt-item 21 "$branch" \
    --outside-write-decides no \
    --outside-write-note "read before the pre-screen: this run's pre-flight found the project tree clean" 2>&1); status=$?
  ahead=$(git -C "$p" rev-list --count origin/main..main)
  assert_eq 0 "$ahead" "after adopt-item, the base is not ahead of origin/main: $out"
  assert_eq "5" "$status" "a replay that would advance the base is refused: $out"
  assert_eq "$base_before" "$(git -C "$p" rev-parse main)" "the base stays where it was before the adoption"
  assert_contains "$out" "replaying $branch onto the base" "and the refusal names the replay"
  [ -f "$p/attempt.txt" ] && fail "the replay wrote the attempt's file onto the base"
  return 0
}
case_land_aWipCommitIsNeverAdopted() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/state.sh
  # A commit the run made when its clock ended a child carries `Loop-Interrupted:` and is not an answer (issue
  # #1788): an adoption must refuse it rather than fast-forwarding it onto the base, leaving the base where it was.
  local p branch out status base_before ahead
  p=$(new_project)
  branch="fix/issue-21-a-wip"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the wip attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-wip/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-wip/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-wip/evidence/TEST-wip.xml"
  printf 'the answered part\n' > "$p/answered.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  printf 'the unanswered part\n' > "$p/wip.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "wip: a demo (#21) — the run ended the child before it answered" \
    -m "Loop-Interrupted: the item clock ended the child" >/dev/null 2>&1 || fail "could not commit the wip"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base_before=$(git -C "$p" rev-parse main)
  init_state "$p" 1 90
  out=$(cd "$p" && bash "$LOOP_ENGINE/worktree.sh" adopt-item 21 "$branch" \
    --outside-write-decides no \
    --outside-write-note "read before the pre-screen: this run's pre-flight found the project tree clean" 2>&1); status=$?
  ahead=$(git -C "$p" rev-list --count origin/main..main)
  assert_eq "5" "$status" "a branch whose commit the run ended a child under is refused: $out"
  assert_eq 0 "$ahead" "the base is not ahead of origin/main after the refused adoption"
  assert_eq "$base_before" "$(git -C "$p" rev-parse main)" "the base stays where it was"
  assert_contains "$out" "Loop-Interrupted:" "the refusal names the commit's trailer"
  [ -f "$p/wip.txt" ] && fail "the wip commit was adopted onto the base"
  return 0
}
case_land_aSettledItemIsClosedInsteadOfWorkedAgain() {
  # files: tools/loop/close-arm.sh tools/loop/run.sh tools/loop/lib.sh tools/loop/state.sh tools/loop/evidence.sh
  # An open item whose branches are all contained in the base is settled work, and nothing closed it (issues #1496,
  # #1532; measured 2026-12-25: #1496's branch was in `main` while a child continued the item, #1532's request had been
  # merged the day before and the item was parked as a decision). The sweep closes it with the commit the base holds,
  # and it refuses the two shapes that only look settled: an item whose remote branch still carries commits, and the
  # item the run is working.
  local d p out log
  d=$(scratch); p=$(new_project)
  log="$d/closed.log"; : > "$log"
  base=$(git -C "$p" rev-parse main)
  # #77: its branch is in the base.
  git -C "$p" switch -c fix/issue-77-a-settled-item >/dev/null 2>&1 || fail "could not create 77's branch"
  printf 'settled\n' > "$p/settled.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "loop: fix/issue-77-a-settled-item (#77)" >/dev/null 2>&1 || fail "could not commit 77"
  git -C "$p" switch main >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid merge --ff-only fix/issue-77-a-settled-item >/dev/null 2>&1 ||
    fail "could not land 77"
  # #88: a local branch in the base, but its remote still carries a commit — never settled.
  base=$(git -C "$p" rev-parse main)
  git -C "$p" branch fix/issue-88-looks-settled main >/dev/null 2>&1
  git -C "$p" switch -c tmp-inflight main >/dev/null 2>&1 || fail "could not start 88's attempt"
  printf 'in flight\n' > "$p/inflight.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: issue-88 work in flight" >/dev/null 2>&1
  git -C "$p" update-ref refs/remotes/origin/fix/issue-88-looks-settled "$(git -C "$p" rev-parse HEAD)" >/dev/null 2>&1 ||
    fail "could not make 88's remote branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  git -C "$p" reset -q --hard "$base" >/dev/null 2>&1 || fail "could not put the base back"
  # #99: settled, but it is the item the run is working.
  git -C "$p" branch fix/issue-99-being-worked main >/dev/null 2>&1
  # #55: its branch was deleted after the merge, so no ref names it and the landing commit's subject is the only
  # witness there is (#1532's shape: `loop: fix/issue-1532-… (#1589)` in the base, no branch left).
  printf 'landed\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "loop: fix/issue-55-a-landed-item (#900)" >/dev/null 2>&1 ||
    fail "could not commit 55's landing"
  # #66: a subject names it, but a leftover a bound-ended child left still carries a commit — never settled.
  git -C "$p" switch -c tmp-leftover main >/dev/null 2>&1
  printf 'kept\n' > "$p/kept.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "wip: 66 kept work" >/dev/null 2>&1
  git -C "$p" branch loop/leftover/issue-66-a-kept-attempt-20261225T000000Z >/dev/null 2>&1 ||
    fail "could not keep 66's leftover"
  git -C "$p" switch main >/dev/null 2>&1
  init_state "$p" 1 90
  run_state "$p" done 99 --result in-progress >/dev/null 2>&1 || true
  # #33: a closure the record claims and no commit backs (issue #1655) — the sweep cannot close it, so it says so.
  run_state "$p" done 33 --result done --verdict closed --closed skipped --change fix-a-claimed-close >/dev/null 2>&1 || true
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; log="$3"
may_close=yes
source "$here/lib.sh" 2>/dev/null || true
source "$here/evidence.sh" 2>/dev/null || true
source "$here/close-arm.sh"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
loop_labels() { printf 'labels %s\n' "$*" >> "$log"; return 0; }
loop_note() { printf 'note %s\n' "$*" >> "$log"; }
loop_emit() { printf 'emit %s\n' "$*"; }
loop_state() {
  case "$1 $2" in
    "get current.issue") git -C "$root" rev-parse --abbrev-ref HEAD >/dev/null 2>&1; printf '99\n' ;;
    *) return 0 ;;
  esac
}
gh() {
  case "$*" in
    "issue view 44 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 33 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 55 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 66 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 77 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 88 --json state --jq .state") printf 'OPEN\n' ;;
    "issue view 99 --json state --jq .state") printf 'OPEN\n' ;;
    *) return 1 ;;
  esac
}
close_settled_items
EOS
  # #44: the branch that names it is the base's own tip — a rebase left the attempt empty, and "contained" is all
  # that branch says. The base holds no commit naming the item, so it is work, not a landing (measured 2026-12-25:
  # #1348 #1558 #1561 #1562 #1662 were closed on exactly this evidence and all five were reopened).
  git -C "$p" branch fix/issue-44-an-empty-attempt main >/dev/null 2>&1
  head_before=$(git -C "$p" rev-parse main)
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$log" 2>&1)
  closed=$(grep -E '^labels close ' "$log" | sed -E 's/^labels close ([0-9][0-9]*).*/\1/' | sort -un | tr '\n' ' ')
  assert_eq "55 77 " "$closed" \
    "the item whose branch is in the base and the item whose landing commit names it, and nothing else: $out"
  assert_contains "$(grep '^labels close 55' "$log")" "--landed" \
    "an item whose branch was deleted after its merge closes on the commit its subject names"
  assert_contains "$(grep '^labels close 77' "$log")" "--reason the work this item names is already in the base" \
    "with the reason the sweep exists for"
  assert_contains "$(grep '^labels close 77' "$log")" "--landed" \
    "and the commit the base holds for it, not a claim it cannot point at"
  # The row's declared fields, not a `settled=yes` the vocabulary never carried: that call emitted a field its row did
  # not declare and omitted two it required, so the sweep registered nothing at all (issue #1844). The assertion stops
  # before the branch, because the branch is the witness each closure carries and differs between them.
  assert_contains "$out" "item-closed issue=55 result=closed branch=" "the run emits the item whose landing commit names it"
  assert_contains "$out" "item-closed issue=77 result=closed branch=" "and the one whose branch is in the base"
  if grep -q '^labels close 88' "$log"; then fail "an item whose remote branch still carries commits was closed"; fi
  if grep -q '^labels close 66' "$log"; then fail "an item with a leftover the base does not carry was closed"; fi
  if grep -q '^labels close 44' "$log"; then fail "an item whose only ref is the base's own tip was closed"; fi
  assert_contains "$(cat "$log")" "settled: #33 is recorded as closed and nothing in the base backs it" \
    "a closure the record claims and no commit backs is named rather than left invisible"
  if grep -q '^labels close 99' "$log"; then fail "the item the run is working was closed"; fi
  assert_eq "$head_before" "$(git -C "$p" rev-parse main)" "and the sweep writes nothing to the tree"
}
case_land_aRequestRecordedOpenIsAskedAgain() {
  # files: tools/loop/close-arm.sh tools/loop/state.sh tools/loop/state-item.sh tools/loop/state-common.sh tools/loop/state-readers.sh tools/loop/lib.sh tools/loop/leftovers.sh tools/loop/evidence.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/report.sh tools/loop/worktree.sh tools/loop/shared.tsv tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-cases.sh tools/tooling.json
  # A request the run recorded as landed: request-open is answered again at the boundary (issue #1507):
  # a request the forge now takes records pr-merged and closes the item, a still-pending one counts its pass and
  # stops being asked after LOOP_REQUEST_OPEN_MAX_PASSES, where the report names it.
  local d p out log
  d=$(scratch); p=$(new_project); log="$d/arm.log"
  init_state "$p" 2 90
  run_state "$p" done 21 --result done --verdict closed --change fix-a-thing \
    --landing-state request-open --landing-request 9077 --landing-check "Build debug APK (all ABIs)" \
    --root-cause "the pending landing" >/dev/null || fail "could not record the first waiting request"
  run_state "$p" done 22 --result done --verdict closed --change fix-b-thing \
    --landing-state request-open --landing-request 9078 --landing-check "Offline gates" \
    --root-cause "the second pending landing" >/dev/null || fail "could not record the second waiting request"
  mkdir -p "$d/bin"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'case "$*" in'
    printf '%s\n' '  *headRefName*) printf "fix/issue-21-demo\\n" ;;'
    printf '%s\n' '  *) printf "{}\\n" ;;'
    printf '%s\n' 'esac'
  } > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  cat > "$d/arm-probe.sh" <<'EOS'
set -u
engine="$1"; root="$2"; log="$3"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$engine"
LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
source "$engine/lib.sh"
source "$engine/close-arm.sh"
dry_run=0; may_close=yes; worktree="$root"
loop_conf_value() { printf '3\n'; }
loop_labels() { printf 'labels %s\n' "$*" >> "$log"; return 0; }
loop_emit() { printf 'emit %s\n' "$*" >> "$log"; }
forge_merge_landing() {
  printf 'asked %s %s %s\n' "$1" "$2" "$3" >> "$log"
  case "$1" in
    21) forge_landing=forge; merged_branch="$3"; merged_sha="abc123"; merged_commits="abc123"; return 0 ;;
    22) forge_merge_pending_check="Offline gates"; forge_landing=request-open; return 2 ;;
  esac
  return 1
}


resume_request_open_landings
resume_request_open_landings
resume_request_open_landings
resume_request_open_landings
EOS
  : > "$log"
  ( cd "$p" && LOG="$log" PATH="$d/bin:$PATH" bash "$d/arm-probe.sh" "$LOOP_ENGINE" "$p" "$log" ) >/dev/null 2>&1 ||
    fail "the request-open resume arm could not run"
  assert_contains "$(cat "$log")" "asked 21 9077 fix/issue-21-demo" \
    "a request recorded open is asked of the forge again"
  assert_eq "pr-merged" "$(jq -r '.items[] | select(.issue == 21) | .landed.state' "$(state_file "$p")")" \
    "the arm records the outcome the forge answered"
  assert_eq "abc123" "$(jq -r '.items[] | select(.issue == 21) | .merged.sha' "$(state_file "$p")")" \
    "and the merge commit the forge named"
  assert_contains "$(cat "$log")" "labels close 21" \
    "a request the forge took closes the item"
  assert_eq "3" "$(jq -r '.items[] | select(.issue == 22) | .landed.passes' "$(state_file "$p")")" \
    "a request still pending counts its passes"
  assert_eq "3" "$(grep -c '^asked 22 ' "$log" || true)" \
    "and stops being asked after the configured passes"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "#22 request #9078" \
    "a request still pending after its passes is named in the report"
  assert_contains "$out" "not asked again" \
    "and the report says it is no longer asked"
}
case_leftovers_aCleanStartTakesItsOwnLeftoverDirtBack() {
  # files: tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/run.sh tools/loop/evidence.sh tools/loop/state.sh
  # A path that was clean when the run started and is dirty now was written by this run, so a phase that meets it takes
  # it back instead of calling it the caller's (issue #1511). Measured 2026-12-25: ` M openspec/specs/agent-issue-loop/
  # spec.md` — a stale child's downgrade of the slot requirement — was restored by no phase after the first one failed,
  # every later phase read it as the caller's own edit, and 27 items were cut at their landing over it.
  local d p out report
  d=$(scratch); p=$(new_project); report="$d/report.txt"
  mkdir -p "$p/openspec/specs"
  printf 'the shipped requirement\n' > "$p/openspec/specs/x.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "init the spec" >/dev/null 2>&1 ||
    fail "could not commit the spec"
  init_state "$p" 1 90
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; report="$3"; what="$4"
source "$here/lib.sh" 2>/dev/null || true
source "$here/evidence.sh" 2>/dev/null || true
source "$here/leftovers.sh"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
start=$(loop_start_tree_file)
case "$what" in
  clean) : > "$start" ;;
  dirty) printf ' M openspec/specs/x.md\n' > "$start" ;;
esac
printf 'a downgrade\n' > "$root/openspec/specs/x.md"
before=$(project_state)
after="$before"
restore_project_difference "$report" "$before" "$after" || true
EOS
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$report" clean 2>&1)
  assert_eq "the shipped requirement" "$(cat "$p/openspec/specs/x.md")" \
    "a path clean at the run's start is taken back even though the phase that met it did not write it: $out"
  assert_contains "$(cat "$report")" "LOOP-OUTSIDE-WRITE-RESTORED: openspec/specs/x.md" \
    "and the record names the path it put back"

  rm -f "$report"
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$report" dirty 2>&1)
  assert_eq "a downgrade" "$(cat "$p/openspec/specs/x.md")" \
    "while a path the run's own start found dirty is the caller's, and stays: $out"
  assert_contains "$(cat "$report")" "LOOP-OUTSIDE-WRITE-NOT-OURS: openspec/specs/x.md" \
    "and the record says it was not the run's to take back"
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
