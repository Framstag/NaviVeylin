#!/usr/bin/env bash
# The cases of group `run`, chunk 1 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#aTierBItemWritesNoSecondChange'
  printf '%s\n' 'run#aForkTheChangeDoesNotAnswerIsNamed'
  printf '%s\n' 'run#aChangeWhosePremiseMovedIsNotRePlanned'
  printf '%s\n' 'run#aShapingVerdictWritesTheLabel'
  printf '%s\n' 'run#aVerdictOutsideTheListWritesNoLabel'
  printf '%s\n' 'run#theShapingInboxDoesNotCountAgainstTheCeiling'
  printf '%s\n' 'run#aNeedsDiagnosisSkipCarriesTheLabelsTheProfileNames'
  printf '%s\n' 'run#preflightRefusalStopsBeforeAnyWork'
  printf '%s\n' 'run#aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen'
  printf '%s\n' 'run#aDirtyProjectTreeIsRefusedBeforeThePreScreen'
  printf '%s\n' 'run#blockedItemAsksItsOwnQuestion'
  printf '%s\n' 'run#aBlockedItemCarriesTheWorkersDecision'
  printf '%s\n' 'run#theItemsStateIsOneCommentEditedInPlace'
  printf '%s\n' 'run#aForkCarriesTheRecommendationItsChildMade'
  printf '%s\n' 'run#aReportNamingNoOutcomeWritesNoMarker'
  printf '%s\n' 'run#aReviewersDecisionOutranksTheWorkers'
  printf '%s\n' 'run#anEditorSwapFileIsNotAChildsWrite'
  printf '%s\n' 'run#falsifiedSkipClosesWithItsMeasurement'
  printf '%s\n' 'run#falsificationWithoutAMeasurementIsEscalated'
  printf '%s\n' 'run#mayCloseNoKeepsAFalsificationOpen'
  printf '%s\n' 'run#falsificationWithAChangedTreeIsBlocked'
  printf '%s\n' 'run#decisionCapRefusesToStart'
  printf '%s\n' 'run#decisionCapCountsOnlyCandidates'
  printf '%s\n' 'run#theDecisionCapRecordsItsStopReason'
  printf '%s\n' 'run#aFailedPreScreenRecordsItsStopReason'
  printf '%s\n' 'run#anUnreadableItemIsNotTheEndOfTheRun'
  printf '%s\n' 'run#refusesARepositoryThatIsNotAWorkTree'
  printf '%s\n' 'run#oneItemOrderIsFixed'
  printf '%s\n' 'run#childClaimWithoutCommitIsBlocked'
  printf '%s\n' 'run#anEmptyTreeIsRefusedBeforeTheGateChild'
  printf '%s\n' 'run#blockedItemIsEscalatedWithItsReason'
  printf '%s\n' 'run#aFailedEscalationWriteIsNamed'
  printf '%s\n' 'run#aFailedUnpickIsNamed'
  printf '%s\n' 'run#childStartsInTheProjectRoot'
  printf '%s\n' 'run#childReportsWhileItWaits'
  printf '%s\n' 'run#theWaitEndsWhenTheChildDoes'
  printf '%s\n' 'run#theProgressLineKeepsItsInterval'
  printf '%s\n' 'run#headerNamesTheLiveView'
  printf '%s\n' 'run#prescreenAnnouncesItselfBeforeItReturns'
  printf '%s\n' 'run#everyPhaseBoundaryIsPrinted'
  printf '%s\n' 'run#childOutlastingTheWallClockIsCut'
  printf '%s\n' 'run#theChildCapIsNeverBelowWhatOneItemsGateOwes'
  printf '%s\n' 'run#childIsEndedAtTheRunsDeadline'
  printf '%s\n' 'run#aVanishedWriterEndsTheWait'
}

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
case_run_theItemsStateIsOneCommentEditedInPlace() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p out rolls patches body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export LOOP_ROLL_COMMENT=yes
  stub_write "$d" 'LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 (fixture)' \
    'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  # One comment carrying the marker, however many transitions the item had: the roll is the item's record of where the
  # run is, and a comment per transition is the spam the item ruled out. The item's *other* comments — the escalation,
  # the closure — are its history and are not this record.
  rolls=$(grep -c "^gh issue comment .*loop-state" "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_eq "1" "$rolls" "the item's state is one comment, not one per transition — recorded: $(cat "$GH_STUB_RECORD" 2>/dev/null)"
  # …and every transition after it rewrites that comment at the id the first answer carried, which is what the PATCH
  # names: a writer that lost the id would have posted a second comment and this count would be zero.
  patches=$(grep -c 'api PATCH comments/' "$GH_STUB_RECORD" 2>/dev/null || true)
  [ "$patches" -ge 1 ] || fail "no transition edited the comment in place: $(cat "$GH_STUB_RECORD" 2>/dev/null | head -3) — state: $(jq -c '.run.rollComment // {}' "$p/.pi/issue-loop/run.json" 2>/dev/null)"
  assert_contains "$(jq -c '.run.rollComment // {}' "$p/.pi/issue-loop/run.json" 2>/dev/null)" '"21":' \
    "the id the tracker answered with is recorded against the item"
  # The body carries the three facts a person asks for: the marker that makes the comment findable again, the step the
  # run is in, and when that step started.
  body=$(cat "$GH_STUB_RECORD" 2>/dev/null | head -20)
  assert_contains "$body" 'step: ' "the comment names the step the run is in"
  assert_contains "$body" 'since: ' "and when it started"
  unset LOOP_ROLL_COMMENT
}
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
case_run_aForkCarriesTheRecommendationItsChildMade() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: blocked
LOOP-ROOT-CAUSE: the conversion is 170 sites and one child cannot finish them
LOOP-DECISION: land the writer alone and file the conversion, or chain a child per phase | recommended: land the writer
LOOP-RECOMMENDS: park' \
    'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_contains "$body" '<!-- recommend: park -->' \
    "the escalation carries the outcome the child's own recommendation names, on the marker the answer reads it back from"
  # The marker is a line of its own: an answer reads the last `<!-- recommend: ` line of the comment that posed the fork,
  # so it has to sit after the question it belongs to and not inside it (tools/issues/lib.sh).
  case "$body" in
    *'land the writer alone'*'<!-- recommend: park -->'*) ;;
    *) fail "the marker must follow the question it belongs to, and the comment reads: $body" ;;
  esac
}
case_run_aReportNamingNoOutcomeWritesNoMarker() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # `ship it` is not one of the four outcomes an answer performs, so it is not a recommendation the record can compare
  # and it must write no marker at all — a fifth value in the marker would make every answered fork disagree.
  stub_write "$d" 'LOOP-VERDICT: blocked
