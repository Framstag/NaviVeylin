#!/usr/bin/env bash
# The cases of group `run`, chunk 3 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock'
  printf '%s\n' 'run#theStopWaitIsDecidedByTheStateTheRunWrites'
  printf '%s\n' 'run#treeOfACapEndedReworkOfARefusingRoundIsNotCommitted'
  printf '%s\n' 'run#childThatNeverStartedIsTheRunsFault'
  printf '%s\n' 'run#aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault'
  printf '%s\n' 'run#anEmptyAnswerOverACommitIsTheChangePhasesFailure'
  printf '%s\n' 'run#aPhaseThatWroteNothingIsAskedOnceMore'
  printf '%s\n' 'run#aChildTheRunEndedIsNotAskedAgain'
  printf '%s\n' 'run#aChildThatNeverStartedIsRetriedBeforeTheRunStops'
  printf '%s\n' 'run#theRetryCapIsSpentAndTheRunStops'
  printf '%s\n' 'run#aPhaseThatAnswersNothingIsThatPhasesFailure'
  printf '%s\n' 'run#anEmptyAnswerOverWorkIsRetriedBeforeTheStop'
  printf '%s\n' 'run#hostBelowTheFloorBlocksTheItemAndStops'
  printf '%s\n' 'run#hostAboveTheFloorRunsTheItem'
  printf '%s\n' 'run#hostWithoutTheReadingPasses'
  printf '%s\n' 'run#aHostWithoutThePlacementReadingIsRefused'
  printf '%s\n' 'run#childWriteOutsideTheWorktreeIsNoted'
  printf '%s\n' 'run#theRoundAfterAWriteStarts'
  printf '%s\n' 'run#aWriterTheRunCanPlaceBlocksTheItem'
  printf '%s\n' 'run#aChildIsGivenOneScratchDirectory'
  printf '%s\n' 'run#aPeerWriteWhileAChildStandsDoesNotDecideTheItem'
  printf '%s\n' 'run#theWorkersOwnShellWriteIsRecordedAndNotPlaced'
  printf '%s\n' 'run#anEmptyTreeWithAnOutsideWriteNamesThePaths'
  printf '%s\n' 'run#aStopThatNamesAChildReadsThatChildsOwnWrite'
  printf '%s\n' 'run#aStopWhoseChildWroteNothingGetsNoClause'
  printf '%s\n' 'run#theHeartbeatNamesHowLongTheStreamHasBeenSilent'
}

