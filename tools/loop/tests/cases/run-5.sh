#!/usr/bin/env bash
# The cases of group `run`, chunk 5 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#resetWorktreeDiscardsWhatItNames'
  printf '%s\n' 'run#resetWorktreeSyncsTheSubmoduleTheResetCannotDiscard'
  printf '%s\n' 'run#resetWorktreeNamesTheDirtItCannotDiscard'
  printf '%s\n' 'run#aRecordedItemsLeftoversAreKeptAndTheStartGoesOn'
  printf '%s\n' 'run#placesTheModuleAndGoesOnWhenTheOnlyDirtIsThePin'
  printf '%s\n' 'run#aPinNoCloneHoldsIsRefusedBeforeThePrescreen'
  printf '%s\n' 'run#theStartAfterTheRunsOwnEndedChildIsNotRefused'
  printf '%s\n' 'run#aRetriedStartContinuesTheAttemptItFound'
  printf '%s\n' 'run#aSkipClearsTheInProgressMark'
  printf '%s\n' 'run#staleSkipAsksItsQuestion'
  printf '%s\n' 'run#staleSkipKeepsTheWorkersQuestion'
  printf '%s\n' 'run#aSkipPrintsTheReasonTheChildGave'
  printf '%s\n' 'run#stateNamesTheItemInProgress'
  printf '%s\n' 'run#skipEscalationCarriesTheDecision'
  printf '%s\n' 'run#workPackageCarriesTheRecordedDecision'
  printf '%s\n' 'run#claimedGateWithoutEvidenceIsACut'
  printf '%s\n' 'run#theGateColumnNamesThisItemsGateResult'
  printf '%s\n' 'run#aSkipIsNoGateToRerun'
  printf '%s\n' 'run#citedEvidenceMustTravelWithTheChange'
  printf '%s\n' 'run#needsDecisionIsEscalatedWithTheWork'
  printf '%s\n' 'run#noGateStillRuns'
  printf '%s\n' 'run#dryRunTouchesNothing'
  printf '%s\n' 'run#reviewRoundsCapAtTwo'
  printf '%s\n' 'run#reviewBudgetIsARecordedValue'
  printf '%s\n' 'run#theWorkerPromptFitsItsBudget'
  printf '%s\n' 'run#aZeroRoundBudgetIsRefused'
  printf '%s\n' 'run#aCorrectiveRefusalEarnsOneMoreRound'
  printf '%s\n' 'run#aCorrectiveRoundIsHandedTheCorrections'
  printf '%s\n' 'run#aZeroBlockingRefusalClosesWithItsNotes'
  printf '%s\n' 'run#aBlockingRefusalStillTakesTheRoundTwoPath'
  printf '%s\n' 'run#aReviewThatNamedNothingTakesNoSecondRound'
  printf '%s\n' 'run#aCutReportIsRetriedInsteadOfRefused'
  printf '%s\n' 'run#aReportCutTwiceBlocksAsTheTransportsFault'
  printf '%s\n' 'run#aFencedClosingBlockIsACompleteAnswer'
  printf '%s\n' 'run#escalationCarriesTheDecision'
  printf '%s\n' 'run#mayCloseNoLeavesTheIssueOpen'
  printf '%s\n' 'run#metricsRecordedPerItem'
  printf '%s\n' 'run#aSheetTheArithmeticSettlesIsAnswered'
}

