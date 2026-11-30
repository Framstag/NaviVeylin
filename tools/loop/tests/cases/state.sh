#!/usr/bin/env bash
# The `state#` cases — bodies only (issue #1130). the run's state file: the record, the stop conditions, the lock and the adoptions.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# A window the reader holds on is not a stop: the run pauses, which is why the status is its own (6) and the reason
# and the instant travel on stdout. An engine that read a hold as a refusal would count it towards the streak a run
# stops on — and two holds in a row would end a run that has budget and a queue.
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
# The rule the run's memory reading and its floor already follow: a check that cannot be made is not a refusal. A
# hold is a decision about the provider's answer, and an answer nobody received is not one — refusing on it would
# end a run because a socket was slow, which is the failure mode the rule exists to prevent.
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
# An empty key is the state the engine was in before the check existed: no command, no question, and the run's own
# bounds are the whole authority. The stub would touch a file if it were started, so the case asserts the absence of
# the call rather than the absence of an effect.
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
# A pause is not spent budget. Without this the whole hold would be a decoration: a window that returns in six hours
# would be waited for past the run's own deadline, the run would wake, read "deadline passed" and end — the very
# thing the hold was taken to avoid. The case spends the budget first, so the deadline is the only condition that
# could stop it, and reads the state after the hold.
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
# The streak a run stops on is read for one prediction: a **refusal** predicts the next item's failure — the same
# gate, the same provider, the same tree — and a block the run's own bound caused predicts nothing, because the next
# item starts a fresh worker on a fresh tree (issue #786). Measured 2026-11-05: five of six runs stopped on the
# streak with 758 of 3 211 budgeted minutes used, and six of that day's eight blocks were bound cuts — the first run
# that carried the per-role turn bounds ended after 156 of its 480 minutes, with three of six items' workers ended
# at exactly 110 turns. The pair therefore holds refusals only, and a state written before the mechanism existed
# (two `blocked` items and no `stopReason`) still stops the run, which is the reading it always had.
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
# The streak is the run's own recorded count, not the pair the engine shipped with (issue #804). A pair is the
# shortest evidence a prediction can rest on, and over 2026-11-05/06 it was the one thing that ended eight of twelve
# runs with 55–90 % of their budget unused; a project that knows its refusals are one item's bad luck, not its tree's
# state, raises the count and the run keeps working. The case writes a count of its own — one the configuration does
# not carry would satisfy an assertion read from today's value and still be wrong.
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
# The floor a caller is refused by is the run's own measurement (issue #206): the cheapest wall time of the
# items this run has finished, times the spread the measurements show (1.5). Both numbers the refusal compared
# are named, so an operator can see whether the floor is honest. The configured minimum is not a lower bound of
# a derived floor any more — it governs only a run with no history (issue #674): one constant for every item
# made a run of 10-15 min skips stop up to ~50 min before its deadline.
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
  # no history, which `state#theItemFloorIsOnlyBelowWhatOneItemsGateOwes` reads.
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
# A run that finds another run's lock is refused — and the refusal has to come *before* the run writes
# anything, so the live run's record is still the live run's. The lock was taken at the end of the
# start-up, so the refused run had already replaced the state, rewritten the queue and merged a branch
# (measured 2026-10-22: the run that started at 19:34 replaced the state of the run that started at 18:46,
# merged that run's unfinished item into main, closed it, and was refused at the lock two minutes into a
# 240-minute budget).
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
# The lock is a lease, not a tombstone. A run that was killed with a signal no trap can catch leaves its
# lock behind, and a lock whose owner is not running any more must not refuse every run that follows it:
# the next run takes it over and says so (measured 2026-10-22: the run killed at 19:19 left the lock, and
# the run that started at 19:34 was refused by it after having replaced the live run's state).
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
# A finished run's counters, verdicts and stop reason live in one file, and `init` writes over it: the file is
# kept first, under the start time it carries itself, so a run that has ended can still be asked what it did
# after the next run has started (issue #207).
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
# A run that was killed or crashed recorded no stop, and restarting over it must stay possible — a flag to
# confirm would make a crashed run unstartable — but the state it loses is announced on stderr, not dropped
# silently (issue #207).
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
# The base a run records is the base *branch*'s commit, not the commit the project tree happens to have checked
# out. A machine somebody works on is on a feature branch, so recording `HEAD` made the run refuse its own first
# item as a stale base — after the whole pre-screen had been paid for (issue #301, measured 2026-10-24: a run on
# `fix/issue-44-…` recorded `a0ca0f35` while `main` was `a0a15fe0`, 12 commits ahead since before the run opened;
# 0 items and 0 steps in 3 minutes of an 8 h budget, with the stop reason claiming `main` had advanced while the
# run was open). Every other reader of the base names the base branch — `run.sh` after a merge, `loop-clean.sh`,
# and `worktree.sh`'s `check_base` that refuses a stale one — so `init` was the only place that read `HEAD`.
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
# The base branch is one of *this project's* values, so it is a `loop.conf` key rather than a literal in the shared
# library: a project whose base branch is not `main` edits the key where it edits its gate command, and an inherited
# `LOOP_BASE_REF` only overrides it, because the configuration is sourced after the environment and fills what the
# environment left unset (issue #303).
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
# What a run's numbers were measured against travels with them (issue #815). The item that prices the result cap
# (#791: 69 trims cut 817 168 characters down to 552 000 and the item still died at a 200 104-token context) asks for
# one run at another `LOOP_TOOL_RESULT_MAX_CHARS`, judged against the 8 000 baseline — and the state of neither run
# named the bound it ran under. The value has one home, `tools/loop/loop.conf`, which is a line a person edits between
# runs, so the comparison was read off that file at the time somebody read it rather than off the record. The run now
# records the four numbers an item's figures are read against: the character bound a result is cut at, the warning and
# stop bounds on the context an item's turns cost, and the byte bound on the composed worker prompt every turn of the
# item re-sends (issue #1082). The case pins each to the file's own number rather than to a literal, so a key that
# moves and a record that stops following it are the same failure.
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
# A role can be started by a command of its own — how a project puts its reviewer on a cheaper model without
# touching a phase. The key is derived from the prompt's name, so the case asserts both halves: the reviewer's
# child went through the configured command, and no child of the roles that record nothing did. What the header says
# changed with issue #821: it names the roles that do not run on the project's command, and the round before the gate
# is one of them, because it inherits the reviewer's key rather than falling to the project's one.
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
# A role the engine starts is never left on the project's one command when the role it belongs to records a command
# (issue #821): the pre-gate round reads the largest diff of an item and is a `REVIEWER_*` role, so it inherits
# `LOOP_AGENT_CMD_REVIEWER` — the key of the role its name qualifies — rather than the project's command, and the
# header names it, because a run that spends a different command on part of its work is not the same run as one that
# does not.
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
# The round a refusal buys answers a findings list and plans nothing, so it is a role of its own and not the worker's
# second pass (issue #821): it is started on `LOOP_AGENT_CMD_WORKER_REWORK` and ended at
# `LOOP_CHILD_TURNS_MAX_WORKER_REWORK`, both read through the same `child_role` indirection the other roles use.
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
# The item's class is a work input the run reads before any child starts (`run.sh`'s label read), so a project can
# price a feature's worker pass apart from a bug's (issue #821): the class refines the key of the role it is spelled
# after, and a role's own key still wins over its head's class key.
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
# An item that ends `blocked` records **which mechanism** stopped it — a review round that refused the change,
# or a base the branch could not be merged onto — instead of the single word `blocked` that stood for both
# (issue #280, the decision recorded on it: keep both stop rules, make their spend attributable). Measured over the
# archive on 2026-10-23: the 10 refusing rounds and the 1 unmergeable attempt cost 221.7 M tokens, 19 % of every
# archived run, and the note's prose was the only thing that said which mechanism each one was, so neither a
# report nor a person could total one mechanism's spend without parsing that prose.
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
# An adoption — the run finding a finished branch an earlier attempt left, merging it and starting no child of its
# own — is a fact of the record and not of its note (issue #1064). The closure `adopt_finished_attempt` wrote carried
# the branch, the commits, the change, the evidence and the landed sha, and nothing that said the item was landed
# from a previous attempt's work rather than worked by a child of this run, so a figure derived from `.items` read the
# two closures alike. `done --adopted yes` records it beside `merged`; a record written without the flag carries it
# null, so a state written before the field existed keeps the reading it has, a second account of the item merges
# the fact the way it merges the note, and a value that is not `yes` is refused before anything is written.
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
# An adoption the tree refused is recorded on the pre-screen's own entry for that item, never on a record of the
# run's — the item was not worked, so there is no block to carry the mechanism (issue #794). The writer therefore
# keeps the verdict, the reason and the branch the pre-screen read, adds the mechanism and the refusal beside
# them, and refuses an item that is not one of this run's exclusions or one the run has already recorded: a
# mechanism belongs to one record, and a second one would double-count the item as two kinds of stop.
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
# A child is started with the run's identity in its environment (`run_child` exports `LOOP_STATE_FILE` and
# `LOOP_WORKTREE` so all of the run's children agree on it), and the gate of any change that touches
# `tools/loop/**` is this very suite. Measured 2026-10-20 (issue #214): a live run's state was replaced five
# times — each time with a fixture's base, queue and budget — while its worker was still working the item, and
# the run then walked the fixture's queue. The rule that stops it is `lib.sh`: a path the environment names
# outside the tree this process resolved is not this tree's run, and is ignored. `run_child` keeps exporting
# them, because a fixture's run is a real run and its stub child reads them too.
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
# A landing's own commit is what attaches it to the pipeline run it caused, and the record has no field for one
# until `done` is handed one (issue #709). Two facts: the commit is stored beside the branch, the count and the
# evidence, and a value that is not a commit is refused rather than stored — a wrong commit would score a run that
# belongs to nobody.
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
# The score is read once per landing and stored, so the report prints a number without a network read of its own
# (issue #709). The fixture carries both facts a naive read gets wrong: the commit's push run failed while a
# scheduled run of the *same* commit succeeded and is newer, so a scorer that takes the newest run calls this
# landing green.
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
# "No run" is not "the build was fine". A landing whose commit the tracker answers no finished push run for stays
# unscored and names its reason, so the report counts it apart instead of as a landing that did not redden `main`
# (issue #709, and the rule `report#noRoundOrWallPrintsDashNotZero` keeps for every other figure).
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
# A close over a gate that did not pass is a judgement, and the record keeps it (issue #811): the clause the item
# was waived with and the suite that clause names land beside the tally, and the report counts them. Measured
# 2026-11-06: 3 of the 7 items that run closed carry `errors=1` / `failures=1` beside `verdict: closed`, each waived
# in the prose of its closing child's transcript, so the same flake was diagnosed twice and counted zero times.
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
# The other half of the same rule: an item closed over a red tally with no waiver is refused, because the judgement
# then exists only inside the child's transcript — the item reads `closed` with `errors=1` and no report can count
# it. The refusal is the closed vocabulary the run's own writing keeps (issue #811).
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
# The floor `next` refuses by is the other clock the run answers "may this item start?" with, and it is the same
# measurement as the child's bound: an item started with the floor's minutes left can pay for its gate and lose the
# phases after a green round — the loss the child's bound no longer takes, through the other door (issue #663, found
# in the review of the change that fixed the bound). The case reads the two recorded numbers, because that is where
# the relation lives; `state#floorWithNoHistoryIsTheConfiguredMinimum` and its neighbours read the floor's *use*.
case_state_theItemFloorIsOnlyBelowWhatOneItemsGateOwes() {
  # files: tools/loop/loop.conf
  local floor owes
  floor=$(sed -n 's/^LOOP_ITEM_FLOOR_MINUTES=//p' "$LOOP_CONF")
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  [ -n "$floor" ] || fail "the configuration records no LOOP_ITEM_FLOOR_MINUTES"
  case "$floor" in ''|*[!0-9]*) fail "LOOP_ITEM_FLOOR_MINUTES is not a number: $floor" ;; esac
  # A project with no gate owes nothing by the gate key, and the floor is then the configured minimum alone: the
  # relation this case owns does not exist there.
  [ -n "$owes" ] || return 0
  case "$owes" in ''|*[!0-9]*) fail "LOOP_ITEM_GATE_SECONDS is not a number: $owes" ;; esac
  [ $((floor * 60)) -ge "$owes" ] ||
    fail "the item floor (LOOP_ITEM_FLOOR_MINUTES=$floor, $((floor * 60)) s) is below what one item's gate owes ($owes s): an item started there pays for its gate and loses the phases after a green round"
}
# The base a run records is the commit every later item descends from, and the closure that follows a merge is
# recorded against it — so a commit the base branch does not carry is a closure against a tree that never had the
# fix. `set-base` accepted any commit the run computed (`tools/loop/state.sh`), the ancestry of the base branch
# being nobody's question, which is what let the absorbed merge of issue #308 be recorded as an advance: the run
# re-read the unchanged base, `set-base` took it, and the item closed with `status/fixed-by` on a fix the base never
# had. The command refuses such a commit, naming the branch it asked, and the base it recorded stays where it was.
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
# The spend survives the loss of the delta lines it is read from (issue #840). A turn's usage is
# `message_update.usage` — cumulative within a response, so the last update before the `turn_end` is the turn's
# record — and every `turn_end` carries that same object as `message.usage`; measured over six archived item streams
# (833, 830, 835, 100, 831, 807): 747 of 747 turns carry it, and 746 of 747 are byte-identical to the last update
# before them (the 747th has no update at all, so its `turn_end` is the only record of what it spent). So a stream
# whose deltas are gone — which is what a rotation leaves — must record the same turns, tokens and context as the
# stream it was cut from, or the item's cost is a lower bound printed as a measurement.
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
# What a bound ended is priced, not only named (issue #809): the record kept the path of the patch a cap-ended
# child's work was written to and not how much of it the patch carries, so an item's kept work sat in its directory
# and in no figure the report could print. The count is read from the file the caller names — the patch states how
# many files it carries and a number passed in beside it is a second account that can disagree — and a path that does
# not resolve records nothing, because `0 files` would read as a patch that was measured and was empty.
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
