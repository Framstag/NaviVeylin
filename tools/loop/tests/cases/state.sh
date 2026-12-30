#!/usr/bin/env bash
# The cases of group `state`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'state#initAndShowRoundTrips'
  printf '%s\n' 'state#nextHonoursEveryStopCondition'
  printf '%s\n' 'state#aBlockAtTheRunsBoundIsNoRefusal'
  printf '%s\n' 'state#anUnreadableTrackerIsNoRefusal'
  printf '%s\n' 'state#theStreakIsTheRecordedCount'
  printf '%s\n' 'state#floorIsDerivedFromTheFinishedItemsWallTimes'
  printf '%s\n' 'state#floorWithNoHistoryIsTheConfiguredMinimum'
  printf '%s\n' 'state#secondRunRefusesWithExit5'
  printf '%s\n' 'state#aRefusedRunLeavesTheLiveStateAlone'
  printf '%s\n' 'state#aDeadOwnersLockIsTakenOver'
  printf '%s\n' 'state#aSecondSlotsRunIsNotRefusedByTheFirstsLock'
  printf '%s\n' 'state#twoItemsKeepTheirOwnStepAndLock'
  printf '%s\n' 'state#initKeepsTheStateItReplaces'
  printf '%s\n' 'state#initAnnouncesARunWithoutAStop'
  printf '%s\n' 'state#recordsTheBaseBranchNotTheCheckout'
  printf '%s\n' 'state#baseBranchIsAConfigurationKey'
  printf '%s\n' 'state#setBaseRefusesACommitTheBaseBranchDoesNotCarry'
  printf '%s\n' 'state#aBlockedItemNamesTheMechanismThatStoppedIt'
  printf '%s\n' 'state#aBlockedItemCarriesItsReason'
  printf '%s\n' 'state#aBlockedItemRecordsItsReason'
  printf '%s\n' 'state#anAdoptionRefusalIsRecordedBesideTheExclusion'
  printf '%s\n' 'state#aClosureTheTrackerWasToldToTakeNamesItsCommit'
  printf '%s\n' 'state#anAdoptedClosureIsRecordedAsOne'
  printf '%s\n' 'state#defaultsComeFromLoopConf'
  printf '%s\n' 'state#aPendingLandingIsWrittenOnTheItem'
  printf '%s\n' 'state#theRecordNamesTheBoundsItsNumbersWereMeasuredAgainst'
  printf '%s\n' 'state#projectKeysAreReadFromLoopConf'
  printf '%s\n' 'state#agentCommandIsTheOnlyIndirection'
  printf '%s\n' 'state#agentCommandRefusesAnEmptyValue'
  printf '%s\n' 'state#aRolesOwnCommandStartsOnlyThatRolesChild'
  printf '%s\n' 'state#aRolesChildInheritsTheCommandOfTheRoleItBelongsTo'
  printf '%s\n' 'state#theReworkRoundIsARoleOfItsOwn'
  printf '%s\n' 'state#anItemsClassSelectsTheWorkerCommand'
  printf '%s\n' 'state#doneRecordsTheCommitItLanded'
  printf '%s\n' 'state#theLandingScoreIsReadOnceAndStored'
  printf '%s\n' 'state#aLandingWithNoRunIsUnscored'
  printf '%s\n' 'state#aCloseOverARedGateRecordsWhyItWasWaived'
  printf '%s\n' 'state#aCloseOverARedGateWithoutAWaiverIsRefused'
  printf '%s\n' 'state#theItemFloorMaySitBelowWhatOneItemsGateOwes'
  printf '%s\n' 'state#theSpendSurvivesTheLossOfItsDeltaLines'
  printf '%s\n' 'state#inheritedStatePathOutsideTheTreeIsIgnored'
  printf '%s\n' 'state#aCutRecordsTheFilesItsPatchCarries'
  printf '%s\n' 'state#aQuotaWindowIsAHoldNotAStop'
  printf '%s\n' 'state#aQuotaCheckThatCannotBeMadeIsNotARefusal'
  printf '%s\n' 'state#noQuotaCommandAsksNothing'
  printf '%s\n' 'state#aHoldMovesTheDeadlineWithIt'
  printf '%s\n' 'state#aCutNamesTheRunFaultThatEndedIt'
}

