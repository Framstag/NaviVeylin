#!/usr/bin/env bash
# The cases of group `run`, chunk 7 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#aRotatedStreamStillCountsTheTurnsItDropped'
  printf '%s\n' 'run#theRecordedZeroKeepsTheTurnBoundOff'
  printf '%s\n' 'run#eachChildIsBoundedByItsOwnRolesTurns'
  printf '%s\n' 'run#eachRoleIsBoundedByItsOwnContext'
  printf '%s\n' 'run#aRoleWithNoRecordedTurnBoundRunsUnbounded'
  printf '%s\n' 'run#childPastItsContextBoundIsCut'
  printf '%s\n' 'run#aContextCutWorkerIsContinuedByItsOwnRun'
  printf '%s\n' 'run#aContinuationEndedOnTheSameCeilingStopsTooWide'
  printf '%s\n' 'run#aWorkerAtItsCheckpointIsContinuedBeforeTheBound'
  printf '%s\n' 'run#theCheckpointIsTheSplitsOwnReading'
  printf '%s\n' 'run#aContinuationRunsToTheStop'
  printf '%s\n' 'run#theContinuationIsToldWhatItsFirstWorkerRead'
  printf '%s\n' 'run#theContinuationIsHandedWhatItsFirstWorkerConcluded'
  printf '%s\n' 'run#aWorkerThatLeftNoConclusionsIsReported'
  printf '%s\n' 'run#aSecondChildIsNotEndedByAnEarlierSession'
}

case_run_aRotatedStreamStillCountsTheTurnsItDropped() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not shorten the worker's turn bound"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  printf '%s\n' '{"type":"stream_rotation","dropped_lines":12,"dropped_bytes":1200,"dropped_turn_ends":2,"at":"2026-01-01T00:00:00Z"}' > "$fixture"
  printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"}}' >> "$fixture"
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
    fail "the run was still waiting on a child whose stream records 2 dropped turns and holds 1, past a bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the turn bound ended"
  assert_contains "$(cat "$report")" "after 3 turn(s)" \
    "the count the bound reached includes the turns the rotated stream no longer holds"
  assert_contains "$(cat "$report")" "turn bound of 3 turns" "and the transcript names the bound it reached"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the bound that ended it is kept beside the result"
  return 0
}
case_run_theRecordedZeroKeepsTheTurnBoundOff() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=0/' "$conf" > "$conf.zero" || fail "could not record the turn bound off"
  mv "$conf.zero" "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=0' "$conf" || fail "this case could not record the worker's turn bound off in loop.conf"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The same fixture stream the bound-on case appends, written by the child's action so the run can see it while the
  # child still runs: with the bound off it must change nothing about how the child ends.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