case_run_resetWorktreeDiscardsWhatItNames() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "0" "$status" "the run starts once the leftovers are discarded"
  assert_contains "$out" "reset-worktree" "the repair names itself"
  assert_contains "$out" "leftover.txt" "and names what it discards before discarding it"
  [ ! -f "$p/.pi/worktrees/loop/leftover.txt" ] || fail "the named leftover survived --reset-worktree"
  assert_eq "" "$(git -C "$p/.pi/worktrees/loop" status --porcelain)" "the kept worktree is clean again"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, not to the leftovers"
  # The repair discards what it names and nothing else: the work the previous run did is in the base, and the
  # base still carries it (the run removed that run's branch, because the run merged it).
  git -C "$p" ls-tree -r --name-only main | grep -q 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' ||
    fail "the repair discarded the work the previous run did"
}
case_run_resetWorktreeSyncsTheSubmoduleTheResetCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_FIRST"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the submodule on another commit"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_contains "$out" "app/src/main/cpp/libosmscout" "the repair names the submodule it found dirty"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the repair leaves a tree the next start accepts"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "on the commit the superproject records"
  assert_eq "0" "$status" "so the run starts instead of refusing the same tree again"
  assert_contains "$out" "nothing eligible" "and it then answers to the backlog, not to the submodule"
}
case_run_resetWorktreeNamesTheDirtItCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_SECOND"
  # A file the module itself carries: the superproject reports the module as modified, and none of the repair's verbs
  # removes it.
  printf 'a build artefact inside the module\n' > "$wt/app/src/main/cpp/libosmscout/leftover.txt"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the module dirty"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "5" "$status" "the repair refuses a tree it cannot make clean"
  assert_contains "$out" "cannot discard" "and says so in its own words"
  assert_contains "$out" "app/src/main/cpp/libosmscout" "naming what is left"
  assert_not_contains "$out" "is clean again" "never announcing a clean tree"
  assert_not_contains "$out" "pre-screen:" "and nothing is started"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "still not clean after --reset-worktree" \
    "the refusal is the run's stop reason, not only a line on the console"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "app/src/main/cpp/libosmscout" \
    "and the reason names the dirt the refusal printed, so the record outlives the console"
  [ -f "$wt/app/src/main/cpp/libosmscout/leftover.txt" ] || fail "the refusal discarded what it said it could not"
}
case_run_aRecordedItemsLeftoversAreKeptAndTheStartGoesOn() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out f reason log tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The dirt is staged where an item's own commit cannot take it: the stub installs a `pre-commit` hook that refuses
  # both of `end-item`'s commits, so #21 ends with its work still in the tree, as #807's did.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'h=$(git rev-parse --git-path hooks); mkdir -p "$h"; printf "#!/bin/sh\nexit 1\n" > "$h/pre-commit"; chmod +x "$h/pre-commit"'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1)
  f=$(state_file "$p")
  tree="$p/.pi/worktrees/loop"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  # The item whose work the tree holds is recorded once, by its own arm, with its own reason. Its own end-item commit
  # was refused, and a claim the tree does not carry is the run's own child's: the attempt ends a cut, which the next
  # run retries, so the run writes nothing to the tracker for it (issue #961).
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21)] | length' "$f")" \
    "the item whose work the tree holds is recorded once, not once per account of it"
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "and it is a cut, which is what its own arm decided"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$f")" \
    "and no escalation is written for a cut — the next run starts the item again"
  # …and the work it left is written down **before** it is discarded (issue #308): the record is the whole reason the
  # dirt is discardable at all.
  [ -f "$patch" ] || fail "the work of an item this run recorded was discarded without a record: $out"
  assert_contains "$(cat "$patch")" "demo-fix.txt" "the patch carries the work the tree held"
  assert_contains "$out" "after this run recorded it" "the run says which item's work it discards, and why it may"
  assert_contains "$out" "keeping the work #21 left after this run recorded it:" \
    "the run writes that work down before it discards it, and names where"
  # The start that was refused is retried, so the item after the recorded one is worked rather than lost.
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the recorded one starts, so one item's leftovers no longer end its run: $out"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "both items are recorded, the recorded one's leftovers notwithstanding"
  assert_not_contains "$out" "the item could not be started" \
    "so no start refusal ended the run for a tree whose work is recorded"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'issue close' <<<"$log" || true)" "nothing is closed on a tree no commit could take"
}
case_run_placesTheModuleAndGoesOnWhenTheOnlyDirtIsThePin() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt out status
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  # The module left on the base's other pin: the dirt neither `reset --hard` nor `clean -fd` reaches (issue #310),
  # and the state `create` itself used to leave on a bumped base when the placement could not fetch the pin.
  submodule_in_worktree "$wt" "$SUB_FIRST"
  assert_eq " M app/src/main/cpp/libosmscout" "$(git -C "$wt" status --porcelain)" \
    "the fixture leaves the module's pin as the tree's only dirt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "the run is not refused on dirt that is no item's work: $out"
  assert_contains "$out" "only the module on another pin" "the repair says what it found"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, as a clean start does"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the tree is clean after the repair"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "and the module is on the pin the base records"
  return 0
}
case_run_aPinNoCloneHoldsIsRefusedBeforeThePrescreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out status bogus
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  bogus=1234567890123456789012345678901234567890
  git -C "$p" update-index --cacheinfo 160000,"$bogus",app/src/main/cpp/libosmscout >/dev/null 2>&1 ||
    fail "could not record the pin"
  git -C "$p" commit -qm 'a pin no clone holds' >/dev/null 2>&1 || fail "could not commit the pin"
  : > "${PI_STUB_LOG:-/dev/null}"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a base pinning a commit no clone holds refuses the run"
  assert_not_contains "$out" "pre-screen:" "the refusal is reached before the pre-screen is paid for"
  assert_contains "$out" "1234567890" "the refusal names the pin"
  assert_contains "$out" "push origin" "and the repair that publishes it"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "submodule pin" \
    "the stop reason records it"
  assert_eq "" "$(cat "${PI_STUB_LOG:-/dev/null}" 2>/dev/null || true)" "no agent process was started"
  return 0
}
case_run_theStartAfterTheRunsOwnEndedChildIsNotRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason f tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first item's child writes, then outlasts the 2 s cap, so the run ends it and its work is committed on its own
  # branch; the second item's start is not refused. The second item's child works and ends by itself, which is the
  # start the run lost.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' '
    if [ "$n" -eq 1 ]; then
      printf "half-applied\n" > half-applied.txt
      sleep 30
    else
      printf "the second item works\n" > second-item.txt
    fi'
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch still carries the dirt the run discarded"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the cap-ended one starts, so one item's cap no longer ends its run: $out"
  assert_contains "$(git -C "$tree" log -1 --format='%B' "$(git -C "$tree" branch --list 'fix/issue-21*' --format='%(refname:short)' | head -1)")" \
    "Loop-Interrupted:" "the work #21 left is a marked commit on its own branch, not dirt the next start refuses"
  assert_not_contains "$out" "carries commits the base does not" \
    "and the next start is not refused for it"
  [ ! -f "$tree/half-applied.txt" ] || fail "the recorded dirt was not discarded, so the next start is refused"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "and the run leaves a tree the next start accepts"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
}
case_run_aRetriedStartContinuesTheAttemptItFound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first child writes dirt, then a finished-looking attempt of the *second* item on that item's own branch, and
  # then outlasts the cap. The second item's first start is refused for the dirt; the discard clears it; the retry then
  # continues the attempt the first child left on that item's own branch (#1588) instead of escalating it, so the run
  # works that item rather than handing its own branch to a person.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "
    if [ \"\$n\" -eq 1 ]; then
      printf 'half-applied\n' > half-applied.txt
      current=\$(git rev-parse --abbrev-ref HEAD)
      git switch -q -c fix/issue-22-a-bug
      mkdir -p openspec/changes/archive/2026-01-01-fix-a-bug
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-a-bug/proposal.md
      git add openspec/changes/archive/2026-01-01-fix-a-bug
      git -c user.name=case -c user.email=case@example.invalid commit -q -m 'fix: a bug (#22)'
      git switch -q \"\$current\"
      sleep 30
    fi"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" \
    "the record the discard relied on is still the one the cap left, not a header over a tree that was discarded"
  assert_contains "$out" "picked #22" \
    "the item whose branch carries its own attempt is worked, not handed to a person: $out"
  assert_not_contains "$reason" "carries commits the base does not" \
    "and the run does not end on that refusal: $reason"
  assert_not_contains "$reason" "the worktree is not clean" \
    "and not the dirt it was retried over, which the run itself removed: $reason"
  assert_not_contains "$reason" "the leftovers are #21's" "so it does not speak for another item's tree either: $reason"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the second item is worked, which is what the escalation cost the run before: $out"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "the tree the run discarded is the one it leaves behind"
}
case_run_aSkipClearsTheInProgressMark() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the fixture condition no longer holds\nLOOP-RED-TEST: none — no case can fail on HEAD')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--remove-label agent/in-progress" \
    "a skipped item does not keep the in-progress mark"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and the verdict's own status is applied"
  # The hold must be readable from the item (#192): a state a reader cannot account for is the defect.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "the skip posts exactly one comment, naming why the item is held"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD" || true)" "the fixture condition no longer holds" \
    "and the comment carries the worker's own root cause"
}
case_run_staleSkipAsksItsQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_contains "$log" "--add-label agent/needs-decision" \
    "a stale skip leaves a decision, not a bare hold nobody can answer"
  assert_contains "$log" "status/on-hold" "with the state that holds it"
  assert_eq "1" "$(grep -c 'issue comment' "$d/gh.log" || true)" "exactly one comment carries the reason and the question"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "the cited guard is already in the tree" \
    "the comment names the worker's own root cause"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "**The decision:**" \
    "and states the choice a person answers"
  assert_not_contains "$log" "issue close" "nothing is closed: a stale skip carries no measurement to close on"
}
case_run_staleSkipKeepsTheWorkersQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD\nLOOP-DECISION: retire #21, or re-diagnose it against the newer guard | recommended: retire it')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_contains "$(cat "$d/gh.log")" "recommended: retire it" "the comment carries the worker's question"
  assert_not_contains "$(cat "$d/gh.log")" "retire the item as stale, or re-diagnose it —" \
    "and not the run's own question beside it"
}
case_run_aSkipPrintsTheReasonTheChildGave() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out reason
  # the shape the report printed with no reason at all
  reason="one item of 35 tasks, a new Gradle module and 20 case names would have to land together"
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-ROOT-CAUSE: %s\nLOOP-RED-TEST: none — nothing was reached' "$reason")" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_eq "$reason" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "the note is the child's own sentence, not the constant the skip arm wrote"
  assert_contains "$out" "skipped: #21 too-wide ($reason)" "the report's skipped line prints it"
  assert_not_contains "$out" "skipped by the worker" \
    "and not the constant beside the same record's root cause"

  # the shape this change leaves alone: a child that gave no reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-RED-TEST: none — nothing was reached')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped by the worker" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "a child that gives no reason leaves the note the base wrote"
  assert_contains "$out" "skipped: #21 too-wide (skipped by the worker)" \
    "so the line names the constant rather than an empty parenthesis"
}
case_run_stateNamesTheItemInProgress() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p sf fifo pid i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  sf=$(state_file "$p")
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started, so there is no item in flight to read the state about"
  fi
  # The case holds the fifo's writer side, so releasing a child never blocks and never leaves a writer behind.
  exec 8<> "$fifo"
  assert_eq "21" "$(jq -r '.current.issue' "$sf" 2>/dev/null)" \
    "the state names the item while it is being worked"
  assert_eq "A" "$(jq -r '.current.phase' "$sf" 2>/dev/null)" "and the phase the run last recorded"
  assert_contains "$(run_state "$p" show 2>&1 | head -1)" "#21" \
    "the live view the run's own header names reads the same mark"
  printf 'go\n' >&8; exec 8>&-
  wait "$pid" || fail "the run itself failed"
  assert_eq "null" "$(jq -r '.current' "$sf")" "the mark comes off the state when the item ends"
  assert_eq "21" "$(jq -r '[.steps[].issue] | unique | .[0]' "$sf")" \
    "every step the run recorded names the item it was taken for"
  assert_eq "1" "$(jq -r '[.steps[].issue] | unique | length' "$sf")" \
    "no step is recorded against issue 0"
}
case_run_skipEscalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: the two rows disagree about the same number\nLOOP-RED-TEST: none — nothing compiled was touched\nLOOP-DECISION: merge the two rows, or keep both and mark the newer authoritative?\nMerging loses the older wording; keeping both costs one row. Recommend merging.')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  # The item must be answerable from itself: the escalation carries the question, not only the news that one
  # is needed.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "one escalation comment"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD")" 'merge' \
    "the escalation comment carries the worker's question"
  assert_contains "$(cat "$GH_STUB_RECORD")" '--add-label agent/needs-decision' "and marks the item as awaiting one"
}
case_run_workPackageCarriesTheRecordedDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decided)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run failed"
  package="$p/.pi/issue-loop/items/22/work-package.md"
  [ -f "$package" ] || fail "no work package was written for the decided item"
  assert_contains "$(cat "$package")" '<<<ITEM_DECISION' "the package carries a decision block"
  assert_contains "$(cat "$package")" 'recorded: 2026-10-21T04:52:39Z' "with the answer's own timestamp"
  assert_contains "$(cat "$package")" 'question: **The decision:** which bound' "and the question it answered"
  assert_contains "$(cat "$package")" 'decision: 2' "and the answer itself"
  assert_eq "1" "$(grep -c '^ITEM_DECISION$' "$package" || true)" "exactly one closing marker"
}
case_run_claimedGateWithoutEvidenceIsACut() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the change is archived and complete, but the gate's tally directory holds no XML to look at
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the evidence the change cites\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a gate claim with no evidence ends the attempt as a cut"
  assert_eq "unverified" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" "and the record names the class that ended it"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" "the reason names what the run looked for"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is not closed"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "and no decision label is written, because the item was never read"
}
case_run_theGateColumnNamesThisItemsGateResult() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p run_log out actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The evidence a checkout of this repository carries before the item ran: an archived change's own directory,
  # tracked, whose path is a `*test-results*` match and which no child of the item wrote.
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-earlier/proposal.md"
  printf '<?xml version="1.0"?>\n<testsuite name="earlier" tests="21" failures="21"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results/TEST-earlier.xml"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
    commit -qm 'the evidence an earlier item archived' >/dev/null 2>&1 ||
    fail "could not commit the evidence an earlier item left"
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    # The first item claims no gate and leaves no tally in that directory: the ungated shape a run records as an
    # absence. The second one leaves its own tally there and claims a gate.
    if [ "$n" -eq 1 ]; then
      printf "LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the claim no longer holds in the tree\nLOOP-RED-TEST: none — nothing was reached\nLOOP-DECISION: retire the item as stale, or re-diagnose it?\n" \
        > "$PI_STUB_REPORT_WORKER"
    else
      # The gated item writes its own report back, because the child prints the file this action just read: an item
      # that answers for itself, with a gate line beside its change.
      printf "LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=1 failures=0 (fixture)\n" \
        > "$PI_STUB_REPORT_WORKER"
      change="openspec/changes/archive/2026-01-01-fix-item$n"
      mkdir -p "$change/evidence"
      printf "archived\n" > "$change/proposal.md"
      printf "the evidence the change cites\n" > "$change/evidence/TEST-demo.xml"
      printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
      mkdir -p app/build/test-results/loop-gate
      printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    fi
  '
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_contains "$(cat "$run_log")" "read — 0 XML in the gate's tally directory" \
    "the column reads the tally directory, so an item that ran no gate reads none"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item that claimed no gate and left no tally is not blocked on a file that stood before it"
  assert_eq "" "$(jq -r '.items[0].metrics.gate // ""' "$(state_file "$p")")" \
    "and its record carries no gate result rather than the count of a file the item never wrote"
  assert_contains "$(cat "$run_log")" "read — 1 XML in the gate's tally directory" \
    "an item whose own gate wrote one tally reads one, over a tree that carries another"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "and that item closes on the tally its own gate wrote"
  assert_contains "$(cat "$d/gh.log")" "app/build/test-results/loop-gate/TEST-demo.xml" \
    "the closure names the tally its own gate wrote as its evidence"
  # The empty field is what the report reads, and since #881 it reads it beside the change the item recorded: an item
  # that claimed no gate and left no tally is `skipped` with no change, so the report asks for no gate of it — the line
  # #21 carried here until #881 named a gate that could not exist (`run#aSkipIsNoGateToRerun` is the arm's own case).
  # The second item's record carries a gate result, so it is not named either (issue #827).
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "the skipped item recorded no change, so no gate of it is asked for (issue #881)"
  assert_not_contains "$actions" "re-run the gate for #22" \
    "and the item whose record carries a gate result is not named"
}
case_run_aSkipIsNoGateToRerun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out actions
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' \
    | run_state "$p" queue >/dev/null
  # #21 and #23 ended before any change existed: the worker answered at the eligibility gate, and that arm records no
  # change — the shape every skip of the measured run carries.
  run_state "$p" done 21 --result skipped --verdict needs-decision \
    --note "the item names a fork the recorded decision does not settle" >/dev/null ||
    fail "the state refused a skipped item"
  run_state "$p" done 23 --result skipped --verdict too-wide \
    --note "the item names two capabilities" >/dev/null ||
    fail "the state refused a second skipped item"
  # #22 reached a change and recorded no gate result: the gate result a caller is owed.
  run_state "$p" done 22 --result blocked --verdict blocked --change fix-demo \
    --note "the gate child left no tally" >/dev/null ||
    fail "the state refused a blocked item that carries a change"
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "an item skipped before any change is asked for no gate — the gate such a line names cannot exist"
  assert_not_contains "$actions" "re-run the gate for #23" \
    "and the second skip is not named either, whichever verdict it carries"
  assert_contains "$actions" "re-run the gate for #22" \
    "while an item that recorded a change and no gate result is still named: $actions"
  assert_contains "$actions" "items/22/worker-report.md" \
    "and the line still hands the caller the transcript to read: $actions"
}
case_run_citedEvidenceMustTravelWithTheChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the gate ran and left its tally in the tally directory, but the change carries no evidence of its own
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "evidence that does not travel with the change is a cut, not a block (issue #961)"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "carries no evidence" "the reason names the missing half"
}
case_run_needsDecisionIsEscalatedWithTheWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: two mechanisms explain the symptom\nLOOP-RED-TEST: Demo#case was never reached')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip, not a failure"
  assert_eq "needs-decision" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "its verdict asks for a decision"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is marked as awaiting a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the work already done is named in one comment"
  assert_contains "$log" "two mechanisms explain the symptom" "the comment carries the root cause"
  assert_contains "$log" "fix/issue-21-" "and the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_noGateStillRuns() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf
  d=$(scratch); p=$(new_project)
  # a project with no build system: the phases still run, and the report says the gate was skipped
  conf="$d/loop.conf"
  sed -e 's|^LOOP_GATE_CMD=.*|LOOP_GATE_CMD=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "a project with no gate could not run"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item completed"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "and closed"
  assert_eq "skipped (no gate configured)" "$(jq -r '.items[0].metrics.gate' "$(state_file "$p")")" \
    "the report says the gate was skipped rather than inventing a tally"
}
case_run_dryRunTouchesNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --dry-run --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "a dry run is not a failure"
  assert_contains "$out" "dry run" "the output says what it was"
  assert_contains "$out" "rank 1" "and it reports the queue it would work"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a dry run created the worktree"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "a dry run wrote no label"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "a dry run started no agent process"
  [ -f "$(state_file "$p")" ] || fail "a dry run did not record the run it would make"

  # an existing worktree is neither created nor removed by a dry run
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "could not create the existing worktree"
  run_loop "$p" --dry-run --items 1 --minutes 90 >/dev/null 2>&1 || true
  [ -d "$p/.pi/worktrees/loop" ] || fail "the dry run removed an existing worktree"
}
case_run_reviewRoundsCapAtTwo() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change cites a gate tally no command in its record produced
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "two failed rounds block the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the record names the refusing round as the mechanism that stopped it (issue #280)"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$(state_file "$p")")" "the rounds are counted"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is escalated to a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_reviewBudgetIsARecordedValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 3 >/dev/null 2>&1 ||
    fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the run takes the rounds it was budgeted"
  assert_eq "3" "$(jq -r '.run.maxReviewRounds' "$f")" "and records the budget it was given"
  assert_contains "$(run_report "$p")" "review rounds 3" "the report states it beside the other budgets"
}
case_run_theWorkerPromptFitsItsBudget() {
  # files: tools/loop/prompts/ tools/loop/loop.conf tools/loop/run.sh tools/loop/child.sh tools/loop/state.sh tools/loop/report.sh tools/loop/events.tsv tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p p2 prompt reference heading bound bytes out conf
  d=$(scratch); p=$(new_project)
  # The bound is read out of the configuration and never typed here, so a key that moves is a red case rather than a
  # number this case keeps a second copy of.
  bound=$(sed -n 's/^LOOP_WORKER_PROMPT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/loop.conf" | tail -1)
  [ -n "$bound" ] ||
    fail "loop.conf records no LOOP_WORKER_PROMPT_MAX_BYTES — the size every turn of an item re-sends has no bound to be read against"
  run_one_item "$p" "$d" --review off >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  bytes=$(stat -c %s "$prompt")
  [ "$bytes" -le "$bound" ] ||
    fail "the composed worker prompt is $bytes B, over the recorded bound of $bound B (LOOP_WORKER_PROMPT_MAX_BYTES), and every turn of the item re-sends it"
  # What the prompt does not carry is one file it names, rendered beside it: a turn re-reads the prompt alone, and the
  # long form is consulted once, when the question arises (issue #1082).
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "no reference file was rendered beside the worker prompt"
  assert_contains "$(cat "$prompt")" "$reference" "the prompt names the file that carries what it does not"
  # …and the move is a move: each block the prompt used to carry whole is still stated in the file it names, so no rule
  # the child must obey is stated in neither file.
  local heading
  for heading in '## Where the project' '## What your own shell and tools refuse' '## One call per measurement'; do
    assert_contains "$(cat "$reference")" "$heading" "the file the prompt names states the block: $heading"
  done
  # A prompt over the bound is a line in the round's own text, not a silence: a project that records a bound under
  # the prompt it is about to render gets the measurement and the bound on one line of the run's own output. The
  # lowered configuration is the run's (`LOOP_CONF`), which is the seam the run honours; `state.sh` is handed the
  # tree's own configuration (`export -n LOOP_CONF`, run.sh), so the recorded number is the first run's, asserted below.
  p2=$(new_project)
  conf="$d/lower.conf"
  sed 's/^LOOP_WORKER_PROMPT_MAX_BYTES=.*/LOOP_WORKER_PROMPT_MAX_BYTES=1000/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_WORKER_PROMPT_MAX_BYTES=1000' "$conf" ||
    fail "this case could not lower the bound in loop.conf"
  out=$( export LOOP_CONF="$conf"; run_one_item "$p2" "$d" --review off 2>&1 ) || fail "the run failed"
  assert_contains "$out" "over the recorded bound 1000" \
    "a prompt over the recorded bound is named in the run's own text, with the bound it crossed: $out"
  assert_contains "$out" "LOOP_WORKER_PROMPT_MAX_BYTES" "and the line names the key that records it: $out"
  # …and the bound is a recorded value, not advice: the state of a run names the number it read, and the report
  # prints it beside the other bounds its figures are read with (issue #815).
  assert_eq "$bound" "$(run_state "$p" get run.workerPromptMaxBytes)" \
    "the record names the bound the composed prompt is read against"
  assert_contains "$(run_report "$p")" "worker prompt $bound" \
    "and the report states it beside the other bounds"
}
case_run_aZeroRoundBudgetIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 0 2>&1); status=$?
  assert_eq "2" "$status" "a zero round budget is a usage error"
  assert_contains "$out" "run: --max-review-rounds must be a positive integer" "and the run itself says what it wants"
  [ ! -f "$(state_file "$p")" ] || fail "the run wrote state before refusing"
}
case_run_aCorrectiveRefusalEarnsOneMoreRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
LOOP-CORRECTIONS-ONLY: yes
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a corrective refusal earns the third round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and a third refusal still blocks the item"
}
case_run_aCorrectiveRoundIsHandedTheCorrections() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f diff prompt first
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Rounds 1 and 2 refuse, and round 2 states that every finding is subtractive, so the run buys a third round;
  # that round accepts the corrections.
  printf 'BLOCKING: the demo scenario names no case\nLOOP-BLOCKING: 1\nLOOP-CORRECTIONS-ONLY: yes\nLOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections\nVERDICT: FAIL\n' \
    > "$d/reviewer-fail.txt"
  printf 'LOOP-BLOCKING: 0\nVERDICT: PASS\n' > "$d/reviewer-pass.txt"
  # `the first pass` is what round 2 leaves in the file; `the correction` is what round 3 replaces it with. The
  # two correction passes carry the same prompt name (`worker-prompt-round2.md`), so the marker that tells them
  # apart lives in `build/`, which is gitignored and therefore in neither diff. The stubs' paths are expanded
  # here, at write time, and only the runtime's own `$1` and `$PI_STUB_REPORT_REVIEWER` reach the action.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "case \"\$1\" in
  worker-prompt-round2.md)
    if [ -e build/correction-seen ]; then
      printf \"the fix\\nthe first pass\\nthe correction\\n\" > demo-fix.txt
    else
      printf \"the fix\\nthe first pass\\n\" > demo-fix.txt
      mkdir -p build && : > build/correction-seen
    fi
    ;;