case_state_aQuotaWindowIsAHoldNotAStop() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf cmd out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  cmd=$(quota_stub "$p" 3 "quota: the weekly window has 0% left" 4102444800)
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="%s"\n' "$cmd"; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "6" "$status" "a window the reader holds on is a wait, not a stop"
  assert_contains "$out" "quota: the weekly window has 0% left" "the reader's reason travels verbatim"
  assert_contains "$out" "resume-at 4102444800" "and so does the instant the wait clears"
  assert_eq "" "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "a hold records no stop"
}
case_state_aQuotaCheckThatCannotBeMadeIsNotARefusal() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf cmd out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  cmd=$(quota_stub "$p" 4 "quota: the balance could not be fetched")
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="%s"\n' "$cmd"; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "a reader that failed for its own reasons does not hold the run"
  assert_eq "21" "$out" "so the candidate is handed out as usual"
  # and a command that does not exist at all is the same fact
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD="bash .pi/no-such-reader.sh"\n'; } > "$conf"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "a reader that is not there is not a refusal either"
  assert_eq "21" "$out" "the candidate still stands"
}
case_state_noQuotaCommandAsksNothing() {
  # files: tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  printf '#!/usr/bin/env bash\n: > "%s/.pi/quota-was-asked"\nexit 3\n' "$p" > "$p/.pi/quota-stub.sh"
  { cat "$LOOP_CONF"; printf 'LOOP_QUOTA_CMD=""\n'; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "an empty key asks nothing"
  assert_eq "21" "$out" "and the queue decides alone"
  [ ! -e "$p/.pi/quota-was-asked" ] || fail "an empty LOOP_QUOTA_CMD still started a command"
}
case_state_aHoldMovesTheDeadlineWithIt() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p conf out status before after
  d=$(scratch); p=$(new_project); conf="$d/loop.conf"
  # A floor of zero, so the *deadline* is the condition under test and not the floor beneath it: with a floor of
  # minutes a hold of ten would still be too short for an item, and the case would prove the floor instead.
  { cat "$LOOP_CONF"; printf 'LOOP_ITEM_FLOOR_MINUTES=0\n'; } > "$conf"
  export LOOP_CONF="$conf"
  init_state "$p" 3 0
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a spent budget stops the run"
  assert_contains "$out" "deadline passed" "and names the condition that spent it"
  before=$(jq -r '.run.deadlineEpoch' "$(state_file "$p")")
  run_state "$p" hold --seconds 600 --reason "a window outside the run clears in ten minutes" >/dev/null ||
    fail "the hold was refused"
  after=$(jq -r '.run.deadlineEpoch' "$(state_file "$p")")
  assert_eq "$((before + 600))" "$after" "the deadline moves by exactly the seconds the wait takes"
  assert_eq "1" "$(jq -r '.run.holds | length' "$(state_file "$p")")" "the wait is kept in the run's record"
  assert_eq "600" "$(jq -r '.run.holds[0].seconds' "$(state_file "$p")")" "with the seconds it took"
  assert_contains "$(jq -r '.run.holds[0].reason' "$(state_file "$p")")" "a window outside the run" \
    "and the reason it was taken for"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "which is what lets the run go on after the wait"
  assert_eq "21" "$out" "on the candidate it held before"
}
case_state_initAndShowRoundTrips() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p base out sf
  p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  run_state "$p" init --items 2 --minutes 90 --review off --may-close no --max-decisions 5 \
    --base "$base" >/dev/null || fail "init failed"

  assert_eq "2" "$(run_state "$p" get run.items)" "items"
  assert_eq "90" "$(run_state "$p" get run.minutes)" "minutes"
  assert_eq "off" "$(run_state "$p" get run.review)" "review"
  assert_eq "no" "$(run_state "$p" get run.mayClose)" "may-close survives"
  assert_eq "5" "$(run_state "$p" get run.maxDecisions)" "max-decisions"
  assert_eq "$base" "$(run_state "$p" get run.base)" "base survives"

  out=$(run_state "$p" show) || fail "show failed"
  assert_contains "$out" "may-close no" "show re-reads may-close"
  assert_contains "$out" "base $base" "show re-reads the base commit"
  assert_contains "$out" "2 items / 90 min" "show re-reads the budget"
  # the state is machine-local: it must not be part of the repository's history (D5)
  assert_eq "" "$(git -C "$p" status --porcelain)" "the state file is not tracked or reported"
  git -C "$p" check-ignore -q "$(state_file "$p")" || fail "the state file is not gitignored"

  # A field edited outside the script is reported as drift rather than obeyed (D5).
  sf=$(state_file "$p")
  jq '.run.items = 9' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf"
  out=$(run_state "$p" show 2>&1)
  assert_contains "$out" "drift" "a hand-edited field is reported as drift"
  assert_contains "$out" "9 items" "the drifted value is what the state now says"
}
case_state_nextHonoursEveryStopCondition() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p sf out status d conf
  # The streak this case reads is the pair, whatever the project records (issue #804): what it asserts is the
  # mechanism — a refusal counted, a cut not — and a case that took today's value would stop testing the pair the
  # day the project raised it. The recorded value has its own case (`state#theStreakIsTheRecordedCount`).
  d=$(scratch); conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  p=$(new_project); sf=$(state_file "$p")
  # the only condition under which the run may continue
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "no stop condition holds"
  assert_eq "21" "$out" "the next candidate"

  # 1. the item cap: one item finished of a budget of one
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the cap stops the run"
  assert_contains "$out" "cap" "the cap is named"

  # 2. the deadline
  p=$(new_project)
  init_state "$p" 3 0
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the deadline stops the run"
  assert_contains "$out" "deadline" "the deadline is named"

  # 3. the queue is empty
  p=$(new_project)
  init_state "$p" 3 90
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "an empty queue stops the run"
  assert_contains "$out" "queue empty" "the empty queue is named"

  # 4. two consecutive blocked items
  p=$(new_project)
  init_state "$p" 5 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "one blocked item does not stop the run"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two consecutive blocked items stop the run"
  assert_contains "$out" "2 consecutive" "the reason is named"

  # 4b. a round the run's own bound ended is not a block (issue #785): it is a phase the next run resumes, so it
  # neither stops the run nor counts towards the streak — the pair a stop is read from holds two **blocks**, and a
  # block that follows a cut is the first of its own pair.
  p=$(new_project)
  init_state "$p" 6 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result cut --verdict cut >/dev/null
  run_state "$p" done 22 --result cut --verdict cut >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "two consecutive cuts do not stop the run"
  assert_eq "23" "$out" "the next candidate stands behind them"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a block after a cut is the first of its own pair, not the second of the cut's"
  assert_eq "24" "$out" "so the queue still hands out the next candidate"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two blocks in a row still stop the run"
  assert_contains "$out" "2 consecutive" "with the reason named"

  # 5. less time left than the next item's floor
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a remaining time below the floor stops the run"
  assert_contains "$out" "floor" "the floor is named"
}
case_state_aBlockAtTheRunsBoundIsNoRefusal() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out status d conf
  # The pair, for the reason `state#nextHonoursEveryStopCondition` pins it: this case is about which block may sit
  # in the streak, not about how long the streak is (issue #804).
  d=$(scratch); conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  p=$(new_project)
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason bound >/dev/null || fail "done #21 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a block the run's own bound caused does not stop the run"
  assert_eq "22" "$out" "the queue hands out the next candidate"
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason bound >/dev/null || fail "done #22 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "and two of them in a row are no pair either"
  assert_eq "23" "$out" "because a bound says nothing about the item behind it"
  # A refusal is what holds a pair — and it holds it with another refusal, not with a bound: the refusal after two
  # bound cuts is the first of its own pair, so one refusal never stops a run on its own.
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason refused >/dev/null || fail "done #23 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "one refusal does not stop the run"
  assert_eq "24" "$out" "its own pair has not started"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null || fail "done #24 failed"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two refusals in a row stop the run"
  assert_contains "$out" "2 consecutive refusals ended blocked" "and the reason names the count it read"
  # A state a run wrote before the mechanism existed carries two `blocked` items and no `stopReason` at all: the
  # reading it always had is the reading it keeps, so a field that arrived later turns no block into work.
  p=$(new_project)
  init_state "$p" 5 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "done #21 failed"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null || fail "done #22 failed"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" "an older record carries no mechanism"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "and its two blocks still stop the run, as they always did"
  assert_contains "$out" "2 consecutive refusals" "with the same reason"
}
case_state_anUnreadableTrackerIsNoRefusal() {
  # files: tools/loop/core/Budget.java tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  # The pair, for the reason `state#aBlockAtTheRunsBoundIsNoRefusal` pins it: this case is about which block may sit
  # in the streak, not about how long the streak is (issues #804, #982).
  d=$(scratch); conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  p=$(new_project)
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5}]' |
    run_state "$p" queue >/dev/null
  # An item the tracker did not answer for starts no child and reaches no gate: its record is `blocked` with the
  # verdict `unreadable` (`tools/loop/worktree-arm.sh:84`), and no pair of them is a pair of refusals (issue #982).
  run_state "$p" done 21 --result blocked --verdict unreadable >/dev/null || fail "done #21 failed"
  run_state "$p" done 22 --result blocked --verdict unreadable >/dev/null || fail "done #22 failed"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" "an unreadable record carries no mechanism"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "two unreadable blocks do not stop the run"
  assert_eq "23" "$out" "the queue walks past the outage to the next candidate"
  # …and the walk spends no place in the streak: the refusal after them is the first of its own pair.
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason refused >/dev/null || fail "done #23 failed"
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "one refusal after an outage does not stop the run"
  assert_eq "24" "$out" "its own pair has not started"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null || fail "done #24 failed"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "two refusals in a row still stop the run"
  assert_contains "$out" "2 consecutive refusals ended blocked" "and the reason names the count it read"
}
case_state_theStreakIsTheRecordedCount() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_REFUSAL_STREAK_STOP=.*/LOOP_REFUSAL_STREAK_STOP=4/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_REFUSAL_STREAK_STOP=4' "$conf" || fail "this case could not set the streak in loop.conf"
  export LOOP_CONF="$conf"
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5},{"issue":26,"class":"bug","verdict":"eligible","rank":6}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "done #21 failed"
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null || fail "done #22 failed"
  # stdout only: the payload is the candidate, and the engine's own notes go to stderr — a merged capture would
  # read a note about the project's quota reader (this throwaway project carries none) as part of the answer.
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "the pair the engine shipped with does not stop a run on four"
  assert_eq "23" "$out" "the queue hands out the next candidate"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null || fail "done #23 failed"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "0" "$status" "and three refusals are still short of four"
  assert_eq "24" "$out" "with the fourth candidate handed out"
  run_state "$p" done 24 --result blocked --verdict blocked >/dev/null || fail "done #24 failed"
  out=$(run_state "$p" next 2>/dev/null); status=$?
  assert_eq "3" "$status" "four refusals in a row stop the run"
  assert_contains "$out" "4 consecutive refusals ended blocked" "and the reason names the count the configuration records"
}
case_state_floorIsDerivedFromTheFinishedItemsWallTimes() {
  # files: tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p conf_floor out status i
  local queue='[{"issue":21,"class":"bug","verdict":"eligible","rank":1},
                {"issue":22,"class":"bug","verdict":"eligible","rank":2},
                {"issue":23,"class":"bug","verdict":"eligible","rank":3},
                {"issue":24,"class":"bug","verdict":"eligible","rank":4}]'
  conf_floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  [ -n "$conf_floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"

  # three finished items of 60 min each: the measurement the state already holds decides the floor (60 min x
  # 1.5 = 90 min)
  p=$(new_project)
  init_state "$p" 9 28
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "a floor above the remaining time stops the run"
  assert_contains "$out" "90 min floor" "the floor is the measured one, not the constant"
  assert_contains "$out" "cheapest 60 min over 3 finished items" "the refusal names the measurement it derived"
  assert_contains "$out" "configured minimum $conf_floor" "the refusal names the configured minimum too"
  assert_not_contains "$out" "$conf_floor min floor" "the constant alone does not decide the refusal any more"

  # the same measured floor is a bound and not a block: a run with room to pay for an item continues
  p=$(new_project)
  init_state "$p" 9 180
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a remaining time above the measured floor starts the next item"
  assert_eq "24" "$out" "the next candidate"

  # three finished skips of 10 min each: the cheapest measured item (10 min x 1.5 = 15 min) admits the next
  # item, and the configured minimum no longer refuses the tail a cheap history measured (issue #674)
  p=$(new_project)
  init_state "$p" 9 28
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  for i in 21 22 23; do
    run_state "$p" done "$i" --result skipped --verdict needs-decision --wall 600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a cheap history admits the tail instead of keeping the configured minimum"
  assert_eq "24" "$out" "the next candidate after three cheap items"

  # the **cheapest** measured item, not the median: two 10 min skips and one 60 min change (600, 600, 3600) have
  # a median of 10 min as well, but a history of [600, 3600, 3600] does not — there the median is 60 min and
  # its 90 min floor would refuse the cheap tail the run has just shown it can pay for. 80 min left is below
  # the median-derived floor and above the 15 min the cheapest item derives.
  p=$(new_project)
  init_state "$p" 9 80
  printf '%s' "$queue" | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-decision --wall 600 >/dev/null || fail "done #21 failed"
  for i in 22 23; do
    run_state "$p" done "$i" --result done --verdict closed --wall 3600 >/dev/null || fail "done #$i failed"
  done
  out=$(run_state "$p" next); status=$?
  assert_eq "0" "$status" "a cheap item among expensive ones admits the tail"
  assert_eq "24" "$out" "the tail is taken even though the median would have refused it"

  # the #663 relation the floor used to hold, reversed (issue #674): a run whose cheapest measured item is a
  # skip derives a floor below what one item's gate owes, because the item started there may be the cheap kind
  # the history measured. That is the accepted exposure: if it is a gated item it is ended at the run's own
  # deadline instead of overrunning it, and the work it left is kept for the next run
  # (`run#childIsEndedAtTheRunsDeadline`). The configured minimum still holds the gate's cost for a run with
  # no history, which `state#theItemFloorMaySitBelowWhatOneItemsGateOwes` reads.
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  if [ -n "$owes" ]; then
    [ $((15 * 60)) -lt "$owes" ] ||
      fail "this case assumes the cheap floor (900 s) is below what one item's gate owes ($owes s), so it cannot observe the reversal"
  fi
}
case_state_floorWithNoHistoryIsTheConfiguredMinimum() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p conf_floor out status
  conf_floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  [ -n "$conf_floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"

  # nothing finished yet: there is no measurement, so the configured value stands — and it is named
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "the configured floor stops a run with no history"
  assert_contains "$out" "$conf_floor min floor" "with no history the configured minimum is the floor"
  assert_contains "$out" "configured minimum $conf_floor" "the refusal names the number it compared against"
  assert_contains "$out" "no finished item records a wall time" "the refusal says why the floor is the constant"

  # an item recorded without a wall time is no measurement either
  p=$(new_project)
  init_state "$p" 3 30
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed >/dev/null || fail "done failed"
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "3" "$status" "an item with no wall time leaves the floor at the minimum"
  assert_contains "$out" "$conf_floor min floor" "an absent wall time is not a measurement"
  assert_contains "$out" "no finished item records a wall time" "the absence is named, not silently ignored"
}
case_state_aSecondSlotsRunIsNotRefusedByTheFirstsLock() {
  # files: tools/loop/lib.sh tools/loop/state.sh
  # The lock is per slot, not per repository (issue #1402). A run that holds a slot while it waits on its gate used
  # to idle every other item in the project, because the one lock it took was the repository's; the refusal that
  # was worth keeping is the one that matters — two runs in the same slot are two writers on one queue.
  local p out status
  p=$(new_project)
  init_state "$p" 3 30
  # `$$` is a live process, so the lease cannot be taken over and a second run in slot 1 is the refusal it was.
  run_state "$p" lock --owner "$$" >/dev/null || fail "slot 1's first lock was refused"
  run_state "$p" lock --owner "$$" --slot 2 >/dev/null ||
    fail "the second slot's lock was refused by the first slot's — one slot still idles the whole repository"
  out=$(run_state "$p" lock --owner "$$" 2>&1); status=$?
  assert_eq "5" "$status" "a second run in slot 1 is still refused"
  assert_contains "$out" "another run holds" "the refusal names the lock"
  [ -f "$p/.pi/issue-loop/lock/owner" ] || fail "slot 1's lock is not the lock a single run has always written"
  [ -f "$p/.pi/issue-loop/lock-2/owner" ] || fail "the second slot keeps no lock of its own"
  # The state each lock guards is the slot's own: two runs are two queues, two deadlines and two records.
  run_state "$p" init --items 3 --minutes 30 --slot 2 >/dev/null || fail "the second slot's init was refused"
  [ -f "$p/.pi/issue-loop/run.json" ] || fail "slot 1 keeps no run.json"
  [ -f "$p/.pi/issue-loop/run-2.json" ] || fail "the second slot wrote no state of its own"
}
case_state_secondRunRefusesWithExit5() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first second status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"
  export PI_STUB_WAIT="$block"

  # `--review off`, because PI_STUB_WAIT blocks every child that is started while it is set and this
  # case needs exactly one blocked child (the second run's lock refusal is what is under test).
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/first.log" 2>&1 &
  first=$!
  local waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' > "$block"; wait "$first"; fail "the first run never reached its child"; }

  gh_log_content=$(cat "$GH_STUB_RECORD")
  # The second run is bounded: a run that does not refuse must not hang the suite on a child.
  core_ensure
  second=$( ( cd "$p" && timeout 120 bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 ) 2>&1); status=$?
  assert_eq "5" "$status" "a second run refuses while the first holds the lock"
  assert_contains "$second" "another run holds" "the refusal names the lock"

  # Nothing was written by the second run: the first run's label bookkeeping is all that is in the log.
  assert_eq "$gh_log_content" "$(cat "$GH_STUB_RECORD")" "the refused run wrote no label"

  printf '\n' > "$block"
  wait "$first"
  unset PI_STUB_WAIT
}
case_state_aRefusedRunLeavesTheLiveStateAlone() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first second status live_started live_sum sf
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"
  export PI_STUB_WAIT="$block"

  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/first.log" 2>&1 &
  first=$!
  local waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' > "$block"; wait "$first"; fail "the first run never reached its child"; }

  sf=$(state_file "$p")
  [ -f "$sf" ] || fail "the first run wrote no state"
  live_started=$(jq -r '.run.startedAt' "$sf")
  live_sum=$(sha256sum "$sf" | cut -c1-16)

  # The second run is bounded: a run that does not refuse must not hang the suite on a child.
  core_ensure
  second=$( ( cd "$p" && timeout 120 bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 ) 2>&1); status=$?
  assert_eq "5" "$status" "a second run refuses while the first holds the lock"
  assert_contains "$second" "another run holds" "the refusal names the lock"

  # The refused run wrote nothing: the live run's own record is the one in place, byte for byte.
  assert_eq "$live_started" "$(jq -r '.run.startedAt' "$sf")" \
    "the refused run left the live run's state in place"
  assert_eq "$live_sum" "$(sha256sum "$sf" | cut -c1-16)" \
    "the refused run wrote nothing into the live run's state"

  printf '\n' > "$block"
  wait "$first"
  unset PI_STUB_WAIT
}
case_state_twoItemsKeepTheirOwnStepAndLock() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # Issue #1168: the record held one item — `.current` — and a second item's start overwrote the first. The run still
  # works one item, but the shape must not forbid the scheduler that works two, so the entry an item gets is keyed by
  # its issue and carries its own step, its own start and the handle of the process that holds it.
  local p first_step
  p=$(new_project)
  init_state "$p" 2 90
  run_state "$p" start 21 --change fix-demo-one >/dev/null || fail "the first item did not start"
  run_state "$p" step A --name started --status ok >/dev/null || fail "the first item's step was not written"
  first_step=$(run_state "$p" get '.live[] | select(.issue == 21) | .step')
  assert_eq "A" "$first_step" "the first item's own entry carries the step it reached"

  # The second item starts while the first is still in hand: its row is added, and the first item's row is untouched —
  # which is the failure this case exists for, since `.current` alone could only hold one of the two.
  run_state "$p" start 22 --change fix-demo-two >/dev/null || fail "the second item did not start"
  run_state "$p" step B --name started --status ok >/dev/null || fail "the second item's step was not written"
  assert_eq "2" "$(run_state "$p" get '.live | length')" "both items hold an entry of their own"
  assert_eq "A" "$(run_state "$p" get '.live[] | select(.issue == 21) | .step')" \
    "the first item's step is not overwritten by the second item's"
  assert_eq "B" "$(run_state "$p" get '.live[] | select(.issue == 22) | .step')" \
    "and the second item's step is its own"
  # Each entry names the process that holds it, which is what a per-item lock is read from.
  assert_eq "2" "$(run_state "$p" get '.live | map(select(.lock.pid != null)) | length')" \
    "each entry carries the pid of the process that holds it"
  # The item that ends hands its handle back and keeps its step: a run that ended must not leave a lock a later run
  # would have to guess about (`state#aDeadOwnersLockIsTakenOver` is the ancestor of that rule).
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "the first item did not end"
  assert_eq "0" "$(run_state "$p" get '.live | map(select(.issue == 21 and .lock != null)) | length')" \
    "the ended item's entry carries no lock any more"
  assert_eq "A" "$(run_state "$p" get '.live[] | select(.issue == 21) | .step')" \
    "and keeps the step it reached, which is what the record is read for"
  assert_eq "B" "$(run_state "$p" get '.live[] | select(.issue == 22) | .step')" \
    "the other item's entry is unchanged by its neighbour's closure"
}
case_state_aDeadOwnersLockIsTakenOver() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p lock out status dead
  p=$(new_project)
  init_state "$p" 1 90
  lock="$(dirname "$(state_file "$p")")/lock"
  mkdir -p "$lock"
  # a pid that cannot be running: the ceiling of the pid space
  dead=999999999
  printf '%s\n' "$dead" > "$lock/owner"

  out=$(run_state "$p" lock --owner "$$" 2>&1); status=$?
  assert_eq "0" "$status" "a lock whose owner is gone is taken over"
  assert_contains "$out" "took over" "the takeover is announced"
  assert_contains "$out" "$dead" "the takeover names the process that is gone"
  assert_eq "$$" "$(cat "$lock/owner" 2>/dev/null)" "the lock carries the new owner"

  # Only the holder releases it.
  run_state "$p" unlock --owner "$$" >/dev/null || fail "the unlock failed"
  [ ! -d "$lock" ] || fail "the lock was not released by its holder"
}
case_state_initKeepsTheStateItReplaces() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf runs first_started archived out
  p=$(new_project)
  init_state "$p" 2 90
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  first_started=$(run_state "$p" get run.startedAt)
  sf=$(state_file "$p")

  init_state "$p" 3 30
  runs="$(dirname "$sf")/runs"
  archived="$runs/$first_started.json"
  [ -f "$archived" ] || fail "the replaced state was not kept at $archived (found: $(ls -A "$runs" 2>/dev/null))"
  assert_eq "2" "$(jq -r '.run.items' "$archived")" "the kept file is the run init replaced"
  assert_eq "queue empty" "$(jq -r '.run.stop.reason' "$archived")" "the kept file carries the stop reason"
  assert_eq "$first_started" "$(jq -r '.run.startedAt' "$archived")" "the archive is named by the run's own start time"
  assert_eq "3" "$(run_state "$p" get run.items)" "the new state is the one in place"

  # The kept file is a state like any other; that it can be reported on is `report#archivedStateIsReported`.
  out=$(run_report "$p" --state "$archived") || fail "report --state on the kept state failed"
  assert_contains "$out" "budget 2 items / 90 min" "the kept state is the run it was taken from"
}
case_state_initAnnouncesARunWithoutAStop() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out status
  p=$(new_project)
  init_state "$p" 1 90
  out=$(run_state "$p" init --items 2 --minutes 30 2>&1 >/dev/null); status=$?
  assert_eq "0" "$status" "a run without a stop reason is announced, never refused"
  assert_contains "$out" "never recorded a stop reason" "the announcement names what is being replaced"
  assert_eq "2" "$(run_state "$p" get run.items)" "the announced run is replaced, so the next run can start"

  # A run that did record why it ended is kept without the warning: the warning names a defect, not the norm.
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  out=$(run_state "$p" init --items 2 --minutes 30 2>&1 >/dev/null)
  assert_not_contains "$out" "never recorded a stop reason" "a finished run is replaced without a warning"
}
case_state_recordsTheBaseBranchNotTheCheckout() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p base tip branch out status
  p=$(new_project)
  git -C "$p" commit --allow-empty -qm "a change landed on main" >/dev/null 2>&1 ||
    fail "could not commit on main"
  tip=$(git -C "$p" rev-parse main)
  branch="fix/issue-44-a-feature-branch"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the feature branch"
  git -C "$p" commit --allow-empty -qm "work in progress on the feature branch" >/dev/null 2>&1 ||
    fail "could not commit on the feature branch"
  [ "$(git -C "$p" rev-parse HEAD)" != "$tip" ] || fail "the feature branch is not ahead of the base branch"

  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  assert_eq "$tip" "$base" "the base is the base branch's commit, not the checkout's"

  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a checkout on another branch does not refuse the first item: $out"
  assert_not_contains "$out" "base moved" "the run is not refused as a stale base"
  assert_eq "$tip" "$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)" \
    "the item's tree is cut from the base branch's commit"
}
case_state_baseBranchIsAConfigurationKey() {
  # files: tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p other tip env_tip
  [ -n "$(sed -n 's/^LOOP_BASE_REF=//p' "$LOOP_CONF")" ] ||
    fail "loop.conf records no LOOP_BASE_REF — the base branch is then a value of the shared library, and a project whose base branch is named otherwise can change it only through the environment"

  p=$(new_project)
  tip=$(git -C "$p" rev-parse main)
  init_state "$p" 1 90
  assert_eq "$tip" "$(run_state "$p" get run.base)" "the base is the branch the configuration names"

  # An inherited value wins over the recorded one: the key is written as a value that fills only what is unset, and
  # a configuration that assigned the branch outright would silently ignore the caller's environment.
  other="a-base-branch-from-the-environment"
  git -C "$p" switch -q -c "$other" >/dev/null 2>&1 || fail "could not create the environment's branch"
  git -C "$p" commit --allow-empty -qm "a commit on the environment's branch" >/dev/null 2>&1
  env_tip=$(git -C "$p" rev-parse "$other")
  ( export LOOP_BASE_REF="$other"; run_state "$p" init --items 1 --minutes 30 >/dev/null 2>&1 ) ||
    fail "init with an inherited base branch failed"
  assert_eq "$env_tip" "$(run_state "$p" get run.base)" "an inherited LOOP_BASE_REF wins over the recorded key"
}
case_state_theRecordNamesTheBoundsItsNumbersWereMeasuredAgainst() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p result warn max prompt out none f
  d=$(scratch); p=$(new_project)
  result=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  warn=$(sed -n 's/^LOOP_ITEM_CONTEXT_WARN=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  max=$(sed -n 's/^LOOP_ITEM_CONTEXT_MAX=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  prompt=$(sed -n 's/^LOOP_WORKER_PROMPT_MAX_BYTES=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  [ -n "$result" ] || fail "loop.conf records no LOOP_TOOL_RESULT_MAX_CHARS — the bound a result is cut at has no recorded value"
  [ -n "$warn" ] && [ -n "$max" ] \
    || fail "loop.conf records no context bound — the largest context an item reached is read against nothing"
  [ -n "$prompt" ] || fail "loop.conf records no LOOP_WORKER_PROMPT_MAX_BYTES — the size every turn re-sends has no recorded value"
  init_state "$p" 1 90
  assert_eq "$result" "$(run_state "$p" get run.toolResultMaxChars)" \
    "the record names the character bound its items' results were cut at"
  assert_eq "$warn" "$(run_state "$p" get run.itemContextWarn)" \
    "and the context at which the run flags an item"
  assert_eq "$max" "$(run_state "$p" get run.itemContextMax)" "and the context that ends one"
  assert_eq "$prompt" "$(run_state "$p" get run.workerPromptMaxBytes)" \
    "and the byte bound on the composed worker prompt every turn of an item re-sends (issue #1082)"
  out=$(run_state "$p" show)
  assert_contains "$out" "result bound $result" \
    "the live view prints the bound beside the item whose numbers it was measured against: $out"
  assert_contains "$out" "context max $max" "and the stop an item's largest context is read against: $out"
  assert_contains "$out" "worker prompt $prompt" "and the prompt's own bound beside them: $out"
  assert_contains "$(run_report "$p")" "result bound $result" \
    "the report names the same number in the header its figures are read with"
  # A configuration that records none is `0` — no bound, the value every reader of these keys already treats as one —
  # and a state written before the record carried the key prints it as unrecorded rather than as `0`. The second half
  # edits the state by hand because that is exactly what a state from an earlier run is to this reader (the writer of
  # the state reports the edit as drift, and still reports the figures).
  none="$d/no-result-bound.conf"
  sed '/^LOOP_TOOL_RESULT_MAX_CHARS=/d' "$LOOP_CONF" > "$none"
  ( export LOOP_CONF="$none"; run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 ) \
    || fail "init against a configuration that records no result bound failed"
  assert_eq "0" "$(run_state "$p" get run.toolResultMaxChars)" \
    "a configuration that records no result bound is recorded as 0, never as the number the last run used"
  assert_eq "$max" "$(run_state "$p" get run.itemContextMax)" \
    "and the bound it does record keeps its own number"
  sed 's/^LOOP_TOOL_RESULT_MAX_CHARS=.*/LOOP_TOOL_RESULT_MAX_CHARS=0/' "$LOOP_CONF" > "$d/unbounded.conf"
  ( export LOOP_CONF="$d/unbounded.conf"; run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 ) \
    || fail "init against a configuration that records 0 as the result bound failed"
  assert_eq "0" "$(run_state "$p" get run.toolResultMaxChars)" \
    "and the value that means no bound is recorded as the same 0, not as a second word for it"
  f=$(state_file "$p")
  jq 'del(.run.toolResultMaxChars)' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  out=$(run_state "$p" show)
  assert_contains "$out" "result bound ?" \
    "a state written before the field existed is printed as unrecorded, never as 0: $out"
}
case_state_defaultsComeFromLoopConf() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p conf_items conf_minutes conf_review conf_may_close conf_max_decisions
  p=$(new_project)
  # read the recorded defaults from the same file the loop reads them from, so the case fails when a
  # default moves rather than following it
  conf_items=$(sed -n 's/^LOOP_ITEMS_DEFAULT=//p' "$LOOP_CONF")
  conf_minutes=$(sed -n 's/^LOOP_MINUTES_DEFAULT=//p' "$LOOP_CONF")
  conf_review=$(sed -n 's/^LOOP_REVIEW_DEFAULT=//p' "$LOOP_CONF")
  conf_may_close=$(sed -n 's/^LOOP_MAY_CLOSE_DEFAULT=//p' "$LOOP_CONF")
  conf_max_decisions=$(sed -n 's/^LOOP_MAX_DECISIONS_DEFAULT=//p' "$LOOP_CONF")
  [ -n "$conf_items" ] || fail "the configuration records no default for --items"
  run_state "$p" init >/dev/null || fail "init with no flags failed"
  assert_eq "$conf_items" "$(run_state "$p" get run.items)" "--items defaults to loop.conf"
  assert_eq "$conf_minutes" "$(run_state "$p" get run.minutes)" "--minutes defaults to loop.conf"
  assert_eq "$conf_review" "$(run_state "$p" get run.review)" "--review defaults to loop.conf"
  assert_eq "$conf_may_close" "$(run_state "$p" get run.mayClose)" "--may-close defaults to loop.conf"
  assert_eq "$conf_max_decisions" "$(run_state "$p" get run.maxDecisions)" "--max-decisions defaults to loop.conf"
}
case_state_projectKeysAreReadFromLoopConf() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf prompt
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  # The engine's own configuration is what these cases are about, and the caller's `LOOP_CONF` may name another
  # copy of it — the run exports one from the project tree while the engine under test sits in the worktree.
  sed -e 's/^LOOP_AGENT_CMD=.*/LOOP_AGENT_CMD="pi --print"/' \
      -e 's/^LOOP_WORKER_SKILLS=.*/LOOP_WORKER_SKILLS="alpha-skill beta-skill"/' \
      -e 's|^LOOP_GATE_CMD=.*|LOOP_GATE_CMD="my-gate --now"|' \
      -e 's|^LOOP_MEASURE_CMD=.*|LOOP_MEASURE_CMD="my-measure --block"|' "$LOOP_ENGINE/loop.conf" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed with a substituted configuration"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "alpha-skill beta-skill" "the skill list comes from loop.conf"
  assert_contains "$(cat "$prompt")" "my-gate --now" "the gate command comes from loop.conf"
  assert_contains "$(cat "$prompt")" "my-measure --block" "and so does the measuring command"
  assert_not_contains "$(cat "$prompt")" "{{WORKER_SKILLS}}" "every placeholder is substituted"
}
case_state_agentCommandIsTheOnlyIndirection() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p wrapper out
  d=$(scratch); p=$(new_project)
  wrapper="$d/my-agent.sh"
  cat > "$wrapper" <<EOF