LOOP-ROOT-CAUSE: the conversion is 170 sites and one child cannot finish them
LOOP-DECISION: land the writer alone, or chain a child per phase | recommended: land the writer
LOOP-RECOMMENDS: ship it' \
    'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_not_contains "$body" '<!-- recommend: ' \
    "a report whose recommendation is not one of the four outcomes writes no marker"
  assert_contains "$body" 'land the writer alone' "and the fork itself is written as before"
}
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
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompts st out status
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
  # …and it sits there as an `@file`, the form the agent CLI reads as "include this file's text in the first prompt"
  # (issue #1224): a bare path is a message the child must open itself, and the read it spends is the one the
  # tool-result bound truncates.
  assert_eq "@$p/.pi/issue-loop/items/21/worker-prompt.md" "$(printf '%s' "$first_argv" | awk '{print $NF}')" \
    "the prompt file is the child's last argument, handed as an @file, and nothing follows it"
  assert_not_contains "$first_argv" "GH_TOKEN" "no tracker credential reaches the child"
  assert_not_contains "$first_argv" "label" "no label-writing argument reaches the child"

  # The property the tick changes (issue #1172). "Next" used to be the queue's head, unconditionally; it is now the
  # first **ready** item in that same order — an item a step of this run already holds in `.live[].lock` is skipped
  # rather than picked again — and the run starts nothing more once the bound on work in flight is reached.
  st=$(new_project)
  init_state "$st" 3 90
  printf '%s' '[{"issue":21},{"issue":22},{"issue":23}]' | run_state "$st" queue >/dev/null
  assert_eq "21" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 2>/dev/null)" \
    "with nothing held, the head of the queue is next"
  run_state "$st" start 21 --change fix-demo >/dev/null
  assert_eq "22" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 2>/dev/null)" \
    "a held item is skipped and the rest of the queue keeps its order"
  run_state "$st" start 22 --change fix-demo-2 >/dev/null
  run_state "$st" start 23 --change fix-demo-3 >/dev/null
  status=0
  out=$(run_state "$st" tick --in-flight-max 0 --open-prs 0 2>&1) || status=$?
  assert_eq "3" "$status" "every queued item in flight is a stop, not a second pick of the head"
  assert_contains "$out" "in flight" "and the sentence says what the run is waiting for"
  status=0
  out=$(run_state "$st" tick --in-flight-max 2 --open-prs 2 2>&1) || status=$?
  assert_eq "3" "$status" "the bound on work in flight refuses another item"
  assert_contains "$out" "LOOP_MAX_IN_FLIGHT" "and names the figure it compared"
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
  # …and the bound it names is the clock (issue #1308): its line had no arm in `bound_key_value`, so 22 of the archive's
  # 34 unattributed cuts were this one.
  assert_eq "LOOP_CHILD_MAX_SECONDS" "$(jq -r '.items[0].boundKey // ""' "$(state_file "$p")")" "the clock's key"
  assert_eq "2" "$(jq -r '.items[0].boundValue // ""' "$(state_file "$p")")" "and the seconds it was given"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "left for the next run rather than asked about" \
    "and says the attempt is the next run's to resume"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$(state_file "$p")")" \
    "and is not escalated as a decision, because a bound asks nobody a question"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for a cap-ended item"
}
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
