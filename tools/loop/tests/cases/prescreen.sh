#!/usr/bin/env bash
# The cases of group `prescreen`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'prescreen#ranksBugsFirstAndKeepsFeatures'
  printf '%s\n' 'prescreen#oneHarnessImprovementPerFourAppItems'
  printf '%s\n' 'prescreen#anItemOverTheReadsWindowIsRefused'
  printf '%s\n' 'prescreen#anUnpricedItemIsWorkedAndNamed'
  printf '%s\n' 'prescreen#theReadsWindowIsTheProfilesOwn'
  printf '%s\n' 'prescreen#aRefusedClassStillStopsTheScreen'
  printf '%s\n' 'prescreen#theRefusedVerdictNamesNoClassValue'
  printf '%s\n' 'prescreen#missingPathIsReportedNotRefused'
  printf '%s\n' 'prescreen#doesNotClaimJudgementGates'
  printf '%s\n' 'prescreen#refusesReservedLabelInSelection'
  printf '%s\n' 'prescreen#withoutTheOptInIsNeverQueued'
  printf '%s\n' 'prescreen#settledItemIsDropped'
  printf '%s\n' 'prescreen#aBlockedCandidateWaitsForItsPredecessor'
  printf '%s\n' 'prescreen#theRunHoldsWhatItsBlockedItemShares'
  printf '%s\n' 'prescreen#anEmptyBlockedVerdictBlocksNothing'
  printf '%s\n' 'prescreen#deviceItemIsAVerdictNotWork'
  printf '%s\n' 'prescreen#aHeldDeviceTheProbeAnswersIsWork'
  printf '%s\n' 'prescreen#aDeviceTheProjectAnswersIsWork'
  printf '%s\n' 'prescreen#aDeviceTheProbeRefusesStaysAVerdict'
  printf '%s\n' 'prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork'
  printf '%s\n' 'prescreen#readsTheVerdictsFromTheProfile'
  printf '%s\n' 'prescreen#aFinishedAttemptBranchIsADecision'
  printf '%s\n' 'prescreen#aBlockedAttemptBranchIsWork'
  printf '%s\n' 'prescreen#landedBranchIsNotADecision'
  printf '%s\n' 'prescreen#aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked'
  printf '%s\n' 'prescreen#itemAwaitingADecisionIsNotQueued'
  printf '%s\n' 'prescreen#aHoldWithNoDecisionIsNotADecision'
  printf '%s\n' 'prescreen#aHoldForReshapingNamesItsShapingLabel'
  printf '%s\n' 'prescreen#harnessItemsLeadTheQueue'
  printf '%s\n' 'prescreen#theQueueIsWrittenInRankOrder'
  printf '%s\n' 'prescreen#aPinnedItemLeadsTheQueue'
  printf '%s\n' 'prescreen#aProfileWithNoPinPinsNothing'
  printf '%s\n' 'prescreen#aRenamedLeadingCategoryLeads'
  printf '%s\n' 'prescreen#aContainerTypeIsNotWork'
  printf '%s\n' 'prescreen#priorityCategoriesAreReadFromTheProfile'
  printf '%s\n' 'prescreen#priorityDoesNotBypassTheGate'
  printf '%s\n' 'prescreen#anUndeclaredRoleStopsTheScreen'
  printf '%s\n' 'prescreen#anUndeclaredLeadingIntervalStopsTheScreen'
  printf '%s\n' 'prescreen#escalatedItemKeepsItsBranchAsEvidence'
  printf '%s\n' 'prescreen#refusalLeavesATraceInTheTracker'
  printf '%s\n' 'prescreen#aFixInTheSubmoduleIsAPersonsPatch'
  printf '%s\n' 'prescreen#aQuotedSubmodulePathIsEvidenceNotAClaim'
  printf '%s\n' 'prescreen#oneUnreadableCandidateDoesNotStopTheScreen'
  printf '%s\n' 'prescreen#anUnansweredTrackerIsNotAnEmptyQueue'
  printf '%s\n' 'prescreen#aTierAItemPassesUnchanged'
  printf '%s\n' 'prescreen#anIssueTwoOpenChangesNameIsRefused'
  printf '%s\n' 'prescreen#aChangeThatIsNoLongerReadyIsRefused'
  printf '%s\n' 'prescreen#aClosedItemIsNotSelected'
  printf '%s\n' 'prescreen#aReworkCutBranchIsWork'
  printf '%s\n' 'prescreen#anAheadBranchIsWorkNotAQuestion'
  printf '%s\n' 'prescreen#anAnsweredBranchIsWorkNotADecision'
  printf '%s\n' 'prescreen#anUnlistedAnswerDoesNotReworkTheBranch'
  printf '%s\n' 'prescreen#anAnswerSurvivesARebasedHead'
  printf '%s\n' 'prescreen#begunWorkLeadsTheQueue'
  printf '%s\n' 'prescreen#theBegunRankCostsOneReadPerCandidate'
  printf '%s\n' 'prescreen#anAnswerToAnotherAttemptDoesNotReworkTheBranch'
  printf '%s\n' 'prescreen#theScreenRecordsTheItemsEpic'
  printf '%s\n' 'prescreen#aContainerWhoseChildrenAllAwaitADecisionTakesNoSlot'
  printf '%s\n' 'prescreen#aContainerCutAtABoundTakesNoFurtherSlot'
  printf '%s\n' 'prescreen#thePreScreenArmEndsTheRunWhenNothingIsEligible'
  printf '%s\n' 'prescreen#aLowerBandIsWorkedBeforeAHigherOne'
  printf '%s\n' 'prescreen#theLadderBreaksATieInsideABand'
  printf '%s\n' 'prescreen#anUnscoredItemWaitsBehindTheScoredOnes'
  printf '%s\n' 'prescreen#thePinOutranksTheBand'
  printf '%s\n' 'prescreen#aConflictingRequestIsOfferedAsRework'
  printf '%s\n' 'prescreen#aReworkStopsAtItsBound'
  printf '%s\n' 'prescreen#anItemOverALiveBranchesPathIsDeferred'
  printf '%s\n' 'prescreen#aReworkTheTrackerWillNotOfferIsScreened'
  printf '%s\n' 'prescreen#aReworkLeadsTheQueue'
  printf '%s\n' 'prescreen#aFinishedAttemptOfItsOwnIsWorked'
  printf '%s\n' 'prescreen#theSnapshotAnswersWhatTheTrackerWould'
  printf '%s\n' 'prescreen#aBareInFlightMarkerIsNotAHold'
  printf '%s\n' 'prescreen#theKeptPatchRestoresTheChangeItsReadinessRefused'
  printf '%s\n' 'prescreen#theRepairEntryPointRestoresTheChangeDocs'
  # A change that owes no item (`x-issue: none`) is group `changes`: it is a statement about the change directory and not
  # about any item's selection (issue #1453).
  printf '%s\n' 'changes#aChangeWithNoIssueIsAccepted'
}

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
case_prescreen_anItemOverTheReadsWindowIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out d
  p=$(new_project); d=$(scratch)
  init_state "$p" 3 90
  # The cost clause a filed finding carries (issue #1311, `guidelines/Backlog.md` §4): the reads its whole work takes.
  # One item inside the window, one past it; the window itself is the profile's.
  cp -r "$(scenario six)" "$d/fixture" || fail "could not copy the fixture"
  jq 'map(if .number == 21 then .body += "\n- **Reads**: 40\n"
          elif .number == 22 then .body += "\n- **Reads**: 140\n"
          else . end)' "$d/fixture/issues.json" > "$d/fixture/issues.new" \
    && mv "$d/fixture/issues.new" "$d/fixture/issues.json" || fail "could not price the items"
  export GH_STUB_DIR; GH_STUB_DIR="$d/fixture"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an item inside the window is work"
  assert_eq "too-wide" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "an item past it is refused"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .reason')" \
    "it needs 140 reads against a window of 60" "and the refusal names both numbers"
  assert_not_contains "$(jq -r '.queue[].issue' "$(state_file "$p")")" "22" \
    "a refused item is not in the queue the run works from"
}