sleep 5
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:0" "the run's header says the worker's turn bound is off"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the wall clock ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "with the bound off, the recorded wall clock is the one that ends the child"
  assert_not_contains "$(cat "$report")" "turn bound" "and no turn bound is named in its transcript"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "the item is recorded cut: the clock that ended it is the run's bound, not a finding about the item"
  return 0
}
case_run_eachChildIsBoundedByItsOwnRolesTurns() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo worker_fixture reviewer_fixture extra action pid i status out state reviewer_report worker_report shipped
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  # The keys are appended rather than edited in place: a tree that does not know them yet must still read the item
  # pot below, which is the only bound it has, and the case then fails on the reviewer's transcript instead of on a
  # `sed` that found no line to rewrite.
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=20\n'
    printf 'LOOP_CHILD_TURNS_MAX_REVIEWER=8\n'
    printf 'LOOP_ITEM_TURNS_MAX=10\n'
  } >> "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=8' "$conf" || fail "this case could not record the reviewer's turn bound"
  # The worker takes ten turns — the whole of the item pot this case records — and returns; the reviewer takes its
  # eight and then waits, so the run has to end it at its own bound rather than before it can start.
  worker_fixture="$d/worker-events.jsonl"
  for i in $(seq 1 10); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$worker_fixture"
  reviewer_fixture="$d/reviewer-events.jsonl"
  for i in $(seq 1 8); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$reviewer_fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turns.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  worker-prompt.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$worker_fixture" >> "\$ev"
    ;;
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$reviewer_fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
 esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  # The gate measured nothing here, so the bound-ended round keeps the cut this case is about (issue #1140).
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
    fail "the run was still waiting 60 s on a reviewer that had taken 8 turns past a recorded bound of 8"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the role's turn bound ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:20" "the header names the worker's own bound"
  assert_contains "$out" ",reviewer:8," "and the reviewer's beside it"
  # Every role the header can name, in the order `agent-roles=` uses, as one string: the rework round's own key is the
  # sixth role and its 150 is one of the two of the six that is not a p95 — the reviewer's 81 is a median since issue
  # #1085 (issue #842) — so a key recorded there and a header printing five roles is the disagreement this assertion
  # exists to catch.
  assert_contains "$out" \
    'child-turns-max=worker:20,worker-gate:100,worker-tail:65,worker-rework:150,reviewer:8,reviewer-pre-gate:110' \
    "and every role's figure in that order, the rework round's 150 among the six the project records (issue #842)"
  # …and the six figures a run reads out of the **shipped** configuration, this case's copy standing at its own 20 and
  # 8 above: "the other five unchanged" was otherwise a reading rather than an assertion (issue #842, the correction
  # round), so the shipped file's own numbers are quoted here in the order the header prints them.
  shipped=$(for key in WORKER WORKER_GATE WORKER_TAIL WORKER_REWORK REVIEWER REVIEWER_PRE_GATE; do
    sed -n "s/^LOOP_CHILD_TURNS_MAX_${key}=//p" "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | head -1
  done | paste -sd, -)
  assert_eq "300,100,65,150,120,110" "$shipped" \
    "the six turn bounds the shipped loop.conf records: worker, worker-gate, worker-tail, worker-rework, reviewer, reviewer-pre-gate"
  worker_report="$p/.pi/issue-loop/items/21/worker-report.md"
  reviewer_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$worker_report" ] || fail "the worker kept no transcript"
  [ -f "$reviewer_report" ] || fail "the round the turn bound ended kept no transcript"
  assert_not_contains "$(cat "$worker_report")" "LOOP-TIMEOUT" \
    "the ten turns the worker spent are its own bound's business, not the item's"
  assert_contains "$(cat "$reviewer_report")" \
    "the child reached the recorded turn bound of 8 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role)" \
    "and the reviewer is ended by its own bound, not by the pot the worker had already spent"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its round is recorded as cut, not as a refusal no reviewer made"
  # …and the round the bound ended is restarted once in this run (issue #918), so the stub ends every reviewer
  # prompt at the same bound: a second bound is what makes the item's cut, and the restart is the round's own fact.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-restart.md" ] ||
    fail "the round the bound ended was not restarted in this run"
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" "round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=8" \
    "and the record names the round the bound ended, the figure it reached and the file it had written"
  return 0
}
case_run_eachRoleIsBoundedByItsOwnContext() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf action out status state reviewer_report over over_fifo over_pid i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  # The item's key is recorded low enough that both children cross it. It is written rather than shortened from the
  # copy — the recorded policy is `loop.conf`'s and the case asserts the engine enforces what the profile says — and
  # the reviewer's own key is left at the shipped value, which neither child reaches.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' "$conf" > "$conf.item" || fail "could not record the item's context bound"
  printf 'LOOP_ITEM_CONTEXT_MAX=160000\n' >> "$conf.item"
  mv "$conf.item" "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=160000' "$conf" || fail "this case could not record the item's context bound"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER=250000' "$conf" ||
    fail "the shipped loop.conf records no reviewer context bound for this case to leave alone"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=250000' "$conf" ||
    fail "the shipped loop.conf records no pre-gate context bound, so the round before the gate is bounded by the item's number"
  export LOOP_CONF="$conf"
  # The worker reads 150 000 — under the item's key — and returns; the pre-gate round reads 200 000 and answers; the
  # reviewer reads 200 000, over the item's key and under its own, and answers. Both reading roles cross the number the
  # item's key forbids, which is the one thing this case is about (issues #785, #985).
  printf '{"type":"message_update","usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/worker.jsonl"
  printf '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/reviewer.jsonl"
  cp "$d/reviewer.jsonl" "$d/pre-gate.jsonl"
  action="$d/context.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  reviewer-pre-gate-prompt*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/pre-gate.jsonl" >> "\$ev"
    ;;
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/reviewer.jsonl" >> "\$ev"
    ;;
  worker*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/worker.jsonl" >> "\$ev"
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  # The gate measured nothing here, so the bound-ended round keeps the cut this case is about (issue #1140).
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer read past the item's key is not a failed run"
  assert_contains "$out" \
    'item-context-bounds=worker:160000,worker-gate:160000,worker-tail:160000,worker-rework:250000,reviewer:250000,reviewer-pre-gate:250000' \
    "the header names every role's own context bound, so the bound a run enforces is the bound it prints"
  # The round before the gate is bounded by its own key and not by the item's (issue #985): it read 200 000 against a
  # 160 000 item bound, and the transcript it left carries no cut.
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/pre-gate-review.md" 2>/dev/null)" "LOOP-TIMEOUT" \
    "the pre-gate round read past the item's key and answered under its own, so the item's number does not end it"
  reviewer_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$reviewer_report" ] || fail "the round left no transcript; the run said: $out"
  assert_not_contains "$(cat "$reviewer_report")" "LOOP-TIMEOUT" \
    "the reviewer read 200 000 against its own 250 000, so the item's 160 000 does not end it"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "and the item keeps the outcome the round it answered earned"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "the round answered rather than being cut, which is what the item's record says it was"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "and no mechanism is recorded for an item no bound ended"
  # …and the other side of the same rule: a reviewer that reads past its **own** key is ended, and the transcript
  # names the key that fired rather than the item's — the one field a person reads to know which bound ended the round.
  printf '{"type":"message_update","usage":{"input":260000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/reviewer-over.jsonl"
  action="$d/context-over.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/reviewer-over.jsonl" >> "\$ev"
    read -r _ < "$d/over.fifo" || true
    ;;
  worker*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$d/worker.jsonl" >> "\$ev"
    ;;
