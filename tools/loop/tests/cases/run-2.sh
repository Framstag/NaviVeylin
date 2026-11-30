# run-2 — the `run#` group's bodies 38.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# A child that never returns used to be waited for with no bound at all: the run's deadline is consulted
# between items, so a hung gate could spend the whole budget inside one `wait` (measured 2026-10-19: item
# #126's worker phase ran 83 min that way, and its retry died inside the same module that had taken 30 min).
# The cap is a recorded value; the run ends the child and everything the child started, the transcript carries
# the one line that says so, and the item is recorded with that transcript instead of spending the run's clock
# (issue #203). The result is `cut`, not `blocked` (issue #790): the cap is a bound the run enforces on its own
# child, so what it leaves is a phase the next run resumes rather than a finding about the item.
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
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "left for the next run rather than asked about" \
    "and says the attempt is the next run's to resume"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$(state_file "$p")")" \
    "and is not escalated as a decision, because a bound asks nobody a question"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for a cap-ended item"
}
# The child cap is not the only clock a child can outlive (issue #227): the run's deadline is consulted between
# items, so a child started before it holds the run past the budget it was given. Measured 2026-10-20: of fifteen
# stuck runs eleven were past their own `--minutes 90`, the longest heartbeat read `291m30s`, and not one carried
# a `LOOP-TIMEOUT` line although the cap was 2 700 s — the budget was spent invisibly and no stop reason was
# recorded. The wait reads the run's own deadline from the state it wrote, ends the child and everything it
# started when the deadline passes, names the clock that ended it in the transcript, and records the stop.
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
# A child's own record is the one event the wait ends on, and nothing in that wait asks whether the writer that
# would write it still exists (issue #795). A writer killed before it wrote one — the session that owned the run
# died and the run was reparented to `systemd --user` — is then waited for until the child's wall clock, which is
# 45 minutes of a run that neither works nor stops: measured 2026-11-06, item #793 sat in that poll 17 minutes into
# a 600-minute budget, with its lock still held and its item still `agent/in-progress`, and had nobody looked the
# cap would have blocked the item for a dead child and the lock would have refused every run after it. The wait
# reads the pid of its own writer as **one more** condition, and only while the record is absent.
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
# …and the other half of that condition is the one #227 paid for: a poll that believes the child gone blocks for
# ever behind a `wait`, and a child that is merely slow must never be read as one whose writer vanished. The stub
# here is alive and has written nothing, which is what a worker reading its package looks like; the run keeps
# waiting, and the case releases it and lets the run finish.
case_run_aSlowChildIsNotMistakenForAVanishedWriter() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  export SLOW_FIFO="$fifo"
  # The change child is alive and has written nothing — a worker reading its package looks exactly like this — and
  # then does the item's work once the case releases it. The gate child and the tail answer at once, so the item
  # closes and the run ends by itself; what the case is about is only what happened in the five seconds before.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    : > "$SLOW_FIFO.ready"
    read -r _ < "$SLOW_FIFO" || true
    change=openspec/changes/archive/2026-01-01-fix-demo
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix\n" > demo-fix.txt
'
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  # The case's own wait, not the run's: the wait looks once a second, so five seconds of a live child that has
  # written nothing is five looks at a child that is there. What the case asserts is that not one of them ended it.
  for i in $(seq 1 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  kill -0 "$pid" 2>/dev/null ||
    fail "the run stopped on a live child that had not finished yet; it said: $(cat "$d/out")"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  assert_not_contains "$(cat "$report" 2>/dev/null || true)" "vanished" \
    "a live child that is merely slow is never read as one whose writer vanished"
  printf 'go\n' >&8 2>/dev/null || true
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run did not finish after the slow child answered"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose live child answered at last is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait ends on the record the child wrote itself"
  assert_not_contains "$out" "exit 124" "and not at the run's own timeout"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the item the slow child finished is the item the run recorded"
}
# The item's worker is not the only child the run's clock can end (issue #674): the deadline is consulted while a
# child runs, and a reviewer is a child. Its transcript carries the same `LOOP-DEADLINE` line, and a round the clock
# ended was cut rather than answered — so the run asks the tracker no question about the item, retries no round and
# starts no rework worker for a verdict nobody wrote, and leaves the item for the next run.
case_run_reviewerEndedAtTheRunsDeadlineIsNotADecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out state retry rework review_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child cap is an hour, so only the deadline can end the reviewer.
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  # The worker finishes the item, so the run reaches its review round; the reviewer is the child the clock ends.
  # The action blocks on the fifo for the reviewer only: the stub's own `PI_STUB_WAIT` blocks every child started
  # while it is set, and a worker that never answered never gets the run as far as a review.
  printf 'case "$1" in\n  reviewer*)\n    : > %q\n    read -r _ < %q || true\n    ;;\nesac\n' \
    "$fifo.ready" "$fifo" > "$d/block-reviewer.sh"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$d/block-reviewer.sh")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 3 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  # The run's deadline arrives while the reviewer waits — the same hand edit the worker's own case takes, and for
  # the same reason: a shorter `--minutes` is refused by the item floor before any child starts.
  state=$(state_file "$p")
  jq '.run.deadlineEpoch = ((now | floor) + 2) | .run.deadlineAt = "an earlier moment"' "$state" > "$state.tmp" &&
    mv "$state.tmp" "$state" || fail "this case could not move the run's recorded deadline"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s after its own recorded deadline passed while the reviewer ran"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose reviewer the deadline ended is not a failed run"
  assert_contains "$out" "exit 124" "the wait ends with the timeout's own status"
  review_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$review_report" ] || fail "the round the deadline ended kept no transcript"
  assert_contains "$(cat "$review_report")" "LOOP-DEADLINE: the run's deadline passed at an earlier moment" \
    "the reviewer's transcript names the clock that ended it"
  retry="$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md"
  [ ! -f "$retry" ] || fail "a retry was started past the deadline, for a round the clock ended rather than the transport"
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ ! -f "$rework" ] || fail "the cut round was read as a refusal and bought a rework worker"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_contains "$(jq -r '.items[0].note' "$state")" "deadline passed while the reviewer" \
    "and the reason on the item names the clock and the child it ended"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "an item whose reviewer the run's own deadline cut is not escalated as a decision"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report asks the owner no question about the item cut at the deadline"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$state")" "deadline passed at" \
    "the run records the deadline as its stop reason"
}
# A round the reviewer's own turn bound ended has no answer to read: its transcript carries `LOOP-TIMEOUT` and no
# `VERDICT:` line, and reading that silence as a refusal named a reviewer that refused nothing and bought a rework
# worker for it — measured on item #51, whose round 1 ended at the 250-turn bound while the record said
# `blocked`/`reviewRounds 1` (issue #247, review round 2). The round is cut: no worker is started for it, and the
# state records the verdict a rate counts as undecided rather than as a refused round.
#
# The item is then recorded `cut`, not `blocked` (issue #785). A round the run's own bound ended is a phase the next
# run resumes, not a finding about the item: the change is archived, the gate answered and the branch carries the
# commits, so a `blocked` item spent a decision slot and a person's evening on #780, #783, #767 and #763 on
# 2026-11-05 — each of them with a green gate and a `LOOP-VERDICT: closed` tail behind it. What the cut leaves on the
# branch is a **cut** round, not an announcement nobody answered, so `branch-state` reads the attempt as work the
# loop finishes rather than as `review-unanswered`, a question only its owner can answer.
case_run_aReviewerEndedAtItsTurnBoundIsNotARefusal() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state review_report retry rework branch tree actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock is an hour, so only the reviewer's own turns can end it, and three turns is that bound.
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" || fail "this case could not shorten the reviewer's turn bound in loop.conf"
  # The reviewer takes three turns and then waits. The stream has to exist while the child runs, so its own action
  # writes it — the stub prints `PI_STUB_EVENTS` only after it has been released.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  review_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$review_report" ] || fail "the round the turn bound ended kept no transcript"
  assert_contains "$(cat "$review_report")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns" \
    "the reviewer's transcript names the bound that ended it"
  retry="$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md"
  [ ! -f "$retry" ] || fail "a round the run's own bound ended was retried as if the transport had cut it"
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ ! -f "$rework" ] || fail "the cut round was read as a refusal and bought a rework worker"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "the item is recorded cut, not blocked: its work finished and the round the run ended is nobody's question"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its record carries the cut, not a refusal no reviewer made"
  assert_contains "$(jq -r '.items[0].note' "$state")" "turn bound of 3 turns" \
    "the reason on the item names the bound that ended the round and the figure it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_REVIEWER" \
    "and the key that bound is recorded in, so the two bounds are not offered in place of the one that fired (issue #829)"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the run ended the reviewer of round 1" \
    "and the round the run ended is still named beside the bound it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the round was cut, not refused, so the change is left for the next run" \
    "with the cut and the sentence that leaves the change for the next run"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "a cut round writes no decision label on the item"
  assert_contains "$out" "decisions the owner owes: none" "and the report asks the owner no question about it"
  assert_contains "$out" "cut short by the run's own bound: #21 cut-short" \
    "the report names the item the run's bound cut, beside the blocks it did not cause"
  # A cut item is work and not a question (issue #788): the caller's list says to resume it, and never to re-run a gate
  # it was not owed — the phase the run ended came before the gate.
  actions=$(actions_block "$out")
  assert_contains "$actions" "resume #21" \
    "the action list names the item the run's bound cut as work the next run takes up"
  assert_not_contains "$actions" "re-run the gate for #21" \
    "and does not ask for a gate a cut item never owed"
  # The branch is what the next run reads, and the round the run ended is written on it as a cut: the announcement
  # the run itself withdrew, and a state the pre-screen offers as work the loop finishes rather than as a decision
  # a person owes (#262's `review-unanswered` is the branch of a round nobody graded, which this is not).
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is not there to be read"
  tree=$(git -C "$p" ls-tree -r --name-only "$branch")
  assert_contains "$tree" "review-round-1-cut.md" "the round the bound ended is recorded on the branch as a cut"
  assert_not_contains "$tree" "review-round-1-requested.md" \
    "and its announcement is withdrawn: the run made both statements, so it may not leave them contradicting"
  assert_eq "adoptable" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "the branch reads as work the next run can finish, not as a round nobody answered"
  assert_contains "$out" "review: - · no round of this run ended in a verdict · 1 undecided · 0 never reviewed" \
    "the run's own rate counts the cut round as undecided, never as a refused round"
}
# Which bound ended an item was readable only in the prose a reader had to parse (issue #923): `bound` says the run ended
# the item and not what it had spent, so the archive could be totalled by the class and never by the key — six items a
# bound ended, and no figure for which of the three it was. The child appends a fixture stream of three turns and then
# blocks, the recorded worker bound is 3, and the run reads the key and the figure out of the `LOOP-TIMEOUT` line the
# child's own transcript carries — the same line the reason quotes.
case_run_aBoundEndedItemRecordsItsBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the worker's turn one, and the
  # class it records can only be the turn bound's key.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The tracker's writes are recorded, because the stub refuses a write nothing records: this run's own unpick is
  # answered here, and what the arm puts on the item beside it is the sibling case's subject (issue #1040).
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state")" "with the run's own bound as its class"
  assert_eq "LOOP_CHILD_TURNS_MAX_WORKER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "and the key the bound is recorded in, read from the child's own LOOP-TIMEOUT line"
  assert_eq "3" "$(jq -r '.items[0].boundValue // ""' "$state")" \
    "with the figure that key holds, so the archive can be totalled by the bound and not only by the class"
  # The state's own table is where a caller reads an item, so the key travels into its `stop` cell too: `bound` alone
  # left the figure in the note the table prints as prose.
  assert_contains "$(run_state "$p" report)" "bound LOOP_CHILD_TURNS_MAX_WORKER=3" \
    "the run's own table names the bound the item was cut at"
  # …and the figure is the record's, not a second reading of the note: a mechanism with no key keeps its class and
  # prints it bare rather than a figure guessed from a neighbouring value.
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "the report names the item the run's bound cut"
  return 0
}
# What the cut arm *writes* is a claim of its own (issue #1040): the case above measures the bound a cut item records —
# its `result`, `stopReason`, `boundKey` and `boundValue` — and stops there, so an arm reverted to the bare unpick was
# held only by whichever of that case's assertions a reader happened to leave in the record. The two findings have two
# readers: the record answers the archive, the write answers the shaping inbox and the next run's pre-screen.
#
# A child the run ends at the worker role's own turn bound merged nothing (issue #1039 measured #1021 three times and
# #984 twice, 200 turns and 0 commits each), so its tree is still the base and there is nothing the next run could
# resume. The item is therefore held as `too-wide` — the verdict, its hold and its shaping label in the one write
# `labels.sh` makes — and its note says so instead of handing the attempt to the next run.
case_run_aBoundCutItemAtTheWorkerTurnBoundIsHeldAsTooWide() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/pi-child-events.sh tools/tooling.json tools/issues/
  local d p conf fifo fixture action pid i status state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # Only the worker's own turn bound can end this child: the wall clock keeps its recorded default and no reviewer runs,
  # so the bound the arm reads is this one and no other.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The tracker's writes are read, never assumed: the stub refuses a write nothing records, so this log is what the
  # arm actually put on the item and not what the case expects it to put there.
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  state=$(state_file "$p")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out")"
  # The premise of the finding, stated so the case cannot pass on a run that merged something: the item was cut at the
  # worker's own turn bound with nothing merged, which is why no next run could finish it.
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "LOOP_CHILD_TURNS_MAX_WORKER=3" \
    "$(jq -r '.items[0].boundKey // ""' "$state")=$(jq -r '.items[0].boundValue // ""' "$state")" \
    "at the worker role's own turn bound, the only bound this run can reach"
  assert_eq "" "$(jq -r '.items[0].merged.sha // ""' "$state")" \
    "with nothing merged, so the tree it leaves is the base the next run would start from again"
  # The write the arm makes, read from the tracker's own log: one hold, the shaping label beside it, no decision label
  # (a size finding is not a question a person answers — the verdict is what they reshape the item from), and the
  # in-progress mark off.
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label agent/needs-shaping" \
    "the item is held for a person to reshape, not handed back at the size that just failed"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label status/on-hold" \
    "beside the hold that keeps it out of the next run's queue"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--remove-label agent/in-progress" \
    "and the in-progress mark comes off, as it does on every exit path"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is spent on an item whose finding is its size"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "the hold carries the one comment that names it"
  assert_contains "$(cat "$GH_STUB_RECORD")" "too-wide: the item wants splitting into children" \
    "and that comment opens with the verdict word, so a reader of the item has the finding before its clause"
  # The clause is the half that gives a person the reason to reshape it: a hold whose comment carried only the verdict
  # word would leave them without the bound it was derived from, and the comment names that bound and the figure it
  # reached.
  assert_contains "$(cat "$GH_STUB_RECORD")" "turn bound of 3 turn(s)" \
    "while its own clause names the bound that ended the attempt and the figure it reached"
  # The item's own note is what the next run's pre-screen and the report's resume line print, and the two sentences are
  # exclusive: a note that said both that the item is held and that it is the next run's to resume is the state #1040
  # exists to replace.
  assert_contains "$(jq -r '.items[0].note' "$state")" "held as too-wide" \
    "the item's own note says it was held rather than handed to the next run"
  assert_not_contains "$(jq -r '.items[0].note' "$state")" "left for the next run" \
    "and does not also call the attempt the next run's to resume"
  return 0
}
# The other half of the same figure (issue #923): the round's own held (`metrics.roundBound`) names the round, the key
# and the figure, so a reader can count the rounds a bound ended without reading the reason's prose. The item's class
# travels beside it and is owned by the case below (the run's item #898) — #898 was ended by the reviewer's turn bound at 110
# turns and #883 by the item's context bound inside the reviewer phase, and both read `cut` with an empty `stop` cell.
case_run_aRoundTheRunEndedRecordsItsBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "1" "$(jq -r '.items[0].metrics.roundBound.round // ""' "$state")" \
    "the round the run ended records itself under the round's own field"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].metrics.roundBound.key // ""' "$state")" \
    "with the key the bound is recorded in"
  assert_eq "3" "$(jq -r '.items[0].metrics.roundBound.value // ""' "$state")" "and the figure it reached"
  # The figure is counted apart from the item's class (issue #923): the archive's bound rate answers how many items the
  # run threw away, and this line answers how many rounds it paid for and could not read. Neither figure is folded
  # into the other — the round's number is what the class cannot carry, and the class is what this line does not need.
  assert_contains "$out" "rounds a bound ended: 1 of 1 item(s) · #21 1 LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "the report counts the round the run ended at its bound, beside the class the item does not carry"
  assert_contains "$out" "bound: 1 of 1 items" "and the item's own bound rate counts the cut, as it did before"
  return 0
}
# A bound a review round hit is the item's stop class, not only the round's (the run's item #898): #898 was ended by the
# reviewer's turn bound at 110 turns and #883 by the item's context bound inside the reviewer phase, and both read
# `cut` with an empty `stop` cell, so a reader could not tell a bound that ended the item from an arm that recorded
# nothing without the child's transcript — the class the run writes for its own child's ending. The class and the key
# are read by the same reader, from the round's own `LOOP-TIMEOUT` line, and the round keeps the round's own field
# beside them (issue #923). On the tree before this change the item carries `stopReason: null`.
case_run_aReviewRoundBoundIsTheItemsStopClass() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // "null"' "$state")" \
    "and carries the class a bound leaves on the item, whichever phase of it the run ended"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "with the key the bound the round reached is recorded in"
  assert_eq "3" "$(jq -r '.items[0].boundValue // ""' "$state")" "and the figure it reached"
  assert_eq "1" "$(jq -r '.items[0].metrics.roundBound.round // ""' "$state")" \
    "the round keeps its own field beside the class, not instead of it"
  assert_contains "$(run_state "$p" report)" "bound LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "the report's stop cell names the bound the round hit, so a reader needs no transcript to tell it"
  assert_contains "$out" "bound: 1 of 1 items" "and the item's bound rate counts it as a bound rather than an arm"
  return 0
}
# A round the run's own bound ended is **restarted in this run**, in a fresh session, with what the cut round had
# written handed to it (issue #918). A cut was right about the item and wrong about the round: measured on the run the
# item cites, #861's round ended at `LOOP_CHILD_TURNS_MAX_REVIEWER=110` turns with **no refusal in any of the 110**, and
# the item then became a person's round — 21.08 M of that run's 65.21 M cache-read (32.3 %) and 70 m 26 s of its 209
# item minutes (33.7 %) for no verdict. The restart reads the same bounded input again, so the bound ends a reading
# rather than the round's question: the item closes on the restart's answer, its record names the round the bound
# ended and the file it had written, and the prompt the restart is handed carries the cut round's findings.
case_run_aBoundCutRoundIsRestartedWithItsFindings() {
  # files: tools/loop/tests/fixtures/ tools/loop/prompts/ tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture fifo action pid i status out state cut_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=3600/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two bounds in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=3' "$conf" ||
    fail "this case could not shorten the reviewer's turn bound in loop.conf"
  grep -qx 'LOOP_REVIEW_RESTART_MAX=1' "$conf" ||
    fail "this case needs the one restart the shipped configuration records (LOOP_REVIEW_RESTART_MAX)"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  cut_report='BLOCKING: item 4 names no case
LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turn-reviewer.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  reviewer-prompt-1.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    # What the round had written when the run ended it: the child's own stream, which is the report the run reads.
    # The stub prints its report at the end of its run and the run ends this child first, so the findings a real
    # reviewer would have written turn by turn are written here, before the child blocks.
    printf '%s\\n' $(printf '%q' "$cut_report") >&2
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
esac
EOF
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the turn bound ended is not a failed run"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "the item closes on the restarted round's answer, not on the bound that ended the reading before it"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" "and the round's verdict is the one it reached"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "a restart is the same round: the round count stays 1 and the review budget is not spent twice"
  assert_eq "null" "$(jq -r '.items[0].metrics.roundBound // "null"' "$state")" \
    "and no round carries a bound's ending, because the ending was answered"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md" ] ||
    fail "the round the bound ended was not restarted in a fresh session"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-retry.md" ] ||
    fail "the restart was written as a transport retry, which says the answer was cut on its way to the file"
  # What the restart is handed: the round it continues, the bound that ended it and the findings that round wrote.
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" \
    "BLOCKING: item 4 names no case" \
    "the findings the cut round wrote are handed to the restart, not left in its own report"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" \
    "LOOP_CHILD_TURNS_MAX_REVIEWER" "beside the bound that ended the reading, quoted from its own line"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1-restart.md")" "pre-gate-review.md" \
    "and the round before the gate, whose findings are an input to this one"
  # …and the record says so, because a round that answered after a restart must not read as one that answered first.
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" \
    "round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=3 · reviewer-report-1.md" \
    "the item names the round, the bound and the file the cut round had written"
  assert_contains "$out" \
    "rounds a bound cut and the run restarted: #21 round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=3 · reviewer-report-1.md" \
    "and the report prints the restart beside the item"
  return 0
}
# it: the run recorded the child as ended at 23:48 and the mutation harness the child had started kept mutating
# and restoring the worktree until 23:55, its last restore being what left that tree dirty, so the next run
# refused to start (measured 2026-10-22, issue #272). A survivor still names the tree it is working in as its
# working directory — the reader `loop_pids_under` already owns — so the case is a stub child that starts a
# writer in the worktree and leaves it in a session of its own. On the tree before the fix that writer outlives
# the run, with the fix it is ended and named before the item's outcome is written.
case_run_detachedProcessInTheWorktreeIsEndedByTheCap() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status report tree writer alive out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  tree="$p/.pi/worktrees/loop"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work: a writer at the worktree's root, in a session of its own, which names itself and then
  # keeps writing the tree the run reads — the shape of the harness that survived the cap in #272.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    setsid bash -c %s >/dev/null 2>&1 &\n' \
      "'printf \"%s\\n\" \"\$\$\" > $d/writer.pid; while :; do printf x >> survivor.txt; sleep 0.2; done'"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  # The case holds the fifo's writer side for its whole life, so releasing a child never blocks and never leaves a
  # writer behind.
  exec 8<> "$fifo"
  writer=""
  for i in $(seq 1 100); do [ -f "$d/writer.pid" ] && { writer=$(cat "$d/writer.pid"); break; }; sleep 0.1; done
  # Twenty seconds is a bound on this case, not on the run: the run is supposed to end itself well inside it.
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    [ -n "$writer" ] && kill -9 "$writer" 2>/dev/null
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  [ -n "$writer" ] || fail "the stub child's detached writer never named itself"
  # The survivor is the whole of what this case is about: an assertion that only read the report would stay green
  # while the process went on writing the tree.
  alive=1
  for i in $(seq 1 100); do kill -0 "$writer" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  if [ "$alive" -eq 1 ]; then
    kill -9 "$writer" 2>/dev/null
    fail "the process the ended child left in the worktree (pid $writer) outlived the run — the cap must end what the child started, and a session of its own is not a group the cap reaches"
  fi
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-ENDED: ended $writer — its working directory is inside" \
    "the transcript names the process the group signal could not reach"
  out=$(loop_pids_under "$tree")
  [ -z "$out" ] || fail "process(es) of the ended child are still working in the worktree: $out"
}
# A child the run itself ended is unfinished, and the tree at that moment is whatever it was doing: a
# half-applied mutation, a half-written file, a gate's scratch directory. The run committed that tree by calling
# `end-item` before it knew the child was over — measured 2026-10-22 (issue #271): the worker of #262 was ended at
# 23:48 with mutation 19.2 applied (`if false; then` in place of the corrective-round test), `end-item` committed
# the tree 18 s later, and the dead arm stayed on `origin/fix/issue-262-…` until it was amended by hand at 05:05.
# The assertion is the branch, not the report: a commit that carries the child's half-written file is the whole
# defect, and the tree the child left is kept rather than discarded (nothing is discarded without
# `--reset-worktree`, `run.sh`'s own rule for the kept worktree).
case_run_treeOfAChildTheCapEndedIsNotCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base report files
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work, half applied: a file in the worktree it never finished, written before it blocks on the
  # fifo. The mutation harness of #262 has the same shape — the tree carries the edit and the child has no report.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  # The case holds the fifo's writer side for its whole life, so releasing a child never blocks and never leaves a
  # writer behind. The child is never released: the 2 s cap ends it with its file written.
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the report carries the line that says the run ended the child"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child was ended by the cap is recorded cut, not blocked"
  # The work the ended child left is named in the item's own record (issue #790): the patch is where the next
  # run's reader finds it, and the item is a phase to resume rather than a question to answer.
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "its work is kept at" \
    "and the cut names the patch the child's leftover work was written to"
  # The run's own line is part of the contract, not only the branch: a person reads the log to learn that the
  # commit was skipped rather than made, so the sentence the requirement states is asserted here too.
  assert_contains "$out" "end-item skipped" \
    "the run's own line says the commit was skipped — the branch is not the only record of it"
  # The branch is the assertion: `end-item` committed the tree the ended child left, so the item's branch carries a
  # commit of work the child never claimed — and the half-applied file with it.
  assert_eq "$base" "$(git -C "$tree" rev-parse HEAD)" \
    "the tree a child the run ended left behind is not committed — the branch stays at the base"
  files=$(git -C "$tree" status --porcelain)
  assert_contains "$files" "half-applied.txt" \
    "and the tree the ended child left is kept as it left it, named for the person who repairs it"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
}
# A run ended by a signal ended its child but not the heartbeat subshell beside it (`on_exit` knew `active_child`
# and nothing else, and the `$stop` file the heartbeat loops on is only created after the wait loop returns), so a
# process of a run that was gone kept reading its tree — measured 2026-10-25, an orphan still printing
# `running 56m00s` long after its run had exited, and another, from a self-test of the day before, still alive the
# next afternoon. What the case asserts is the run's own promise: after the signal, nothing that names the case's
# tree as its working directory is left.
case_run_noProcessOfASignalledRunOutlivesIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first waited left i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/fifo"; mkfifo "$block"; export PI_STUB_WAIT="$block"
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/run.log" 2>&1 &
  first=$!
  # The fifo is held read-write: the run's trap may end the child before this case releases it, and an open that
  # waited for a reader would hang the case instead of testing it (issue #259's own lesson).
  exec 8<> "$block"
  waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' >&8; wait "$first"; fail "the run never reached its child"; }

  kill -TERM "$first"
  printf '\n' >&8
  wait "$first" 2>/dev/null
  exec 8>&-
  unset PI_STUB_WAIT
  # What is left is read the way `loop-clean.sh` reads it: a process that still names this case's tree as its
  # working directory is a process of this run, whatever its argv says. The root is the case's own
  # (`LOOP_CASE_TMP`), not the first scratch directory: `new_project` takes one of its own beside it, and the
  # run's processes name *that* one.
  left=""
  for i in $(seq 1 50); do left=$(loop_pids_under "$LOOP_CASE_TMP"); [ -z "$left" ] && break; sleep 0.1; done
  [ -z "$left" ] || fail "a process of the signalled run outlived it: $(printf '%s' "$left" | tr '\n' ' ') (run said: $(tail -2 "$d/run.log" | tr '\n' ' '))"
  return 0
}