case_prescreen_anUnpricedItemIsWorkedAndNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  # No clause at all — every item filed before this rule — is *worked* and named unpriced (issue #1311): a rule that
  # refused the absence would refuse the whole backlog it was written for.
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an item recording no figure is still work"
  assert_eq "true" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .unpriced')" \
    "and the record says the figure was not measured"
}

case_prescreen_theReadsWindowIsTheProfilesOwn() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out d shipped
  p=$(new_project); d=$(scratch)
  init_state "$p" 3 90
  cp -r "$(scenario six)" "$d/fixture" || fail "could not copy the fixture"
  jq 'map(if .number == 21 then .body += "\n- **Reads**: 80\n" else . end)' "$d/fixture/issues.json" \
    > "$d/fixture/issues.new" && mv "$d/fixture/issues.new" "$d/fixture/issues.json" \
    || fail "could not price the item"
  export GH_STUB_DIR; GH_STUB_DIR="$d/fixture"
  # The number is the profile's and not a constant in the screen (issue #1311): a person slicing by hand and the
  # screen refusing by rule read the same figure, so it is written once.
  shipped=$(sed -n 's/^LOOP_ITEM_READS_MAX=//p' "$LOOP_ENGINE/loop.conf")
  assert_eq "60" "$shipped" "the shipped window is the measured one, 60 reads"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "too-wide" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "80 reads is past the shipped window of 60"
  # The configuration is the one override a case may hand a run (`LOOP_CONF`), so the widened window is a real
  # profile and not a rewrite of the shipped file.
  sed 's/^LOOP_ITEM_READS_MAX=.*/LOOP_ITEM_READS_MAX=90/' "$LOOP_ENGINE/loop.conf" > "$d/wider.conf" || fail "no conf"
  out=$(cd "$p" && LOOP_CONF="$d/wider.conf" bash "$LOOP_ENGINE/prescreen.sh" --json 2>&1) \
    || fail "the pre-screen failed on a widened window: $out"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "the same item is work under a window the profile widened"
  sed 's/^LOOP_ITEM_READS_MAX=.*/LOOP_ITEM_READS_MAX=0/' "$LOOP_ENGINE/loop.conf" > "$d/off.conf" || fail "no conf"
  out=$(cd "$p" && LOOP_CONF="$d/off.conf" bash "$LOOP_ENGINE/prescreen.sh" --json 2>&1) \
    || fail "the pre-screen failed with the rule off: $out"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "and a window of zero switches the rule off rather than refusing everything"
}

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
case_prescreen_oneUnreadableCandidateDoesNotStopTheScreen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local p out status reason
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # A candidate is read on its own only when no snapshot holds it (issue #1281): the snapshot is the run's one read of the
  # whole backlog, and an item it carries cannot be unreadable on its own — a tracker that cannot answer for one item
  # fails the list read instead, which is `anUnansweredTrackerIsNotAnEmptyQueue` below. So the refusal of the snapshot read
  # is what puts this case on the path it names, and it is the path every run took before the snapshot existed.
  export GH_STUB_TRANSIENT_FAIL='--limit 500' GH_STUB_TRANSIENT_TIMES=1 GH_STUB_TRANSIENT_STATE="$p/transient"
  export ISSUES_GH_RETRY_DELAYS=""
  export GH_STUB_READ_FAIL="gh issue view 21 "
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  unset GH_STUB_READ_FAIL GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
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
case_prescreen_anUnansweredTrackerIsNotAnEmptyQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local p status err
  p=$(new_project)
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The snapshot read is refused first, so every candidate is read on its own and all of them fail (issue #1281): a run
  # whose snapshot answers needs the *list* read to fail to reach this state, and that refusal is the next line of this
  # case's own scenario — the fallback is what is under test here.
  export GH_STUB_TRANSIENT_FAIL='--limit 500' GH_STUB_TRANSIENT_TIMES=1 GH_STUB_TRANSIENT_STATE="$p/transient"
  export ISSUES_GH_RETRY_DELAYS=""
  export GH_STUB_READ_FAIL="gh issue view"
  run_prescreen "$p" --json >/dev/null 2>"$p/prescreen.err"; status=$?
  unset GH_STUB_READ_FAIL GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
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
case_prescreen_aHeldDeviceTheProbeAnswersIsWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # #82 is how this project parks device work: `status/on-hold` beside `agent/needs-device`. The hold is read before the
  # device branch, so without the probe's answer being asked first the item is excluded as `held` and the probe exists
  # for nothing — measured 2026-12-24 on #124.
  printf '%s\n' '#!/usr/bin/env bash' \
    "printf 'LOOP-DEVICE-ATTACHED: attached serial=selftest-1\\n'" \
    'exit 0' > "$p/tools/probe-yes.sh"
  chmod 755 "$p/tools/probe-yes.sh"
  jq '.checks.deviceAttached = "tools/probe-yes.sh"' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not declare the answering probe"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device-held)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a held device item the probe answers is workable"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 82) | .verdict')" \
    "the hold does not outrank the device the project answered for"
}
case_prescreen_deviceItemIsAVerdictNotWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # A project with no probe declared is the pre-#1660 rule, and the default every project gets (#1660).
  jq 'del(.checks.deviceAttached)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not remove the device probe"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "a device-gated item is not host work"
  assert_eq "needs-device" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .verdict')" \
    "its verdict is the device, decided by a script"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .reason')" "device" "the reason names it"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "no agent process is spent on it"
}
case_prescreen_aDeviceTheProjectAnswersIsWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # The probe is the project's, and its exit status is the whole answer (#1660): 0 means a device a child may drive.
  printf '%s\n' '#!/usr/bin/env bash' \
    "printf 'LOOP-DEVICE-ATTACHED: attached serial=selftest-1\\n'" \
    'exit 0' > "$p/tools/probe-yes.sh"
  chmod 755 "$p/tools/probe-yes.sh"
  jq '.checks.deviceAttached = "tools/probe-yes.sh"' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not declare the answering probe"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a device the project's probe answers leaves the item workable"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .verdict')" \
    "and it keeps the verdict the screen gave it"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "so it is offered to the queue"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .evidence')" "selftest-1" \
    "and its record names the device that answered"
}
case_prescreen_aDeviceTheProbeRefusesStaysAVerdict() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # A probe that is there and refuses is not the same as no probe at all: the item stays the device verdict, and the
  # probe's own line is the evidence the next reader sees (#1660).
  printf '%s\n' '#!/usr/bin/env bash' \
    "printf 'LOOP-DEVICE-ATTACHED: none — slot 1 does not own the device\\n'" \
    'exit 1' > "$p/tools/probe-no.sh"
  chmod 755 "$p/tools/probe-no.sh"
  jq '.checks.deviceAttached = "tools/probe-no.sh"' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not declare the refusing probe"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "a refused device is not host work"
  assert_eq "needs-device" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 81) | .verdict')" \
    "the verdict is unchanged"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "and nothing is queued"
}
case_prescreen_aDeviceWithoutTheItemsSurfaceIsNoWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # The probe answers for the slot but names the surface it found, and the profile ties `car` to `automotive`
  # (issue #1748): the car item keeps the device verdict the child would have spent a cycle on, and the
  # verification item — a category the profile names no surface for — is offered by the very same answer.
  printf '%s\n' '#!/usr/bin/env bash' \
    "printf 'LOOP-DEVICE-ATTACHED: attached serial=selftest-phone kind=emulator surface=phone\\n'" \
    'exit 0' > "$p/tools/probe-phone.sh"
  chmod 755 "$p/tools/probe-phone.sh"
  jq '.checks.deviceAttached = "tools/probe-phone.sh"' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not declare the answering probe"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario device-surface)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a serving answer beside a refused one is still host work"
  assert_eq "needs-device" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 83) | .verdict')" \
    "a car item the phone's surface does not serve keeps the device verdict"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 84) | .verdict')" \
    "a category the profile names no surface for is served by the same answer"
}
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
case_prescreen_aFinishedAttemptBranchIsADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A finished attempt is the owner's question when the base **cannot** be fast-forwarded to it (issue #1135): a head
  # the base could take without a replay is work, and `prescreen#anAheadBranchIsWorkNotAQuestion` covers it. So this
  # case builds the shape that still needs a person — an attempt whose branch the base has moved past.
  local p out base branch
  p=$(new_project)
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
  # The base moves past the attempt, which is the one shape a fast-forward cannot take.
  printf 'the base moved\n' > "$p/moved.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the base moved on" >/dev/null 2>&1 ||
    fail "could not move the base"
  init_state "$p" 3 90
  # …and one whose branch carries nothing of its own: the verdict is about the commits, not about the name
  git -C "$p" branch fix/issue-22-carried-nothing HEAD

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "a branch the base moved past is the item's own work, not the owner's question (#1588, the owner's rule of 2026-12-21)"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .rework')" \
    "the row names the branch the worker continues"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" \
    "$branch" "the reason names the branch that carries the work"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a branch that carries no commit of its own leaves the item eligible"
  assert_eq "1" "$(jq -r '[.queue[]? | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "the rework is queued as work"
  assert_eq "0" "$(jq -r '[.excluded[]? | select(.issue == 21)] | length' "$(state_file "$p")")" \
    "and it is not recorded as a decision"
}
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
case_prescreen_anUnlistedAnswerDoesNotReworkTheBranch() {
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
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" checkout -q main
  head=$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")
  question="branch $branch carries a commit the run's base does not — a previous attempt's work is on it (head $head)"
  s="$d/scenario"
  cp -r "$(scenario six)" "$s"
  jq --arg q "$question" --arg b "$branch" '
    map(if .number == 21 then . + {comments: [
      {author: {login: "Framstag"}, createdAt: "2026-11-10T04:10:00Z", body: ($q + "\n\nEvidence: " + $b)},
      {author: {login: "outsider"}, createdAt: "2026-11-10T05:40:15Z",
       body: ("Decision: abandon the branch\n<!-- answers: " + $q + " -->")}
    ]} else . end)' "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not record the outsider answer on its item"
  export GH_STUB_DIR="$s"
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an answer by an unlisted author does not settle the branch question"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .rework // ""')" \
    "the branch stays the item's own attempt, to continue rather than set aside"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*' | grep -c . || true)" \
    "and no leftover branch is made as it would be for the owner's answer"
  assert_eq "21" "$(jq -r '.queue[] | select(.issue == 21) | .issue' "$(state_file "$p")")" \
    "the item is queued as its own attempt rather than an answer it never got"
}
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
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an answered attempt is the item's work again (#1588) — the answer is not asked a second time"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .rework')" \
    "and the item continues the very branch the question was about"
  assert_eq "$head" "$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")" \
    "and the attempt the question is about is not set aside"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*' | grep -c . || true)" \
    "no leftover branch is made for it"
}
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
  # A run holds a bounded number of epics in flight (the owner's question, 2027-01-01). The state now names epic 906
  # as open through #21, so with a bound of one a task in **another** epic waits — and a sibling of the epic already
  # in flight does not, because finishing that one is the point.
  LOOP_EPIC_WIP=1
  export LOOP_EPIC_WIP
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed with an epic in flight"
  assert_eq "defer" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 24) | .verdict')" \
    "a task in an epic this run has not touched waits while the run holds its bound of epics"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 24) | .reason')" "epic(s) in flight" \
    "and the deferral names the epics it waits on"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a sibling of the epic already in flight is still work, because finishing it is what closes the epic"
  unset LOOP_EPIC_WIP
}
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
case_prescreen_aContainerTypeIsNotWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 3 90
  # The live change a task names is on the tree before the first screen (issue #1883): the arm asks whether the
  # change the item's prose names is in the live family, and a change that is not there is not live.
  mkdir -p "$p/openspec/changes/the-factory-measures-itself" &&
    printf -- '- [ ] 2.3 the row this item names\n' > "$p/openspec/changes/the-factory-measures-itself/tasks.md" &&
    printf 'schema: spec-driven\nx-issue: 99\n' > "$p/openspec/changes/the-factory-measures-itself/.openspec.yaml" ||
    fail "could not put the live change on the fixture's tree"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario container)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "a screen with work beside the container still selects"
  assert_eq "container" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 95) | .verdict')" \
    "an item whose type the profile declares a container is not worked"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 95) | .reason')" "container" \
    "the reason names the type as the reason"
  assert_eq "2" "$(jq -r '.queue | length' "$(state_file "$p")")" "only the two items that are work reach the queue"
  assert_eq "96" "$(jq -r '.queue[0].issue' "$(state_file "$p")")" \
    "an item of another type is work like any other"
  # The type is the tracker's classification and not the only reading of the item (issue #1883): `#97` carries
  # `Bug` and opens "## Container — split into children", which is a statement about the work, not a label.
  assert_eq "container" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 97) | .verdict')" \
    "an item that says it is a container in its own words is not worked, whatever its type"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 97) | .reason')" "its own words" \
    "and the refusal says which reading decided it"
  # A task of a change the tree already holds is deferred, not worked (issue #1883): the change is the plan and it
  # carries the row, so a second item over it produces a second plan the forge cannot merge with the first.
  assert_eq "defer" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 98) | .verdict')" \
    "a task of a live change waits for the change instead of being worked"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 98) | .reason')" "the-factory-measures-itself" \
    "and the deferral names the change the task belongs to"
  # …and the item the change belongs to is the plan, so it is *not* deferred by the same arm (issue #1883): the
  # change's own `x-issue` names it, and an item that owns its change keeps its place in the queue.
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 99) | .verdict')" \
    "the item that owns the live change is work, not a task of it"
  # The same item once the change has landed is at the end of the case: the live family no longer holds it, so
  # nothing defers it. The screens between here and there need the change on the tree.
  # The same tree with the role declared empty: the type is then no container, so the guard refuses nothing and
  # both items are work. That is what tells a comparison against the profile's value from a literal in the engine.
  jq '.roles.containerType = ""' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not empty the container role"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "the screen failed with no container role"
  assert_eq "3" "$(jq -r '.queue | length' "$(state_file "$p")")" \
    "with no container declared, every typed item is work"
  # …and emptying the type role does not make the item that says it is a container into work: the two readings
  # are independent, which is what keeps this arm from being a second spelling of the one above (issue #1883).
  assert_eq "container" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 97) | .verdict')" \
    "a container in its own words stays one when the type role is empty"
  # …and a task of a change that has landed is offered again: the arm asks the live family, so the moment the
  # change is not in it the item is work like any other (issue #1883).
  rm -rf "$p/openspec/changes/the-factory-measures-itself"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err") || fail "the screen failed with the change gone"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 98) | .verdict')" \
    "a task whose change has landed is offered again"
}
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
case_prescreen_anAheadBranchIsWorkNotAQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A head the base can be fast-forwarded to is the shape an answer produces, so the pre-screen does not ask about it a
  # second time (issue #1135). Measured 2026-11-30: #1129 and #1130 were answered `--continue` at 11:05Z, the branch
  # question was written again at 11:22Z, the epic's head vanished from the ready set and the chain's focus guard
  # stopped the run within seconds — a third restart of that day for a branch git could have merged. The item is still
  # excluded with the branch as its evidence, because that is what `adopt_finished_exclusions` merges in the same run;
  # what is not written is the second question. The divergent shape keeps its question, because a replay can conflict.
  local p base branch out question
  p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse --abbrev-ref HEAD)

  # The finished attempt: a verified change on the item's own branch, one commit ahead of the base and none behind.
  branch="fix/issue-21-a-fast-forward-the-run-can-take"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adoptable/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adoptable/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adoptable/evidence/TEST-adoptable.xml"
  printf 'the adopted change\n' > "$p/adopted.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the adopted change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the finished attempt"
  git -C "$p" checkout -q "$base"

  assert_eq "adoptable" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "a verified change one commit ahead of the base and none behind it is adoptable"

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')" "fast-forward" \
    "the record says the branch is a fast-forward the run adopts, not a question it asks"
  assert_eq "$branch" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "with the branch as its evidence, which is what the adoption path merges"
  assert_eq "$branch" "$(jq -r '.excluded[] | select(.issue == 21) | .evidence' "$(state_file "$p")")" \
    "the state carries the same evidence, so the run adopts it without asking again"
  # What the chain's focus guard reads is the record this run writes, so the case asserts it: an item whose head can be
  # fast-forwarded to is recorded as already escalated, which is the flag `run.sh`'s escalation step reads to write no
  # second question and no label for it.
  assert_eq "true" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .alreadyEscalated')" \
    "the adoptable branch is recorded as already escalated, so the run writes no second question for it"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "and no decision label reaches the tracker, so the chain's focus guard still sees its head"

  # …and the divergent shape keeps the question: the same branch, with one commit on the base it lacks, so a replay
  # onto the base can conflict and only a person can decide it. The state is initialised **after** the base commit, so
  # the recorded base is the head the branch must be replayed onto.
  p=$(new_project)
  base=$(git -C "$p" rev-parse --abbrev-ref HEAD)
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-02-fix-diverged/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-02-fix-diverged/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-02-fix-diverged/evidence/TEST-diverged.xml"
  printf 'the diverged change\n' > "$p/diverged.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the diverged change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the diverged attempt"
  git -C "$p" checkout -q "$base"
  printf 'a commit the branch does not have\n' > "$p/on-the-base.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the base moved on" >/dev/null 2>&1 ||
    fail "could not commit on the base"
  init_state "$p" 3 90

  assert_eq "diverged" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "a branch ahead of the base and behind it is its own state, not adoptable"

  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json) || fail "the second pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "the divergent shape is the item's own work now (#1588) — a replay the worker does, not a question it asks"
  question=$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason')
  assert_contains "$question" "$branch" "the reason names the branch it is about"
  assert_eq "$branch" "$(jq -r '.queue[] | select(.issue == 21) | .rework' "$(state_file "$p")")" \
    "the state queues it as work on that branch"
}
case_prescreen_thePreScreenArmEndsTheRunWhenNothingIsEligible() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/prescreen-arm.sh tools/loop/prescreen.sh tools/loop/report.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out status events d
  p=$(new_project); d=$(scratch); stub_success "$d"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  events="$p/.pi/issue-loop/run-events.jsonl"
  # Every item of this backlog awaits a decision, so the pre-screen answers `3` — the arm's own "nothing eligible"
  # verdict, and the one arm of its three that ends a run as a stopped clock rather than as a failure. The run
  # enters at that arm: nothing before it exists (no worktree, no child, no gate), so the case pays no phase's work
  # and reads what the arm itself leaves behind.
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "nothing eligible is a stopped clock, not a failed run: $out"
  # The entry keeps both `progress pre-screen` sites, and the second prints the status the arm handed back — which
  # is what keeps one phase reported twice, by the entry, instead of a body that reports itself.
  assert_contains "$out" "finished (exit 3)" "the arm's status reaches the entry's own site: $out"
  assert_not_contains "$out" "worktree-started" "the run stopped before a tree existed"
  assert_eq "" "$(jq -r 'select(.kind == "worktree-started") | .kind' "$events")" "and it recorded no tree of its own"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "the arm let a worktree be created before it decided the run"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  # The arm's own end, and the state it re-read on the way there: the event it emits, the queue that holds no item,
  # and the base the adoption step left behind.
  assert_eq "1" "$(jq -r 'select(.kind == "nothing-eligible-queue") | .kind' "$events" | grep -c . || true)" \
    "the arm records its own end and only once"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "and the queue it wrote holds no item"
  assert_eq "$(git -C "$p" rev-parse HEAD)" "$(jq -r '.run.base // ""' "$(state_file "$p")")" \
    "the base the arm re-read is the run's own, recorded before the tree that never exists"
}
case_prescreen_aLowerBandIsWorkedBeforeAHigherOne() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario bands-order)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "52 51" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the lower band leads even though the ladder would put the other item first"
  assert_eq "p1" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 52) | .band')" \
    "the leading record names the band it led with"
  assert_eq "p3" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 51) | .band')" \
    "the waiting record names its own band"
}
case_prescreen_theLadderBreaksATieInsideABand() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario bands-ladder)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "55 53 54" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "inside one band the leading category's bug leads, then the class order breaks the tie"
  assert_eq "p2" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 55) | .band')" \
    "the tie is broken inside the band all three carry"
}
case_prescreen_anUnscoredItemWaitsBehindTheScoredOnes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario bands-unscored)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "57 56" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "an unscored item waits behind the scored ones"
  assert_eq "null" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 56) | .band')" \
    "the unscored record says it carries no band"
  assert_eq "p3" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 57) | .band')" \
    "the scored record names the band it carries"
}
case_prescreen_thePinOutranksTheBand() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario bands-pin)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "58 59" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | sort_by(.rank) | [.[].issue] | join(" ")')" \
    "the pinned item leads whatever band it carries"
  assert_eq "1" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 58) | .rank')" \
    "the pinned item takes rank 1 over the item with the lower band"
  assert_eq "p0" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 59) | .band')" \
    "the item behind the pin keeps its band in its record"
}
case_prescreen_aBranchThatWasOnlyBehindTheBaseIsWorkedNotParked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/leftovers.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/state.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/shared.tsv tools/issues/tests/fixtures/gh tools/pi-child-events.sh tools/tooling.json
  # The branch was only behind the base: the boundary pass offers it to the rebase before the branch-state question is
  # asked, so the second read answers a state the run may work and no question is filed. A dry run skips the pass and
  # writes nothing.
  local d p origin base branch out state p2 base2 branch2
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-an-attempt"
  git -C "$p" checkout -q -b "$branch" "$base" || fail "could not make the attempt branch"
  printf 'the attempt\n' > "$p/attempt.txt"
  git -C "$p" add attempt.txt >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm 'fix: the attempt (#21)' >/dev/null 2>&1 || fail "could not commit the attempt"
  git -C "$p" push -q --set-upstream origin "$branch" >/dev/null 2>&1 || fail "could not publish the attempt"
  git -C "$p" fetch -q origin >/dev/null 2>&1 || true
  git -C "$p" checkout -q main || fail "could not return to the base"
  init_state "$p" 3 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "the worktree could not be created"
  printf 'the base moved\n' > "$p/moved.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm 'chore: the base moved on' >/dev/null 2>&1 || fail "could not move the base"
  export GH_STUB_DIR="$d/gh" GH_STUB_REPO="$p" GH_STUB_RECORD="$d/gh.log"
  mkdir -p "$GH_STUB_DIR"; : > "$GH_STUB_RECORD"
  cp -R "$(scenario six)/." "$GH_STUB_DIR/" || fail "could not copy the fixture"
  printf 'owner\n' > "$GH_STUB_DIR/login.txt"
  printf '%s\n' "[{\"number\":41,\"state\":\"OPEN\",\"headRefName\":\"$branch\",\"baseRefName\":\"main\",\"mergeable\":\"CONFLICTING\",\"author\":{\"login\":\"owner\"},\"statusCheckRollup\":[]}]" \
    > "$GH_STUB_DIR/prs.json"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed: $out"
  git -C "$p" merge-base --is-ancestor main "$branch" \
    || fail "the boundary pass did not rebase the branch that was only behind the base"
  state=$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)
  assert_eq "unfinished" "$state" "the second read answers a state the run may work"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "the item is queued as work"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for it"
  # A dry run writes nothing and skips the pass: the branch stays behind the base the dry run left it at.
  p2=$(new_project); base2=$(git -C "$p2" rev-parse HEAD); branch2="fix/issue-21-an-attempt"
  git -C "$p2" checkout -q -b "$branch2" "$base2" || fail "could not make the dry-run attempt branch"
  printf 'the attempt\n' > "$p2/attempt.txt"
  git -C "$p2" add attempt.txt >/dev/null 2>&1
  git -C "$p2" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm 'fix: the attempt (#21)' >/dev/null 2>&1 || fail "could not commit the dry-run attempt"
  git -C "$p2" checkout -q main || fail "could not return to the dry-run base"
  printf 'the base moved\n' > "$p2/moved.txt"
  git -C "$p2" add -A >/dev/null 2>&1
  git -C "$p2" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm 'chore: the base moved on' >/dev/null 2>&1 || fail "could not move the dry-run base"
  init_state "$p2" 3 90
  export GH_STUB_DIR="$d/gh-dry" GH_STUB_REPO="$p2" GH_STUB_RECORD="$d/gh-dry.log"
  mkdir -p "$GH_STUB_DIR"; : > "$GH_STUB_RECORD"
  cp -R "$(scenario six)/." "$GH_STUB_DIR/" || fail "could not copy the dry-run fixture"
  printf 'owner\n' > "$GH_STUB_DIR/login.txt"
  printf '%s\n' "[{\"number\":41,\"state\":\"OPEN\",\"headRefName\":\"$branch2\",\"baseRefName\":\"main\",\"mergeable\":\"CONFLICTING\",\"author\":{\"login\":\"owner\"},\"statusCheckRollup\":[]}]" \
    > "$GH_STUB_DIR/prs.json"
  run_prescreen "$p2" --json --dry-run >/dev/null 2>&1 || fail "the dry-run pre-screen failed"
  if git -C "$p2" merge-base --is-ancestor main "$branch2" 2>/dev/null; then
    fail "a dry run rebased the branch"
  fi
}