case_run_theHeartbeatNamesHowLongTheStreamHasBeenSilent() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/loop.conf tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # Issue #1325: the heartbeat's three facts are facts about the tree, and a child inside one long tool call produces the
  # same three as a child thinking hard — measured on #1317, an hour of `running 61m30s — log 0 B, worktree 13 changed
  # file(s), 0 commit(s)` while it sat in a single `ctx_shell` call. The age of the last event separates them, and a stall
  # past the profile's threshold gets a line of its own.
  local d p conf out
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  # A one-second heartbeat and a two-second stall threshold: the case waits seconds, not the profile's five minutes.
  # The cadence key is not in the profile (the child defaults it to 30 s), so it is appended; the stall threshold is, so
  # it is replaced — `loop_conf_value` reads the last line that names a key, which is why the appended pair wins.
  { sed -e 's/^LOOP_HEARTBEAT_STALL_SECONDS=.*/LOOP_HEARTBEAT_STALL_SECONDS=2/' "$LOOP_CONF"
    printf 'LOOP_PROGRESS_SECONDS=1\n'
  } > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The worker's action sleeps past the threshold *without writing an event*, which is what a child inside a tool call
  # looks like: the adapter emits nothing until the call returns.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 6 ;; esac'
  # One event at the child's start, then silence: that is the shape the age is read from, and the fixture prints it before
  # the action runs, so the file exists and its mtime is the moment the tool call began.
  printf '{"type":"turn_start"}\n' > "$d/events.jsonl"
  export PI_STUB_EVENTS="$d/events.jsonl"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  assert_contains "$out" 'last event ' "the heartbeat says how long the stream has been silent: $out"
  assert_contains "$out" 'has written no event for ' "and names a stall past the profile's threshold: $out"
}
case_run_aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner gone ended stop_seen item_seen
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/wait.fifo"; mkfifo "$block"
  ( export PI_STUB_WAIT="$block"
    run_loop "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p")
  owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  # A pid no signal can reach: the process is started and reaped first, so the HUP below is the signal the run never
  # takes — the outcome the case's own wait has to answer instead of the suite's bound.
  ( exit 0 ) & gone=$!
  wait "$gone" 2>/dev/null
  kill -HUP "$gone" 2>/dev/null || true
  wait_for_pid_end "$first" 30 || true
  status="${WAIT_PID_STATUS:-}"
  # What the run recorded is read *before* anything this case does to it, so the failure below names the state the
  # bound was taken on and not the state the case's own cleanup wrote.
  stop_seen=$(jq -r '.run.stop.reason? // ""' "$f" 2>/dev/null)
  item_seen=$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)
  if [ "$status" != 124 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "the case's own wait answered '$status' for a run the HUP never reached (pid $first, stop '$stop_seen', item '$item_seen') — expected the bound's 124 inside its own ticks"
  fi
  assert_eq "124" "$status" "a run the HUP never reached outlives the case's own ticks"
  # Nothing ended the run while the case waited, which is what makes this the run that never took the signal rather
  # than one that took it and ended: the record the HUP case reads is still empty.
  assert_eq "" "$stop_seen" "the run the case waited on took no signal"
  # …and the case ends what it held: the child is released, the run is told to end, and its own wait reaps it — so no
  # process of it is left holding the case's stream when the case answers. The signal is sent here and the end waited
  # for under the same clock the case's own wait uses (issue #949): the `TERM`→`KILL` grace inside `loop_end_pid` is
  # 2 s, and a host carrying a sixteen-case pool spends longer than that ending the child it started and writing the
  # item, so a run killed at that grace records no stop and no result — measured 2026-11-17, 14 of 16 concurrent runs
  # of this case failed on the empty item below. The bounded kill stays as the last resort for a run that ignores the
  # signal altogether.
  printf 'go\n' >&8 2>/dev/null || true
  kill -s TERM "$owner" 2>/dev/null || true
  ended=0
  if wait_for_run_stop "$f" "$first" "$(stop_wait_deadline)"; then
    ended=1
  else
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 100 && ended=1
  fi
  exec 8>&-
  [ "$ended" -eq 1 ] || { kill -9 "$first" 2>/dev/null; fail "the run did not end after its child was released and it was told to"; }
  # …and it ended through its own trap, which is the path that ends the child it started (`run.sh`'s `on_exit`), so the
  # process the case waited on is not the only one that ended.
  assert_eq "blocked" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the run recorded the item its signal interrupted"
}
case_run_theStopWaitIsDecidedByTheStateTheRunWrites() {
  # files: tools/loop/tests/loop-cases.sh
  local d f pid status started elapsed slot
  d=$(scratch); f="$d/run.json"
  # The ceiling: the figure a quiet host needs, one per case the pool starts beside this one, and no argument through
  # which a duration this host measured could reach it (issue #949). The 16-slot figure is what #928's 120 s cap made
  # impossible, and that capped figure is the one that ran out.
  assert_eq "300" "$( unset LOOP_SELFTEST_WORKERS; stop_wait_deadline )" \
    "a case outside a pool keeps the 30 s a quiet host needs"
  assert_eq "300" "$( export LOOP_SELFTEST_WORKERS=0; stop_wait_deadline )" \
    "…and so does a pool reported as zero, which is a suite that cannot answer the question"
  assert_eq "1200" "$( export LOOP_SELFTEST_WORKERS=4; stop_wait_deadline )" \
    "a pool of four allows 30 s per slot, in the ticks the wait sleeps in"
  assert_eq "4800" "$( export LOOP_SELFTEST_WORKERS=16; stop_wait_deadline )" \
    "a pool of sixteen allows sixteen of them — the 120 s cap #928 priced is gone, because it is the figure that ran out"
  # …and the ceiling stays inside the slot the suite gives the case, which is why it may scale and need no cap: the
  # suite bounds one case at `LOOP_CASE_MAX_SECONDS` (default 900) seconds per pool slot.
  slot=$(loop_conf_value LOOP_CASE_MAX_SECONDS)
  case "$slot" in ''|*[!0-9]*|0) slot=900 ;; esac
  [ $(( $(stop_wait_deadline) / 10 )) -lt "$(( slot * ${LOOP_SELFTEST_WORKERS:-1} ))" ] \
    || fail "the wait's ceiling is $(($(stop_wait_deadline) / 10)) s, which is not inside the $((slot * ${LOOP_SELFTEST_WORKERS:-1})) s slot the suite gives a case in a pool of ${LOOP_SELFTEST_WORKERS:-1}"

  # A run that records both facts and ends: the wait answers as soon as it has read them, with the status the run took,
  # so the assertions the caller makes read a state that is complete because the run wrote it and not because the
  # deadline arrived.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 0.3; exit 129 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 300; then
    fail "a run that recorded its stop and its item's result and ended did not answer the wait (status $WAIT_PID_STATUS)"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "the wait answers with the status the run ended with"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and names the stop it read off the state"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…and the item's result it read beside it"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that was already ending held the wait ${elapsed} ms — the state decides it, not the deadline"

  # A run that ended without recording either fact: the wait answers with what it read at once, so the caller's own
  # assertion names the hole and the case does not spend its deadline on a process that is gone.
  printf '{}\n' > "$f"
  ( exit 7 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 1200; then
    fail "a run that ended without recording its stop was waited on to the deadline (status $WAIT_PID_STATUS) — the caller's assertion names that hole, not this wait"
  fi
  assert_eq "7" "$WAIT_PID_STATUS" "the wait answers with the status a run that recorded nothing ended with"
  assert_eq "" "$WAIT_STOP_SEEN" "and names the empty state it read rather than a stop the run did not record"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that had already ended held the wait ${elapsed} ms of its deadline"

  # The reading the loaded host gave: the run recorded its stop and its item's result and was still standing. The wait
  # must answer 124 — nothing was left for it to wait for but the run's end — with the state it read, which is what
  # tells this apart from a trap that never wrote anything.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 30; exit 129 ) &
  pid=$!; started=$(now_ms)
  if wait_for_run_stop "$f" "$pid" 20; then
    kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
    fail "a run that recorded its stop and stood was reported as ended"
  fi
  assert_eq "124" "$WAIT_PID_STATUS" "a run still standing after the tail grace is the deadline's"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and the state the deadline names holds the stop the run did record"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…beside the item's result, so 'recorded and did not end' is the reading it gives"
  elapsed=$(( $(now_ms) - started ))
  kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  [ "$elapsed" -lt 10000 ] || fail "a run that had recorded everything it asserts held the wait ${elapsed} ms — the tail grace is what it spends, not the deadline"
}
case_run_treeOfACapEndedReworkOfARefusingRoundIsNotCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf status out tree report files branch carried
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # Round 1's reviewer refuses the change, so the run starts the rework worker; that worker writes its
  # half-applied file and then outlasts the 2 s cap, which is the tree the run must not commit.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
NOTE: the grading prose a rework cannot act on
VERDICT: FAIL' "case \"\$1\" in
  worker-prompt-round2.md)
    printf \"half-applied\\n\" > half-applied.txt
    sleep 30
    ;;