#!/usr/bin/env bash
printf 'AGENT-CMD\\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$wrapper"
  : > "$d/agent.log"
  # the seam is a configuration key, so the case sets it where the loop reads it — and blanks the per-role keys
  # beside it, because this case is about the one command every role falls back to: a project that has put its
  # reviewer on a model of its own (`LOOP_AGENT_CMD_REVIEWER`, say) must not turn this case red, and a fixture that
  # inherited that key would be asserting the fallback through a child that never took it.
  local conf
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$wrapper --print\"|" \
      -e 's|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  # The stub's own log is the one file this case reads back outside the run, and `run_one_item` exports it inside the
  # substitution below, so it is named here where it survives it.
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed with a substituted agent command"
  # every child — the worker phase's two children and the reviewer — went through the configured value
  assert_eq "3" "$(grep -c 'AGENT-CMD' "$d/agent.log")" "every child invocation expands the configured command"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" "and every one arrived at the child"
  # …and no role is named in the header, because no role's effective command is anything but the project's one
  # (issue #821): the header lists the roles that do not run on `LOOP_AGENT_CMD`, and here that set is empty.
  assert_contains "$out" "agent-roles=-" "the header names no role when every child runs on the project's command"
}
case_state_aRolesOwnCommandStartsOnlyThatRolesChild() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  cat > "$d/worker-agent.sh" <<EOF
#!/usr/bin/env bash
printf 'WORKER-CMD\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/reviewer-agent.sh" <<EOF
#!/usr/bin/env bash
printf 'REVIEWER-CMD\n' >> "$d/agent.log"
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/worker-agent.sh" "$d/reviewer-agent.sh"
  : > "$d/agent.log"
  # The seam is a configuration key, so the case sets it where the loop reads it — the role's key beside the
  # project's one, and the roles the case does not name keep it.
  conf="$d/loop.conf"
  sed -e "s|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=\"\"|" \
      -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/worker-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_REVIEWER=.*|LOOP_AGENT_CMD_REVIEWER=\"$d/reviewer-agent.sh --print\"|" "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed with a role-scoped agent command"
  # The one-item fixture starts three children — the worker's two and the reviewer's one (the sibling case's own
  # count) — so the split is visible in which command each of them expanded.
  assert_eq "1" "$(grep -c '^REVIEWER-CMD' "$d/agent.log")" \
    "the reviewer's child went through the role's own command"
  assert_eq "2" "$(grep -c '^WORKER-CMD' "$d/agent.log")" \
    "and every other child went through the project's one"
  assert_contains "$out" "agent-roles=reviewer,reviewer-pre-gate" \
    "the run's own header names the roles that do not run on the project's command, the pre-gate round among them"
}
case_state_agentCommandRefusesAnEmptyValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_AGENT_CMD=.*/LOOP_AGENT_CMD=""/' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "2" "$status" "an empty agent command is a usage error"
  assert_contains "$out" "LOOP_AGENT_CMD is empty" "the refusal names the configuration key"
  [ ! -f "$PI_STUB_LOG" ] || [ ! -s "$PI_STUB_LOG" ] || fail "an agent process was started anyway"
}
case_state_aRolesChildInheritsTheCommandOfTheRoleItBelongsTo() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  # Each command writes the prompt it was handed, because `run_child` starts a child as `$cmd <prompt-file>`: the log
  # then says which child took which command, and not only how many children there were.
  cat > "$d/project-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s PROJECT-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/reviewer-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s REVIEWER-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/project-agent.sh" "$d/reviewer-agent.sh"
  : > "$d/agent.log"
  # The role the case is about records nothing of its own, so its command can only come from the role it inherits.
  conf="$d/loop.conf"
  sed -e "s|^\(LOOP_AGENT_CMD_[A-Z_]*\)=.*|\1=\"\"|" \
      -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_REVIEWER=.*|LOOP_AGENT_CMD_REVIEWER=\"$d/reviewer-agent.sh --print\"|" \
      -e 's|^LOOP_AGENT_CMD_REVIEWER_PRE_GATE=.*|LOOP_AGENT_CMD_REVIEWER_PRE_GATE=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The pre-gate shape: the change child stops at the diff (`STUB_CHANGE_REPORT`), so the round before the gate is the
  # child that reads it, and the tail writes the item's verdict.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^reviewer-pre-gate-prompt.md REVIEWER-CMD$' "$d/agent.log" || true)" \
    "the pre-gate round ran on the command of the role it belongs to, recording no key of its own"
  assert_eq "1" "$(grep -c '^reviewer-prompt-1.md REVIEWER-CMD$' "$d/agent.log" || true)" \
    "and the round after the gate ran on the same one"
  assert_eq "0" "$(grep -c '^reviewer-pre-gate-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "so the round that reads the largest diff is not left on the project's one command"
  assert_contains "$out" "agent-roles=reviewer,reviewer-pre-gate" \
    "and the header names both roles that do not run on the project's command"
}
case_state_theReworkRoundIsARoleOfItsOwn() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out action rework
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  cat > "$d/project-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s PROJECT-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  cat > "$d/rework-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s REWORK-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
  chmod +x "$d/project-agent.sh" "$d/rework-agent.sh"
  : > "$d/agent.log"
  # The rework role's own bound is the one that can end this child, and it is short so the case does not pay for the
  # worker's: the worker's key is left at the project's recorded value and cannot fire at three turns.
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_REWORK=.*|LOOP_AGENT_CMD_WORKER_REWORK=\"$d/rework-agent.sh --print\"|" \
      -e 's|^LOOP_CHILD_TURNS_MAX_WORKER_REWORK=.*|LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3|' "$LOOP_CONF" > "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3' "$conf" ||
    printf 'LOOP_CHILD_TURNS_MAX_WORKER_REWORK=3\n' >> "$conf"
  grep -qx 'LOOP_AGENT_CMD_WORKER_REWORK=".* --print"' "$conf" ||
    printf 'LOOP_AGENT_CMD_WORKER_REWORK="%s --print"\n' "$d/rework-agent.sh" >> "$conf"
  export LOOP_CONF="$conf"
  # The round after the gate refuses the change once, which buys the rework round. That child appends three turns to
  # the item's stream and then waits, so the only clock that can end it is the rework role's own bound.
  action=$(cat <<'ACTION'
case "$1" in
  worker-prompt-round2.md)
    ev="${LOOP_CHILD_EVENTS:-}"
    if [ -n "$ev" ]; then
      for _ in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n' >> "$ev"; done
    fi
    sleep 5
    ;;
  reviewer-prompt-2.md)
    printf 'VERDICT: PASS\n' > "$PI_STUB_REPORT_REVIEWER"
    ;;