esac
EOF
  over=$(new_project); over_fifo="$d/over.fifo"; mkfifo "$over_fifo"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  # The gate measured nothing here either, so the second round keeps its cut (issue #1140).
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: skipped (no gate configured)/' "$d/worker-report.txt" "$d/gate-report.txt"
  set -m
  ( run_loop "$over" --items 1 --minutes 90 --review on > "$d/over-out" 2>&1 ) &
  over_pid=$!
  set +m
  wait_for_stub_child "$over_fifo.ready" || true
  exec 9<> "$over_fifo"
  for i in $(seq 1 600); do kill -0 "$over_pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$over_pid" 2>/dev/null; then
    kill -TERM -"$over_pid" 2>/dev/null || kill -TERM "$over_pid" 2>/dev/null
    printf 'go\n' >&9 2>/dev/null || true
    wait "$over_pid" 2>/dev/null
    exec 9>&-
    fail "the run was still waiting 60 s on a reviewer that had read past its own recorded bound of 250 000"
  fi
  wait "$over_pid" 2>/dev/null
  exec 9>&-
  reviewer_report="$over/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$reviewer_report" ] || fail "the round the reviewer's own bound ended kept no transcript"
  assert_contains "$(cat "$reviewer_report")" \
    "the child reached the recorded context bound of 250000 tokens (LOOP_ITEM_CONTEXT_MAX_REVIEWER) at 260000 tokens" \
    "the bound that ended the round is named by its own key, not by the item's number"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$over")")" \
    "and the item is recorded cut, as every phase the run's own bound ends is"
  return 0
}
case_run_aRoleWithNoRecordedTurnBoundRunsUnbounded() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status state report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=0\n'
    printf 'LOOP_ITEM_TURNS_MAX=1\n'
  } >> "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=0' "$conf" || fail "this case could not record the worker's turn bound off"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  # The worker's own action, appended to the stub's own: the tree the stub leaves is what the item's verdict is read
  # from, so a case that *replaced* the stub's action would block the item for a tree nothing had changed. Only the
  # worker appends turns — the item's tail child is a role of its own and pays none.
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  worker-prompt.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$fixture" >> "\$ev"
    ;;
esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child no bound ends is not a failed run"
  assert_contains "$out" "child-turns-max=worker:0" "the run's header says the worker's bound is off"
  state=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of its child"
  assert_not_contains "$(cat "$report")" "turn bound" "no turn bound ended the child"
  assert_eq "3" "$(jq -r '.items[0].metrics.turns' "$state")" \
    "the item's total is still counted over its children"
  assert_eq "0" "$(jq -r '.items[0].metrics.calls' "$state")" "beside the calls it was made of"
  assert_contains "$out" "0 calls per turn (0 calls / 3 turns)" "and the report names the total it read"
  return 0
}
case_run_childPastItsContextBoundIsCut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the context one. Both values
  # are written into the copied profile rather than shortened from it, exactly as the turn bound's own case records
  # its `3`: the recorded policy is `loop.conf`'s, and the case asserts the engine enforces what the profile says.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own stream, in the shape the adapter keeps: one usage record per streamed update and one `turn_end`
  # per turn, with one turn carrying the usage on its own `turn_end` so both shapes the bound reads are exercised.
  # The context grows 120 000 → 155 000 → 210 000, so the checkpoint and the bound are both crossed while the child
  # still runs.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":120000,"output":10,"cacheRead":0,"cacheWrite":0}}
{"type":"message_update","usage":{"input":135000,"output":10,"cacheRead":20000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
JSON
  action="$d/context-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
# …and work in the tree, because a child that left nothing leaves a patch with no hunk in it and nothing to continue
printf 'the work the bound ended\n' > demo-fix.txt
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: without the context bound the run is still waiting on it
  # long after the case's own bound, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life, so a child that is released never blocks and never
  # finds a writer behind it. 60 s is the case's own margin on a host that need not be free (issue #308).
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child whose context had grown to 210 000 tokens past a recorded bound of 200 000"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "item-context-max=200000" "the run's header names the context bound it enforces"
  assert_contains "$out" "LOOP-CONTEXT:" "and the checkpoint the run can take for free is taken once"
  assert_contains "$out" "LOOP_ITEM_CONTEXT_WARN records 90000" "naming the recorded checkpoint, not a number of its own"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the context bound ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded context bound of 200000 tokens" \
    "the transcript says which bound ended the child, in the child's own words"
  assert_contains "$(cat "$report")" "at 210000 tokens" "and the reading it reached, from the child's own stream"
  assert_not_contains "$(cat "$report")" "the child exceeded" \
    "the wall clock took no part in it — the recorded one still had 45 min to run"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "two children the context ceiling ended are the item's shape: it is skipped, not blocked, and not left as a cut the\n    next run re-enters at full size (issue #956)"
  assert_eq "too-wide" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "with the shaping verdict the profile names, which is what the run's own report counts"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$(state_file "$p")")" \
    "and no bound rides beside it: the ceiling measured the item's size, not a phase the next run resumes"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "context bound of 200000 tokens" \
    "while the reason on the item carries the reading, not only the exit status"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
  # …and the item was **continued** by the run that cut it before it was left (issue #851): the patch the first child's
  # work was kept in is applied by the same run, onto the same branch, and one more child reads it. That child is held
  # on the same fifo and its own stream crosses the same ceiling, so it is ended there too — and the ceiling is what the
  # last three assertions are about: exactly one continuation, and the item stops on its shape instead of becoming a
  # loop that never ends it (issue #956).
  log=$(cat "$PI_STUB_LOG")
  # …and the case holds the merged rule: the chain is bounded by `LOOP_ITEM_CONTINUATIONS_MAX` (issue #1022) and a
  # continuation ended at a ceiling **stops** it (issue #956), because the ceiling has already measured the item's
  # shape. A third child would spend the item's per-turn cost to learn what the first two said, so exactly one
  # continuation runs here — its stream crosses the same ceiling on its own, which is what makes the second reading
  # the item's size rather than another cut for the next run.
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "the chain stops on a continuation the ceiling ended, so no third child starts: $out"
  assert_eq "2" "$(grep -cE '^prompt: worker-(prompt|prompt-continuation)\.md$' <<<"$log" || true)" \
    "and the item is two children, which is the shape it was measured in"
  [ -f "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md" ] ||
    fail "the run started a continuation without rendering its prompt"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-continuation-report.md")" \
    "the recorded context bound of 200000 tokens" \
    "the continuation is bounded the same way, and its own transcript says which bound ended it"
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$(state_file "$p")")" \
    "the work the cut child left was applied in the run that cut it, not handed to the next one as a patch: $out"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "does not fit one child's context" \
    "and the note says what a second ceiling is a reading of, so a reader is not told the next run is the one that resumes it"
  return 0
}
case_run_aContextCutWorkerIsContinuedByItsOwnRun() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # The first worker leaves real work in the tree and its own stream crosses the bound while the case holds it; the
  # continuation is released by the case and answers with a report **of its own**, which is what makes the assertion
  # about the item's result a claim about whose answer was read. No third child can follow: there is no fixture for it,
  # and the ceiling the case above pins would have to be gone first.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the tree the bound left holds the change, and what it still owes is a diagnosis only a person can make' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the fix the bound ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    # What the continuation starts on: the work the killed child left, put back onto the branch's HEAD by the run, and
    # nothing committed — the two facts a continuation that only re-ran the first prompt could not show.
    { git rev-parse HEAD; git status --porcelain -uall; } > "$d/continuation-tree.txt" 2>&1
    ;;
esac
exit 0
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
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run cut the worker at the context bound and started no continuation from the work it kept: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that continued the item is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "exactly one continuation child is started for the item: $out"
  assert_contains "$out" "continuing #21 from the work its ended worker left" \
    "and the run says on its own output that it continued the item rather than handing it forward"
  [ -f "$d/continuation-tree.txt" ] || fail "the continuation never ran its own action"
  assert_contains "$(cat "$d/continuation-tree.txt")" "demo-fix.txt" \
    "the continuation starts on the work the cut child left, applied by the run that cut it"
  assert_contains "$(cat "$d/continuation-tree.txt")" "openspec/changes/archive/2026-01-01-fix-demo/proposal.md" \
    "and on the change it had archived, not on a tree the run reset and forgot to reapply"
  f=$(state_file "$p")
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "the resume is recorded as applied, which is what the item's note is read from"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-continuation")] | length' "$f")" \
    "the state carries the continuation as its own step, so a reader tells it from a rework"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the bound that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "so the item is not recorded as the cut the first child reached"
  assert_contains "$(jq -r '.items[0].note' "$f")" "continued the item in the run that cut it" \
    "and its note says the same, so the record and the report agree about who resumed the phase"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a skipped item"
  return 0
}
case_run_aContinuationEndedOnTheSameCeilingStopsTooWide() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo first_fixture second_fixture action pid i status out f log note report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=143124\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # The first worker stops at the checkpoint (150 000, above the recorded 143 124 and below the 200 000 stop) and
  # leaves work, which is what starts the continuation; the continuation then crosses the stop itself (210 000).
  # That is the shape the item is about: one item, measured twice at the reading a child may hold.
  first_fixture="$d/first.jsonl"
  cat > "$first_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  second_fixture="$d/second.jsonl"
  cat > "$second_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":210000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  report="$p/.pi/issue-loop/items/21/worker-continuation-report.md"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$first_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    ;;
  worker-prompt-continuation.md)
    # The phases this child lists, written where a child's own words land (its stdout is the report) and before the
    # crossing that ends it, so what the item's reason names is what that child said.
    printf 'sections 2.2-2.6, 3.x and 4.x do not fit one child\047s context bound\n' >> "$report"
    # The notice a shell prints when the cap ends the child it waits on, written to the report the way bash writes
    # it (issue #1444): it is what the CI fork's own run stored, and its eleven bytes are the byte span that
    # overwrote the head of the child's line when the report was opened for writing at offset 0. A later stderr
    # write is a fact of the run and not of this fixture, so the fixture carries it.
    printf 'Terminated\n' >&2
    cat "$second_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'the work the second child left\n' > demo-fix-second.txt
    ;;