esac"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1; status=$?
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a rework worker the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report-round2.md"
  [ -f "$report" ] || fail "the rework round kept no transcript of the child that was ended"
  # What the rework worker was handed is the findings and the path of the report they came from, not the report itself
  # (issue #1088): the whole report used to be appended — 42 409 B of it on item #1080 — and the bound was checked
  # before the append, so the one file the run hands a child was the one file no bound measured.
  prompt="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ -f "$prompt" ] || fail "the rework prompt was not kept"
  assert_contains "$(cat "$prompt")" 'BLOCKING: the demo scenario names no case' \
    "the rework prompt carries the finding the round refused with"
  assert_contains "$(cat "$prompt")" "$p/.pi/issue-loop/items/21/reviewer-report-1.md" \
    "and the path of the report its findings were read from, for a worker that needs the prose"
  assert_not_contains "$(cat "$prompt")" 'NOTE: the grading prose a rework cannot act on' \
    "and not the grading prose, which no rework pass can act on"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the round's report carries the line that says the run ended the child"
  # The branch is the assertion: `end-item` would have committed the tree the ended rework worker left, on top of
  # whatever the item's own worker and the round's announcement already earned, and the half-applied file with it.
  assert_eq "0" "$(git -C "$tree" log --format=%H --name-only | grep -c 'half-applied.txt' || true)" \
    "the tree a rework worker the cap ended left behind is committed nowhere — the branch carries only what the item's own worker earned"
  files=$(git -C "$tree" status --porcelain)
  assert_contains "$files" "half-applied.txt" \
    "and the tree that worker left is kept as it left it, for the person who repairs it"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose rework worker was ended by the cap is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the mechanism the bound ended it with is kept beside the result"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "not committed" \
    "and the reason says the round's tree was not committed"
  # The branch is what a later run reads, so the cut of the rework is recorded there (issue #788): beside the round's
  # announcement and the refusal it answers, so nothing on the branch reads as a question its owner owes.
  branch=$(git -C "$tree" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is gone: $(git -C "$tree" branch --list 'fix/issue-21-*')"
  carried=$(git -C "$tree" ls-tree -r --name-only "$branch")
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-rework-cut.md' || true)" \
    "the branch records the rework the run's own bound ended"
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-requested.md' || true)" \
    "beside the announcement, which stays: the round was asked and its refusal answered"
  # …and the refusal itself is on the branch (issue #975): the rework being cut withdraws neither the announcement
  # nor the answer the announcement got, so a later run reads a round that answered no rather than a silence.
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-failed-round-1.md' || true)" \
    "and the refusal the rework was repairing is recorded beside them both"
  assert_eq "rework-cut" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "so a later run reads the branch as a phase its next attempt resumes, not as a question it must ask"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" \
    "nothing is closed on a rework worker the run ended"
  # …and nothing else is written for it either (issue #788): the requirement's "nothing else is written for it" is
  # the clause a case that stops at the branch never observes, so the four lines the sibling case carries for the
  # same rule (`run#childPastItsTurnBoundIsCut`) are here too, and the cap's own count is read from the report the
  # state was written for rather than inferred from the label writes alone.
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for the rework a bound ended, so the cap's population does not grow"
  assert_eq "0" "$(grep -c 'status/on-hold' "$GH_STUB_RECORD" || true)" \
    "and the item is not parked on a hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "and no question is posted for it"
  out=$(run_report "$p")
  assert_contains "$out" "blocked 0 · cut 1" "the report counts the rework the bound ended as a cut, not as a block"
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "and names it on the line the run's own bound owns"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report's decisions the owner owes do not hold it, so the cap's count for this state does not grow"
}
case_run_childThatNeverStartedIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The retry budget is turned off here (issue #752): this case is about the stop the shape earns, and the
  # budgeted retry that now precedes it is the sibling cases' work. Zero is a project that records no retry.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's own words and a non-zero status, with no report block and no change in the tree behind it —
  # which is the whole of what an adapter that refused its argv leaves. No action is installed, so nothing of
  # the item is touched.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # A child that never started is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named in the child's own words, and recorded once as the run's own stop.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$out" "Error: Unknown option: --mode json" "and carries the child's own message"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "could not start" \
    "the stop is recorded, not only printed"
  # …and no refusal is invented for a child whose stream carries none (issue #828): the adapter refused this child's
  # argv, so the stream holds no `auto_retry_end` and the reason keeps the shape the base wrote.
  assert_not_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "refused by" \
    "and a stream with no refusal adds no refusal clause"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf report reason conf
  d=$(scratch); p=$(new_project)
  # The retry budget is off here, like its sibling: this case is about the stop the shape earns (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's status is the stub's own default 0 and its answer is empty: no report block, no words of its own and
  # no action in the tree behind it, which is the whole of what a provider that refuses every call leaves. Nothing is
  # installed, so nothing of the item is touched.
  unset PI_STUB_SAY PI_STUB_REPORT PI_STUB_REPORT_WORKER PI_STUB_REPORT_REVIEWER PI_STUB_EVENTS PI_STUB_ACTION
  export PI_STUB_EXIT=0
  # …and the refusal that produced the empty answer lives in the child's own event stream and nowhere else (issue
  # #828): the last request the provider would not answer — the provider and model it named, and the refusal it
  # returned. It is the shape `.pi/issue-loop/items/85/events.jsonl` ends on, and the run has to read it back out of
  # the stream, because the reason a person reads is where a refused provider must be told from a broken child.
  cat > "$d/refusal-events.jsonl" <<'JSONL'
{"type":"turn_end","message":{"role":"assistant","content":[],"provider":"ollama-cloud","model":"deepseek-v4.1-flash","stopReason":"error","errorMessage":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"},"toolResults":[]}
{"type":"auto_retry_end","success":false,"attempt":3,"finalError":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"}
JSONL
  export PI_STUB_EVENTS="$d/refusal-events.jsonl"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  # The shape this case is about is both halves at once: a child that ran and answered nothing. A run that started no
  # child at all is a different case (the host floor's), and this one must not pass by being that.
  assert_eq "1" "$(grep -c '^invocation' "$PI_STUB_LOG" || true)" "one child was started and it answered"
  assert_eq "0" "$(wc -c < "$report" 2>/dev/null || printf 0)" "the answer it left is empty"
  # A child that never read the item is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named as the run's own stop, and the stop carries the measurement that decided it — the empty
  # answer — instead of a status that says the child succeeded.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$reason" "could not start" "the stop is recorded, not only printed"
  assert_contains "$reason" "0 B" "and names the empty answer, not the status alone"
  # …and, because the empty answer was a refusal, the stop names the refusal too (issue #828). Without this a person
  # reading the record cannot tell a provider that refused every call from a child that broke — the reading that had
  # #85's own refusal taken for the item's failure, and that stops a run at its first refused child.
  assert_contains "$reason" "ollama-cloud/deepseek-v4.1-flash" \
    "the stop names the provider and model the answer was refused by"
  assert_contains "$reason" "weekly usage limit" "and quotes the refusal itself, so a refused provider reads as one"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_anEmptyAnswerOverACommitIsTheChangePhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out f note branch
  d=$(scratch); p=$(new_project)
  # The retry budget is off: this case reads the shape the answer earns, not the retry above it (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child leaves half a change in its tree — a path, no archive, no gate result — and an answer of nothing. The
  # run commits what it finds, which is the branch #85's record was read off.
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker*) printf 'half a change\n' > half-a-change.txt ;;
esac
ACT
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_WORKER="$d/no-answer.txt"
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # The shape is both halves at once: a child that answered nothing, and a tree the run committed. The sibling above
  # records no item at all for the same silence at the base, so a recorded item is what says this one is the commit.
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item is recorded, so the tree was not at the base this time"
  assert_eq "0" "$(wc -c < "$p/.pi/issue-loop/items/21/worker-report.md" 2>/dev/null || printf 0)" \
    "and the child's answer is still empty"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)' | head -1)
  [ -n "$branch" ] || fail "the run committed nothing, so this case did not stage a branch to read the reason off"
  assert_eq "half a change" "$(git -C "$p" show "$branch:half-a-change.txt" 2>/dev/null)" \
    "the branch carries the run's own commit of the child's tree"
  # The phase that would follow is not started on a report that says nothing, and the skip is not silent: the run says
  # so and the item's own steps record it.
  assert_eq "1" "$(grep -c 'prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is the item's one child"
  assert_eq "0" "$(grep -c 'prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "no gate child is started on an answer that carries no diff marker"
  [ ! -e "$p/.pi/issue-loop/items/21/review-pre-gate.diff" ] ||
    fail "a round before the gate read a report that answered nothing"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] ||
    fail "a tail ran for a change that never answered"
  assert_contains "$out" "the change child's answer is not an answer" "the run says what it did not do"
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-answer") | .status] | join(",")' "$f")" \
    "the item's steps carry the reading as a failed phase"
  # …and the silence leaves a post-mortem (issue #1309): the run's own timeout, deadline and leftover lines are written
  # when it *ends* a child, and a child that ends itself in silence left nothing at all — 12 of the archive's 34
  # unattributed cuts are that shape, and #1281 was held on two of them.
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "empty-child") | .status] | join(",")' "$f")" \
    "the silent child's post-mortem is recorded as its own step"
  note=$(jq -r '[.steps[] | select(.name == "empty-child") | .note] | join(" ")' "$f")
  assert_contains "$note" "exit 0 after" "naming how the process ended and how long it ran"
  assert_contains "$note" "0 B on its log" "the bytes it left behind, which is the fact the archive had to infer"
  assert_contains "$note" "last event:" "and the last event the stream carried"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's diff.
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item ends a cut, not a block (issue #961): the child is the run's own"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the change worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no answer" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "not the item's diff, which claims the child reported success"
  assert_not_contains "$note" "still at the base commit" "nor a tree that committed nothing"
  assert_not_contains "$note" "could not start" "nor the run's own stop, which the empty tree earns"
  # A cut is the run's own and writes nothing to the tracker: no decision label, because the next run retries the item
  # rather than asking a person about its own child (issue #961).
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" "a cut writes no decision label"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_aPhaseThatWroteNothingIsAskedOnceMore() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child's answer is an empty file and the retry writes the item's own answer into it: the stub prints the
  # file it is handed, so the action is what tells the two askings apart.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  export PI_STUB_REPORT_WORKER="$d/answer.txt"; : > "$PI_STUB_REPORT_WORKER"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/answered.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-prompt-retry.md) printf 'the rest of the change\n' > half-a-change.txt; cp "$d/answered.txt" "$PI_STUB_REPORT_WORKER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # Exactly one relaunch: the change child, and the same phase asked once more under a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is started once"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and the phase is asked once more when its answer carries no line the run reads"
  # The retry renders the checkpoint skeleton at a second site, so the placeholders a continuation is owed are owed
  # here too — and the ledger the first process read is exactly as absent from this new session's context (issue #1084).
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled at this second asking too"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "$p/.pi/issue-loop/items/21/tool-result-ledger.tsv" \
    "and the retried phase is told the ledger of what its first process read, as the continuation is"
  [ -s "$p/.pi/issue-loop/items/21/worker-report-retry.md" ] || fail "the retry's own report was not written"
  assert_contains "$out" "wrote no line the run reads" "the run says what it read and what it is doing about it"
  # The item's record names the retry, beside the phase's other readings.
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "the item records the second asking"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-answer-retry") | .note] | join(" | ")' "$f")" \
    "the phase was asked once more" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the second asking wrote"
  note=$(jq -r '.items[0].note // ""' "$f")
  assert_not_contains "$note" "wrote no answer" "the silence is not carried into the item's reason"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}
