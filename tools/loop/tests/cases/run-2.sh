#!/usr/bin/env bash
# The cases of group `run`, chunk 2 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#aSlowChildIsNotMistakenForAVanishedWriter'
  printf '%s\n' 'run#aNewFindingAtRoundTwoBuysRoundThree'
  printf '%s\n' 'run#reviewerEndedAtTheRunsDeadlineIsNotADecision'
  printf '%s\n' 'run#aReviewerEndedAtItsTurnBoundIsNotARefusal'
  printf '%s\n' 'run#aBoundEndedItemRecordsItsBound'
  printf '%s\n' 'run#aBoundCutItemAtTheWorkerTurnBoundIsHeldAsTooWide'
  printf '%s\n' 'run#aRoundTheRunEndedRecordsItsBound'
  printf '%s\n' 'run#aBoundCutRoundIsRestartedWithItsFindings'
  printf '%s\n' 'run#aReviewRoundBoundIsTheItemsStopClass'
  printf '%s\n' 'run#detachedProcessInTheWorktreeIsEndedByTheCap'
  printf '%s\n' 'run#treeOfAChildTheCapEndedIsCommitted'
  printf '%s\n' 'run#treeOfACapEndedChildIsKeptAsAPatch'
  printf '%s\n' 'run#aBoundEndedItemsKeptWorkIsResumedByTheNextStart'
  printf '%s\n' 'run#aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase'
  printf '%s\n' 'run#noProcessOfASignalledRunOutlivesIt'
  printf '%s\n' 'run#aHupEndedRunRecordsItsStopAndUnpicksItsItem'
}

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
  # The gate measured nothing here, so the round this case ends keeps its cut (issue #1140): the arm that adopts a
  # bound-ended round reads a *green* tally, and this case is about the cut.
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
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
  # The gate measured nothing here, so the bound-ended round keeps the cut this case is about (issue #1140): the arm
  # that adopts a green cut reads a *green* tally.
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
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
  # The gate measured nothing here, so the round this case ends keeps its cut (issue #1140): the arm that adopts a
  # bound-ended round reads a *green* tally, and this case is about the cut.
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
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
  # The gate measured nothing here, so the bound-ended round keeps the cut this case is about (issue #1140): the arm
  # that adopts a green cut reads a *green* tally.
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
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
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    [ -n "$writer" ] && kill -9 "$writer" 2>/dev/null
    fail "the run was still waiting after 90 s on a child that outlasted its 2 s cap"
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
case_run_treeOfAChildTheCapEndedIsCommitted() {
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
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    # The diagnosis has to clean up after itself: the run's own group dies here, and the fifo line the child never
    # got is written so a child still waiting on it leaves too.
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on a child that outlasted its 2 s cap"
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
  # The branch is the assertion, and it is the one this change sets (issue #1345): the tree a child the run ended
  # left behind is a commit — the work is a record rather than a patch to re-apply by hand — and the commit says it
  # is the run's own, so nothing may read it as the child's answer.
  [ "$(git -C "$tree" rev-parse HEAD)" != "$base" ] \
    || fail "the tree a child the run ended left behind was not committed — the branch stays at the base"
  assert_contains "$(git -C "$tree" log -1 --format='%B')" "Loop-Interrupted:" \
    "the commit carries the trailer that says it is the run's record of an ended child and not a delivery"
  git -C "$tree" cat-file -e HEAD:half-applied.txt 2>/dev/null \
    || fail "the commit does not carry the file the child wrote"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
}
case_run_treeOfACapEndedChildIsKeptAsAPatch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree report patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo. The repo the case runs in is a throwaway, so appending to a tracked file costs
  # nothing and is what makes the patch's tracked half observable.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    printf "unfinished edit\\n" >> tools/tooling.json\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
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
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $out"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work a child the cap ended left was not kept as a patch (transcript: $(cat "$report" 2>/dev/null))"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch carries the untracked file the child left"
  assert_contains "$(cat "$patch")" "unfinished edit" "and the tracked change it left"
  assert_contains "$(cat "$report")" "LOOP-LEFTOVERS: " "the transcript names the record a reader of the blocked item is handed"
  assert_contains "$(cat "$report")" "leftover-from-killed-run.patch" "with the file itself"
  # The record is persisted beside the transcript (issue #674): the run's own state names the patch, so the report
  # the run prints can point a caller at the work an ended child left without a reader having to find the item's
  # transcript first. `state.sh done --leftover` is what writes it, and the action list is where it is printed — on
  # the one line that names the item (issue #850): the cap is a bound the run enforces, so the item is the caller's
  # to resume and the patch it kept is part of that line, not a second entry saying a clock ended it.
  assert_eq "$patch" "$(jq -r '.items[0].leftover // ""' "$p/.pi/issue-loop/run.json")" \
    "the item's state record names the patch the ended child's work is kept in"
  assert_contains "$out" "resume #21" "and the report's action list names the item as the caller's to resume"
  assert_contains "$out" "leftover-from-killed-run.patch" "with the path the work it left is kept at"
  assert_not_contains "$out" "recover #21" \
    "and names it once, not again as work the run's clock ended — the cap is a bound the run ended it at (issue #850)"
  git -C "$tree" cat-file -e HEAD:half-applied.txt 2>/dev/null \
    || fail "the commit the run made does not carry the file the child wrote"
  assert_contains "$(cat "$patch")" "half-applied.txt" \
    "and the patch is a record beside the commit rather than the only copy of the work"
  return 0
}
case_run_aBoundEndedItemsKeptWorkIsResumedByTheNextStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started branch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The first child's work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo — the shape `run#treeOfACapEndedChildIsKeptAsAPatch` measures as the patch.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    printf "unfinished edit\\n" >> tools/tooling.json\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out1" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the first run never reached its child: $(cat "$d/out1")"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the first run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out1")"
  [ -s "$patch" ] || fail "the first run kept no patch for the next attempt to resume from"
  # The second run. The tree the cap ended is discarded by the repair that names it (`--reset-worktree`), and the item is
  # started on a branch cut from the base — where the kept patch is applied, before a worker exists. The child writes
  # what it was handed before it blocks, which is the assertion: the tree, and the branch it is on.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git rev-parse --abbrev-ref HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action-2.sh"
  export PI_STUB_ACTION="$d/worker-action-2.sh"
  rm -f "$fifo.ready"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off --reset-worktree > "$d/out2" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the second run never reached its child: $(cat "$d/out2")"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "the run that resumed the item is not a failed run: $(cat "$d/out2")"
  [ -f "$started" ] || fail "the worker of the resumed item never started"
  assert_contains "$(cat "$started")" "fix/issue-21-" "on the item's branch, which is not the base"
  # The branch the bound left is the one the successor continues (issue #1759): its tip is the run's own marked
  # commit, so the work the kept patch holds is carried by that commit and stands in the tree the worker starts in.
  # These assertions used to read the base and an uncommitted patch — the re-cut this issue exists to end — and
  # they now read the branch head and the work it carries.
  branch=$(head -2 "$started" | tail -1)
  [ "$base" != "$(head -1 "$started")" ] \
    || fail "the branch still points at the base, so the successor re-cut instead of continuing the attempt"
  assert_contains "$(git -C "$p" log -1 --format='%B' "$branch")" "Loop-Interrupted:" \
    "and the branch's tip is the run's own commit for a child its clock ended, which is what makes it resumable"
  [ -f "$tree/half-applied.txt" ] \
    || fail "the worker starts on the tree the kept patch was applied to — the untracked half of the earlier work is there: $(cat "$started")"
  assert_contains "$(cat "$tree/tools/tooling.json")" "unfinished edit" "and so is the tracked half"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "starts on the work a child an earlier run ended at a bound left" \
    "and the item's record carries the resume, so a reader of the attempt knows it began on earlier work"
  return 0
}
case_run_aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  # A kept patch of the shape `keep_leftovers` writes, whose second half cannot apply: the file it creates is a patch
  # `git apply` takes, the hunk that follows matches no tree this base can produce. The first half is what proves the
  # undo — a step that only reported the failure would leave the created file for the worker to build on.
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  mkdir -p "$(dirname "$patch")" || fail "could not create the item's directory"
  {
    printf '# the work #21 left in %s\n' "$tree"
    printf '# tracked changes (staged and unstaged, against HEAD):\n'
    printf 'diff --git a/half-applied.txt b/half-applied.txt\n'
    printf -- '--- /dev/null\n'
    printf -- '+++ b/half-applied.txt\n'
    printf '@@ -0,0 +1 @@\n'
    printf '+half-applied\n'
    printf 'diff --git a/tools/tooling.json b/tools/tooling.json\n'
    printf -- '--- a/tools/tooling.json\n'
    printf -- '+++ b/tools/tooling.json\n'
    printf '@@ -1,2 +1,3 @@\n'
    printf ' a line this base does not have\n'
    printf '+unfinished edit\n'
    printf ' and neither does this one\n'
  } > "$patch"
  git -C "$tree" apply --check "$patch" >/dev/null 2>&1 &&
    fail "the patch this case calls non-applying would have applied"
  # The child writes what it was handed before it blocks, so the assertion is the tree the worker started on.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the run never reached its child: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a patch that does not apply does not refuse the item: $out"
  [ -f "$started" ] || fail "no worker started, so the item was not workable from the base"
  # The tree the worker was handed is the base: nothing of the patch's first half was left behind, and nothing was
  # committed — the item started from where the run left the base, which is what the sentence in its note says.
  assert_eq "$base" "$(head -1 "$started")" "the worker starts on the base commit"
  assert_not_contains "$(cat "$started")" "half-applied.txt" \
    "and on the base tree — the half of the patch the 3-way apply had taken is undone, not left for the worker"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "does not apply to this base" \
    "the item's note records the non-apply instead of discarding it unrecorded"
  assert_contains "$out" "does not apply to this base" \
    "and the report a caller reads names it beside the item, so the base is named as the one it started from"
  return 0
}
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
case_run_aHupEndedRunRecordsItsStopAndUnpicksItsItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker-gate.md tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner child i alive deadline sigign line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The child names the process the run started for it: the stub `pi`, which is this action's parent.
  printf 'printf "%%s\\n" "$PPID" > %s\n' "'$d/child.pid'" >> "$d/worker-action.sh"
  block="$d/wait.fifo"; mkfifo "$block"
  # The run is started inside a subshell that exits with the run's status instead of dying of the same signal, so the
  # case's own shell is left with no job killed by a signal — its notice of one is a locale's word on the suite's
  # output. The signal goes to the run's own pid, which the state it writes names (`run.ownerPid`), so the case also
  # reads the field the pre-screen's stale-mark repair would read.
  #
  # How long the wait after the signal allows is not measured here (issue #949): the staging this case pays is a
  # duration this host already stretched while it carried the pool, and #928's ten-times-that deadline ran out at
  # 102 s with nothing recorded. The ceiling is the pool's width instead, which is `stop_wait_deadline`'s.
  #
  # The signal's disposition is a stage of its own (issue #978), and the one the gate did not pay: its steps are
  # started detached with `nohup` (`tools/loop/prompts/worker-gate.md`), so `SIGHUP` is ignored on entry and the run's
  # own trap cannot be installed in it — the HUP case then waited out its 4800 ticks on a run no signal could end, in
  # the whole `--from-git` leg, while a focused run of the same tree passed. `run_loop_resetting_hup` puts the
  # disposition back before `run.sh` starts, and the assertion below fails at once if it ever stops doing so instead of
  # spending the wait.
  ( export PI_STUB_WAIT="$block"
    run_loop_resetting_hup "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  # Held read-write before anything can end the child, so the release below never waits for a reader that is already
  # gone (issue #259 — `labels#trapRemovesInProgressOnSignal` explains the hang that shape cured).
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p"); owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  child=""
  for i in $(seq 1 100); do [ -f "$d/child.pid" ] && { child=$(cat "$d/child.pid"); break; }; sleep 0.1; done
  [ -n "$child" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the child never named the process the run started"; }
  # The item has not answered, so the HUP is the only thing that can end the run (issue #860): a case that signals a
  # run which already finished its item measures the gap between two reads and not the HUP path, which is the
  # `expected '129', got '0'` the loop's gate recorded in a 16-case pool. `run.ownerPid` is written after the traps
  # are installed (`tools/loop/run.sh:843-846`, `:853-854`) and the child writes its pid inside its own action, before
  # it blocks on the fifo (`tools/loop/tests/fixtures/pi:106`, `:114-118`), so both facts read here are stages.
  assert_eq "" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the item has not answered when the HUP is sent"
  # …and so is the disposition `run_loop_resetting_hup` staged (issue #978): a run whose shell inherited `SIGHUP`
  # ignored cannot trap it and would outlive the signal, which is a fact this case names here rather than at its
  # deadline. Linux's `/proc` is the only reader of a process's signal mask, so a host without it skips the assertion
  # instead of guessing.
  if [ -r "/proc/$owner/status" ]; then
    sigign=""
    while IFS= read -r line; do
      case "$line" in SigIgn:*) sigign="${line#SigIgn:}"; sigign="${sigign//[[:space:]]/}" ;; esac
    done < "/proc/$owner/status"
    case "${sigign: -1}" in
      1|3|5|7|9|b|d|f) fail "the run's shell (pid $owner) ignores SIGHUP, so the trap this case sends its signal to cannot be installed in it (issue #978)" ;;
    esac
  fi
  kill -HUP "$owner"
  # The case's own clock, not the suite's (issue #860), under a ceiling that is the pool's width and no duration this
  # host measured (issues #928, #949): a run that does not take the signal leaves this case waiting on a child nothing
  # releases, and the suite answers that only at `LOOP_CASE_MAX_SECONDS` times the pool's width — up to four hours in
  # the pool the race was measured in. The deadline is `stop_wait_deadline`: 30 s for every case the pool starts
  # beside this one, a thirtieth of the slot the suite gives this case, and independent of how slow this host was
  # while the case staged. The wait itself ends on the state the run writes: what this case asserts is that the run
  # recorded its stop and its item's result, so the wait is spent on those and not on a tick count read as a machine's
  # slowness. A run that outlives the deadline is named with what this case read, then released and ended, so nothing
  # of it holds the case's stream when the case answers.
  deadline=$(stop_wait_deadline)
  if ! wait_for_run_stop "$f" "$first" "$deadline"; then
    status="${WAIT_PID_STATUS:-124}"
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "a run that took HUP did not end inside $deadline ticks (30 s for each of the ${LOOP_SELFTEST_WORKERS:-1} case(s) the pool starts beside this one; status $status) — its stop was '${WAIT_STOP_SEEN:-}' and its item '${WAIT_ITEM_SEEN:-}'"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "a run ended by HUP reports the signal it took"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$f")" "SIGHUP" \
    "the run records the signal that ended it as its own stop"
  assert_eq "1" "$(grep -c 'remove-label agent/in-progress' "$GH_STUB_RECORD" || true)" \
    "the interrupted item's in-progress label is removed exactly once"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the interrupted item is recorded blocked"
  # The child is checked while it is still blocked on the fifo, the way `run#interruptedRunEndsTheChildItStarted` does:
  # a trap that leaked the child would pass every assertion above.
  for i in $(seq 1 50); do kill -0 "$child" 2>/dev/null || break; sleep 0.1; done
  alive=0
  kill -0 "$child" 2>/dev/null && alive=1
  if [ "$alive" -eq 1 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    kill -9 "$child" 2>/dev/null
  fi
  exec 8>&-
  [ "$alive" -eq 0 ] || fail "the run HUP ended but the child it started (pid $child) is still running — the trap must end it"
  [ ! -d "$p/.pi/issue-loop/lock" ] || fail "the lock was left behind by the run HUP ended"
}
case_run_aNewFindingAtRoundTwoBuysRoundThree() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # The round cap is the profile's, and nothing consulted the finding the refusing round wrote (issue #1090). An
  # **earned** round is taken only when round 2 names a `BLOCKING:` line round 1 did not — the finding moved, so a
  # worker can still act on it — and never when round 2 ended on its own turn bound, because a round the bound ended
  # has no finding to grade and the round after it meets the same bound.
  local d p out prompt3
  d=$(scratch)

  # Arm 1 — the finding moved: round 2 names `finding b`, which round 1 did not, so round 3 is taken.
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: finding a
LOOP-BLOCKING: 1
VERDICT: FAIL' "case \"\$1\" in
  reviewer-prompt-2.md)
    printf 'BLOCKING: finding a\nBLOCKING: finding b\nLOOP-BLOCKING: 2\nVERDICT: FAIL\n' > \"\$PI_STUB_REPORT_REVIEWER\"
    ;;
  reviewer-prompt-3.md)
    printf 'VERDICT: PASS\n' > \"\$PI_STUB_REPORT_REVIEWER\"
    ;;
