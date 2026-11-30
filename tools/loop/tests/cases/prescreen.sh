#!/usr/bin/env bash
# The `prescreen#` cases — bodies only (issue #1130). the pre-screen: what a run queues, what it drops and what it refuses.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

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
# Whether an item was already attempted is held by git, not by the tracker, so the pre-screen asks git the
# same question `worktree.sh start-item` asks — asked on the branch *prefix*, because the slug is not known
# before the title is read (issue #175). A branch that carries a **finished** attempt — one archived change of
# its own plus a green verification record — is the owner's decision: the run may adopt it, and redoing it
# would throw a reviewed change away. The decision is recorded where a person reads it, before any item is
# picked and before a budget slot is spent on it; the start's own check stays the authoritative one.
case_prescreen_aFinishedAttemptBranchIsADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out base branch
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