esac
case \"\$1\" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp \"$d/reviewer-fail.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
  reviewer-prompt-3.md) cp \"$d/reviewer-pass.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the corrective refusal bought the third round"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the round that answered the findings closes the item"
  # The round before the extension is the whole change, so the difference the next round's diff shows is the
  # extension's alone.
  diff="$p/.pi/issue-loop/items/21/review-2.diff"
  [ -f "$diff" ] || fail "the second round was handed no diff"
  assert_contains "$(cat "$diff")" "the first pass" "the round at the cap reads the change"
  # …and the round the refusal bought is the correction round alone.
  diff="$p/.pi/issue-loop/items/21/review-3.diff"
  [ -f "$diff" ] || fail "the round the corrective refusal bought was handed no diff"
  assert_contains "$(cat "$diff")" "+the correction" "the extra round reads the corrections"
  assert_not_contains "$(cat "$diff")" "+the first pass" \
    "and not the line the corrections replaced, which the refusing round already graded — as context it may sit beside the hunk, as a change it may not"
  # …and what it must decide travels with it: the refusing round's finding, quoted in the prompt.
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-3.md"
  [ -f "$prompt" ] || fail "the extra round's prompt was not rendered"
  assert_contains "$(cat "$prompt")" "the demo scenario names no case" \
    "the prompt carries the finding the round exists to decide"
  assert_contains "$(cat "$prompt")" "reviewer-report-2.md" "and names the report it came from"
  assert_contains "$(cat "$prompt")" "the correction round alone" "and says what the diff is"
  # …and the section's own placeholders are rendered, not literal: `loop_render` substitutes one pair at a time on
  # the accumulated template, so a section carrying `{{DIFF_PATH}}` that is inserted *after* that pair hands the
  # reviewer a file called `{{DIFF_PATH}}` — the defect this assertion exists to catch (item #245's round-1 review).
  assert_contains "$(cat "$prompt")" "review-3.diff" "and names the diff it was handed"
  assert_not_contains "$(cat "$prompt")" "{{" "every placeholder in the correction section is substituted"
  # The earlier rounds are unchanged: the narrowing is the extra round's, not every round's.
  first="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$first" ] || fail "the first round's prompt was not rendered"
  assert_not_contains "$(cat "$first")" "the correction round alone" \
    "a first round is handed the change, not a correction range"
  assert_contains "$(cat "$first")" "review-1.diff" "and it names its own diff"
  assert_not_contains "$(cat "$first")" "{{" "and every placeholder in it is substituted too"
  # …and the round-2 worker the refusal bought (item #800's round-1 review): the prompt is rendered from
  # `prompts/worker.md` a second time, at a site of its own, and `loop_render` substitutes only the pairs it is
  # handed — so a pair that site forgets is a literal `{{SCRATCH_DIR}}` handed to a child that was told to write
  # there rather than in the change root.
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ -f "$rework" ] || fail "the rework worker was started with no prompt"
  assert_not_contains "$(cat "$rework")" "{{" "every placeholder in the round-2 worker's prompt is substituted"
  assert_contains "$(cat "$rework")" "items/21/scratch" \
    "and the scratch directory it may write in is the path the run created, not a literal"
}
case_run_aZeroBlockingRefusalClosesWithItsNotes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f notes log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — no scenario is left unexercised and the gate tally is the one the run read
NOTE: the script calls the round budget round_cap while the design names it maxReviewRounds
NOTE: the tasks list cites the design section before the spec it belongs to
LOOP-BLOCKING: 0
LOOP-CORRECTIONS-ONLY: yes
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "a refusal with no blocking finding does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "it closes"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and one review round was spent, though the report asked for corrections"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a second reviewer round ran for a report with no blocking finding"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" "exactly one worker phase (two children) and one reviewer process"
  notes=$(jq -r '.items[0].note' "$f")
  assert_contains "$notes" "round_cap while the design names it maxReviewRounds" "the state records the notes"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "issue comment 21" "the closure comment is posted"
  assert_contains "$log" "the tasks list cites the design section before the spec it belongs to" \
    "and the notes reach the item"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}