esac
ACTION
)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change leaves one clause of its own spec unexercised
LOOP-BLOCKING: 1
VERDICT: FAIL' "$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^worker-prompt-round2.md REWORK-CMD$' "$d/agent.log" || true)" \
    "the rework round was started on its own role's command"
  assert_eq "0" "$(grep -c '^worker-prompt-round2.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "and not on the command the project starts its worker on"
  # The bound the transcript names is the figure this case recorded, and the header carries the same figure for the
  # same role: the two cannot disagree about the bound they apply (issue #842, `run#eachChildIsBoundedByItsOwnRolesTurns`
  # asserts the other five).
  assert_contains "$out" ",worker-rework:3," \
    "and the header names the figure this case recorded for the rework round, not the project's"
  rework="$p/.pi/issue-loop/items/21/worker-report-round2.md"
  [ -f "$rework" ] || fail "the rework round left no transcript"
  assert_contains "$(cat "$rework")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_WORKER_REWORK for the worker-rework role)" \
    "and its own role's turn bound ended it, the transcript naming the key and the role"
}
case_state_anItemsClassSelectsTheWorkerCommand() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out s
  d=$(scratch); p=$(new_project)
  # Two items of different classes: the fixture's two-item scenario with the second item's class changed.
  s="$d/scenario"
  cp -r "$(scenario two)" "$s"
  jq '(.[] | select(.number == 22) | .labels) |= map(if .name == "class/bug" then {name: "class/feature"} else . end)' \
    "$s/issues.json" > "$s/issues.json.tmp" && mv "$s/issues.json.tmp" "$s/issues.json" ||
    fail "this case could not give the second item the class it needs"
  export GH_STUB_DIR="$s"
  for label in project bug feature; do
    cat > "$d/$label-agent.sh" <<EOF