case_prescreen_anAnswerSurvivesARebasedHead() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools
  local d p s base branch head answered question out leftover
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-a-rebased-attempt"
  git -C "$p" checkout -q -b "$branch" "$base"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-rebased/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-rebased/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-rebased/evidence/TEST-rebased.xml"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-rebased/evidence/review-failed-round-1.md"
  printf 'the previous attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" ||
    fail "could not commit the previous attempt"
  # The head the question was asked about, before the boundary pass rebased the branch onto a moved base.
  answered=$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -q --allow-empty \
    -m "fix: the pass rebased this branch onto a moved base (#21)" ||
    fail "could not rebase the branch in the fixture"
  head=$(git -C "$p" rev-parse --short=12 "refs/heads/$branch")
  [ "$answered" != "$head" ] || fail "the fixture's rebase did not move the head"
  git -C "$p" checkout -q main
  question="branch $branch carries a commit the run's base does not — a previous attempt's work is on it (head $answered)"
  s="$d/scenario"
  cp -r "$(scenario six)" "$s"
  jq --arg q "$question" --arg b "$branch" '
    map(if .number == 21 then . + {comments: [
      {author: {login: "Framstag"}, createdAt: "2026-12-20T19:50:00Z", body: ($q + "\n\nEvidence: " + $b)},
      {author: {login: "Framstag"}, createdAt: "2026-12-20T19:57:00Z",
       body: ("Decision: continue from the branch\n<!-- answers: " + $q + " -->")}
    ]} else . end)' "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not record the answer on its item"
  export GH_STUB_DIR="$s"
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an answer bound to a head the pass has since rewritten is still this branch's answer (issue #1575)"
  leftover=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$leftover" ] || fail "the answered attempt was not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  if [ -n "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .reason' | grep -F "$question" || true)" ]; then
    fail "the question was asked a second time after the pass rewrote the head it names"
  fi
}