case_run_aBlockingRefusalStillTakesTheRoundTwoPath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the scenario "the budget is arguments, not a prompt" has no asserting case
BLOCKING: the red case is quoted from a build directory the next run overwrites
LOOP-BLOCKING: 2
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] || fail "no second review round was taken"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "two rounds are taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal blocks the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_aReviewThatNamedNothingTakesNoSecondRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f d2 p2 f2 log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The refusal names the two lines it refuses, so the round it buys is taken exactly as it was (#205).
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named a finding bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the round a named finding pays for is still taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal still blocks the item"
  # The same refusal in the shape the archive holds: the count is stated and no `BLOCKING:` line is. It named nothing,
  # so the round after it has nothing to answer and is not taken — and the item says which round it did not take.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report that counted a finding and named none bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a round that named nothing is the item's last round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "the refusal still blocks the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$f2")" "and still names the refusal as what stopped it"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "named no finding" \
    "the item's own text says the round refused without naming one"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "takes no round after it" \
    "and that the round it would have paid for was not taken"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no rework worker for the round nobody owed"
  # The older shape says the same thing: a report with no count line at all refuses the change (#205) and, naming
  # nothing, buys no round either.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report with no count line bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a report with no count line refuses the item in one round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "and the item is blocked, not closed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "a refusal that named nothing is still escalated to a person"
  # The emphasis a reviewer put around the line is not a fact about the finding, and the archive writes it that way:
  # #1042's round 1-restart states `LOOP-BLOCKING: 1` and writes its finding as `**BLOCKING: the delta's scenario …**`
  # (lines 19 and 118), and the round after it passed; #999's round 2 does the same. Read as "named nothing", the
  # round the first of them paid for would be skipped — the one direction this guard must not fail in — so the line's
  # first word is the vocabulary's whatever markdown wraps it, and the round is taken.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" '**BLOCKING: `specs/ui/spec.md:41` states a clause the change does not carry**
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named its finding in bold bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a finding wrapped in emphasis is still a finding, and still pays for its round"
}
case_run_aCutReportIsRetriedInsteadOfRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The answer as it reached the file: every scenario PASS, the earlier finding closed, then the cut.
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS, 6 PASS, 7 PASS, round 1 closed, and the post-restore gre' \
    > "$d/reviewer-cut.txt"
  printf 'VERDICT: PASS\n' > "$d/reviewer-complete.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Round 1's reviewer is cut on its way to the file, and so is round 2 — the path HEAD takes, where the cut
  # round reads as a refusal and buys a second worker. The one retry after round 1 is the answer that arrives.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-retry.md) cp "$d/reviewer-complete.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The answer that did arrive decides the round.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "an answer cut in transport does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "the item closes on the retried answer"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a retried answer is the same round, not a new one"
  # What the run did about it, in words a person reads without opening the transcript.
  assert_contains "$out" "the round 1 answer was cut short" "the run says why it read no verdict"
  assert_contains "$out" "retrying the round once" "and that it retried instead of escalating"
  # Both answers stay: the cut one is the evidence that the transport lost it, the other decided the round.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1.md" ] || fail "the cut answer was not kept as evidence"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md" ] || fail "the retried answer was not kept"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, the cut reviewer and its one retry"
  # Nothing is escalated: the owner is not asked to decide about work that passed.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for"
  assert_not_contains "$log" "status/on-hold" "and the item is not put on hold"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}