esac"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  prompt3="$p/.pi/issue-loop/items/21/reviewer-report-3.md"
  [ -f "$prompt3" ] ||
    fail "a round 2 that named a finding round 1 did not bought no third round; the run said: $(printf '%s' "$out" | tail -3)"

  # Arm 2 — the same finding again: round 2 repeats `finding a`, so the item's last round is the second.
  p=$(new_project)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: finding a
LOOP-BLOCKING: 1
VERDICT: FAIL' "case \"\$1\" in
  reviewer-prompt-2.md)
    printf 'BLOCKING: finding a\nLOOP-BLOCKING: 1\nVERDICT: FAIL\n' > \"\$PI_STUB_REPORT_REVIEWER\"
    ;;
esac"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the second run failed: $out"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-report-3.md" ] ||
    fail "a round 2 that repeated round 1's finding bought a third round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose second round grades nothing new ends blocked, at the cap the profile records"

  # Arm 3 — round 2 ended on its own bound: a round the bound ended names no finding, so no round follows it.
  p=$(new_project)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: finding a
LOOP-BLOCKING: 1
VERDICT: FAIL' "case \"\$1\" in
  reviewer-prompt-2.md)
    printf 'LOOP-TIMEOUT: the child reached the recorded turn bound of 81 turns\nLOOP-BLOCKING: 1\nVERDICT: FAIL\n' > \"\$PI_STUB_REPORT_REVIEWER\"
    ;;
esac"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the third run failed: $out"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-report-3.md" ] ||
    fail "a round 2 the turn bound ended bought a third round it could not have used"
}