esac
exit 0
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
  for i in $(seq 1 "$CONTINUATION_WAIT_TICKS"); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run cut the worker at the checkpoint and started no continuation from the work it kept: $(cat "$d/out")"
  }
  # The continuation is held on the fifo rather than released: the crossing it wrote is what the run's wait reads, so
  # the ceiling ends it and the item is decided by the run instead of by a report that child would print next.
  for i in $(seq 1 "$CONTINUATION_WAIT_TICKS"); do
    [ -n "$(jq -r '.items[0].result // ""' "$(state_file "$p")" 2>/dev/null)" ] && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  f=$(state_file "$p")
  assert_eq "0" "$status" "the run that stopped the item on its own shape is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "2" "$(grep -c '^prompt: ' <<<"$log" || true)" \
    "the item is two children and no third: $out"
  assert_contains "$(cat "$report")" \
    "the child reached the recorded context bound of 200000 tokens (LOOP_ITEM_CONTEXT_MAX) at 210000 tokens" \
    "the continuation's own transcript names the ceiling it reached"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is skipped on its shape, not left as another cut for the next run: $out"
  assert_eq "too-wide" "$(jq -r '.items[0].verdict' "$f")" \
    "with the shaping verdict the profile names, which is the word a person reshapes the item from"
  note=$(jq -r '.items[0].note // ""' "$f")
  assert_contains "$note" "does not fit one child" "the reason says what the second ceiling measured"
  # The sentence is read out of the report by this case's own reader instead of being quoted from the fixture, and
  # the reading is asserted on both sides of the pass-through: what the child left, and what the note carries of it.
  # Measured 2026-12-17: on the CI fork the note held this sentence, and it held it **minus its first eleven
  # characters** (`2-2.6, …`) while nine local runs of the same case held it whole. One quoted-sentence assertion
  # could only say "not found"; these two say which side the loss happened on — the child's write, or the note's
  # composition — and that is what tells the fix where to go.
  child_line=$(awk '!/^LOOP-[A-Z][A-Z-]*: / && !/^(Terminated|Killed|Stopped|Done)$/ && !/^(Segmentation fault|Bus error|Illegal instruction|Aborted|Hangup|Quit|Broken pipe)$/ && NF { last=$0 } END { print last }' "$report")
  [ -n "$child_line" ] || fail "the continuation left no line of its own in $report: $(od -c "$report" | head -4)"
  # The head of the report is the child's own first line (issue #1444). The notice the fixture writes went to the
  # report's stderr after the child's line, and with the report opened for writing at offset 0 that notice landed
  # *over* that line's first eleven bytes — this is the assertion the CI fork's failure is made of, and the one a
  # launch that stops appending reddens.
  assert_eq "sections 2.2-2.6, 3.x and 4.x do not fit one child's context bound" "$(head -1 "$report")" \
    "the child's own first line keeps its head, so no later write on the report reached back over it"
  assert_contains "$(cat "$report")" "Terminated" \
    "and the notice the shell wrote is in the report, beside the child's words rather than in place of their head"
  assert_contains "$note" "$child_line" \
    "and carries the phases the child itself listed, whole — the note, against the line the report holds"
  assert_eq "sections 2.2-2.6, 3.x and 4.x do not fit one child's context bound" "$child_line" \
    "and the line the report holds is the one the child was told to write: this is the side a loss lands on (report $(wc -c <"$report" | tr -d ' ') B, head bytes: $(head -c 48 "$report" | od -An -c | tr -s ' ' | tr '\n' ' '))"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "no bound rides beside it, because the verdict is the item's shape and not the clock's cut"
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-shaping" "the item is marked for the shaping inbox"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and held, which is the label a shaping verdict writes"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "while no decision label is written: a hold is not a question"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a held item"
  return 0
}
case_run_aWorkerAtItsCheckpointIsContinuedBeforeTheBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 150 000 is above the recorded checkpoint (90 000) and below the stop (200 000), so the split is the only bound
  # this child can reach: a tree that does not take the checkpoint leaves the run waiting on the stub until the
  # case's own margin ends it, which is what makes this case red on the tree before the fix.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    { git rev-parse HEAD; git status --porcelain -uall; } > "$d/continuation-tree.txt" 2>&1
    ;;