case_run_aChildTheRunEndedIsNotAskedAgain() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # 124 is `LOOP_CHILD_TIMEOUT` (`tools/loop/lib.sh`): the status a child the run ended at one of its bounds returns,
  # and the one the guard above the retry reads.
  export PI_STUB_EXIT=124
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  unset PI_STUB_EXIT
  f=$(state_file "$p")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "a child the run ended is not asked again"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "and the item records no retry it did not take"
  assert_not_contains "$out" "wrote no line the run reads" "the run does not offer to ask it again"
  # The bound is the item's class, exactly as it was before the retry existed.
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item is still the run's cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$f")" "with the run's own bound as its class"
}
case_run_aChildThatNeverStartedIsRetriedBeforeTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The recorded delays are named in the retry line the run prints, so the case reads them back from there.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=3/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export RETRY_DIR="$d"
  # The worker's answer is a file the stub prints after its action runs, so the action can leave the first
  # child with an empty answer and the second with the real one — the tree untouched, then the item's work.
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/worker-real-report.txt"
  export PI_STUB_REPORT_WORKER="$d/worker-report.txt"
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker-tail*|worker-gate*) ;;
  worker*)
    n=$(cat "$RETRY_DIR/count" 2>/dev/null || printf 0)
    n=$((n + 1)); printf '%s\n' "$n" > "$RETRY_DIR/count"
    if [ "$n" -eq 1 ]; then
      : > "$PI_STUB_REPORT_WORKER"
    else
      cp "$RETRY_DIR/worker-real-report.txt" "$PI_STUB_REPORT_WORKER"
      mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
      mkdir -p app/build/test-results/loop-gate
      printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
      cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
      printf 'the fix\n' > demo-fix.txt
    fi ;;
esac
ACT
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # The run retries instead of stopping, and names the delay it waited and the key it read it from.
  assert_eq "0" "$status" "the run does not end on the refused child"
  assert_contains "$out" "waiting 0 s" "the retry names the delay it waited"
  assert_contains "$out" "LOOP_RETRY_MAX=3" "and the cap it read from loop.conf"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the worker child was started a second time"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21 and .result == "done")] | length' "$sf")" \
    "and the retried child worked the item"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no question about a transient refusal reaches the item"
}
case_run_theRetryCapIsSpentAndTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=2/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child always refuses: the cap is what ends it, not a working child after it.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  assert_eq "3" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the run spent the two retries and started no fourth child"
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_MAX=2" "the stop names the cap it read"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_DELAYS=0 0" "and the delays"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
}
case_run_aPhaseThatAnswersNothingIsThatPhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child stops at the diff and leaves the work the run commits; the round that reads it passes; the gate
  # child then exits 0 with an answer of nothing at all, twice.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  f=$(state_file "$p")
  # The phase is asked once more, and the retry is the same prompt contract written to a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the phase that would run the gate is started"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and is asked once more when its answer is not an answer"
  # The phase's own record says what happened, in the words of the reading rather than the exit status.
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-gate") | .status] | join(",")' "$f")" \
    "the phase is recorded failed although its child exited 0"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-gate") | .note] | join(" | ")' "$f")" \
    "exit 0 and no report" "and its note names the reading, not the status"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's own tree.
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item ends a cut: the gate child is the run's own (issue #961)"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the gate worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no report" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "and never reads the silence as a missing archive in the item's tree"
  assert_not_contains "$note" "still at the base commit" "nor as a tree that committed nothing"
  # Nothing was archived, so nothing is closed and no tail is invented for a phase whose answer never arrived.
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] || fail "a tail ran for a gate that never reported"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
  out=$(cat "$GH_STUB_RECORD")
  assert_contains "$out" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
}
case_run_anEmptyAnswerOverWorkIsRetriedBeforeTheStop() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out conf
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The retry's delay is the case's cost and not its subject: the budget stays the project's own and the delay is
  # zero, so the retry is read at once.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_RETRY_DELAYS=0' "$conf" || printf 'LOOP_RETRY_DELAYS=0\n' >> "$conf"
  export LOOP_CONF="$conf"
  # The change child stops at the diff, the gate child runs the gate, and the tail child — the one whose report the
  # item is decided from — answers nothing the first time and writes the item's verdict the second.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-answer.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-tail*)
    if [ -e "$d/answered-once" ]; then cp "$d/tail-answer.txt" "\$PI_STUB_REPORT_TAIL"
    else : > "\$PI_STUB_REPORT_TAIL"; : > "$d/answered-once"; fi
    ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The empty answer is retried once, and the run says which class spent the retry and what it was spent on.
  assert_contains "$out" "answered nothing (answer-empty, retry 1 of 3" \
    "the empty answer spends one retry of the recorded budget"
  assert_eq "2" "$(grep -c '^prompt: worker-tail-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the child that answered nothing is asked the same question again"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "answer-empty")] | length' "$f")" \
    "the item's record names the retry"
  assert_contains "$(jq -r '[.steps[] | select(.name == "answer-empty") | .note] | join(" | ")' "$f")" \
    "0-byte report" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the tail wrote"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}