case_prescreen_aConflictingRequestIsOfferedAsRework() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/lib.sh
  # A request that no longer takes the base is the item's own work (#1586). The boundary records the branch and the
  # paths, and the pre-screen offers the item as work that continues that branch — not as the waiting request, whose
  # check would never finish, and not as the owner's decision, because continuing is what this verdict does by itself.
  local p out f
  p=$(new_project)
  init_state "$p" 5 90
  # The branch the record names exists and carries the attempt's archived change, which is what the branch rule reads:
  # without the rework's branch, that rule would hand the item back to its owner as a finished attempt.
  git -C "$p" checkout -q -b fix/issue-22-the-work
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the attempt (#22)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" checkout -q -
  run_state "$p" init --items 5 --minutes 90 --base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 || true
  # The record is written after `init`, which resets the state file: a record written before it would be wiped and the
  # case would then assert nothing but the default verdict.
  run_state "$p" rework-owed 22 \
    --branch fix/issue-22-the-work --paths "tools/loop/run.sh tools/loop/layout.tsv" >/dev/null ||
    fail "the boundary's record could not be written"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a conflicting request is offered as work, not left for its owner"
  assert_eq "fix/issue-22-the-work" \
    "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .rework')" \
    "and the record names the branch the attempt is continued on"
  f=$(state_file "$p")
  assert_eq "fix/issue-22-the-work" "$(jq -r '.queue[] | select(.issue == 22) | .rework' "$f")" \
    "the queue carries it to the start phase, which passes it to start-item"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .reason')" \
    "no longer takes the base" "and the record says why it is work rather than a waiting request"
}