esac
exit 0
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
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run left the worker to the stop and started no continuation at the checkpoint: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is named on the run's own output when it is reached"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT:' <<<"$out" || true)" "and named once, as the checkpoint's own record"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the split"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker the checkpoint ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded context checkpoint of 90000 tokens (LOOP_ITEM_CONTEXT_WARN) at 150000 tokens" \
    "the transcript names the checkpoint and the reading it reached, in the child's own words"
  assert_not_contains "$(cat "$report")" "recorded context bound of" \
    "and names the checkpoint rather than the stop the child never reached"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "exactly one continuation child is started from the work the checkpoint ended: $out"
  [ -f "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md" ] ||
    fail "the run started a checkpoint continuation without rendering its prompt"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-continuation.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  [ -f "$d/continuation-tree.txt" ] || fail "the continuation never ran its own action"
  assert_contains "$(cat "$d/continuation-tree.txt")" "demo-fix.txt" \
    "the continuation starts on the work the split child left, applied by the run that split it"
  f=$(state_file "$p")
  assert_eq "applied" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "the kept work was applied in the run that took the checkpoint, not handed to the next run"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "the state carries the checkpoint continuation as its own step, so a reader tells it from a stop's continuation"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-continuation")] | length' "$f")" \
    "and not as the worker-continuation a stop ends"
  assert_contains "$(jq -r '.items[0].note' "$f")" "reached its context checkpoint" \
    "the item's note names the checkpoint the run reached, not the stop it never did"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the checkpoint that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "so the item is not recorded as a cut the worker did not reach"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a skipped item"
  return 0
}
case_run_theCheckpointIsTheSplitsOwnReading() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The recorded profile is the one the run reads — no copy carries a shortened value here — because the number this
  # case is about is the one `loop.conf` records, and a case that wrote its own would pin the engine to a reading
  # nobody measured.
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$LOOP_CONF" \
    || fail "loop.conf records no 90000 checkpoint: the split is not drawn where the baseline it pays is outweighed"
  # The stop the checkpoint sits under, as a relation rather than a literal: the literal moved from 200 000 to
  # 250 000 on 2026-12-18 (eight items ended too-wide in one day at 200 164–203 605) and a case that pinned the number
  # would have to be edited twice for one decision. What must hold is that a stop is recorded above the checkpoint.
  stop=$(sed -n 's/^LOOP_ITEM_CONTEXT_MAX=\([0-9][0-9]*\)$/\1/p' "$LOOP_CONF" | head -1)
  [ -n "$stop" ] || fail "loop.conf records no stop beside the checkpoint"
  [ "$stop" -gt 90000 ] \
    || fail "loop.conf's stop ($stop) sits at or below the 90000 checkpoint, so the split has nowhere to run"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":95000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run left a 95 000-token worker to the stop: the checkpoint it records is not below the window it splits"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is named for a worker between it and the old p75"
  assert_contains "$out" "LOOP_ITEM_CONTEXT_WARN records 90000" "and names the value the profile records, not a number of its own"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker the checkpoint ended"
  assert_contains "$(cat "$report")" "the recorded context checkpoint of 90000 tokens (LOOP_ITEM_CONTEXT_WARN) at 95000 tokens" \
    "the transcript names the reading the checkpoint ended it at"
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the continuation is recorded as the checkpoint's own step"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item is decided by the continuation's answer, not by the checkpoint that ended the first child: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and by its verdict, which is a word only that report carries"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "with exactly one continuation child started from the work it left"
  return 0
}
case_run_aContinuationRunsToTheStop() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$LOOP_CONF" \
    || fail "loop.conf records no 90000 checkpoint: the case's two readings are drawn either side of it"
  # Both children report the same reading: the worker's crossing is the split, and the continuation's is the one this
  # case is about — above the checkpoint and far below the stop of 200 000.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":95000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the continuation read the work the split left, and what the item owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
  worker-prompt-continuation.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the worker that crossed the checkpoint was not split: no continuation child was started"
  }
  # …and the reading is taken in a whole second of its own: the continuation is held here for two, so the wait has
  # read its crossing before this case releases it.
  sleep 2
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose continuation crossed the checkpoint is not a failed run: $out"
  report="$p/.pi/issue-loop/items/21/worker-continuation-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the continuation the split started"
  assert_not_contains "$(cat "$report")" "the recorded context checkpoint" \
    "the continuation is ended by no checkpoint: it runs on to the stop"
  f=$(state_file "$p")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps its continuation's answer: $out"
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$f")" \
    "and its verdict, which only that report carries — not the too-wide a second checkpoint would write"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the run took the split once: the checkpoint is the worker's"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "with exactly one continuation child started from the work it left"
  return 0
}
case_run_theContinuationIsToldWhatItsFirstWorkerRead() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out prompt ledger
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 150 000 is above the recorded checkpoint and below the stop, so the split is the only bound this child can reach
  # and the continuation is the one the run starts from the work it kept.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