case_run_hostBelowTheFloorBlocksTheItemAndStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A floor no host reaches: what blocks the item is the reading, not this machine. The key is appended, because
  # `loop.conf` is sourced top to bottom — the last assignment wins — so the case does not depend on the tree it
  # runs against already carrying the key.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=99999999' ] ||
    fail "this case could not raise the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "a blocked item is not a failed run"
  # Nothing was started: the item is recorded before its first child exists, so there is no transcript and no
  # branch either.
  assert_eq "" "$(cat "$d/pi.log")" "no agent process is started on a host below the floor"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-report.md" ] ||
    fail "the worker's transcript exists although no child was started"
  assert_eq "" "$(git -C "$p" branch --list 'fix/issue-*')" "a starved item creates no branch"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  printf '%s\n' "$note" | grep -qE 'the host has [0-9]+ MiB available' ||
    fail "the item's reason carries the measurement, not a claim: $note"
  assert_contains "$note" "below the recorded floor of 99999999 MiB" \
    "and the number the check compared it against"
  # The run stops on that measurement, and the stop is the run's own record as well as its printed line.
  assert_contains "$out" "stop: " "the run prints the stop it recorded"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "99999999" \
    "the recorded stop reason names the floor it was compared against"
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "the run stopped instead of taking the next item"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_hostAboveTheFloorRunsTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The other direction of the same check, with a floor any host is above: an item on a host that can pay for it
  # runs exactly as before, and the header names the host it ran on.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=0\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=0' ] || fail "this case could not lower the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "min-free-mib=0" "the header names the floor it compared against"
  printf '%s\n' "$out" | grep -q 'free-mib=[0-9]\+' ||
    fail "the header names the free memory beside the budget: $out"
  # The item is worked by its two worker-phase children — the gate child and the tail it starts — with the review off.
  assert_eq "2" "$(grep -c 'prompt:' "$d/pi.log" || true)" "the item's two children are started"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "an item above the floor runs as today"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and closes through the same path"
}
case_run_hostWithoutTheReadingPasses() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A host that publishes no `MemAvailable`: the file the recorded key names does not exist. The floor is the
  # unreachable one of the first case, so the only thing that can let the item run is the missing reading — a
  # check that cannot be made is not a refusal, and the engine has to run in a container without procfs.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF";
    printf 'LOOP_MEMINFO_PATH="%s"\n' "$d/no-such-meminfo";
    printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  grep -qxF "LOOP_MEMINFO_PATH=\"$d/no-such-meminfo\"" "$conf" ||
    fail "this case could not point the memory reading at an absent file"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "free-mib=unknown" "the header says the reading is unavailable instead of inventing one"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a host without the reading is not refused"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and the item closes as usual"
}
case_run_aHostWithoutThePlacementReadingIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p farm dir entry name out status
  local -a dirs
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  farm="$d/path"; mkdir -p "$farm"
  IFS=: read -r -a dirs <<< "$PATH"
  for dir in "${dirs[@]}"; do
    [ -d "$dir" ] || continue
    for entry in "$dir"/*; do
      name=${entry##*/}
      [ "$name" = pgrep ] && continue
      [ -x "$entry" ] || continue
      if [ -e "$farm/$name" ] || [ -L "$farm/$name" ]; then continue; fi
      ln -s "$entry" "$farm/$name" 2>/dev/null || true
    done
  done
  if PATH="$farm" command -v pgrep >/dev/null 2>&1; then
    fail "this case could not take pgrep off the host it simulates"
  fi
  out=$( ( PATH="$farm" run_loop "$p" --items 0 --minutes 90 ) 2>&1 ); status=$?
  assert_eq "2" "$status" "a host without the placement reading is a usage refusal: $out"
  assert_contains "$out" "pgrep" "the refusal names the command the reading is missing"
  assert_contains "$out" "and place none" "and the outcome it would cause, not a bare tool name"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was prepared on a host that cannot place a write"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