case_prescreen_aReworkStopsAtItsBound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/state-item.sh tools/loop/labels.sh
  # A conflict no worker resolves comes back at every boundary pass (#1584), and each rework is a whole item cycle.
  # The bound is what makes the drain terminate: past `LOOP_REWORK_ATTEMPTS` the item is the owner's, with the paths
  # named, instead of a third attempt nobody asked for.
  local p out f
  p=$(new_project)
  git -C "$p" checkout -q -b fix/issue-22-the-work
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the attempt (#22)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" checkout -q -
  run_state "$p" init --items 5 --minutes 90 --base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 || true
  # The same branch recorded twice is two attempts: the count is the branch's, not the record's.
  run_state "$p" rework-owed 22 --branch fix/issue-22-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the first record could not be written"
  # A boundary pass that re-observes the same conflict is the same attempt (#1588): only a worker turn moves the count.
  run_state "$p" rework-owed 22 --branch fix/issue-22-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the second record could not be written"
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '.excluded[] | select(.issue == 22) | .attempts' "$f")" \
    "a second observation of the same conflict is not a second attempt"
  run_state "$p" rework-started 22 >/dev/null || fail "the start's marker could not be written"
  run_state "$p" rework-owed 22 --branch fix/issue-22-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the record after the worker turn could not be written"
  assert_eq "2" "$(jq -r '.excluded[] | select(.issue == 22) | .attempts' "$f")" \
    "a worker turn that the base refused again is the second attempt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "needs-decision" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "past its bound the rework is the owner's, not a third attempt"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .evidence')" \
    "tools/loop/run.sh" "and the paths it refused over are named for the person answering"
  assert_eq "" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .rework // ""')" \
    "and the item is no longer offered as a rework"
}