# The first child reads nothing and records the ledger the adapter exported to it: that path is the fact the
# continuation's prompt has to name, and this case reads it from the child and not from a spelling of its own.
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf '%s\n' "\${LOOP_TOOL_RESULT_LEDGER:-}" > "$d/first-ledger.txt"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    ;;
esac
exit 0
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
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run started no continuation at the checkpoint, so no prompt named anything: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt-continuation.md"
  [ -f "$prompt" ] || fail "the run started a continuation without rendering its prompt"
  ledger=$(cat "$d/first-ledger.txt" 2>/dev/null)
  [ -n "$ledger" ] || fail "the adapter handed the first child no ledger, so this case cannot say what the continuation was owed"
  assert_contains "$ledger" "/items/21/tool-result-ledger.tsv" \
    "the ledger the adapter names for the first child is the item's own, beside its stream"
  assert_contains "$(cat "$prompt")" "$ledger" \
    "the continuation is told the ledger of what the first process read, so it starts from that instead of reading the tree again"
  assert_contains "$(cat "$prompt")" "$p/.pi/issue-loop/items/21/worker-report.md" \
    "and is told where that process's own report stands, which is the half the ledger cannot carry"
  assert_not_contains "$(cat "$prompt")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  return 0
}
case_run_theContinuationIsHandedWhatItsFirstWorkerConcluded() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out prompt conclusions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  # The three-part block the two prompts owe (issue #1751), at the item's own directory, as a worker the bound ends
  # between turns leaves it: the continuation's prompt is read for the path this case wrote, not for a spelling of its own.
  conclusions="$p/.pi/issue-loop/items/21/conclusions.md"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
# The first child keeps the block at the item's own directory before the run ends it at the checkpoint; that path is
# the fact the continuation's prompt has to name, and this case reads it from the file and not from prose.
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf '## established\n- the checkpoint split fires on the first worker\n## rejected\n- none\n## left\n- run the gate\n' > "$conclusions"
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    ;;
esac
exit 0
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
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run started no continuation at the checkpoint, so no prompt named anything: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt-continuation.md"
  [ -f "$prompt" ] || fail "the run started a continuation without rendering its prompt"
  assert_contains "$(cat "$prompt")" "$conclusions" \
    "the continuation is told the block its first worker concluded, so it starts from the reasoning instead of re-deriving it"
  assert_not_contains "$(cat "$prompt")" "{{" \
    "every placeholder in the continuation's skeleton is filled before that child is started"
  return 0
}
case_run_aWorkerThatLeftNoConclusionsIsReported() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the work the checkpoint ended stands in the tree, and what it still owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  # This first child keeps no block (issue #1751): the run has to say so rather than let the continuation believe it
  # inherited conclusions nobody wrote.
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'the work the checkpoint ended\n' > demo-fix.txt
    ;;