case_run_childWriteOutsideTheWorktreeIsNoted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out note kept worker_report tail_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change records are gitignored, so the status reading every difference is taken from cannot show a write there
  # (issue #1099). The fixture ignores them the way the project does, so the round below can write one and the reading
  # still reports nothing.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  git -C "$p" commit -qam 'fixture: the change records are gitignored' >/dev/null 2>&1 ||
    fail "could not commit the fixture's .gitignore"
  # A tracked path of the caller's own, clean when the run starts (issue #1127): a round can leave it in a state the
  # restore cannot put back, and that remainder is the arm no case read before this one. It sits in a directory of its
  # own because the arm needs a failure the checkout cannot repair: a path the round merely deletes or rewrites is one
  # the checkout puts back (the tree assertion below reads exactly that of the other rounds' paths), so the file's own
  # directory is made read-only instead.
  mkdir -p "$p/caller"
  printf 'the caller\''s own file\n' > "$p/caller/demo-theirs.txt"
  git -C "$p" add caller/demo-theirs.txt >/dev/null 2>&1
  git -C "$p" commit -qm 'fixture: a path of the caller own' >/dev/null 2>&1 ||
    fail "could not commit the fixture's own path"
  # The measured shape: another process wrote the project's own tree while a child ran, and took it back again
  # before the item landed. The run records the difference twice — the worker's write and the reviewer's
  # removal — and the item keeps the outcome its work earned, because a difference is not a verdict about the
  # child the run started (#274, #276, #285). The tail child writes a **different** path (issue #744): a file the
  # gate child already made dirty is no difference to the run's reading, which compares the set of paths, and the
  # second child's own write would go unrecorded.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in
       worker-prompt.md) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
                         mkdir -p "$LOOP_CHILD_ROOT/openspec/changes/demo"
                         printf "the change\n" > "$LOOP_CHILD_ROOT/openspec/changes/demo/x.md"
                         rm -f "$LOOP_CHILD_ROOT/caller/demo-theirs.txt"
                         chmod a-w "$LOOP_CHILD_ROOT/caller" ;;
       worker-tail*) printf "tail\n" >> "$LOOP_CHILD_ROOT/demo-tail.txt" ;;
       reviewer*) printf "review\n" >> "$LOOP_CHILD_ROOT/demo-review.txt" ;;
     esac'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference outside the worktree is recorded, not turned into a verdict about the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "the project tree changed while this process ran" "the run records each difference it saw"
  assert_contains "$note" "demo-owned.txt" "and names the path that changed, so the note is answerable"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the worker's own difference is recorded, not only the round that followed it"
  # …and the tail child's own reading under a name of its own: two children are two readings, and the tail writes the
  # project's tree too (its arm is in this case's action), so a run that recorded only the last child would lose the
  # gate child's and one that recorded only the first would lose this one (issue #744).
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-tail")] | length' "$(state_file "$p")")" \
    "and the tail child's own difference is recorded beside it"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-review-1")] | length' "$(state_file "$p")")" \
    "and the review round that ran during one is recorded under its own name"
  assert_contains "$out" "loop: note ·" "the difference is on the transcript a person tails, not only in the state"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "LOOP-OUTSIDE-WRITE:" \
    "the child's own transcript carries it as a machine-readable line, not only the run's note"
  # …and the difference itself is kept, not only counted (issue #1092). A person facing a round that wrote the
  # project's own tree had the reading, the path and no diff: the four measured instances each cost the same repair,
  # re-derived by hand. The patch is `git apply`-able because the run's pre-flight refuses a dirty project tree.
  kept=$(find "$p/.pi/issue-loop/items" -path '*/outside-write/worker-prompt.patch' | head -1)
  [ -n "$kept" ] || fail "the difference a round leaves in the caller's own tree is kept as a patch of it"
  assert_contains "$(cat "$kept")" "+++ b/demo-owned.txt" "and the patch carries the path the round wrote"
  # The tree the patch is checked against is HEAD's own copy (issue #1127): the round's one unrestorable path is still
  # missing from the tree the run left, and a `--check` against that tree would read the restore's own remainder as a
  # defect of the patch. `git apply` reads a patch outside a repository, so a copy of HEAD is enough.
  start_tree=$(scratch)
  git -C "$p" archive HEAD | tar -x -C "$start_tree" || fail "could not take the tree the run started on"
  ( cd "$start_tree" && git apply --check "$kept" ) || fail "the kept patch applies to the tree the run started on"
  # …and the record directory is walked too (issue #1099): an ignored write is exactly the work a person cannot
  # re-derive from the tree, and the comparison's own reading never names it, so the patch has to carry it.
  assert_contains "$(cat "$kept")" "+++ b/openspec/changes/demo/x.md" \
    "the patch carries a write under the ignored change records, which no status reading could name"
  readings=$(jq -r '[.steps[] | select(.name | test("^outside-write(-tail|-review-[0-9]+)?$")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_not_contains "$readings" "openspec/changes/demo" \
    "while the comparison records nothing for it, so carrying it decides nothing"
  assert_not_contains "$note" "openspec/changes/demo" \
    "and the landing names none of it, because the project reading does not carry that path (issue #1495)"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "the difference is kept in" \
    "and the note the item carries names the file, so the reading leads to what it recorded"
  assert_contains "$out" "the difference is kept in" \
    "and the note the run records names the file too, not only the line the report carries"
  # …and nothing of it is left standing in the project's own tree (issue #1098): the round writes the record, keeps the
  # patch and then takes every path back, so the next child — and the next round of the run — reads the tree it was
  # handed. The transcript names what it took back, so the reading leads to the record rather than to a bare assertion.
  assert_eq "" "$(git -C "$p" status --porcelain -uall -- demo-owned.txt demo-tail.txt demo-review.txt)" \
    "the tree the run reads carries none of the paths its rounds wrote"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" \
    "LOOP-OUTSIDE-WRITE-RESTORED:" "and the transcript names every path the round took back"
  # …and each of the three arms is read on its own, not only their aggregate effect (issue #1127). A change that
  # deleted either named arm, or took the path list from the kept patch instead of the two readings, left this case
  # green, so each is asserted at the printer that produces it. The worker's round removed a tracked path of the
  # caller's and made its own directory read-only, which is what stops the checkout putting it back: the remainder is
  # what the tree still reads as a difference, named and reported rather than assumed clean.
  worker_report=$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)
  assert_contains "$(cat "$worker_report")" "LOOP-OUTSIDE-WRITE-KEPT:  D caller/demo-theirs.txt" \
    "a path the restore could not put back is named as the tree still reads it, and the function reports it"
  # The round that follows reads that path in its own start reading, and the path was clean when the run started, so
  # it is this run's own dirt rather than the caller's: the round tries to take it back too — and, because it cannot
  # (the round before it made the directory read-only), it names the path it could not put back instead of calling it
  # the caller's (issue #1511). The path the run's own start found dirty is the arm the case
  # `leftovers#aCleanStartTakesItsOwnLeftoverDirtBack` owns.
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'reviewer-report-1.md' | head -1)")" \
    "LOOP-OUTSIDE-WRITE-KEPT:  D caller/demo-theirs.txt" \
    "the round that follows names the path it could not take back rather than leaving it unnamed"
  assert_eq " D caller/demo-theirs.txt" "$(git -C "$p" status --porcelain -uall -- caller/demo-theirs.txt)" \
    "and the deletion still stands in the tree, which is what the next round's own reading refuses on"
  # A write under the gitignored change records is in neither status reading, so the project tree's own reading
  # never names it: the kept patch carries it as the round's record, and the restore leaves it standing (issue
  # #1495). The line names the path the reading put back and nothing the patch alone names.
  assert_contains "$(cat "$worker_report")" \
    "LOOP-OUTSIDE-WRITE-RESTORED: demo-owned.txt" \
    "the restore names the project reading's path alone"
  assert_not_contains "$(cat "$worker_report")" "LOOP-OUTSIDE-WRITE-RESTORED:.*openspec/changes/demo/x.md" \
    "a path only the round's kept patch names is not named as restored"
  # …and the line names only the paths the checkout put back (issue #1142): the caller's path is not one of them, because
  # its own read-only directory is what stopped the checkout, so the remainder the case reads two assertions above is the
  # only arm that names it.
  assert_not_contains "$(cat "$worker_report")" "LOOP-OUTSIDE-WRITE-RESTORED:.*caller/demo-theirs.txt" \
    "a path the restore could not put back is not printed as put back"
  assert_eq "the change" "$(cat "$p/openspec/changes/demo/x.md")" \
    "a path only the kept patch names is left where it stands in the project tree"
  assert_eq "3" "$(find "$p/.pi/issue-loop/items" -path '*/outside-write/*.patch' | wc -l | tr -d ' ')" \
    "one patch per difference that left something to keep, so the paths survive where a person can re-apply them"
  assert_eq "1" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is closed"
}
case_run_theRoundAfterAWriteStarts() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # Each item's child archives a change of its own and writes a file of its own, so both items close on their own
  # work. The first item's child also writes a path in the project's own tree — outside the worktree, the way
  # `run#childWriteOutsideTheWorktreeIsNoted` makes its stub write — and the second one writes none there, so the
  # difference the run meets at its second item is one the first round was supposed to take back.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
    if [ "$n" = "1" ]; then printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"; fi
  '
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item that follows the write starts, so one round's difference does not end the run's chain: $out"
  assert_not_contains "$out" "project-dirty" \
    "and the run never reads the start-time refusal, on the transcript a person tails as in the record"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "the item whose child wrote the project's own tree keeps the outcome its work earned"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "and it closes, because the landing merges into the tree its round handed back"
  assert_eq "done" "$(jq -r '.items[1].result' "$(state_file "$p")")" "the second item is worked too"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" "and closes on its own work"
  report=$(cat "$p/.pi/issue-loop/items/21/worker-report.md")
  assert_contains "$report" "LOOP-OUTSIDE-WRITE-RESTORED:" \
    "the first item's record names what its round took back, so the difference leads to a line"
  assert_contains "$report" "demo-owned.txt" "and the line names the path the child wrote"
  assert_eq "" "$(git -C "$p" status --porcelain -- demo-owned.txt)" \
    "the tree the second item is handed carries nothing of the first round's write"
}
case_run_aWriterTheRunCanPlaceBlocksTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note item
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A child that writes the project's own tree and leaves a process of its own standing there: the file is taken
  # back before the child ends, so the reading at its exit sees nothing. Only the reading taken *while* it ran can
  # tie the write to the child — that is the evidence this change adds, and it decides the item (#286).
  #
  # On the engine this case was repaired against (HEAD before the reading got a cadence of its own), the run read
  # the project's tree only on its reporting cadence — `LOOP_PROGRESS_SECONDS`, which this case does not lower — so
  # a reading could land outside the writer's life, nothing was placed, and the item was recorded `done`.
  #
  # The write outlives the run's reading by a wide margin, and the process standing beside it outlives the write
  # (issue #673): the reading is taken once per whole second of the child's life, and the difference has to be there
  # when it is taken. Measured on HEAD 2026-10-26, the reading that saw the difference landed 0.45–0.76 s after the
  # write; the writer below stands for 10 s and the file for 8 s, so the margin is ~7 s against a 1 s cadence instead
  # of the ~1 s that a 2 s writer left — the width is what a busy host cannot eat, and the tracker entry's own
  # rate for this case is 1 run in 3 recorded `done` (issue #673). The process is ended with the child's group by
  # the run's own cap, and the case's group is ended by the driver, so nothing is left standing either way.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
       ( cd "$LOOP_CHILD_ROOT" && exec sleep 10 ) &
       sleep 8; rm -f "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write the run can place in the child's own tree decides the item"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "outside the worktree" "the reason names the tree that changed"
  assert_contains "$note" "attributed to this child" "and says the run tied the difference to this child"
  # …and the reading decides the item **where it is taken**, not at the outcome block after a gate (issue #800): the
  # item's steps carry the reading under the name a later reader looks it up by, and no gate child was started for
  # work the run cannot vouch for — the price the tracker entry names was a whole item *and* its gate.
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the reading that ended the item is recorded as a step of its own"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "attributed to this child" \
    "and the step names the child the process was tied to, which is what the requirement asks the note for"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "before any gate child" "and the step says the item ended at that reading"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-gate" or .name == "pre-gate-review")] | length' "$(state_file "$p")")" \
    "no pre-gate round and no gate child is started for an item a placed write already ended"
  [ ! -e "$item/worker-gate-report.md" ] || fail "a gate child ran for an item a placed write already ended"
}
case_run_aChildIsGivenOneScratchDirectory() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/pi-child-events.sh tools/tooling.json
  local d p item scratch prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child reads its own prompt the way a real child does — the scratch path is in there and nowhere else — so a
  # prompt that names no directory, or names one the run did not create, fails here rather than in a reader's eye.
  cat > "$d/scratch-write.sh" <<'EOF'