#!/usr/bin/env bash
printf '%s $(printf '%s' "$label" | tr '[:lower:]' '[:upper:]')-CMD\n' "\$(basename "\${@: -1}")" >> $(printf '%q' "$d")/agent.log
exec "$LOOP_FIXTURES/pi" "\$@"
EOF
    chmod +x "$d/$label-agent.sh"
  done
  : > "$d/agent.log"
  # A command per class, and the tail's own key recorded on the project's command: the class key is a refinement of
  # the worker role, so it must not reach a role that records a command of its own.
  conf="$d/loop.conf"
  sed -e "s|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD=\"$d/project-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_BUG=.*|LOOP_AGENT_CMD_WORKER_BUG=\"$d/bug-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_FEATURE=.*|LOOP_AGENT_CMD_WORKER_FEATURE=\"$d/feature-agent.sh --print\"|" \
      -e "s|^LOOP_AGENT_CMD_WORKER_TAIL=.*|LOOP_AGENT_CMD_WORKER_TAIL=\"$d/project-agent.sh --print\"|" \
      "$LOOP_CONF" > "$conf"
  # The class keys are the project's own vocabulary and this project records none of them, so the case records the two
  # it is about beside the keys the profile already carries.
  printf 'LOOP_AGENT_CMD_WORKER_BUG="%s --print"\nLOOP_AGENT_CMD_WORKER_FEATURE="%s --print"\n' \
    "$d/bug-agent.sh" "$d/feature-agent.sh" >> "$conf"
  grep -qx 'LOOP_AGENT_CMD_WORKER_BUG=".* --print"' "$conf" || fail "this case could not record a command per class"
  export LOOP_CONF="$conf"
  stub_success "$d"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  assert_eq "1" "$(grep -c '^worker-prompt.md BUG-CMD$' "$d/agent.log" || true)" \
    "the bug item's worker pass ran on the command its class records"
  assert_eq "1" "$(grep -c '^worker-prompt.md FEATURE-CMD$' "$d/agent.log" || true)" \
    "and the feature item's on the command its own class records"
  assert_eq "0" "$(grep -c '^worker-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "so neither worker pass took the project's one command"
  assert_eq "2" "$(grep -c '^worker-tail-prompt.md PROJECT-CMD$' "$d/agent.log" || true)" \
    "while the tail's own key still wins over the class key of the role it belongs to"
}
case_state_aBlockedItemCarriesItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # A block states why the item ended where the readers look for it (issue #1555). The run's signal trap recorded the
  # item `blocked` with its note alone, so `stopReason` stayed null and the state's own table printed `-` for an item
  # the run had ended itself: four of the five blocks of the 2026-12-20 run read `-`, and the note was the only place
  # the cause was written. The class is the one that arm observed — the child the run's group `TERM` ended exited
  # non-zero short of a bound — so no word is invented for it.
  local d p block first f report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"; export PI_STUB_WAIT="$block"
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/run.log" 2>&1 &
  first=$!
  # The fifo is held read-write before anything can end the child, exactly as `labels#trapRemovesInProgressOnSignal`
  # holds it: the run's trap ends the child within a fraction of a second of the signal (issue #259).
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  if [ ! -f "$block.ready" ]; then
    printf '\n' >&8
    wait "$first"
    fail "the run never reached its child"
  fi
  kill -TERM "$first"
  sleep 0.2
  printf '\n' >&8
  wait "$first"
  unset PI_STUB_WAIT
  exec 8>&-

  f=$(state_file "$p")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item the signal interrupted is recorded blocked"
  assert_eq "child-failed" "$(jq -r '.items[0].stopReason // ""' "$f")" \
    "and it carries the class its arm observed: the child the run ended exited non-zero short of a bound"
  report=$(run_report "$p" 2>/dev/null || true)
  assert_contains "$report" "child-failed" "so the state's own table names why the item ended instead of printing -"
}