case_run_aReportCutTwiceBlocksAsTheTransportsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, and then the answer stop' > "$d/reviewer-cut.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Every reviewer invocation is cut, so the one retry is cut too and there is no third attempt.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer*) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  note=$(jq -r '.items[0].note' "$f")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "an answer cut twice blocks the item"
  assert_contains "$note" "cut short twice" "and the reason is the transport, not a refusal"
  assert_not_contains "$note" "last review round" "the item is not recorded as a change its reviewer refused"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the retry is one, and it is not a second review round"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, one reviewer and its one retry"
  [ ! -f "$p/.pi/issue-loop/items/21/worker-prompt-round2.md" ] ||
    fail "a second worker round was taken for an answer that never arrived"
  [ -z "$(find "$p/.pi/worktrees/loop/openspec/changes" -name 'review-failed-round-*.md' 2>/dev/null)" ] ||
    fail "a review-failure marker was written for a round no reviewer decided"
}
case_run_aFencedClosingBlockIsACompleteAnswer() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A refusal that blocks nothing, written the way item #788's round wrote it: the closing block in inline code.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — every task the change claims done names the case that holds it
NOTE: the design cites the guideline section by paragraph rather than by its heading
`LOOP-BLOCKING: 0`
`VERDICT: FAIL`'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_not_contains "$out" "answer was cut short" "a fenced closing block is not an answer the transport cut"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-retry.md" ] ||
    fail "the round was asked again although its answer arrived whole"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the round is read once, as the round it is"
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the count inside the fence is the count that decides it"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "so a fenced refusal with a zero count closes the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "cites the guideline section by paragraph" \
    "and the note beside the fenced block reaches the item"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no retry child"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for about work that passed"
}
case_run_escalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: FAIL
LOOP-CORRECTIONS-ONLY: no
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "**The decision:**" "the escalation names the decision it asks for"
  assert_contains "$log" "recommended: apply the corrections" "including the reviewer's recommendation"
  # The run's own retry/abandon sentence belongs to the block with no reviewer decision, and the two are
  # mutually exclusive: appending it here would put two questions on one item (issues #225, #194).
  assert_not_contains "$log" "retry the item, or abandon it" "and not the run's own question beside it"
}
case_run_mayCloseNoLeavesTheIssueOpen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" --may-close no >/dev/null || fail "the run failed"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label status/fixed-by" "the item keeps its fixed state"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the evidence comment is still posted"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item stays open"
  assert_eq "skipped" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure is recorded as skipped"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the work itself completed"
}
case_run_metricsRecordedPerItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  f="$(state_file "$p")"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "one item was recorded"
  assert_eq "true" "$(jq -r '.items[0].metrics.wallSeconds > 0' "$f")" "a positive wall time"
  assert_eq "0" "$(jq -r '.items[0].metrics.piExit' "$f")" "the child's exit status"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the review rounds"
  assert_eq "true" "$(jq -r '(.items[0].metrics.gate | length) > 0' "$f")" "the gate tally the child reported"
  assert_eq "true" "$(jq -r '.items[0].metrics.closed == "yes"' "$f")" "whether it closed"
  assert_eq "true" "$(jq -r '(.items[0].metrics.rootCause | length) > 0' "$f")" "the root cause"
  assert_eq "true" "$(jq -r '(.items[0].metrics.redTest | length) > 0' "$f")" "the red test"
}
case_run_aSheetTheArithmeticSettlesIsAnswered() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/answer.sh tools/issues/decision-sheet-check.sh tools/issues/lib.sh tools/issues/policy.sh
  # This case lives in chunk 5 rather than the last chunk, which the chunk headers ask for: `run-9.sh` is at its
  # 1 200-line bound, and a chunk is a slice whose rows it declares, so the slice is a legal home wherever it sits.
  local d p out
  d=$(scratch); p=$(new_project)
  mkdir -p "$d/fixture"
  cp -r "$(scenario one)"/. "$d/fixture"/
  printf 'Framstag\n' > "$d/fixture/login.txt"
  export GH_STUB_DIR="$d/fixture"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The run answers a decision through the project's own tooling (`$LOOP_ROOT/tools/issues/…`), and the fixture
  # project carries none by default: one link, committed, so the tree the run reads is clean.
  ln -s "$LOOP_PROJECT_ROOT/tools/issues" "$p/tools/issues" 2>/dev/null || true
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'fixture: the issue tooling' >/dev/null 2>&1 || true
  # The item is already escalated and its last comment is the sheet the escalation carried: the sheet names the
  # outcome the rule performs and carries the block the arithmetic reads (issues #1387, #1749). One row per option,
  # `park` inside `full` (8-10) and `retire` inside `partial` (4-5), so the runner-up clears the floor of 4 and the
  # winner holds 5 over it — both inside `decisionScores.autoAnswer`'s bracket in `tools/tooling.json`.
  jq --argjson n 21 '
    [ .[] | if .number == $n then
        .labels = ((.labels // []) | if any(.[]; .name == "agent/needs-decision") then . else . + [{name: "agent/needs-decision"}] end)
        | .comments = [ { author: {login: "Framstag"}, body: ("**The decision:** the item is done, so park it or retire it.\n"
            + "**Recommendation: park**\n<!-- recommend: park -->\n<!-- decision-scores -->\n"
            + "| option | points | outcome | anchor |\n|---|---|---|---|\n"
            + "| park | 9 | full | tools/issues/answer.sh keeps the item and its label, so the queue still holds it |\n"
            + "| retire | 4 | partial | the reading the item still owes, named by its own condition |") } ]
      else . end ]' "$d/fixture/issues.json" > "$d/fixture/issues.new" &&
    mv "$d/fixture/issues.new" "$d/fixture/issues.json" || fail "could not stage the escalated item"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  # The sheet's own arithmetic answers it, and the answer is the transition the sheet named — a park, which the
  # answer path performs as a verb, not as a recommendation (#1749: `--recommended` alone moves nothing).
  assert_contains "$out" "is answered, not asked" "the sheet's own arithmetic answers it before a person is asked"
  assert_contains "$(cat "$GH_STUB_RECORD")" "<!-- park -->" "and the answer is the park the sheet named"
  assert_eq "0" "$(grep -c 'remove-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "and the decision label is not taken off, so a person still sees the item waiting"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and closes nothing — a park leaves the item open"
  # …and the rule is not handed the answer as if it were a sheet: it reads the *last* comment, which is now the
  # answer and carries no block, so an item the arithmetic settled is not answered twice (#1749 — falsified: the
  # skip this change first added was removed again, because `mutation 1749.2` proved the case passes without it).
  # The answer is staged in the fixture because the tracker the stub records is not read back into it.
  jq --argjson n 21 '
    [ .[] | if .number == $n then
        .comments = [ { author: {login: "Framstag"}, body: ("**The decision:** the item is done, so park it or retire it.\n"
            + "**The answer:** park — the arithmetic settled it.\n"
            + "<!-- answers: the item is done, so park it or retire it -->\n<!-- park -->") } ]
      else . end ]' "$d/fixture/issues.json" > "$d/fixture/issues.new" &&
    mv "$d/fixture/issues.new" "$d/fixture/issues.json" || fail "could not stage the answer"
  : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the second run failed: $out"
  assert_not_contains "$out" "is answered, not asked" "an item the rule already answered is not answered again"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "so the second run writes no answer at all"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item it left for a person is still open"
}