case "$1" in worker*) ;; *) exit 0 ;; esac
prompt=$(find "$LOOP_CHILD_ROOT/.pi/issue-loop/items" -name worker-prompt.md | head -1)
scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
if [ -z "$scratch" ]; then printf 'the prompt names no scratch directory: %s\n' "$prompt" >&2; exit 9; fi
if [ ! -d "$scratch" ]; then printf 'the scratch directory %s does not exist\n' "$scratch" >&2; exit 9; fi
printf 'notes\n' > "$scratch/notes.txt"
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in worker*) bash '$d/scratch-write.sh' \"\$1\" ;; esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  prompt="$item/worker-prompt.md"
  scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
  [ -n "$scratch" ] || fail "the worker's prompt names no scratch directory"
  assert_contains "$scratch" "$item" "the scratch directory lies inside the item's own directory"
  assert_eq "notes" "$(cat "$scratch/notes.txt" 2>/dev/null || true)" \
    "the directory existed while the child ran, and what it wrote there is still there"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write into the child's own scratch is no difference in the project's tree"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
}
case_run_aPeerWriteWhileAChildStandsDoesNotDecideTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The run starts the child **in the project** (`run_child`), so the child itself and every shell it was started
  # through stand in the project's own tree for the whole item. A difference a peer made while such a child is alive
  # must not decide it, or every difference in that tree would: measured 2026-10-24 (issue #288), an attribution
  # that marked the child's own standing chain turned a peer's write into `blocked` for an item whose work was never
  # touched. The child here does nothing to the tree; this case is the peer.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 14 ;; esac'
  # The peer keeps the difference in the project's tree until the run has recorded it, and then restores it. The
  # write has to land after the state the run compares against was read (`run_child`'s `before=$(project_state)`,
  # which happens just before the transcript file is created), and it has to still be there at a heartbeat tick;
  # writing once and waiting lands outside that window in about 1 of 40 runs (measured 2026-10-24: the item came
  # back `blocked`, because the peer's own restoration never happened). Writing until the run has recorded it is
  # independent of both, and it is what a peer rewriting a tree looks like from the run's side.
  ( item=""
    for _ in $(seq 300); do
      item=$(ls -d "$p"/.pi/issue-loop/items/* 2>/dev/null | head -1)
      [ -n "$item" ] && break
      sleep 0.2
    done
    [ -n "$item" ] || exit 0
    for _ in $(seq 300); do [ -e "$item/worker-report.md" ] && break; sleep 0.1; done
    for _ in $(seq 60); do
      printf "peer\n" >> "$p/demo-owned.txt"
      [ -e "$item/worker-report.md.outside-write" ] && break
      sleep 0.2
    done
    sleep 0.5; rm -f "$p/demo-owned.txt" ) &
  ( export LOOP_PROGRESS_SECONDS=1
    run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the child's own standing shell did not make must not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
}
case_run_theWorkersOwnShellWriteIsRecordedAndNotPlaced() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note transcript alive shell_pid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The narrow rule marks a process only when an ancestor of it worked in the worktree (`pid_left_the_worktree`), so
  # a shell the child forks in the project and never `cd`s out of is found by the walk and placed by nothing — and
  # `run_child` starts every child in the project (`tools/loop/run.sh:1140`), which makes that shell the worker's
  # own. The difference is recorded and the item keeps the outcome its work earned (#704); what this case guards is
  # that it stays so, because the sentence in `guidelines/Backlog.md` §7 that names the shape is not a test of it.
  #
  # The shape is staged by the fixture's `PI_STUB_PROJECT_SHELL` and not by the action: the action is run after a
  # `cd "$LOOP_WORKTREE"` (`tools/loop/tests/fixtures/pi`), a cwd no real child has, so a writer forked from it carries a
  # worktree ancestor and the mark places it. The shell below is forked while the stub still stands in the project,
  # as the child a person starts does, and it stands long enough for the heartbeat's one-second reading to find the
  # difference, then takes it back before the item lands.
  #
  # The shell records its own pid, because the *found* half of the reading is what the case has to pin and
  # `attributed=none` alone cannot: a run whose walk of the child's tree returned nothing prints the same
  # `attributed=none`. The `LOOP-OUTSIDE-WRITE-ALIVE:` field is the reading's other half — the processes that stood
  # in the project at the moment the difference was read — so naming this shell there is what separates "found and
  # placed by nothing" from "never found at all" (issue #704's review, round 1).
  #
  # It stages for the **gate child** only (issue #744): the worker phase is two children now, and both would stage a
  # shell and overwrite the recorded pid, so the pid the case reads would be the tail child's — a process no reading
  # ever saw. The shape under test is one child's own shell, and that child is the one that ran the gate.
  cat > "$d/project-shell.sh" <<'EOF'
case "$1" in worker-tail*) exit 0 ;; esac
printf '%s' "$$" > "${0%/*}/project-shell.pid"
printf 'own\n' >> "$LOOP_CHILD_ROOT/demo-owned.txt"
sleep 8
rm -f "$LOOP_CHILD_ROOT/demo-owned.txt"
EOF
  export PI_STUB_PROJECT_SHELL="$d/project-shell.sh"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_PROJECT_SHELL
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the mark cannot place is recorded and does not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
  transcript=$(find "$p/.pi/issue-loop/items" -name 'worker-report.md.outside-write' | head -1)
  alive=$(grep -m1 '^LOOP-OUTSIDE-WRITE-ALIVE:' "$transcript" || true)
  shell_pid=$(cat "$d/project-shell.pid" 2>/dev/null || true)
  [ -n "$shell_pid" ] || fail "the staged shell recorded no pid, so the found half cannot be read"
  assert_contains "$alive" " $shell_pid " \
    "the reading names the shell that wrote among the processes standing in the project — the shape was found"
  assert_contains "$(cat "$transcript")" "attributed=none" \
    "and places no process of the child's own tree, so the difference does not decide the item"
  # …and the reading states what it cost, which is the half this case could not see (issue #950): the writer above
  # stands for eight seconds, and a reading that answers in twenty-two — 1 010 processes, 6 194 ms for the child's
  # tree and 16 125 ms for the sweep, measured at a pool of forty instances — prints `(none)` about a moment that
  # has passed, honestly and uselessly. One figure per half, with the count the walk paid for, so the transcript
  # says how far from the difference its own answer arrived.
  assert_line_count "$(cat "$transcript")" \
    '^LOOP-OUTSIDE-WRITE-COST: procs=[0-9]+ attributed_ms=[0-9]+ standers_ms=[0-9]+$' 1 \
    "the reading states the processes it walked and what each of its two halves cost"
}
case_run_anEmptyTreeWithAnOutsideWriteNamesThePaths() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\nprintf "stray\\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"\n' > "$d/worker-action.sh"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a claim with nothing committed is a cut, not a block (issue #961)"
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "and the block keeps the class of the arm that stopped it"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  # The sentence stays: the tree is empty and every arm that reads it says so. What follows it is the reading the run
  # took, because a reader told only "nothing was committed" has no way to find the work at all.
  assert_contains "$note" "the tree is still at the base commit — nothing was committed" \
    "the block is still the one the empty tree earns"
  assert_contains "$note" "if that difference is this item's work it is in the caller's tree" \
    "…and an item whose child wrote the project's own tree says where the work went"
  assert_contains "$note" "demo-owned.txt" "with the path the run's own reading recorded"
}
case_run_aStopThatNamesAChildReadsThatChildsOwnWrite() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  # Zero retries: this case is about the stop the shape earns, and the budgeted retry that would run the item again
  # first is the sibling `run#theRetryCapIsSpentAndTheRunStops`.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child makes the change and writes `demo-owned.txt` into the project's own tree; the gate child answers
  # nothing, rewinds the branch to the base it was handed and writes a path of its own there — a new name on each of
  # its attempts, because a phase that answered nothing is asked once more and a path the previous attempt already
  # wrote is no difference to the second attempt's own reading. Both readings are the run's own, and only the gate
  # child's is about the child the stop names.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) n=\$(cat \"$d/gate-attempts\" 2>/dev/null || printf 0); n=\$((n + 1)); printf '%s\\n' \"\$n\" > \"$d/gate-attempts\";
                     printf 'late\n' >> \"\$LOOP_CHILD_ROOT/demo-gate-\$n.txt\"; git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop an empty tree with no verdict line earns"
  assert_contains "$reason" "the gate worker" "…whose sentence names the child that ran last"
  assert_contains "$reason" "demo-gate-" "and the clause appended to it is that child's own reading"
  assert_not_contains "$reason" "demo-owned.txt" \
    "never a reading taken around the change child, which is not the child the sentence speaks of"
}
case_run_aStopWhoseChildWroteNothingGetsNoClause() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child writes into the project's own tree and commits its change; the gate child answers nothing and
  # rewinds the branch, and writes nothing outside the tree it stands in.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop the empty tree earns is still the one that is written"
  assert_contains "$reason" "the gate worker" "and it names the child that ran last"
  assert_not_contains "$reason" "caller's tree" "a child that wrote nothing outside its tree carries no clause"
  assert_not_contains "$reason" "demo-owned.txt" "…and never the change child's reading under that child's name"
}