case_state_aBlockedItemNamesTheMechanismThatStoppedIt() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status
  p=$(new_project)
  init_state "$p" 3 90
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason bound >/dev/null ||
    fail "a blocked item recording a bound the run enforces was refused"
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason unmergeable >/dev/null ||
    fail "a blocked item recording an unmergeable base was refused"
  run_state "$p" done 23 --result blocked --verdict blocked >/dev/null ||
    fail "a block neither mechanism caused is still a block"
  f=$(state_file "$p")
  assert_eq "bound" "$(jq -r '.items[] | select(.issue == 21) | .stopReason' "$f")" \
    "a block the run's own bound caused records the mechanism of its own (issue #786)"
  assert_eq "unmergeable" "$(jq -r '.items[] | select(.issue == 22) | .stopReason' "$f")" \
    "and a base that refused the merge as the other"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$f")" \
    "a block neither mechanism caused carries none"
  # Both usage errors are refused *before* the record is written, so the state is the byte-identical file it was:
  # asserting only the exit status would leave a writer that validates after `patch_state` unnoticed (issue #280,
  # review round 1 — the clause was in the spec and no case read the state).
  local before
  before=$(cat "$f")
  out=$(run_state "$p" done 23 --result blocked --verdict blocked --stop-reason abandoned 2>&1); status=$?
  assert_eq "2" "$status" "a mechanism outside the vocabulary is a usage error"
  assert_contains "$out" "child-blocked, child-failed, outside-write, uncommitted, unverified, unanswered, reviewer-wrote or contradicted" \
    "and the refusal names the vocabulary the record accepts, the classes the run's own arms name included (issue #865)"
  assert_eq "$before" "$(cat "$f")" "and the state is not written, so the field cannot become prose"
  out=$(run_state "$p" done 23 --result done --verdict closed --stop-reason refused 2>&1); status=$?
  assert_eq "2" "$status" "a stop reason belongs to a block, not to a closure"
  assert_eq "$before" "$(cat "$f")" "and that one writes nothing either"
  out=$(run_state "$p" done 23 --result done --verdict closed --stop-reason bound 2>&1); status=$?
  assert_eq "2" "$status" "bound is the one mechanism a cut carries, and a closure is neither a block nor a cut"
  assert_eq "$before" "$(cat "$f")" "and that one writes nothing either"
  # A second account of an item joins the note it already has and fills no mechanism the first record left empty:
  # the field is the blocked attempt's own fact, not something a later account may add (issue #284's rule).
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason refused \
    --note "a second account of the same item" >/dev/null || fail "a second account of item 23 was refused"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$f")" \
    "a mechanism that arrives with the second account does not fill the first record's"
  assert_eq "3" "$(jq -r '.items | length' "$f")" "and the item keeps one record"
}
case_state_aBlockedItemRecordsItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/state-item.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # A refused start records the class of the mechanism that stopped it (issue #1555): the arm already holds the
  # refusal, so the class is read from its shape and an unrecognised shape falls to the vocabulary's `refused` with
  # the refusal's first clause in the note, instead of leaving `stopReason` null and every table printing `-`.
  local d p f out branch probe status note report tracker
  probe=$(bash -c 'here="$1"; source "$1/worktree-arm.sh"
    for text in \
      "loop: branch fix/issue-1491-x already exists and carries commits the base does not" \
      "loop: base moved: origin/main is abc but this run recorded def" \
      "the branch ended on a red gate — gate-red.log" \
      "loop: a refusal nobody classified"; do
      printf "%s\t%s\n" "$(block_stop_class_for_refusal "$text")" "$text"
    done' _ "$LOOP_ENGINE" 2>&1) || fail "the refusal class helper could not be read: $probe"
  assert_contains "$probe" $'branch-carries-work\tloop: branch fix/issue-1491-x' \
    "a branch the base does not carry is classed branch-carries-work"
  assert_contains "$probe" $'base-moved\tloop: base moved' "a moved base is classed base-moved"
  assert_contains "$probe" $'gate-red\tthe branch ended on a red gate' "a red gate is classed gate-red"
  assert_contains "$probe" $'refused\tloop: a refusal nobody classified' \
    "an unrecognised refusal falls to the vocabulary's refused"
  # An item whose start is refused after the pre-screen, because a finished attempt's branch is checked out
  # elsewhere: the retry fails with a refusal no shape names, so the record carries the fallback class and the
  # refusal's first clause rather than a null stop reason.
  d=$(scratch); p=$(new_project)
  tracker=$(scratch)
  cp "$LOOP_ISSUE_FIXTURES/labels.json" "$LOOP_ISSUE_FIXTURES/login.txt" \
    "$LOOP_ISSUE_FIXTURES/repo.txt" "$LOOP_ISSUE_FIXTURES/issue-types.json" \
    "$LOOP_ISSUE_FIXTURES/comments.json" "$tracker/"
  jq '.[0] as $i | [$i, ($i | .number = 22 | .title = "§22 A bug" | .body = "<!-- nvid: 22 -->\n\n- **Observed** ✗: the surface shows nothing.\n- **Evidence** ⟹: logcat line at the frame.")]' \
    "$LOOP_ISSUE_FIXTURES/scenarios/eligible/issues.json" > "$tracker/issues.json"
  export GH_STUB_DIR="$tracker"
  export LOOP_SLOT_CATEGORIES=""
  local conf
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  export LOOP_CONF="$conf"
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "
    if [ \"\$n\" -eq 1 ]; then
      current=\$(git rev-parse --abbrev-ref HEAD)
      git switch -q -c fix/issue-22-a-bug
      mkdir -p openspec/changes/archive/2026-01-01-fix-a-bug
      printf 'archived\\n' > openspec/changes/archive/2026-01-01-fix-a-bug/proposal.md
      git add openspec/changes/archive/2026-01-01-fix-a-bug
      git -c user.name=case -c user.email=case@example.invalid commit -q -m 'fix: a bug (#22)'
      git switch -q \"\$current\"
      git worktree add -q \"$d/other22\" fix/issue-22-a-bug
      sleep 30
    fi"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "blocked" "$(jq -r '.items[] | select(.issue == 22) | .result' "$f")" \
    "the refused start records the item blocked: $(jq -c '.items, .run.stop' "$f" 2>/dev/null) — $(cat "$p/.pi/issue-loop/prescreen.log" 2>/dev/null | tail -20) — GH=$GH_STUB_DIR CONF=$LOOP_CONF"
  assert_eq "refused" "$(jq -r '.items[] | select(.issue == 22) | .stopReason // ""' "$f")" \
    "the blocked record names the refusal class the arm observed"
  note=$(jq -r '.items[] | select(.issue == 22) | .note // ""' "$f")
  [ -n "$note" ] || fail "the blocked record carries no note"
  case "$note" in *$'\n'*) fail "an unrecognised refusal records its first clause, not the whole text: $note" ;; esac
  report=$(run_report "$p" 2>/dev/null || true)
  assert_contains "$report" "refused" \
    "so the state's own table names why the item ended instead of printing -"
}
case_state_anAdoptedClosureIsRecordedAsOne() {
  # files: tools/loop/state.sh tools/loop/leftovers.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status before
  p=$(new_project)
  init_state "$p" 3 90
  run_state "$p" done 21 --result done --verdict closed --change "fix-a-thing" \
    --merged-branch "fix/issue-21-a-thing" --merged-commits "abc1234" \
    --merged-evidence "openspec/changes/archive/2026-11-24-fix-a-thing" --merged-sha "def5678" \
    --adopted yes >/dev/null || fail "an adopted closure recording the fact was refused"
  f=$(state_file "$p")
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .adopted' "$f")" \
    "an adopted closure records the fact beside the merge it took (issue #1064)"
  assert_eq "fix/issue-21-a-thing" "$(jq -r '.items[] | select(.issue == 21) | .merged.branch' "$f")" \
    "and the merge it took is recorded beside it unchanged"
  # A closure written without the flag is no adoption, and its key is written as null rather than left out: a reader
  # tells the three shapes apart — adopted, authored, a state older than the field — with one key and no prose.
  run_state "$p" done 22 --result done --verdict closed --change "fix-another-thing" >/dev/null ||
    fail "a closure this run's own child worked was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 22) | has("adopted")' "$f")" \
    "a closure without the flag writes the key, so a record made today has one shape"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .adopted | tostring' "$f")" \
    "and carries it null — neither false nor true, which is the record of an adoption"
  # A second account of the same item joins the record it already has (#284) through the branch that merges only the
  # fields it names, so the fact travels both ways there: an account carrying the flag writes it on a record that has
  # none, and an account that carries nothing keeps the one the first record wrote — a join that dropped either half
  # would lose the adoption the moment the item was recorded a second time.
  run_state "$p" done 22 --result done --verdict closed --adopted yes >/dev/null ||
    fail "a second account carrying the adoption was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 22) | .adopted' "$f")" \
    "an account that carries the adoption writes it on a record that did not have it"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "and that item keeps one record too"
  run_state "$p" done 21 --result done --verdict closed --note "a second account of the same item" >/dev/null ||
    fail "a second account of the adopted item was refused"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .adopted' "$f")" \
    "a second account keeps the fact the first record wrote"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "and the item keeps one record"
  # Only `yes` is the fact: one other value is a usage error refused before the state is written, because
  # `--adopted maybe` recorded as true would be a record asserting something nobody said.
  before=$(cat "$f")
  out=$(run_state "$p" done 23 --result done --verdict closed --adopted maybe 2>&1); status=$?
  assert_eq "2" "$status" "--adopted takes one value, and another is a usage error (exit $status)"
  assert_contains "$out" "--adopted must be yes" "and the refusal names the value it takes: $out"
  assert_eq "$before" "$(cat "$f")" "and the state is not written by a value that is not the fact"
  # One writer covers both adoption call sites — `run.sh`'s pre-screen arm and `leftovers.sh`'s own — and no case in
  # this suite drives a real adoption (a branch, a tracker and a merge), so the flag is read where it stands.
  assert_eq "1" "$(grep -c -- '--adopted yes' "$LOOP_ENGINE/leftovers.sh")" \
    "the one writer both adoption paths go through records the fact, and records it once"
}
case_state_anAdoptionRefusalIsRecordedBesideTheExclusion() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status before branch
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-21-an-attempt"
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not — a previous attempt work is on it","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the pre-screen's exclusion was refused"
  run_state "$p" adoption-refused 21 --reason "the project tree is not clean — refusing to merge $branch onto the base" \
    >/dev/null || fail "the adoption's refusal was refused"
  f=$(state_file "$p")
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$f")" \
    "the refusal is recorded as the item's mechanism"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .adoptionRefusal' "$f")" "not clean" \
    "with the refusal's own text beside it"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$f")" \
    "while the verdict stays the one the pre-screen read"
  assert_eq "$branch" "$(jq -r '.excluded[] | select(.issue == 21) | .evidence' "$f")" \
    "and the branch stays its evidence"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$f")" "carries a commit" \
    "and its reason is the pre-screen's, not replaced by the adoption's"
  # The exclusions the run did not decide for itself are still the owner's: the report prints this one with the
  # mechanism and names no decision, and the entry it did not touch is the opposite of both.
  assert_contains "$(run_state "$p" report)" "excluded: #21 needs-decision (unmergeable)" \
    "the table prints the mechanism beside the exclusion"
  # A second pre-screen is the same branch read again: the run's own record survives the rewrite of `.excluded`,
  # so a re-screen mid-run cannot turn into an escalation what the run already recorded as work.
  printf '[{"issue":21,"class":"bug","verdict":"needs-decision","reason":"branch %s carries a commit the base does not","evidence":"%s"}]' \
    "$branch" "$branch" | run_state "$p" queue >/dev/null || fail "the second pre-screen's exclusion was refused"
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$f")" \
    "a second pre-screen keeps the mechanism the run recorded"
  before=$(cat "$f")
  out=$(run_state "$p" adoption-refused 99 --reason "a tree that is not clean" 2>&1); status=$?
  assert_eq "5" "$status" "an item that is not one of this run's exclusions is refused"
  assert_contains "$out" "not one exclusion of this run" "and the refusal says why"
  assert_eq "$before" "$(cat "$f")" "the state is not written by it"
  # …and an item the run has worked keeps its one record: a second one would count it as two kinds of stop.
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null || fail "the item's own record was refused"
  before=$(cat "$f")
  out=$(run_state "$p" adoption-refused 21 --reason "a tree that is not clean" 2>&1); status=$?
  assert_eq "5" "$status" "an item the run has already recorded is refused"
  assert_contains "$out" "already has the item record" "and the refusal names the record it would double"
  assert_eq "$before" "$(cat "$f")" "the state is not written by that one either"
}
case_state_inheritedStatePathOutsideTheTreeIsIgnored() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p foreign before after
  d=$(scratch); p=$(new_project)
  foreign="$d/foreign-run.json"
  printf '{"sentinel":"a state file no tree here owns"}\n' > "$foreign"
  before=$(cat "$foreign")
  LOOP_STATE_FILE="$foreign" run_state "$p" init --items 1 --minutes 90 >/dev/null || fail "init failed"
  after=$(cat "$foreign")
  assert_eq "$before" "$after" "a state path named from outside the tree is not written"
  [ -f "$(state_file "$p")" ] || fail "the tree resolved no state file of its own"
  assert_eq "1" "$(jq -r '.run.items' "$(state_file "$p")")" "the tree's own state carries the budget"
  return 0
}
case_state_doneRecordsTheCommitItLanded() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf sha out status
  p=$(new_project)
  sha="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --merged-branch fix/issue-21-demo --merged-commits 0bc31dc --merged-evidence "$p/item, $p/change" \
    --merged-sha "$sha" >/dev/null || fail "the landing's commit was refused"
  assert_eq "$sha" "$(jq -r '.items[0].merged.sha' "$sf")" "the record carries the commit the landing made"
  assert_eq "fix/issue-21-demo" "$(jq -r '.items[0].merged.branch' "$sf")" \
    "and the branch it already carried is still there beside it"
  assert_eq "null" "$(jq -r '.items[0].landedReddenedMain' "$sf")" \
    "a landing is unscored until a run reads the pipeline its commit caused"
  # A value that is not a commit is refused before the record is written, and the item stays in the queue.
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" done 22 --result done --verdict closed --merged-branch fix/issue-22-demo \
    --merged-sha 'not-a-commit' 2>&1); status=$?
  assert_eq "2" "$status" "a value that is not a commit is a usage error"
  assert_contains "$out" "--merged-sha" "and the refusal names the flag it refused"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the refused landing wrote no record"
  assert_eq "1" "$(jq -r '.queue | length' "$sf")" "and the item is still queued"
}
case_state_theLandingScoreIsReadOnceAndStored() {
  # files: tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p d sf red green out
  p=$(new_project); d=$(scratch)
  red="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  green="b1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-a \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$red" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --change fix-b \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$green" >/dev/null ||
    fail "the second landing was refused"
  # Every `gh` invocation from here lands in a log and is then answered by the project's stub, so a second read is
  # counted rather than argued about.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexec %s "$@"\n' \
    "$d/gh-calls.log" "$LOOP_ISSUE_FIXTURES/gh" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  out=$( cd "$p" && GH_STUB_DIR="$(scenario landed)" PATH="$d/bin:$PATH" \
    bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) || fail "the score failed: $out"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" \
    "the push run of that commit failed, so the landing reddened main — the newer scheduled run of the same commit succeeded"
  assert_eq "false" "$(jq -r '.items[] | select(.issue == 22) | .landedReddenedMain' "$sf")" \
    "the push run of the second landing succeeded"
  assert_contains "$out" "#21 $red: reddened main" "the read says which landing it scored and how"
  assert_eq "2" "$(grep -c 'run list' "$d/gh-calls.log")" "one read per landing, and none for a landing it did not score"
  : > "$d/gh-calls.log"
  ( cd "$p" && GH_STUB_DIR="$(scenario landed)" PATH="$d/bin:$PATH" \
    bash "$LOOP_ENGINE/state.sh" score-landings >/dev/null 2>&1 ) || fail "the second score pass failed"
  assert_eq "0" "$(grep -c 'run list' "$d/gh-calls.log" || true)" \
    "a scored landing is not read again: the network read happens once per landing, not once per pass"
}
case_state_aLandingWithNoRunIsUnscored() {
  # files: tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p sf absent running out
  p=$(new_project)
  absent="c1c2c3d4e5f60718293a4b5c6d7e8f9012345678"
  running="d1d2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --change fix-a \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$absent" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --change fix-b \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$running" >/dev/null ||
    fail "the second landing was refused"
  out=$( cd "$p" && GH_STUB_DIR="$(scenario landed)" bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) ||
    fail "the score refused a landing it could not read: $out"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" \
    "no push run names that commit yet, so nothing is written"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .landedReddenedMain' "$sf")" \
    "the push run of that commit has not finished, so nothing is written either"
  assert_contains "$out" "#21 $absent: unscored — no push run names this commit yet" "the first reason is named"
  assert_contains "$out" "#22 $running: unscored — the push run of this commit has not finished" "and the second"
  # A tracker that does not answer at all is the same outcome, not a failure of the item: this scenario's fixture
  # carries no `runs.json`, so the stub refuses the read the way a socket does.
  out=$( cd "$p" && GH_STUB_DIR="$(scenario none)" bash "$LOOP_ENGINE/state.sh" score-landings 2>&1 ) ||
    fail "a read it could not take failed the caller"
  assert_contains "$out" "#21 $absent: unscored — the pipeline runs of this commit could not be read" \
    "and an unreadable tracker is unscored with its reason, not green"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" "nothing was written by the failed read"
}
case_state_aCloseOverARedGateRecordsWhyItWasWaived() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out clause suite
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  clause='the failing class never initialises its SSL context on the mobile flavour, and this diff touches no network path'
  suite='MapManagerSourceSwitchPlanTest#aSwitchThatKeepsTheTargetsBasemapKeepsItRegistered'
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=880 failures=2 errors=0 (mobile)' \
    --gate-waived "$clause" --gate-waived-suite "$suite" >/dev/null || fail "the waived close was refused"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$sf")" \
    "the tally stays the tally the gate printed, red counts and all"
  assert_eq "$clause" "$(jq -r '.items[0].metrics.gateWaived' "$sf")" \
    "and the clause the item closed over is the record's own field, not only prose in a transcript"
  assert_eq "$suite" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$sf")" \
    "beside the suite the clause names, which is what a per-suite count is grouped by"
  # A close over a gate that passed records no waiver: there is nothing to waive, and a `0 of N` line is a
  # measurement rather than a field nobody filled in.
  run_state "$p" done 22 --result done --verdict closed --change fix-green \
    --gate 'tests=880 failures=0 errors=0 (mobile)' >/dev/null || fail "the green close was refused"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .metrics.gateWaived' "$sf")" \
    "a green close carries no waiver"
  # The report's own line is the count the issue asks for: the waived closes out of the run's closed items, with
  # each suite its count.
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "waived: 1 of 2 closed items ($suite ×1)" \
    "the report counts the waived close and names the suite it was waived for"
  assert_contains "$out" "· the gate did not pass" "and says what the count is a count of"
}
case_state_aCloseOverARedGateWithoutAWaiverIsRefused() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out status
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=1 failures=2 errors=1 (mobile)' 2>&1); status=$?
  assert_eq "2" "$status" "a close over a red tally that records no waiver is a usage error"
  assert_contains "$out" "--gate-waived names the one clause" "and the refusal names the line that answers it"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the refused close wrote no record"
  assert_eq "1" "$(jq -r '.queue | length' "$sf")" "and the item is still queued for the next attempt"
  # The clause belongs to a close: a blocked or cut item is answered by its decision, not waived.
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver on a block is refused"
  assert_contains "$out" "--gate-waived belongs to an item that closed" "with the reason it is refused: a block is a question"
  # …and a waiver is a judgement about a tally: with no `--gate` at all there is nothing it could be about.
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver with no tally beside it is refused"
  assert_contains "$out" "no --gate was given" "and the refusal says the tally is what it judges"
  # …and to a tally that did not pass: a green gate leaves nothing to waive, and a waiver beside it would read as a
  # red the report would count for an item that had none.
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=4 failures=0 errors=0' --gate-waived 'a clause' 2>&1); status=$?
  assert_eq "2" "$status" "a waiver beside a gate that passed is refused"
  assert_contains "$out" "there is nothing to waive" "and says why"
  # The attribution of a red gate is a closed vocabulary of its own (issue #853), and it answers about a tally that did
  # not pass: prose is refused, a green tally has nothing to attribute, and a value with no tally is refused. `flaked`
  # joined it with issue #861, and the refusal names the whole vocabulary so a caller reads every answer there is.
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-attribution sideways 2>&1); status=$?
  assert_eq "2" "$status" "an attribution outside delta|flaked|base|unattributable is refused"
  assert_contains "$out" "--gate-attribution must be delta|flaked|base|unattributable" "and the refusal names the vocabulary"
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=1 failures=2 errors=0 (mobile)' --gate-attribution flaked 2>&1); status=$?
  assert_eq "0" "$status" "a flaked answer closes over a red tally with no clause to name"
  assert_eq "flaked" "$(jq -r '.items[0].metrics.gateAttribution' "$sf")" "and the record carries the answer"
  out=$(run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'tests=4 failures=0 errors=0' --gate-attribution delta 2>&1); status=$?
  assert_eq "2" "$status" "an attribution beside a gate that passed is refused"
  assert_contains "$out" "there is nothing to attribute" "and says why"
  out=$(run_state "$p" done 21 --result blocked --verdict blocked --stop-reason refused \
    --gate-attribution base 2>&1); status=$?
  assert_eq "2" "$status" "an attribution with no tally beside it is refused"
  assert_contains "$out" "no --gate was given" "and the refusal says the tally is what it answers about"
  # A tally that carries no count at all — the shapes a project with no gate, or a gate that never ran, writes — is
  # neither red nor green, so it is recorded with its waiver and needs none to close.
  run_state "$p" done 21 --result done --verdict closed --change fix-demo \
    --gate 'skipped (no gate configured)' >/dev/null || fail "a tally that measured no test was refused a close"
  assert_eq "1" "$(jq -r '.items | length' "$sf")" "and that close is recorded"
}
case_state_theItemFloorMaySitBelowWhatOneItemsGateOwes() {
  # files: tools/loop/loop.conf tools/loop/state.sh
  # The floor and the gate are two bounds with different jobs (issue #1337): the floor is the cheapest wall time a run needs
  # before it starts an item, and the gate is what one item's gate may take. A floor **below** the gate is accepted and priced —
  # `loop.conf` says so above the key: "a gated item started in a cheap tail is cut at the run's own deadline and left for the
  # next run with its work kept — bounded at one item per run", and `run#childIsEndedAtTheRunsDeadline` is that bound's case.
  #
  # This case used to assert `floor * 60 >= LOOP_ITEM_GATE_SECONDS`, which contradicted the paragraph it was reading: raising the
  # gate to 7 200 s (measured against four items cut with finished, uncommitted work) turned it red while the behaviour it
  # forbade was the one the engine documents.
  local p out status floor owes
  floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  case "$floor" in ''|*[!0-9]*) fail "LOOP_ITEM_FLOOR_MINUTES is not a number: $floor" ;; esac
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  case "$owes" in ''|*[!0-9]*) return 0 ;; esac   # a project with no gate owes nothing by this key
  # The relation is not required in either direction: what is required is that a run with room for the floor but not for the
  # gate still starts an item, which is the sentence above the key.
  p=$(new_project)
  init_state "$p" 1 90
  printf '%s' '[{"issue":21}]' | run_state "$p" queue >/dev/null
  out=$(run_state "$p" next 2>&1); status=$?
  assert_eq "0" "$status" "a floor below the gate's time does not refuse the item it can pay for: $out"
  assert_contains "$out" "21" "and the item it offers is the queued one: $out"
}
case_state_setBaseRefusesACommitTheBaseBranchDoesNotCarry() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p base side out status
  p=$(new_project)
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  # a commit off the base, which is what a merge taken on another branch leaves behind
  git -C "$p" switch -c a-persons-branch >/dev/null 2>&1 || fail "could not create a branch off the base"
  printf 'the owner\n' > "$p/owner.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "work the base does not have" >/dev/null 2>&1 ||
    fail "could not commit off the base"
  side=$(git -C "$p" rev-parse HEAD)
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base branch"

  out=$(run_state "$p" set-base "$side" 2>&1); status=$?
  assert_eq "5" "$status" "a commit the base branch does not carry is refused"
  assert_contains "$out" "main" "the refusal names the base branch the commit was asked of"
  assert_eq "$base" "$(run_state "$p" get run.base)" "and the recorded base is unchanged"

  run_state "$p" set-base "$(git -C "$p" rev-parse main)" >/dev/null 2>&1 ||
    fail "the commit the base branch carries was refused"
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "a commit the base branch carries still advances the record"
}
case_state_theSpendSurvivesTheLossOfItsDeltaLines() {
  # files: tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p f full trimmed
  d=$(scratch); p=$(new_project)
  full="$d/full.jsonl"
  cat > "$full" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/51/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
{"type":"message_update","usage":{"input":200,"output":20,"cacheRead":1000,"cacheWrite":0}}
{"type":"message_update","usage":{"input":200,"output":30,"cacheRead":1000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":200,"output":30,"cacheRead":1000,"cacheWrite":0},"durationMs":1000,"content":[]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":300,"output":40,"cacheRead":2000,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  # What the delta pass leaves: the same stream without the updates, and nothing else changed.
  trimmed="$d/trimmed.jsonl"
  grep -vE '"type": *"message_update"' "$full" > "$trimmed"
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1},{"issue":52,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --wall 42 --events "$full" >/dev/null
  run_state "$p" done 52 --result done --verdict closed --wall 42 --events "$trimmed" >/dev/null
  f=$(state_file "$p")
  # The figures are asserted as values, not only as the equality of two nulls: the trimmed stream's three turns spent
  # 600 input, 80 output and 3 000 cache-read tokens, and the largest context any of them re-read is 2 300.
  assert_eq "3" "$(jq -r '.items[1].metrics.turns' "$f")" "a rotated stream still counts every turn it took"
  assert_eq "600" "$(jq -r '.items[1].metrics.tokens.input' "$f")" \
    "and the input tokens of the turns whose updates are gone"
  assert_eq "80" "$(jq -r '.items[1].metrics.tokens.output' "$f")" "and their output tokens"
  assert_eq "3000" "$(jq -r '.items[1].metrics.tokens.cacheRead' "$f")" "and their cache reads"
  assert_eq "2300" "$(jq -r '.items[1].metrics.context' "$f")" "and the largest context one of them re-read"
  assert_eq "$(jq -c '.items[0].metrics.tokens' "$f")" "$(jq -c '.items[1].metrics.tokens' "$f")" \
    "the spend of the two streams is one figure, so the rotation changed no measurement"
  assert_eq "$(jq -c '.items[0].metrics.context' "$f")" "$(jq -c '.items[1].metrics.context' "$f")" \
    "and neither did the context they were read at"
  return 0
}
case_state_aCutRecordsTheFilesItsPatchCarries() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p patch gone
  d=$(scratch); p=$(new_project)
  patch="$d/kept.patch"
  printf -- '# the work #21 left in the tree\n--- /dev/null\n+++ b/a.txt\n@@ -0,0 +1 @@\n+x\n--- /dev/null\n+++ b/b.txt\n@@ -0,0 +1 @@\n+y\n--- /dev/null\n+++ b/gone.txt\n@@ -1 +0,0 @@\n-z\n' > "$patch"
  gone="$d/no-such.patch"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"improvement","verdict":"eligible","rank":1},{"issue":22,"class":"improvement","verdict":"eligible","rank":2},{"issue":23,"class":"improvement","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result cut --stop-reason bound --leftover "$patch" >/dev/null ||
    fail "a cut carrying the patch it kept was refused"
  run_state "$p" done 22 --result cut --stop-reason bound >/dev/null || fail "a cut carrying no patch was refused"
  run_state "$p" done 23 --result cut --stop-reason bound --leftover "$gone" >/dev/null ||
    fail "a cut naming a path that does not resolve was refused"
  assert_eq "$patch" "$(jq -r '.items[] | select(.issue == 21) | .leftover' "$(state_file "$p")")" \
    "the record keeps the path the caller named"
  assert_eq "3" "$(jq -r '.items[] | select(.issue == 21) | .leftoverFiles' "$(state_file "$p")")" \
    "and the number of files that patch carries"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .leftoverFiles' "$(state_file "$p")")" \
    "an item that kept no patch records no count, never a zero"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .leftoverFiles' "$(state_file "$p")")" \
    "and a path that does not resolve records no count either"
  assert_eq "bound" "$(jq -r '.items[] | select(.issue == 21) | .stopReason' "$(state_file "$p")")" \
    "the count is added to the mechanism the cut already carried, not in its place"
}