case_prescreen_anItemOverALiveBranchesPathIsDeferred() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/labels.sh
  # Two items over one file cannot both land (#1584): the second is a rework before it is a request. An item whose own
  # text names a path a live request already changes is deferred — never parked, because the branch that holds the
  # path releases it the moment it lands or closes.
  local p out d base branch
  p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  branch="fix/issue-21-the-live-one"
  git -C "$p" checkout -q -b "$branch" "$base"
  printf 'the live change\n' > "$p/tools/tooling.json"
  git -C "$p" add tools/tooling.json >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the live change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the live change"
  git -C "$p" push -q --set-upstream origin "$branch" >/dev/null 2>&1 || fail "could not publish the live change"
  git -C "$p" checkout -q main || fail "could not return to the base"
  git -C "$p" fetch -q origin >/dev/null 2>&1 || true
  init_state "$p" 5 90
  d=$(mktemp -d)
  export GH_STUB_DIR="$d/gh" GH_STUB_REPO="$p" GH_STUB_RECORD="$d/gh.log"
  mkdir -p "$GH_STUB_DIR"; : > "$GH_STUB_RECORD"
  cp -R "$(scenario six)/." "$GH_STUB_DIR/" || fail "could not copy the fixture"
  printf 'owner\n' > "$GH_STUB_DIR/login.txt"
  printf '%s\n' "[{\"number\":41,\"state\":\"OPEN\",\"headRefName\":\"$branch\",\"baseRefName\":\"main\",\"mergeable\":\"BLOCKED\",\"author\":{\"login\":\"owner\"},\"statusCheckRollup\":[]}]" \
    > "$GH_STUB_DIR/prs.json"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed: $out"
  # Issue 21's body names `tools/tooling.json` — the path the live branch changes.
  assert_eq "defer" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an item naming a path a live request changes is deferred"
  assert_contains "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .evidence')" \
    "tools/tooling.json" "and the path that holds it is named"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "a deferral writes no decision label: the state is the owner's and the branch's"
  rm -rf "$d"
}

case_prescreen_aReworkTheTrackerWillNotOfferIsScreened() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/state-item.sh
  # The drain is armed and must be able to fire (#1584). A rework item whose own labels still say `in-flight` — an earlier
  # run held it — is not a candidate the tracker offers, so the record this run wrote is the authority that puts it back
  # on the screen. Measured 2026-12-21: five records, none screened, none worked.
  local p out d
  p=$(new_project)
  git -C "$p" checkout -q -b fix/issue-26-the-work
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the attempt (#26)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" checkout -q -
  run_state "$p" init --items 5 --minutes 90 --base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 || true
  run_state "$p" rework-owed 26 --branch fix/issue-26-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the boundary's record could not be written"
  # The label an earlier run left: `agent/in-progress`, which the eligible-only list filters out — the shape the five
  # records of 2026-12-21 had and the reason none of them was screened.
  d=$(mktemp -d); cp -R "$(scenario six)/." "$d/" || fail "could not copy the fixture"
  jq -c 'map(if .number == 26 then .labels = ((.labels // []) + ["agent/in-progress"]) else . end)' \
    "$d/issues.json" > "$d/issues.json.new" && mv "$d/issues.json.new" "$d/issues.json" ||
    fail "could not add the stale in-progress label"
  # A record can outlive the item it names (#1588): a closed item is settled, never work, however much of its branch is
  # still around.
  jq -c 'map(if .number == 25 then .state = "CLOSED" else . end)' \
    "$d/issues.json" > "$d/issues.json.new" && mv "$d/issues.json.new" "$d/issues.json" ||
    fail "could not close the fixture item"
  run_state "$p" rework-owed 25 --branch fix/issue-25-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the record for the closed item could not be written"
  export GH_STUB_DIR="$d"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .verdict')" \
    "the item the tracker refuses as in-flight is still screened, because the run's own record says it holds the work"
  assert_eq "fix/issue-26-the-work" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .rework')" \
    "and the branch it continues is the record's"
  assert_eq "settled" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" \
    "a closed item whose branch still has a record is settled, not work"
}

case_prescreen_aBareInFlightMarkerIsNotAHold() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/state-item.sh tools/tooling.json
  # `status/in-flight` is a person's marker (`update-issue/SKILL.md`), not the loop's, and the loop never writes it;
  # the loop's own per-item live claim is `agent/in-progress` (written at `pick`, removed at `unpick`). An item is
  # held only on a live claim — that mark, or the run's own record — so a bare marker whose change is gone screens
  # normally, and the run names it so a person can see which item it walked past (issue #1773).
  local p out d
  p=$(new_project)
  init_state "$p" 5 90
  d=$(mktemp -d); cp -R "$(scenario six)/." "$d/" || fail "could not copy the fixture"
  # #26 is stripped back to the bare marker (no live claim); #22 carries the loop's own `agent/in-progress` mark and
  # #23 is named by the run's own record — both are live claims, whatever else the tracker holds.
  jq -c 'map(
      if .number == 26 then .labels = ((.labels // []) | map(select(.name != "agent/in-progress")))
      elif .number == 22 then .labels = ((.labels // []) | map(select(.name != "status/open")) + [{"name":"status/in-flight"},{"name":"agent/in-progress"}])
      elif .number == 23 then .labels = ((.labels // []) | map(select(.name != "status/open")) + [{"name":"status/in-flight"}])
      else . end)' \
    "$d/issues.json" > "$d/issues.json.new" && mv "$d/issues.json.new" "$d/issues.json" ||
    fail "could not shape the fixture"
  run_state "$p" projection 23 --in-flight yes >/dev/null 2>&1 ||
    fail "the run's in-flight record could not be written"
  export GH_STUB_DIR="$d"
  out=$(run_prescreen "$p" --json 2>"$d/err") || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 26) | .verdict')" \
    "a bare status/in-flight marker holds nothing — the item is screened"
  assert_contains "$(cat "$d/err")" "status/in-flight" "the run names the stale marker on the item it walked past"
  assert_eq "in-flight" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "the loop's own agent/in-progress mark is a live claim and holds the item"
  assert_eq "in-flight" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 23) | .verdict')" \
    "an item the run's own record names is a live claim and holds the item"
}

case_prescreen_aReworkLeadsTheQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/state-item.sh
  # Closing existing work before starting new work (#1584, the owner's rule): a request whose branch already carries the
  # work leads the queue ahead of every fresh item, because each fresh item over a live file set is one more branch the
  # forge cannot take. The pin still wins, and nothing is excluded by this.
  local p out f
  p=$(new_project)
  git -C "$p" checkout -q -b fix/issue-22-the-work
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the attempt (#22)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" checkout -q -
  run_state "$p" init --items 5 --minutes 90 --base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 || true
  run_state "$p" rework-owed 22 --branch fix/issue-22-the-work --paths "tools/loop/run.sh" >/dev/null ||
    fail "the boundary's record could not be written"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  f=$(state_file "$p")
  assert_eq "22" "$(jq -r '.queue[0].issue' "$f")" \
    "the rework leads the queue: existing work is landed before new work is started"
  assert_eq "1" "$(jq -r '.queue[0].rank' "$f")" "and it holds rank 1"
  assert_eq "5" "$(printf '%s' "$out" | jq '[.[] | select(.verdict == "eligible")] | length')" \
    "the rest are still offered — leading excludes nothing"
}

case_prescreen_aFinishedAttemptOfItsOwnIsWorked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh
  # An attempt the base does not take is the item's own work (#1588, the owner's rule of 2026-12-21): the run ranked the
  # item for that branch, so asking its owner "shall it continue" costs a cycle and answers itself. Measured on #1516,
  # escalated three times for one branch while nothing happened to it.
  local p out
  p=$(new_project)
  # The attempt archives its change and is never verified: `worktree.sh` calls that `archived-not-green` — finished
  # enough that the branch is worth continuing, not green enough that the run may adopt it.
  git -C "$p" checkout -q -b fix/issue-22-the-attempt
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the attempt (#22)" >/dev/null 2>&1 ||
    fail "could not commit the attempt"
  git -C "$p" checkout -q -
  run_state "$p" init --items 5 --minutes 90 --base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 || true
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .verdict')" \
    "a finished attempt of the item's own is work, not a question"
  assert_eq "fix/issue-22-the-attempt" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 22) | .rework')" \
    "and the branch it continues is the one the pre-screen found"
}

case_prescreen_begunWorkLeadsTheQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # Finishing begun work outranks starting new work (issue #1541). Measured 2026-12-20: the run worked items nobody had
  # started while 22 open items held a finished change on a branch the base no longer took. The begun item leads the
  # rank and nothing else about it changes: the branch rule still queues it as work, and a pin still wins over it.
  local p out base branch f queue_head
  p=$(new_project)
  init_state "$p" 5 90
  base=$(git -C "$p" rev-parse --abbrev-ref HEAD)
  # The work one item has already begun: its own kept branch, one commit the base does not carry.
  branch="fix/issue-25-the-work-already-begun"
  git -C "$p" checkout -q -b "$branch" "$base"
  printf 'begun\n' > "$p/begun.txt"
  git -C "$p" add begun.txt >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the work already begun (#25)" >/dev/null 2>&1 ||
    fail "could not commit the begun work"
  git -C "$p" checkout -q "$base"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  assert_eq "25 21 22 23 24" \
    "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible") | .issue] | join(" ")')" \
    "the item whose branch carries work leads the queue, and the rest keep the order they had"
  f=$(state_file "$p")
  queue_head=$(jq -r '.queue[0].issue' "$f")
  assert_eq "25" "$queue_head" \
    "so the head of the queue — the record state.sh next reads — is the begun item"
  assert_eq "true" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .begun')" \
    "the record says the item has begun"
  assert_eq "false" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .begun')" \
    "and an item nobody has started has not"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 25) | .verdict')" \
    "begun work is still work: the leading item is queued, not made a decision"
  assert_eq "5" "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | length')" \
    "and it excludes nothing: the begun item is one of the same five"
}