esac
exit 0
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
  for i in $(seq 1 600); do
    grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  grep -q '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || {
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run started no continuation at the checkpoint, so no prompt named anything: $(cat "$d/out")"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that split the worker at its checkpoint is not a failed run: $out"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt-continuation.md"
  [ -f "$prompt" ] || fail "the run started a continuation without rendering its prompt"
  assert_contains "$(cat "$prompt")" "absent" \
    "the continuation's prompt says the block is absent, so it knows it inherited nothing"
  assert_contains "$out" "LOOP-CONCLUSIONS: absent" \
    "the run records the missing conclusions rather than let the successor re-derive them"
  return 0
}
case_run_aSecondChildIsNotEndedByAnEarlierSession() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf action out f gate_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=143124\nLOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=250000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  # …and the round this case stages is the pre-gate one, whose role key is its own and inherits the item's when absent:
  # without this its 201 443 is ended by the item's 200 000 before the gate child is ever started.
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER_PRE_GATE=250000' "$conf" ||
    fail "the round before the gate needs its own stop above the 201443 it reads"
  # The reviewer's own stop has to stand above the item's, or the round this case stages would be ended by its own
  # reading and would never reach the gate child: that arm is the reading role's 250 000, not this case's choice.
  grep -qx 'LOOP_ITEM_CONTEXT_MAX_REVIEWER=250000' "$conf" ||
    fail "this case stages a round above the item's bound, so the reviewer's own stop must stand above it"
  export LOOP_CONF="$conf"
  # The change the gate child is started on: the fixture's worker leaves it, and the change child stops at the diff, so
  # the round before the gate is the child that reads it (`STUB_CHANGE_REPORT`).
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
case "\$1" in
  worker-prompt.md)
    printf '%s\n' '{"type":"session","id":"fixture-worker"}' >> "\$ev"
    printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":19000,"output":10,"cacheRead":1000,"cacheWrite":0}}' >> "\$ev"
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    # …and the change carries the evidence it cites: a change that names a tally it does not carry is the run's own
    # child's claim, which ends the item a cut (issue #961) — and this case's subject is the child that follows, so
    # the item must run to its own end.
    cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    # …held past the run's first whole-second reading, so what bounds this child is read while it still runs.
    sleep 3
    ;;
  reviewer-pre-gate-prompt.md)
    # …the round that reads the diff: its own reading is past the item's bound and under its own role's stop, and the
    # deltas beside it are what a rotation drops first.
    printf '%s\n' '{"type":"session","id":"fixture-pre-gate"}' >> "\$ev"
    printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    # …a third delta, so the rotation below leaves the stream shorter than the count the gate child is seeded with.
    printf '%s\n' '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":1443,"cacheWrite":0}}' >> "\$ev"
    sleep 3
    ;;
  worker-gate-prompt.md)
    # …and the stream the gate child starts on is rotated to its records, as the adapter leaves it once the stream has
    # passed its byte bound: the records stay, the deltas go, and the count this child was seeded with no longer names
    # a line of this file. One `mv` writes it, so the wait sees the stream whole or sees it shrunk — never half a file,
    # which would make the reading a fact about the fixture's own timing.
    { grep -vE '"type": ?"message_update"' "\$ev"
      printf '%s\n' '{"type":"session","id":"fixture-gate"}'
      printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":140000,"output":10,"cacheRead":10000,"cacheWrite":0}}'
    } > "\$ev.rotated" && mv "\$ev.rotated" "\$ev"
    # …and held past that reading too, so the bound is taken while this child still runs.
    sleep 3
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  gate_report="$p/.pi/issue-loop/items/21/worker-gate-report.md"
  [ -f "$gate_report" ] || fail "the gate child left no transcript: $out"
  assert_contains "$(cat "$gate_report")" "LOOP-GATE:" \
    "the second child ran to its own end and printed the gate line: $(cat "$gate_report")"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT: the child.s context reached 150000 tokens' <<<"$out" || true)" \
    "the run names the second child's own reading, the 150000 its own lines carry: $(grep -E '^(LOOP-|prompt:)' <<<"$out" | tail -30)"
  assert_eq "0" "$(grep -c '^LOOP-TIMEOUT:' <<<"$out" || true)" \
    "and no child was ended at a bound: $(grep '^LOOP-TIMEOUT:' <<<"$out" || true)"
  # The arm beside it (issue #851's rule, which this fix must not weaken): a child's own reading *is* what bounds it,
  # so the 201 443 of the round before the gate is still named — as that round's reading, never as the gate child's.
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT: the child.s context reached 201443 tokens' <<<"$out" || true)" \
    "the round before the gate is still read at its own 201443, under its role's 250000 stop"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.items[] | select(.result == "cut")] | length' "$f")" \
    "and the item is not written off as cut: $(jq -r '.items[0].note' "$f")"
  return 0
}