# The landing a still-running required check leaves is a field of the item's own record (#1500), not a sentence in a
# step's note: the boundary's re-read selects on it (#1486, #1488, #1489). Three parts, and the shape a state written
# before the field existed keeps — no key — is what a reader tells apart from `null`, which is a landing this arm
# recorded as not pending.
case_state_aPendingLandingIsWrittenOnTheItem() {
  # files: tools/loop/state.sh tools/loop/close-arm.sh tools/pi-child-events.sh tools/tooling.json
  local p f out
  p=$(new_project)
  init_state "$p" 2 90
  run_state "$p" done 41 --result done --verdict closed --change "fix-a-thing" \
    --landing-state request-open --landing-request 9077 --landing-check "Build debug APK (all ABIs)" >/dev/null ||
    fail "a closure recording its pending landing was refused"
  f=$(state_file "$p")
  assert_eq "request-open" "$(jq -r '.items[] | select(.issue == 41) | .landed.state' "$f")" \
    "a pending landing records its state word on the item"
  assert_eq "9077" "$(jq -r '.items[] | select(.issue == 41) | .landed.request' "$f")" \
    "and the request's number beside it"
  assert_eq "Build debug APK (all ABIs)" "$(jq -r '.items[] | select(.issue == 41) | .landed.check' "$f")" \
    "and the check that has not finished, which is why the forge has not taken the request"
  # A landing that is not pending writes the key as null — the item landed, or was blocked, and neither is a state
  # word — so a record made today has one shape and a reader needs no `has` test to tell the shapes apart.
  run_state "$p" done 42 --result done --verdict closed --change "fix-another-thing" >/dev/null ||
    fail "an ordinary closure was refused"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 42) | .landed | tostring' "$f")" \
    "an ordinary closure records the key as null"
  # A state word beside no request is refused: the record would name a landing nothing can be read from.
  out=$(run_state "$p" done 43 --result done --verdict closed --change "fix-a-third-thing" \
    --landing-state request-open 2>&1) && fail "a pending landing with no request was accepted"
  assert_contains "$out" "--landing-request" "and the refusal names the field it wants"
  out=$(run_state "$p" done 44 --result done --verdict closed --change "fix-a-fourth-thing" \
    --landing-state merged --landing-request 12 2>&1) && fail "a state word outside the vocabulary was accepted"
  assert_contains "$out" "must be request-open" "and the second refusal names the one word it takes"
}
case_state_aClosureTheTrackerWasToldToTakeNamesItsCommit() {
  # files: tools/loop/state-item.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A verdict of `closed` that tells the tracker to close the item owes the commit the closure rests on (issue #1655).
  # Measured 2026-12-25: slot 2 recorded an item as `done/closed` with no commit and the tracker still read OPEN — a
  # closure no reader can check. A run told not to close leaves the tracker's answer unsaid and owes nothing here.
  local p out status sf
  p=$(new_project)
  init_state "$p" 1 90
  sf=$(state_file "$p")
  out=$(run_state "$p" done 21 --result done --verdict closed --closed yes --change fix-demo 2>&1); status=$?
  assert_eq "2" "$status" "a close the tracker was told to take, with no commit, is refused: $out"
  assert_contains "$out" "names the commit the closure rests on" "and the refusal says what is missing"
  assert_eq "0" "$(jq -r '(.items // []) | length' "$sf" 2>/dev/null)" "nothing is recorded for it"

  out=$(run_state "$p" done 21 --result done --verdict closed --closed skipped --change fix-demo 2>&1); status=$?
  assert_eq "0" "$status" "a run told not to close records the verdict with no commit: $out"

  out=$(run_state "$p" done 22 --result done --verdict closed --closed yes --change fix-demo \
    --merged-sha a1b2c3d4e5f60718293a4b3c4d5e6f708192a3b4 2>&1); status=$?
  assert_eq "0" "$status" "a close with its commit is recorded: $out"
  assert_eq "a1b2c3d4e5f60718293a4b3c4d5e6f708192a3b4" \
    "$(jq -r '.items[] | select(.issue == 22) | .merged.sha' "$sf")" \
    "and the record carries it"
}