case_prescreen_theSnapshotAnswersWhatTheTrackerWould() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/issues/tests/fixtures/gh tools/tooling.json
  local p d out one views_snapshot views_per_item
  p=$(new_project); d=$(scratch)
  init_state "$p" 5 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  # Run one: the snapshot builds, and the whole backlog is one read. The comment reads a snapshot cannot carry
  # (`loop_issue_json … --comments`, lib.sh) still reach the tracker, so the per-item reads fall and do not reach zero.
  export GH_STUB_CALL_LOG="$d/calls-snapshot.log"; : > "$GH_STUB_CALL_LOG"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed with a snapshot"
  assert_eq "1" "$(grep -c '^gh issue list --limit 500' "$GH_STUB_CALL_LOG")" \
    "the whole backlog is one issue list read, however many candidates it holds"
  views_snapshot=$(grep -c '^gh issue view' "$GH_STUB_CALL_LOG")
  # Run two: the snapshot cannot be built — the transport fails the one call it makes (`GH_STUB_TRANSIENT_FAIL` is the
  # stub's socket, and it fails reads as well as writes) — so every candidate is read on its own, which is what every
  # run did before this existed.
  export GH_STUB_CALL_LOG="$d/calls-per-item.log"; : > "$GH_STUB_CALL_LOG"
  # The retry seam is switched off for the refusal (`ISSUES_GH_RETRY_DELAYS` empty): a single failed read is the answer
  # here, where a live outage is retried three times over 85 s before the run falls back.
  export GH_STUB_TRANSIENT_FAIL='--limit 500' GH_STUB_TRANSIENT_TIMES=1 GH_STUB_TRANSIENT_STATE="$d/transient"
  export ISSUES_GH_RETRY_DELAYS=""
  one=$(run_prescreen "$p" --json) || fail "the pre-screen failed without a snapshot"
  unset GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
  # The refused call was made and it was the snapshot's: a run that never attempted it would leave no counter behind,
  # and its silence would read as a fallback that was never exercised.
  assert_eq "1" "$(cat "$d/transient" 2>/dev/null || printf '0')" \
    "the snapshot read was attempted once and the socket refused it"
  assert_eq "0" "$(grep -c '^gh issue list --limit 500' "$GH_STUB_CALL_LOG")" \
    "and a snapshot that cannot be built is not an error: the run reads the tracker per candidate"
  views_per_item=$(grep -c '^gh issue view' "$GH_STUB_CALL_LOG")
  [ "$views_per_item" -gt "$views_snapshot" ] ||
    fail "the snapshot has to save reads: $views_snapshot with it, $views_per_item without"
  # The acceptance test the item names: byte-identical verdicts, not a speed claim. The queue is compared as the
  # document it is — the same items, the same verdicts, the same reasons, in the same order — so a snapshot that
  # changed any reader's answer is red here.
  assert_eq "$out" "$one" \
    "the snapshot moves the call and not the answer: the same queue, the same verdicts, the same fields"
  assert_eq "5" "$(printf '%s' "$one" | jq -r '[.[] | select(.verdict == "eligible")] | length')" \
    "and the compared run is the run that ranked five items"
}