# A cut carries the class that ended it, and the three classes a fault of the run's own child earns are what it may
# carry beside `bound` (issue #961). A class naming a finding about the item is a block's, and a cut that carried one
# would say two contradictory things in two fields, so the writer refuses it.
case_state_aCutNamesTheRunFaultThatEndedIt() {
  # files: tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p f out status before
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"improvement","verdict":"eligible","rank":1},{"issue":22,"class":"improvement","verdict":"eligible","rank":2},{"issue":23,"class":"improvement","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result cut --verdict cut --stop-reason child-failed >/dev/null ||
    fail "a cut carrying the child-failed class was refused"
  run_state "$p" done 22 --result cut --verdict cut --stop-reason uncommitted >/dev/null ||
    fail "a cut carrying the uncommitted class was refused"
  run_state "$p" done 23 --result cut --verdict cut --stop-reason unverified >/dev/null ||
    fail "a cut carrying the unverified class was refused"
  f=$(state_file "$p")
  assert_eq "child-failed" "$(jq -r '.items[] | select(.issue == 21) | .stopReason' "$f")" \
    "a cut records the run fault that ended it"
  assert_eq "uncommitted" "$(jq -r '.items[] | select(.issue == 22) | .stopReason' "$f")" \
    "and so does the claim the tree does not carry"
  assert_eq "unverified" "$(jq -r '.items[] | select(.issue == 23) | .stopReason' "$f")" \
    "and the gate result the tally does not hold"
  assert_eq "cut" "$(jq -r '.items[] | select(.issue == 21) | .result' "$f")" "and the result stays the run's cut"
  # The report prints the class in the column a reader of the state reads it in, which is the cut's reason.
  out=$(run_state "$p" report 2>/dev/null)
  assert_contains "$out" "child-failed" "the report prints the class the cut was recorded with"
  # The refusal happens *before* the record is written, so the state is the byte-identical file it was: asserting
  # only the exit status would leave a writer that validates after `patch_state` unnoticed (issue #280).
  before=$(cat "$f")
  out=$(run_state "$p" done 21 --result cut --verdict cut --stop-reason outside-write 2>&1); status=$?
  assert_eq "2" "$status" "a class that names a finding about the item is refused beside a cut"
  assert_contains "$out" "a cut carries the run-fault class that ended it" \
    "and the refusal names what a cut may carry"
  assert_eq "$before" "$(cat "$f")" "and the state is not written"
}