# A change's `x-issue:` field is the check's own row (issue #931) and `none` is a declaration that the change answers no
# item (issue #999). The item below names such a change: the artifact check accepts the directory, and the run refuses
# it as unreadable rather than handing a worker a plan written for nobody (issue #1453).
case_changes_aChangeWithNoIssueIsAccepted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/check-openspec-hygiene.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p out status record hygiene hstatus
  p=$(new_project)
  tier_b_change "$p" add-prepared-change
  cp "$LOOP_PROJECT_ROOT/tools/check-openspec-hygiene.sh" "$p/tools/check-openspec-hygiene.sh" ||
    fail "could not copy the artifact check into the project"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: none\n' \
    > "$p/openspec/changes/add-prepared-change/.openspec.yaml"
  hygiene=$(cd "$p" && bash tools/check-openspec-hygiene.sh 2>&1); hstatus=$?
  assert_eq "0" "$hstatus" "a change declaring x-issue: none passes the artifact check: $hygiene"
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "3" "$status" "an item whose change owes no item leaves nothing eligible"
  record=$(printf '%s' "$out" | jq -c '.[] | select(.issue == 31)')
  assert_eq "change-not-ready" "$(printf '%s' "$record" | jq -r '.verdict')" "its verdict is the refusal"
  assert_contains "$(printf '%s' "$record" | jq -r '.reason')" "LOOP-CHANGE-READY: refused change-unreadable=" \
    "the reason carries the checker's unreadable line"
  assert_contains "$(printf '%s' "$record" | jq -r '.reason')" "x-issue: none" \
    "the reason is that the change owes no item, not that it is absent"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "no child is started for it"
  assert_eq "openspec/changes/add-prepared-change" "$(printf '%s' "$record" | jq -r '.evidence')" \
    "and the evidence names the directory the item pointed at"
}
case_prescreen_theBegunRankCostsOneReadPerCandidate() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # The rank's branch question reads the `fix/issue-*` ref namespace once for the whole pass, not once per
  # candidate (issue #1578). Measured 2026-12-21: `begun_branch_of` ran its own `git for-each-ref` for every
  # queued item, so the pre-screen spawned a subprocess per candidate beside the `worktree.sh branch-state` it
  # already owed. The count is git's own trace (`GIT_TRACE2_EVENT`), so git is never stubbed.
  local p base branch trace out shared per_item
  p=$(new_project)
  init_state "$p" 5 90
  base=$(git -C "$p" rev-parse --abbrev-ref HEAD)
  # One kept branch, so at least one candidate has a branch question to ask.
  branch="fix/issue-25-the-work"
  git -C "$p" checkout -q -b "$branch" "$base"
  printf 'begun\n' > "$p/begun.txt"
  git -C "$p" add begun.txt >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the work (#25)" >/dev/null 2>&1 ||
    fail "could not commit the kept branch"
  git -C "$p" checkout -q "$base"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  export GH_STUB_RECORD="$p/gh.log"; : > "$GH_STUB_RECORD"
  trace="$p/git.trace"; : > "$trace"
  export GIT_TRACE2_EVENT="$trace"
  out=$(run_prescreen "$p" --json) || fail "the pre-screen failed"
  unset GIT_TRACE2_EVENT
  shared=$(grep -c '"event":"start".*for-each-ref.*refs/heads/fix/issue-\*' "$trace" || true)
  per_item=$(grep -c '"event":"start".*for-each-ref.*refs/heads/fix/issue-[0-9]' "$trace" || true)
  assert_eq "5" "$(printf '%s' "$out" | jq -r '[.[] | select(.verdict == "eligible")] | length')" \
    "the five candidates are still offered"
  assert_eq "1" "$shared" "the branch question reads the fix ref namespace once for the pass"
  assert_eq "0" "$per_item" "and never once per candidate"
}

case_prescreen_theKeptPatchRestoresTheChangeItsReadinessRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/worktree.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p out status record tracker d
  p=$(new_project)
  tier_b_change "$p" add-prepared-change
  init_state "$p" 3 90
  rm -f "$p/openspec/changes/add-prepared-change/design.md" \
        "$p/openspec/changes/add-prepared-change/proposal.md" \
        "$p/openspec/changes/add-prepared-change/tasks.md"
  rm -rf "$p/openspec/changes/add-prepared-change/specs"
  mkdir -p "$p/.pi/issue-loop/items/31"
  d=$(scratch)
  printf '# Design — restored\n\n## Open decisions\n\nnone\n' > "$d/design.md"
  printf '# Proposal — restored\n\nsurface: 1 case added — `grep -c demo tools/loop/tests/loop-cases.sh`\n' > "$d/proposal.md"
  printf '# Tasks — restored\n\n- [ ] one\n' > "$d/tasks.md"
  printf '## ADDED Requirements\n\n### Requirement: demo\n\nThe demo exists.\n\n#### Scenario: the demo\n\n- **WHEN** x\n- **THEN** y\n- **Case**: `demo#theCase`\n' > "$d/spec.md"
  dump_change_patch "$p" 31 "$d"
  tracker="$p/tracker"; cp -r "$(scenario tier-b)" "$tracker"
  export GH_STUB_DIR="$tracker"
  out=$(run_prescreen "$p" --json 2>"$p/prescreen.err"); status=$?
  assert_eq "0" "$status" "the repaired change passes readiness and leaves nothing refused"
  record=$(printf '%s' "$out" | jq -c '.[] | select(.issue == 31)')
  assert_eq "eligible" "$(printf '%s' "$record" | jq -r '.verdict')" "the item is queued once its patch restores the change"
  assert_eq "1" "$(jq -r '.queue | length' "$(state_file "$p")")" "the item reaches the queue"
  assert_contains "$(cat "$p/prescreen.err")" "repair: restored" "the repair says what it restored"
  [ -f "$p/openspec/changes/add-prepared-change/design.md" ] || fail "the design document was not restored"
  [ -f "$p/openspec/changes/add-prepared-change/proposal.md" ] || fail "the proposal was not restored"
  [ -f "$p/openspec/changes/add-prepared-change/tasks.md" ] || fail "the tasks were not restored"
  [ -f "$p/openspec/changes/add-prepared-change/specs/demo/spec.md" ] || fail "the spec delta was not restored"
  [ ! -e "$p/openspec/changes/archive/2026-01-01-add-prepared-change" ] || fail "the repair recreated the archived twin"
}

case_prescreen_theRepairEntryPointRestoresTheChangeDocs() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/worktree.sh tools/loop/run.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p out d
  p=$(new_project)
  tier_b_change "$p" add-prepared-change
  init_state "$p" 3 90
  rm -f "$p/openspec/changes/add-prepared-change/design.md" \
        "$p/openspec/changes/add-prepared-change/proposal.md" \
        "$p/openspec/changes/add-prepared-change/tasks.md"
  rm -rf "$p/openspec/changes/add-prepared-change/specs"
  mkdir -p "$p/.pi/issue-loop/items/31"
  d=$(scratch)
  printf '# Design — restored\n\n## Open decisions\n\nnone\n' > "$d/design.md"
  printf '# Proposal — restored\n\nsurface: 1 case added — `grep -c demo tools/loop/tests/loop-cases.sh`\n' > "$d/proposal.md"
  printf '# Tasks — restored\n\n- [ ] one\n' > "$d/tasks.md"
  printf '## ADDED Requirements\n\n### Requirement: demo\n\nThe demo exists.\n\n#### Scenario: the demo\n\n- **WHEN** x\n- **THEN** y\n- **Case**: `demo#theCase`\n' > "$d/spec.md"
  dump_change_patch "$p" 31 "$d"
  out=$( cd "$p" && bash "$LOOP_ENGINE/run.sh" --repair 31 2>&1) || fail "the repair entry point failed: $out"
  assert_contains "$out" "repair: restored" "the entry point says what it restored"
  [ -f "$p/openspec/changes/add-prepared-change/design.md" ] || fail "the design document was not restored"
  [ -f "$p/openspec/changes/add-prepared-change/tasks.md" ] || fail "the tasks were not restored"
  [ ! -e "$p/openspec/changes/archive/2026-01-01-add-prepared-change" ] || fail "the repair recreated the archived twin"
}

# A kept patch in the shape `keep_leftovers` writes: one `/dev/null` → `b/<path>` diff per document, under the
# archived twin's name (issue #1737).
dump_change_patch() { # <project> <issue> <dir>
  {
    printf '# the work #%s left in %s\n' "$2" "$1/.pi/worktrees/loop"
    printf '# ignored files under openspec/changes (the unarchived changes of this project):\n'
    diff -u --label /dev/null --label "b/openspec/changes/archive/2026-01-01-add-prepared-change/design.md" /dev/null "$3/design.md" || true
    diff -u --label /dev/null --label "b/openspec/changes/archive/2026-01-01-add-prepared-change/proposal.md" /dev/null "$3/proposal.md" || true
    diff -u --label /dev/null --label "b/openspec/changes/archive/2026-01-01-add-prepared-change/tasks.md" /dev/null "$3/tasks.md" || true
    diff -u --label /dev/null --label "b/openspec/changes/archive/2026-01-01-add-prepared-change/specs/demo/spec.md" /dev/null "$3/spec.md" || true
  } > "$1/.pi/issue-loop/items/$2/leftover-from-killed-run.patch"
}
